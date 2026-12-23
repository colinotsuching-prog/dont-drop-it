-- Temporary ServerScriptService test. Run in Play Solo with no other test
-- scripts installed. Uses the live map builder, but isolated queue and votes.
if not game:GetService("RunService"):IsStudio() or game.PlaceId~=0 then return end
local S=game.ServerScriptService.DontDropServer
local R=require(S.RoundManager)
local Queue=require(S.MatchQueue)
local Selection=require(S.MapSelection)
local World=require(S.World)
local Config=require(game.ReplicatedStorage.DontDrop.Config)
local report={checks=0,layouts={},mockBallots={}}
local function check(label,ok)
 assert(ok,label)
 report.checks+=1
end
local ok,err=xpcall(function()
 repeat task.wait(.15) until R.Pads and R.Phase=="Lobby"
 local people={}
 for i=1,11 do people[i]={UserId=i} end
 require(S.MapSelectionQA).run(R,people,check)
 for size=1,5 do
  local q=Queue.new()
  for _,p in ipairs(people) do q:set(p,size,1) end
  local ballot=q:next(function()return true end)
  local eligible={}
  for _,p in ipairs(ballot.Players) do eligible[p]=true end
  ballot.Eligible=eligible
  local choices=Selection.draw(Config.MapNames)
  local round=setmetatable({Phase="Voting",SelectionId=12,MapChoices=choices,Votes={},Ballot=ballot,
   EndsAt=workspace:GetServerTimeNow()+12,Packets={},broadcast=function()end},{__index=R})
  for i,player in ipairs(people) do
   round:handle(player,"Vote",{Map=choices[2],SelectionId=12})
   check("Eligibility "..i,(round.Votes[player]~=nil)==(i<=size*2))
  end
  local count=Selection.tally(choices,round.Votes,eligible)
  check("Roster votes counted",count[choices[2]]==size*2)
  check("Correct map picked",Selection.choose(choices,round.Votes,eligible)==choices[2])
  table.insert(report.mockBallots,{mode=size,votes=count[choices[2]]})
 end
 for _,name in ipairs(Config.MapNames) do
  assert(R.Phase=="Lobby" and not R.Ballot,"Do not start a game during spawn tests")
  World.loadMap(name)
  for size=1,5 do
   local spawn=World.teamSpawns(size)
   check(name.." roster "..size,spawn and #spawn.A==size and #spawn.B==size)
   local used={}
   for _,side in ipairs({"A","B"}) do
    for _,pos in ipairs(spawn[side]) do
     check(name.." side",(side=="A" and pos.X<0) or (side=="B" and pos.X>0))
     check(name.." distinct",not used[pos] and table.find(World.SpawnPoints,pos))
     used[pos]=true
    end
   end
   report.layouts[name]=size
  end
 end
end,debug.traceback)
report.passed=ok
if not ok then report.error=err end
game.ServerStorage:SetAttribute("TeamVoteTest",game.HttpService:JSONEncode(report))
