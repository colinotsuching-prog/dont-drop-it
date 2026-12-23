-- Temporary local ServerScriptService runner. No data-store access.
-- ExecuteMultiplayerTestAsync(2,{ConcurrentMatches=true,Stagger=true,NumPlayers=6})
-- or launch all six at once with Stagger=false.
local Test=game:GetService("StudioTestService")
if not game:GetService("RunService"):IsStudio() or game.PlaceId~=0 then return end
local ok,args=pcall(Test.GetTestArgs,Test)
if not ok or type(args)~="table" or not args.ConcurrentMatches then return end
local Players=game:GetService("Players")
local server=game.ServerScriptService.DontDropServer
local Manager=require(server.RoundManager)
local Data=require(server.DataService)
local stages,finished={},false
local function stage(text)
 table.insert(stages,text)
 print("DD CONCURRENT "..text)
end
local function finish(reason)
 if finished then return end
 finished=true
 local report={passed=not reason,error=reason,stages=stages}
 print("DD CONCURRENT "..game.HttpService:JSONEncode(report))
 Test:EndTest(report)
end
local function await(label,predicate,seconds)
 local deadline=os.clock()+(seconds or 12)
 repeat
  if predicate() then return end
  task.wait(.05)
 until os.clock()>=deadline or finished
 local phases={}
 for id,s in pairs(Manager.Matches or {}) do table.insert(phases,tostring(id).." "..s.Phase) end
 error(label.." timed out. Matches "..table.concat(phases,", "))
end
local function join(n)
 await("Join "..n,function()
  if #Players:GetPlayers()~=n or not Manager.Pads then return false end
  for _,p in ipairs(Players:GetPlayers()) do
   if not Data.isLoaded(p) or not p.Character or not p.Character:FindFirstChild("HumanoidRootPart") then return false end
  end
  return true
 end,105)
 task.wait(1.2)
 print("DD CONCURRENT joined "..n)
end
local function queue(p,size)
 Manager:handle(p,"Queue",{Mode=size})
end
local function act(p,action,s)
 Manager:handle(p,action,{MatchId=s.MatchId})
end
local function vote(p,s,map)
 Manager:handle(p,"Vote",{MatchId=s.MatchId,SelectionId=s.SelectionId,Map=map})
end
-- Keep the actual broadcaster identity for membership checks. Capture one
-- synchronous serialization, then restore delivery before the next frame.
local function packets(source)
 local captured={}
 local original=rawget(source,"sendClient")
 source.sendClient=function(_,p,kind,data)
  if kind=="State" then captured[p]=data end
 end
 local success,why=pcall(source.broadcast,source)
 source.sendClient=original
 assert(success,why)
 return captured
end
local function selected(p)
 local s=Manager.ByPlayer[p]
 return s and s.Phase=="Voting" and s.Ballot~=nil
end
local function inLobby(p)
 return p.Character:GetPivot().Position.Z>1800
end
local function stats(p)
 local d=Data.Profiles[p].Data
 return {Wins=d.Wins,Matches=d.Matches,Coins=d.Coins,XP=d.XP,StreakRevision=d.StreakRevision}
end
local function unchanged(p,before)
 local current=stats(p)
 for k,v in pairs(before) do assert(current[k]==v,"Old match changed "..p.Name.." "..k) end
