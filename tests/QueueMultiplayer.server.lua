-- Temporary ServerScriptService script in a local place. Start with
-- ExecuteMultiplayerTestAsync(8,{QueueMatches=true,BotPractice=true,NumPlayers=8}).
-- Optional staggered runs start with 2 and add one client at a time using Stagger=true.
-- Add BotPractice=true to exercise a solo ballot and practice opponents.
local Test=game:GetService("StudioTestService")
if not game:GetService("RunService"):IsStudio() or game.PlaceId~=0 then return end
local ok,args=pcall(Test.GetTestArgs,Test)
if not ok or type(args)~="table" or not args.QueueMatches then return end
local Players=game:GetService("Players")
local server=game.ServerScriptService.DontDropServer
local Manager=require(server.RoundManager)
local Data=require(server.DataService)
local names=require(game.ReplicatedStorage.DontDrop.Config).MapNames
local stages,finished={},false
local function finish(reason)
 if finished then return end
 finished=true
 local report={passed=not reason,error=reason,stages=stages}
 print("DD QUEUE TEST "..game.HttpService:JSONEncode(report))
 Test:EndTest(report)
end
local function await(label,predicate,seconds)
 local endTime=os.clock()+(seconds or 20)
 repeat
  if predicate() then return end
  task.wait(.08)
 until os.clock()>endTime or finished
 local phases={}
 for id,s in pairs(Manager.Matches) do table.insert(phases,tostring(id).." "..s.Phase) end
 error(label.." timed out with active matches "..table.concat(phases,", "))
end
local function join(n)
 await("Join "..n,function()
  local group=Players:GetPlayers()
  if #group~=n or not Manager.Pads then return false end
  for _,p in ipairs(group) do
   if not Data.isLoaded(p) or not p.Character or not p.Character:FindFirstChild("HumanoidRootPart") then return false end
  end
  return true
 end,105)
 task.wait(1.3)
 print("DD QUEUE TEST joined "..n)
 return Players:GetPlayers()
end
local function queue(p,mode)
 Manager:handle(p,"Queue",{Mode=mode})
end
local function inLobby(p)
 return p.Character and p.Character:GetPivot().Position.Z>1800
end
local function assertWaiting(label)
 task.wait(.55)
 assert(next(Manager.Matches)==nil,label)
end
-- Capture what the live state serializer sends to each client without
-- replacing the server's RemoteEvent or affecting the ongoing playtest.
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
local function ballot(player,label)
 await(label,function()
  local session=Manager.ByPlayer[player]
  return session and session.Phase=="Voting" and session.Ballot
 end)
 return Manager.ByPlayer[player]
end

