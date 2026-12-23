-- Temporary ServerScriptService script in a local place. Start with
-- ExecuteMultiplayerTestAsync(4,{FreeForAll=true,NumPlayers=4}).
local Test=game:GetService("StudioTestService")
if not game:GetService("RunService"):IsStudio() or game.PlaceId~=0 then return end
local ok,args=pcall(Test.GetTestArgs,Test)
if not ok or type(args)~="table" or not args.FreeForAll then return end
local Players=game:GetService("Players")
local server=game.ServerScriptService.DontDropServer
local Manager=require(server.RoundManager)
local Data=require(server.DataService)
local stages,finished={},false
local function finish(reason)
 if finished then return end
 finished=true
 local report={passed=not reason,error=reason,stages=stages}
 print("DD FFA TEST "..game.HttpService:JSONEncode(report))
 Test:EndTest(report)
end
local function await(label,predicate,seconds)
 local deadline=os.clock()+seconds
 repeat
  if predicate() then return end
  task.wait(.08)
 until os.clock()>deadline or finished
 error(label.." timed out in "..(Manager.FFAMatch and Manager.FFAMatch.Phase or "Lobby"))
end
local function assertReturned(p)
 assert(not Manager.ByPlayer[p] and not Manager.Ready[p] and not Manager.Queue.Tickets[p],"Player still registered after exit")
 assert(p.Character:GetPivot().Position.Z>1800 and not p.Character.HumanoidRootPart.Anchored,"Player stuck outside lobby or anchored")
end

