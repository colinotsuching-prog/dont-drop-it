-- Match-level scoring. Each round has its own movement and ability state.
-- Keep only the assigned seat, round wins and totals across respawns.
local Series={Count=3}
Series.ToWin=math.floor(Series.Count/2)+1

function Series.stats(entry,longest)
 return {
  Hits=(entry.PriorHits or 0)+entry.Hits,
  Perfect=(entry.PriorPerfect or 0)+entry.Perfect,
  Training=entry.Training, Rally=longest,
 }
end

function Series.reset(entry)
 local totals=Series.stats(entry)
 return {
  Alive=true,Side=entry.Side,Spawn=entry.Spawn,Training=entry.Training,
  Wins=entry.Wins,PriorHits=totals.Hits,PriorPerfect=totals.Perfect,
  Hits=0,Perfect=0,
 }
end

-- A team can lose a rally with no living players and still play again.
-- A side that leaves the match entirely forfeits the remaining games.
function Series.sides(entries)
 local sides={}
 for p,e in pairs(entries) do
  if e.Side and not e.Forfeited and not e.Settled then
   local prior=sides[e.Side]
   if not prior or (e.Alive and not entries[prior].Alive)
    or (e.Alive==entries[prior].Alive and p.UserId<prior.UserId) then sides[e.Side]=p end
  end
 end
 return sides.A,sides.B
end

-- Return the next numbered round, or nil to settle the match. A tied
-- timeout replays the same round. Unopposed practice uses three attempts.
function Series.point(match,winner)
 local e=not match.Practice and winner and match.Entries[winner]
 local name=match.Practice and "Practice" or "Draw"
 if e then
  name=winner.DisplayName
  if e.Side then
   if e.Side=="A" then match.ScoreA+=1 else match.ScoreB+=1 end
   if match.PadMode>1 then name=e.Side=="A" and "Team Blue" or "Team Red" end
  else
   e.Wins=(e.Wins or 0)+1
  end
 end
 match.RoundWinner=name
 match.LastRound={
  Number=match.RoundNumber,RoundId=match.RoundId,
  WinnerId=e and winner.UserId or 0,WinnerName=name,WinnerSide=e and e.Side or nil,
  ScoreA=match.ScoreA,ScoreB=match.ScoreB,Draw=not e and not match.Practice,
 }
 if match.FFA then return nil end
 if match.PadMode then
  local a,b=Series.sides(match.Entries)
  if not a or not b or math.max(match.ScoreA,match.ScoreB)>=Series.ToWin then return nil end
 elseif e and e.Wins>=Series.ToWin then
  return nil
 end
 if match.LastRound.Draw then return match.RoundNumber end
 if match.RoundNumber<Series.Count then return match.RoundNumber+1 end
 -- Bot practice with three different round winners ends in a draw.
 return nil
end

function Series.winner(match)
 if match.Practice then return nil end
 if match.PadMode then
  local a,b=Series.sides(match.Entries)
  if not a or not b then return a or b end
  if match.ScoreA==match.ScoreB then return nil end
  return match.ScoreA>match.ScoreB and a or b
 end
 local best,winner=0,nil
 for p,e in pairs(match.Entries) do
  local wins=e.Wins or 0
  if wins>best then best,winner=wins,p
  elseif wins==best then winner=nil end
 end
 return winner
end

function Series.rank(entries,entry)
 local rank=1
 for _,other in pairs(entries) do
  if (other.Wins or 0)>(entry.Wins or 0) then rank+=1 end
 end
 return rank
end

return table.freeze(Series)