task.delay(320,function() finish("Timeout") end)
local passed,err=xpcall(function()
 local capacity=args.NumPlayers or 6
 local group=join(args.Stagger and 2 or capacity)
 assert(not Data.NeedsStore and not Data.Store,"Only local data allowed")
 -- Bring clients into an empty lobby before cloning any arena models.
 while #group<capacity do
  Test:AddPlayers(1)
  group=join(#group+1)
 end
 local first,second=group[1],group[2]
 Manager:handle(first,"Vote",{MatchId=1,Map=names[1],SelectionId=1})
 assert(not Manager.ByPlayer[first] and not Manager.Ready[first],"Votes accepted in the lobby")
 for _,mode in ipairs({-2,6,1.5,"1"}) do
  queue(first,mode)
  assert(not Manager.Ready[first],"Invalid mode created a ticket")
 end
 queue(first,1)
 queue(second,2)
 assertWaiting("Mismatched queues made a match")
 assert(Manager.Ready[first] and Manager.Ready[second],"Missing queue ticket")
 queue(first,-1)
 assertWaiting("Cancellation started a match")
 assert(not Manager.Ready[first] and Manager.Ready[second],"Cancelling affected the wrong player")
 queue(second,1)
 assertWaiting("A cancelled ticket started a match")
 queue(second,-1)
 assertWaiting("Both players should be unqueued")
 assert(not Manager.Ready[second],"Second ticket did not cancel")
 table.insert(stages,"Invalid modes, mixed queues, switch and leave")

 local previousId
 for mode=1,math.min(5,math.floor(capacity/2)) do
  local size=2*mode
  local wins,coins={},{}
  for _,p in ipairs(group) do
   local profile=Data.Profiles[p].Data
   wins[p],coins[p]=profile.Wins,profile.Coins
  end
  for i=1,size-1 do queue(group[i],mode) end
  local last=group[size]
  queue(last,mode==1 and 2 or 1)
  assertWaiting("Started "..mode.."v"..mode.." without both sides full")
  for i=1,size do assert(Manager.Ready[group[i]],"Waiting player lost ticket") end
  queue(last,mode)
  local Round=ballot(group[1],"Open "..mode.."v"..mode.." vote")
  local id=Round.SelectionId
  local choices=Round.MapChoices
  assert(id and id~=previousId and next(Round.Votes)==nil,"An earlier ballot leaked")
  previousId=id
  assert(#choices==3,"Expected three map previews")
  local seen={}
  for _,name in ipairs(choices) do
   assert(table.find(names,name) and not seen[name],"Invalid or duplicate arena")
   seen[name]=true
  end
  local winner=choices[2]
  for i,p in ipairs(group) do
   assert((Round.Ballot.Eligible[p]==true)==(i<=size),"Wrong menu ballot eligibility")
   assert(not Manager.Ready[p],"Consumed ticket still queued")
   assert(inLobby(p),"Teleported before voting finished")
   if i>size then
    Manager:handle(p,"Vote",{MatchId=Round.MatchId,Map=choices[1],SelectionId=id})
    assert(Round.Votes[p]==nil and not Round:vote(p,winner,id),"Bystander voted")
   end
  end
  local voter=group[1]
  assert(not Round:vote(voter,winner,id-1),"Accepted stale vote")
  assert(not Round:vote(voter,"Missing map",id),"Accepted unoffered map")
  Manager:handle(voter,"Vote",{MatchId=Round.MatchId,Map=choices[1],SelectionId=id})
  assert(Round.Votes[voter]==choices[1],"Remote vote failed")
  assert(Round:vote(voter,winner,id) and Round.Votes[voter]==winner,"Vote replacement failed")
  local messages,lobby=packets(Round),packets(Manager)
  for i,p in ipairs(group) do
   if i<=size then
    local data=assert(messages[p],"Missing match state")
    assert(not lobby[p] and data.MatchId==Round.MatchId,"Voter also got lobby state")
    assert(data.Phase=="Voting" and data.SelectionId==id and data.Voters==size,"Wrong private vote state")
    assert(data.MapChoices and table.concat(data.MapChoices,"|")==table.concat(choices,"|"),"Inconsistent map offer")
    assert(data.Votes[winner]==1 and data.Votes[choices[1]]==0,"Vote replacement counted twice")
    assert(data.MyVote==(p==voter and winner or nil),"Another participant's individual vote leaked")
   else
    local data=assert(lobby[p],"Missing lobby state")
    assert(not messages[p],"Bystander got match state")
    assert(data.Phase=="Lobby" and not data.InMatch and not data.MapChoices
     and not data.Votes and not data.MyVote and not data.SelectionId,"Bystander received private vote data")
   end
  end
  for i=2,size do
   local pick=(size>2 and i==size) and choices[3] or winner
   assert(Round:vote(group[i],pick,id),"Roster member could not vote")
  end
  await("First serve",function() return Round.Phase=="Playing" and Round.Receiver end,40)
  assert(not Round:vote(voter,choices[1],id),"Vote accepted after the decision")
  assert(Round.World.MapName==winner,"Wrong map won the vote")
  assert(#Round:living()==size and Round.PadMode==mode and not Round.Training and not Round.Practice,"Wrong match type or player count")
  local blue,red={},{}
  for i,p in ipairs(group) do
   local entry=Round.Entries[p]
   if i<=size then
    assert(entry and (entry.Side=="A" or entry.Side=="B"),"Missing team")
    local team=entry.Side=="A" and blue or red
    table.insert(team,p)
    local pos=p.Character:GetPivot().Position
    assert((entry.Side=="A" and pos.X<Round.Origin.X) or (entry.Side=="B" and pos.X>Round.Origin.X),"Wrong spawn half")
    local opponent=Round:selectTarget(p,pos,Vector3.xAxis)
    assert(opponent and Round.Entries[opponent].Side~=entry.Side,"Selected teammate")
   else
    assert(not entry and inLobby(p),"Bystander moved into match")
   end
  end
  assert(#blue==mode and #red==mode,"Teams are unbalanced")
  local waiting=group[size+1]
  local ticket
  if waiting then
   queue(waiting,mode+1)
   ticket=assert(Manager.Queue.Tickets[waiting],"Could not queue during a game")
   assert(not Round.Entries[waiting],"Waiting player joined the active game")
   local state=packets(Manager)[waiting]
   assert(state.Phase=="Lobby" and state.QueueMode==mode+1 and not state.InMatch,"Waiting status is incorrect")
  end
  local map=Round.World.Arena
  assert(not Round.FFA and Round.World.BoundsScale==(mode==3 and 1.12 or 1),"Wrong team arena scale")
  assert(Round.Balloon.BoundsX==85*Round.World.BoundsScale,"Mismatched balloon boundary")
  local matches=Data.Profiles[voter].Data.Matches
  local lastId=0
  if mode==1 then
   lastId=Round.RoundId
   Round:finish(nil) -- Both sides have equal lives and hits on a fresh serve.
   local tied=packets(Round)[voter]
   assert(tied.Phase=="Preparation" and tied.RoundNumber==1 and tied.LastRound.Draw,"Tie skipped a round")
   assert(tied.LastRound.RoundId==lastId and tied.RoundId~=lastId,"Replay reused a stale input id")
   assert(tied.ScoreA==0 and tied.ScoreB==0 and not tied.LastRound.WinnerSide,"Tie awarded a point")
   Round:startPlay()
   table.insert(stages,"Timeout tie replays round 1 with a new id")
  end
  local rounds=mode==1 and 2 or 3
  local finals={}
  local send=Round.sendClient
  Round.sendClient=function(self,p,kind,data)
   if kind=="Results" then
    assert(not finals[p],"Duplicate result event")
    finals[p]=data
   end
   send(self,p,kind,data)
  end
  for n=1,rounds do
   assert(Round.Phase=="Playing" and Round.RoundNumber==n and Round.TotalRounds==3,"Missing round")
   assert(Round.RoundId>lastId and Round.World.Arena==map and not Round.Ballot,"Map or round id changed incorrectly")
   lastId=Round.RoundId
   local losingTeam=rounds==3 and n==2 and red or blue
   for i,p in ipairs(losingTeam) do
    Round:eliminate(p,"Queue test")
    if i==1 and mode>1 then Round:spectate(p) end
   end
   local states=packets(Round)
   local previous=states[voter].LastRound
   assert(previous.Number==n and previous.RoundId==lastId and not previous.Draw,"Missing completed round")
   assert(previous.WinnerSide==(losingTeam==red and "A" or "B"),"Wrong winning side")
   if mode==1 then
    assert(previous.WinnerId==red[1].UserId and previous.WinnerName==red[1].DisplayName,"Incorrect duel winner")
   end
   assert(#previous.Entries==size,"Missing faces from round summary")
   local roster={}
   for _,entry in ipairs(previous.Entries) do roster[entry.Id]=entry end
   for i=1,size do
    local p=group[i]
    assert(states[p].LastRound.WinnerSide==previous.WinnerSide,"Players saw different winners")
    assert(roster[p.UserId].Name==p.DisplayName and roster[p.UserId].Side==Round.Entries[p].Side,"Roster identity mismatch")
   end
   if n<rounds then
    assert(Round.Phase=="Preparation" and Round.ScoreB==1 and Round.ScoreA==n-1,"Round was settled too early")
    assert(Round.RoundNumber==n+1 and not next(finals),"Wrong next round")
    assert(#Round:living()==size and not Round.Entries[blue[1]].Spectating,"Spectator did not respawn")
    assert(Data.Profiles[voter].Data.Matches==matches,"Round granted match rewards")
    for _,p in ipairs(group) do
     assert(Data.Profiles[p].Data.Coins==coins[p],"Individual round paid match coins")
    end
    Round:startPlay()
   end
  end
  Round.sendClient=nil
  assert(Round.Phase=="Results" and Round.ScoreA==rounds-2 and Round.ScoreB==2,"Incorrect series score")
  assert(Round.MatchWinnerSide=="B" and not Round.Forfeit and Round.RoundNumber==rounds,"Wrong round count or winning side")
  Round:startPlay()
  assert(Round.Phase=="Results","A stale countdown reopened a decided match")
  assert(Data.Profiles[voter].Data.Matches==matches+1,"Completed match should settle once")
  for _,p in ipairs(group) do
   if Round.Entries[p] then
    assert(finals[p].LastRound.Number==rounds and finals[p].MatchWinnerSide=="B","Missing final summary")
   else assert(not finals[p],"Another match received a final score") end
   local expected=wins[p]+(table.find(red,p) and 1 or 0)
   assert(Data.Profiles[p].Data.Wins==expected,"Unexpected winner or bystander reward")
   local amount=table.find(red,p) and 75 or table.find(blue,p) and 25 or 0
   assert(Data.Profiles[p].Data.Coins==coins[p]+amount,"Unexpected match payout for "..p.Name)
  end
  Round.EndsAt=workspace:GetServerTimeNow()
  await("Return",function() return not Manager.Matches[Round.MatchId] end)
  assertWaiting("Automatically requeued a match")
  if waiting then
   assert(Manager.Queue.Tickets[waiting]==ticket and Manager.Ready[waiting],"Waiting ticket lost during round reset")
   queue(waiting,-1)
  end
  for _,p in ipairs(group) do
   assert(inLobby(p) and not Manager.Ready[p] and not Manager.ByPlayer[p],"Round failed to reset")
  end
  print("DD QUEUE TEST passed "..mode.."v"..mode)
  table.insert(stages,mode.."v"..mode.." vote for "..winner..", spawn halves, targeting, 2-"..(rounds-2)..", winner and roster, payouts, return")
 end
 if args.BotPractice then
  local p=group[1]
  local profile=Data.Profiles[p].Data
  local wins,matches,coins,xp=profile.Wins,profile.Matches,profile.Coins,profile.XP
  queue(p,0)
  local Round=ballot(p,"Practice ballot")
  assert(#Round.Ballot.Players==1 and Round.Ballot.Eligible[p],"Another human joined practice")
  local winner=Round.MapChoices[1]
  assert(Round:vote(p,winner,Round.SelectionId),"Could not vote in practice")
  await("Practice serve",function() return Round.Phase=="Playing" and Round.Receiver end,40)
  assert(Round.World.MapName==winner and Round.Training and #Round:living()==4,"Unexpected practice match")
  for n=1,2 do
   Round:finish(p)
   if n<2 then
    assert(Round.Phase=="Preparation" and #Round:living()==4,"Missing practice respawn")
    Round:startPlay()
   end
  end
  assert(Round.Phase=="Results" and Round.RoundNumber==2 and Round.LastRound.WinnerId==p.UserId,"Bot match continued after two wins")
  assert(profile.Wins==wins and profile.Matches==matches,"Practice counted as a real match")
  assert(profile.Coins==coins and profile.XP==xp,"Practice granted coins or XP")
  Round.EndsAt=workspace:GetServerTimeNow()
  await("Practice return",function() return not Manager.Matches[Round.MatchId] and not Manager.ByPlayer[p] end)
  assert(not Manager.Ready[p] and inLobby(p),"Practice left player in queue")
  table.insert(stages,"Explicit practice, solo vote, three bots, no progression")
 end
end,debug.traceback)
finish(not passed and err or nil)