task.delay(180,function() finish("Timeout") end)
local passed,err=xpcall(function()
 await("Four local players",function()
  local players=Players:GetPlayers()
  if #players~=4 or not Manager.FFAPad then return false end
  for _,p in ipairs(players) do
   if not Data.isLoaded(p) or not p.Character or not p.Character:FindFirstChild("HumanoidRootPart") then return false end
  end
  return true
 end,105)
 task.wait(1.3)
 assert(not Data.NeedsStore and not Data.Store,"Only local data allowed")
 local players=Players:GetPlayers()
 local first,second,third,watcher=table.unpack(players)
 local roster={first,second,third}
 local before={}
 for _,p in ipairs(players) do before[p]=table.clone(Data.Profiles[p].Data) end

 -- Exercise the actual walk-on queue, including its full 20-second countdown.
 local function group(list) return {Players=list,Sides={},Mode=0,FFA=true} end
 assert(not Manager:beginBallot(group({first})),"FFA launched with one player")
 local pad=Manager.FFAPad
 for i,p in ipairs(roster) do
  p.Character:PivotTo(CFrame.new(pad.Center+Vector3.new((i-2)*4,3,0)))
 end
 await("Occupied pad",function() return pad.Count==3 and pad.Deadline end,8)
 local deadline=pad.Deadline
 local remaining=deadline-workspace:GetServerTimeNow()
 assert(remaining>18 and remaining<=20,"Expected 20 seconds")
 await("Countdown",function() return Manager.FFAMatch end,24)
 assert(workspace:GetServerTimeNow()>=deadline and not pad.Deadline,"Countdown skipped")
 table.insert(stages,"Walked three clients onto the center pad and waited 20 seconds")
 local session=Manager.FFAMatch
 assert(session.FFA and session.TotalRounds==1 and Manager.FFAMatch==session,"Missing single-round FFA")
 assert(not session.PadMode and session.Phase=="Voting" and #session.MapChoices==3,"Wrong mode or missing maps")
 local map=session.MapChoices[1]
 assert(not session:vote(watcher,map,session.SelectionId),"Bystander voted")
 for _,p in ipairs(roster) do assert(session:vote(p,map,session.SelectionId),"Roster vote rejected") end
 await("FFA serve",function() return session.Phase=="Playing" and session.Receiver end,40)
 local roundId=session.RoundId
 -- Keep the first serve in the air while the observer crosses the lobby.
 session.Balloon.Effects.Freeze=workspace:GetServerTimeNow()+15
 session.EndsAt=workspace:GetServerTimeNow()
 assert(session.World.MapName==map and #session:living()==3 and not session.Practice and not session.Training,"Wrong arena or players")
 assert(session.Balloon.BoundsX>85 and session.Balloon.BoundsZ>70,"Missing enlarged FFA bounds")
 for i,p in ipairs(roster) do
  local entry=assert(session.Entries[p],"Missing player")
  assert(not entry.Side and Manager.ByPlayer[p]==session,"FFA has teams or missing membership")
  for j=1,i-1 do assert(session.Entries[roster[j]].Spawn~=entry.Spawn,"Overlapping spawns") end
 end
 table.insert(stages,"Three-player FFA vote, enlarged arena and independent spawns")

 -- Record packets while still delivering them to each real test client.
 local states,results,placements={},{},nil
 local send=session.sendClient
 session.sendClient=function(self,p,kind,data)
  if kind=="State" then states[p]=data end
  if kind=="Results" then
   assert(not results[p],"Duplicate result")
   results[p]=data
  end
  send(self,p,kind,data)
 end
 local fire=session.Remote.FireAllClients
 session.Remote.FireAllClients=function(self,kind,data,...)
  if kind=="Placements" then placements=data end
  fire(self,kind,data,...)
 end
 await("Spectate prompt",function() return pad.Prompt.Enabled end,3)
 watcher.Character:PivotTo(CFrame.new(pad.Center+Vector3.new(35,3,0)))
 Manager:spectateFFA(watcher)
 assert(not Manager.ByPlayer[watcher],"Spectator accepted outside prompt range")
 local function watch()
  watcher.Character:PivotTo(CFrame.new(pad.Center+Vector3.new(0,3,0)))
  await("Grounded at spectate prompt",function() return pad:canSpectate(watcher) end,3)
  Manager:spectateFFA(watcher)
  assert(Manager.ByPlayer[watcher]==session and session.Members[watcher] and session.Observers[watcher],"Not spectating")
  assert(not session.Entries[watcher] and #session:living()==3,"Watcher counted as player")
  local state=assert(states[watcher],"Missing spectator state")
  assert(state.FFA and state.Observer and state.Spectating and #state.Entries==3 and state.Remaining==3,"Incorrect spectator state")
 end
 local function checkExit()
  assertReturned(watcher)
  assert(not session.Members[watcher] and not session.Observers[watcher] and not session.ObserverFocus[watcher],"Observer still attached")
 end
 watch()
 Manager:handle(watcher,"LeaveMatch",{MatchId=session.MatchId,RoundId=roundId})
 checkExit()
 watch()
 table.insert(stages,"Spectate range, observer state, leave and rejoin")

 session:eliminate(third,"FFA test")
 session:spectate(third)
 assert(session.Phase=="Playing" and #session:living()==2 and not next(results),"FFA ended early")
 assert(states[third].Spectating and states[watcher].Remaining==2,"Spectators lost live updates")
 session:eliminate(second,"FFA test")
 assert(session.Phase=="Results" and session.RoundNumber==1 and session.RoundId==roundId,"FFA continued after one round")
 assert(session.LastRound.WinnerId==first.UserId,"Wrong last survivor")
 checkExit()
 assert(not results[watcher] and placements and #placements==3,"Missing final placements or observer ranked")
 local ranks={}
 for _,row in ipairs(placements) do ranks[row.Id]=row.Placement end
 for i,p in ipairs(roster) do
  local result=assert(results[p],"Missing FFA result")
  assert(result.FFA and result.TotalRounds==1 and result.WinnerId==first.UserId and result.Won==(i==1),"Incorrect result")
  assert(ranks[p.UserId]==i,"Wrong placement for "..p.Name)
 end
 table.insert(stages,"Eliminated spectator, single-round win and finish order")

 session:startPlay()
 assert(session.Phase=="Results","Stale countdown restarted FFA")
 session.EndsAt=workspace:GetServerTimeNow()
 await("FFA cleanup",function() return not Manager.Matches[session.MatchId] end,10)
 assert(not Manager.FFAMatch,"Lobby FFA slot still occupied")
 for _,p in ipairs(players) do
  assertReturned(p)
  local d,initial=Data.Profiles[p].Data,before[p]
  local won,played=p==first,p~=watcher
  local expected=won and 75 or played and 25 or 0
  assert(d.Coins==initial.Coins+expected,"Wrong payout for "..p.Name)
  assert(d.Matches==initial.Matches+(played and 1 or 0) and d.Wins==initial.Wins+(won and 1 or 0),"Wrong match credit")
  assert(d.Losses==initial.Losses+(played and not won and 1 or 0),"Wrong loss credit")
  if not played then assert(d.XP==initial.XP,"Observer earned XP") end
 end
 table.insert(stages,"75/25/25 coins, no observer rewards, slot and lobby reset")
end,debug.traceback)
finish(not passed and err or nil)
