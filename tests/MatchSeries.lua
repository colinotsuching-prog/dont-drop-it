-- Run with ../tools/bin/luau tests/MatchSeries.lua from the project root.
local Series=require("../src/server/MatchSeries")
local checks=0
local function check(value,label)
 assert(value,label)
 checks+=1
end
local function player(id)
 return {UserId=id,DisplayName="Player "..id}
end
local blue,red,extra=player(1),player(2),player(3)
local function entry(side)
 return {Alive=true,Side=side,Hits=0,Perfect=0,Wins=0,Spawn="Seat"}
end
local function teams()
 return {Entries={[blue]=entry("A"),[red]=entry("B")},PadMode=1,ScoreA=0,ScoreB=0,RoundNumber=1,RoundId=100}
end
check(Series.Count==3 and Series.ToWin==2,"Series must end after two wins")
-- Both sweeps and every split/decider order, with and without tied
-- timeouts preceding a point. The displayed number only advances on a win.
for _,path in ipairs({"AA","BB","ABA","ABB","BAA","BAB"}) do
 for draws=0,2^#path-1 do
  local m=teams()
  local a,b=0,0
  for n=1,#path do
   local side=path:sub(n,n)
   local point=side=="A" and blue or red
   if bit32.btest(draws,2^(n-1)) then
    check(Series.point(m,nil)==n and m.LastRound.Draw,"Timeout failed to replay same round")
    check(m.ScoreA==a and m.ScoreB==b and not m.LastRound.WinnerSide,"Tie incorrectly scored")
    check(m.LastRound.Number==n and m.LastRound.RoundId==m.RoundId,"Wrong draw summary")
    m.RoundId+=1
   end
   if point==blue then a+=1 else b+=1 end
   local nextNumber=Series.point(m,point)
   local last=m.LastRound
   check(last.ScoreA==a and last.ScoreB==b and not last.Draw,"Point credited to wrong team")
   check(last.WinnerSide==side and last.WinnerId==point.UserId and last.WinnerName==point.DisplayName,"Wrong duel winner")
   check(last.Number==n and last.RoundId==m.RoundId,"Summary belongs to another round")
   if n==#path then
    check(nextNumber==nil and Series.winner(m)==point,"Series failed to finish on second win")
   else
    check(nextNumber==n+1,"Series ended too early")
    m.RoundNumber=nextNumber
    m.RoundId+=1
   end
  end
 end
end
local m=teams()
m.PadMode=2
Series.point(m,blue)
check(m.LastRound.WinnerName=="Team Blue" and m.LastRound.WinnerSide=="A","Missing team name")
m.Entries[blue].Alive=false
check(Series.winner(m)==blue,"Losing the last rally erased earlier wins")
m.Entries[blue].Forfeited=true
check(Series.winner(m)==red,"Absent side won after a forfeit")
m.Entries[extra]=entry("A")
check(Series.winner(m)==extra,"Remaining team member did not inherit side score")
m=teams()
m.Entries[red].Forfeited=true
check(not Series.point(m,blue) and Series.winner(m)==blue,"An empty side started a new round")
local e=entry("B")
for n=1,3 do
 e.Hits=n;e.Perfect=1;e.AbilityUntil=999;e.Spectating=true;e.Alive=false;e.ChargeStart=50
 if n<3 then
  e=Series.reset(e)
  check(e.Side=="B" and e.Spawn=="Seat" and e.Alive,"Did not keep assigned seat")
  check(not e.Spectating and not e.AbilityUntil and not e.ChargeStart,"Retained transient state")
  check(e.Hits==0 and e.Perfect==0,"Timeout tiebreak included previous round")
 end
end
local totals=Series.stats(e,5)
check(totals.Hits==6 and totals.Perfect==3 and totals.Rally==5,"Incorrect cumulative stats")
local function botMatch()
 return {Entries={[blue]=entry(),[red]=entry(),[extra]=entry()},Training=true,RoundNumber=1}
end
local bots=botMatch()
for n,p in ipairs({blue,extra,blue}) do
 local nextNumber=Series.point(bots,p)
 check(nextNumber==(n<3 and n+1 or nil),"Wrong practice decider")
 bots.RoundNumber=nextNumber
 for who,old in pairs(bots.Entries) do bots.Entries[who]=Series.reset(old) end
end
check(Series.winner(bots)==blue and Series.rank(bots.Entries,bots.Entries[red])==3,"Wrong practice ranking")
bots=botMatch()
bots.RoundNumber=Series.point(bots,extra)
check(not Series.point(bots,extra) and Series.winner(bots)==extra,"Practice sweep did not end the series")
bots=botMatch()
bots.RoundNumber=Series.point(bots,blue)
bots.RoundNumber=Series.point(bots,red)
check(not Series.point(bots,extra) and Series.winner(bots)==nil,"Tied bot score picked a random winner")
local solo={Entries={[blue]=entry()},Practice=true,RoundNumber=1}
for n=1,3 do
 local nextNumber=Series.point(solo,nil)
 check(nextNumber==(n<3 and n+1 or nil) and not solo.LastRound.Draw,"Solo attempts repeated indefinitely")
 solo.RoundNumber=nextNumber
end
check(Series.winner(solo)==nil and solo.RoundWinner=="Practice","Practice drop counted as a win")
print("MatchSeries passed",checks,"checks")