end
local function validateArena(session,players,winner)
 assert(session.World.MapName==winner,"Wrong election result")
 assert(session.World.Arena.Parent and session.World.Collision:IsDescendantOf(session.World.Arena),"Missing arena geometry")
 assert(#session:living()==#players,"Wrong number of players in match")
 for _,p in ipairs(players) do
  local pos=p.Character:GetPivot().Position
  local offset=pos-session.Origin
  local e=assert(session.Entries[p],"Participant missing from active roster")
  assert(math.abs(offset.X)<80 and math.abs(offset.Z)<65,"Wrong instance for "..p.Name)
  assert((offset.X<0 and e.Side=="A") or (offset.X>0 and e.Side=="B"),"Wrong team half for "..p.Name)
  local target=session:selectTarget(p,pos,Vector3.xAxis)
  assert(Manager.ByPlayer[target]==session and session.Entries[target].Side~=e.Side,"Invalid opponent")
 end
end
-- Clients are idle. Pause a served balloon with the real Freeze effect so
-- that map builds in a second room cannot time out the first room's rally.
local function hold(s)
 s.Balloon.Effects.Freeze=workspace:GetServerTimeNow()+120
end
local function expire(s)
 s.EndsAt=workspace:GetServerTimeNow()
 await("Results cleanup",function() return not Manager.Matches[s.MatchId] end)
end
task.delay(360,function() finish("Timeout") end)
local passed,err=xpcall(function()
 local count=args.NumPlayers or 6
 assert(count==6,"This scenario uses six clients")
 local first=args.Stagger and 2 or count
 join(first)
 for n=first+1,count do Test:AddPlayers(1);join(n) end
 assert(not Data.NeedsStore and not Data.Store,"Only local data allowed")
 local group=Players:GetPlayers()
 local teams={group[1],group[2],group[3],group[4]}
 local duel={group[5],group[6]}
 for _,p in ipairs(teams) do queue(p,2) end
 for _,p in ipairs(duel) do queue(p,1) end
 await("Simultaneous votes",function() return selected(teams[1]) and selected(duel[1]) end)
 local a,b=Manager.ByPlayer[teams[1]],Manager.ByPlayer[duel[1]]
 assert(a~=b and a.MatchId~=b.MatchId and Manager.Matches[a.MatchId]==a and Manager.Matches[b.MatchId]==b,"Matches not independent")
 assert(a.Ballot~=b.Ballot and a.Votes~=b.Votes,"Shared vote table")
 local mapA=a.MapChoices[1]
 local mapB=b.MapChoices[1]==mapA and b.MapChoices[2] or b.MapChoices[1]
 local ballotA,ballotB=packets(a),packets(b)
 for i,p in ipairs(group) do
  local s=i<=4 and a or b
  assert(Manager.ByPlayer[p]==s and not Manager.Ready[p] and not Manager.Queue.Tickets[p],"Player in two groups")
  local msg=i<=4 and ballotA[p] or ballotB[p]
  assert(msg and msg.MatchId==s.MatchId and msg.Voters==(i<=4 and 4 or 2),"Wrong private ballot")
  assert(not (ballotA[p] and ballotB[p]),"Cross-match packet")
 end
 vote(teams[1],b,mapB)
 assert(not b.Votes[teams[1]] and not a.Votes[teams[1]],"Cross-match vote accepted")
 for _,p in ipairs(teams) do vote(p,a,mapA) end
 assert(next(b.Votes)==nil,"Votes leaked from the other match")
 for _,p in ipairs(duel) do vote(p,b,mapB) end
 stage("Separate 2v2 and 1v1 ballots, private packets, wrong-match vote rejected")
 local held={}
 await("Both matches playing",function()
  for _,s in ipairs({a,b}) do
   if not held[s] and s.Phase=="Playing" and s.Receiver and s.Balloon and s.Balloon.Age>0 then
    assert((s.Balloon.Position-s.Origin).Magnitude<120,"Balloon went to wrong arena")
    hold(s);held[s]=true
   end
  end
  return held[a] and held[b]
 end,60)
 assert(a.Balloon~=b.Balloon and a.HitHistory~=b.HitHistory and a.World.Collision~=b.World.Collision,"Shared simulation")
 assert((a.Origin-b.Origin).Magnitude>165,"Arenas overlap")
 validateArena(a,teams,mapA)
 validateArena(b,duel,mapB)
 stage("Both matches served, "..mapA.." and "..mapB..", distinct physics and opposing spawn halves")

 local out=a.Receiver
 local side=a.Entries[out].Side
 local before=stats(out)
 a.Entries[out].Hits=2
 local loser=b.Receiver
 local duelFlight=b.Balloon.Flight
 act(out,"Spectate",a);act(out,"LeaveMatch",a);queue(out,1)
 assert(Manager.ByPlayer[out]==a and a.Entries[out].Alive and not Manager.Ready[out],"Active player left or queued")
 a:floor(nil,false)
 assert(a.Phase=="Playing" and not a.Entries[out].Alive and #a:living()==3,"2v2 did not continue")
 hold(a)
 assert(b.Phase=="Playing" and b.Receiver==loser and b.Balloon.Flight==duelFlight,"Elimination interrupted other court")
 local prompt=assert(packets(a)[out],"No loss screen state")
 assert(prompt.Eliminated and not prompt.Spectating,"No elimination choice")
 act(out,"Spectate",b);act(out,"LeaveMatch",b)
 assert(Manager.ByPlayer[out]==a and not packets(a)[out].Spectating,"Wrong match controls accepted")
 act(out,"Spectate",a)
 local watching=packets(a)[out]
 assert(watching.Spectating and watching.Eliminated,"Spectator state missing")
 assert(#watching.Entries==4 and not packets(b)[out],"Spectator received wrong roster")
 queue(out,1)
 assert(not Manager.Ready[out] and Manager.ByPlayer[out]==a,"Spectator double-queued")
 act(out,"LeaveMatch",a)
 await("Leave from spectating",function() return not Manager.ByPlayer[out] and inLobby(out) end)
 assert(not a.Entries[out] and not packets(a)[out],"Departed spectator still receives match states")
 assert(a.DepartedHits[side]==2,"Departed player took away team hits")
 local lobby=packets(Manager)[out]
 assert(lobby and lobby.Phase=="Lobby" and not lobby.InMatch and not lobby.MatchId,"No clean lobby state")
 local after=stats(out)
 assert(after.Wins==before.Wins and after.Matches==before.Matches+1,"Loss not settled exactly once")
 act(out,"LeaveMatch",a);act(out,"Spectate",a)
 unchanged(out,after)
 stage("Loss screen, spectate, lobby exit, one loss, stale controls rejected")

 for n=1,2 do
  b:serve(loser)
  b:floor(nil,false)
  assert(a.RoundNumber==1 and a.Phase=="Playing" and not a.LastRound,"An independent arena advanced")
  assert(a.RoundId~=b.RoundId and b.LastRound.Number==n,"Round identity or summary crossed arenas")
  if n<2 then b:startPlay() end
 end
 assert(b.Phase=="Results" and a.Phase=="Playing","Duel should be over while teams still play")
 local loserStats=stats(loser)
 act(loser,"LeaveMatch",b)
 await("Duel results exit",function() return not Manager.ByPlayer[loser] and inLobby(loser) end)
 assert(not b.Entries[loser] and not packets(b)[loser],"Duel exit still attached")
 queue(out,1);queue(loser,1)
 await("Returned players vote",function() return selected(out) and selected(loser) end)
 local c=Manager.ByPlayer[out]
 assert(Manager.ByPlayer[loser]==c and c.MatchId~=a.MatchId and c.MatchId~=b.MatchId,"Stale session reused")
 act(out,"LeaveMatch",a);act(loser,"LeaveMatch",b)
 assert(Manager.ByPlayer[out]==c and Manager.ByPlayer[loser]==c,"Stale action ended the new match")
 local mapC=c.MapChoices[1]
 vote(out,c,mapC);vote(loser,c,mapC)
 await("Rematch first serve",function() return c.Phase=="Playing" and c.Receiver and c.Balloon.Age>0 end,60)
 hold(c)
 validateArena(c,{out,loser},mapC)
 assert(a.Phase=="Playing" and #a:living()==3 and a.World.Arena.Parent,"Original arena was torn down")
 stage("Immediate 1v1 results exit and fresh match during ongoing 2v2")

 -- Force the departed spectator's former teammates to win. This catches
 -- both delayed winner credits and results cleanup teleporting the returnee.
 local currentArena=c.World.Arena
 local pos=out.Character:GetPivot().Position
 for n=1,2 do
  assert(not a.Entries[out] and #a:living()==3,"Player who left was respawned on the old court")
  for _,p in ipairs(a:living()) do
   if a.Entries[p].Side~=side then a:eliminate(p,"Test finish") end
  end
  if n<2 then a:startPlay() end
 end
 assert(a.Phase=="Results","Team match did not conclude")
 expire(a)
 await("Old duel cleanup",function() return not Manager.Matches[b.MatchId] end,25)
 unchanged(out,after);unchanged(loser,loserStats)
 assert(Manager.ByPlayer[out]==c and Manager.ByPlayer[loser]==c and c.Phase=="Playing","Cleanup ended rematch")
 assert((out.Character:GetPivot().Position-pos).Magnitude<6 and not inLobby(loser),"Cleanup moved a rematched player")
 assert(c.World.Arena==currentArena and currentArena.Parent and c.Balloon.Active,"Cleanup disabled the wrong arena")
 stage("Old round cleanup leaves the new roster, locations, rewards and arena intact")
 for n=1,3 do
  c:floor(nil,false)
  if c.Phase=="Results" then break end
  if n<3 then c:startPlay() end
 end
 assert(c.Phase=="Results","Last duel did not end")
 expire(c)
 for _,p in ipairs(group) do assert(inLobby(p) and not Manager.ByPlayer[p] and not Manager.Ready[p],"Player failed to return") end
 assert(next(Manager.Matches)==nil,"Leaked match")
 stage("All players back in lobby and all sessions released")
end,debug.traceback)
finish(not passed and err or nil)
