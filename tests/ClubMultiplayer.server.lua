-- Temporarily run inside ServerScriptService in a local Studio test.
local Test = game:GetService("StudioTestService")
local Run = game:GetService("RunService")
if not Run:IsStudio() or game.PlaceId ~= 0 then return end
local args = Test:GetTestArgs()
if type(args) ~= "table" or not args.ClubMatches then return end
local Players = game:GetService("Players")
local server = game.ServerScriptService.DontDropServer
local Manager = require(server.RoundManager)
local Data = require(server.DataService)
local mapNames = require(game.ReplicatedStorage.DontDrop.Config).MapNames
local stages = {}
local done = false
local function finish(reason)
 if done then return end
 done = true
 local report={passed=not reason, error=reason, stages=stages}
 print("DD CLUB TEST "..game.HttpService:JSONEncode(report))
 Test:EndTest(report)
end
local function await(description, fn, seconds)
 local limit=os.clock() + (seconds or 20)
 repeat
  if fn() then return end
  task.wait(.08)
 until os.clock() >= limit
 local phases={}
 for id,s in pairs(Manager.Matches) do table.insert(phases,tostring(id).." "..s.Phase) end
 error(description.." timed out with active matches "..table.concat(phases,", "))
end
task.delay(275,function() finish("Timeout") end)
local success, err = xpcall(function()
 local function join(n)
 await("Join "..n,function()
  local group = Players:GetPlayers()
  if #group~=n or not Manager.Pads then return false end
  for _,p in group do
   if not Data.isLoaded(p) or not p.Character or not p.Character:FindFirstChild("HumanoidRootPart") then return false end
  end
  return true
 end,105)
 print("DD CLUB TEST joined "..n)
 return Players:GetPlayers()
 end
 local group=join(args.Stagger and 2 or args.NumPlayers)
 while #group<args.NumPlayers do
  Test:AddPlayers(1)
  group=join(#group+1)
  task.wait(1.3)
 end
 local pads=workspace.DontDropWorld.Lobby.MatchPads
 local boards=workspace.DontDropWorld.Lobby.MatchBoards
 assert(#pads:GetChildren()==6,"Expected six independent stations")
 local function put(player,part,x,z)
  player.Character:PivotTo(part.CFrame*CFrame.new(x,3.35,z))
  player.Character.HumanoidRootPart.AssemblyLinearVelocity=Vector3.zero
 end
 task.wait(1.3)
 assert(not Data.NeedsStore and not Data.Store,"Only local data allowed")
 table.insert(stages,#group.." simulated clients joined")
 local previousBallot
 -- Use a normal Studio test for bystanders, or add clients between rounds
 -- when several large place replicas starting at once slow down the machine.
 for mode=1,math.min(3,math.floor(args.NumPlayers/2)) do
  local wins={}
  local key=(mode==2 and "B" or "A")..mode
  local pad=pads[key]
  local panel=boards[key.."Board"].Display
  local radius=pad:GetAttribute("CircleRadius")
  local function fill()
   for i=1,mode do
    local x,z=0,0
    if mode==2 then
     x=(i==1 and -1 or 1)*radius*.56
    elseif mode==3 then
     local angle=(i-1)*math.pi*2/3
     x,z=math.cos(angle)*radius*.65,math.sin(angle)*radius*.65
    end
    for index=1,2 do
     local p=group[i+(index-1)*mode]
     wins[p]=Data.Profiles[p].Data.Wins
     put(p,pad["Circle"..index],x,z)
    end
   end
  end
  fill()
  await("Count",function() return pad:GetAttribute("Countdown")>0 end)
  assert(pad:GetAttribute("Count")==2*mode,"Pad count mismatch")
  assert(pad:GetAttribute("Circle1Count")==mode and pad:GetAttribute("Circle2Count")==mode,"Circle count mismatch")
  local full=mode.."/"..mode
  await("Countdown sign",function()
   return pad.Team.Countdown.Text:find("Starts in",1,true)
    and pad.Circle1.Team.Badge.Count.Text==full and pad.Circle2.Team.Badge.Count.Text==full
    and panel.ACount.Text==full and panel.BCount.Text==full
  end,2)
  for _,other in pads:GetChildren() do
   if other==pad then continue end
   assert(other:GetAttribute("Count")==0 and other:GetAttribute("Countdown")==-1,"Mirrored queue on "..other.Name)
   local status=boards[other.Name.."Board"].Display
   local empty="0/"..other:GetAttribute("Mode")
   assert(status.ACount.Text==empty and status.BCount.Text==empty,"Mirrored panel on "..other.Name)
  end
  -- Move off the circles while staying on the same physical deck.
  put(group[1],pad,0,0)
  await("Cancel",function() return pad:GetAttribute("Countdown")==-1 and pad:GetAttribute("Count")==2*mode-1 end)
  assert(pad:GetAttribute("Circle1Count")==mode-1 and pad:GetAttribute("Circle2Count")==mode,"Departed player still counted")
  fill()
  await("Pad ballot",function()
   local session=Manager.ByPlayer[group[1]]
   return session and session.Phase=="Voting"
  end)
  local Round=Manager.ByPlayer[group[1]]
  local id=Round.SelectionId
  assert(id and id~=previousBallot and next(Round.Votes)==nil,"Reused a previous ballot")
  previousBallot=id
  assert(#Round.MapChoices==3,"Pad ballot must offer three maps")
  local seen={}
  for _,name in ipairs(Round.MapChoices) do
   assert(table.find(mapNames,name) and not seen[name],"Invalid or duplicated map option")
   seen[name]=true
  end
  local winner=Round.MapChoices[mode]
  assert(not Round:vote(group[1],winner,id-1),"An old vote was accepted")
  for i,p in ipairs(group) do
   local member=i<=mode*2
   assert((Round.Ballot.Eligible[p]==true)==member,"Ballot roster includes the wrong players")
   assert(p.Character:GetPivot().Position.Z>1800,"Players left the lobby before voting")
   if not member then assert(not Round:vote(p,winner,id),"Bystander voted on a pad match") end
  end
  for i=1,mode*2 do
   local p=group[i]
   assert(Round:vote(p,winner,id),"A pad participant could not vote")
  end
  await("Serve",function() return Round.Phase=="Playing" and Round.Receiver end,40)
  assert(Round.World.MapName==winner,"Pad round loaded the wrong arena")
  assert(not Round:vote(group[1],winner,id),"Ballot stayed open during play")
  assert(#Round:living()==mode*2 and Round.PadMode==mode and not Round.Training and not Round.Practice)
  -- Once a roster has been taken the station must be usable by another group.
  assert(not pads:GetAttribute("Busy") and pad:GetAttribute("Count")==0,"Station still reserved after take")
  assert(pad:GetAttribute("Countdown")==-1 and panel.Status.Text~="LIVE","Stale match status on pad")
  for i,p in group do
   local entry=Round.Entries[p]
   if i>mode*2 then assert(not entry and p.Character:GetPivot().Position.Z>1800,"Bystander moved")
   else
    assert(entry and entry.Side==(i<=mode and "A" or "B"),"Team mismatch")
    local x=p.Character:GetPivot().Position.X-Round.Origin.X
    assert((entry.Side=="A" and x<0) or (entry.Side=="B" and x>0),"Spawned on wrong half")
    local target=Round:selectTarget(p,p.Character:GetPivot().Position,Vector3.xAxis)
    assert(Round.Entries[target].Side~=entry.Side,"Targeted teammate")
   end
  end
  for n=1,2 do
   assert(Round.Phase=="Playing" and Round.RoundNumber==n and Round.World.MapName==winner)
   for i=1,mode do Round:eliminate(group[i],"Club test") end
   if n<2 then
    assert(Round.Phase=="Preparation" and #Round:living()==mode*2,"Pad teams did not reset")
    Round:startPlay()
   end
  end
  assert(Round.Phase=="Results" and Round.ScoreB==2 and Round.ScoreA==0 and Round.RoundNumber==2 and Round.MatchWinnerSide=="B")
  for i=1,mode*2 do
   local p=group[i]
   assert(Data.Profiles[p].Data.Wins==wins[p]+(i>mode and 1 or 0),"Incorrect team reward")
  end
  Round.EndsAt=workspace:GetServerTimeNow()
  await("Return",function() return not Manager.Matches[Round.MatchId] end)
  task.wait(.6)
  assert(pad:GetAttribute("Count")==0 and pad:GetAttribute("Countdown")==-1 and panel.Status.Text~="LIVE","Station failed to reset")
  for _,p in group do assert(not Manager.ByPlayer[p] and p.Character:GetPivot().Position.Z>1800,"Return failed") end
  print("DD CLUB TEST passed "..mode.."v"..mode)
  table.insert(stages,key.." "..mode.."v"..mode.." circles, signs, cancellation, vote for "..winner..", targeting, rewards, return")
 end
end,debug.traceback)
finish(not success and err or nil)
