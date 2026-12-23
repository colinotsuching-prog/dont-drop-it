local Test = {}
function Test.run(Round, players, check)
 local Selection = require(game.ServerScriptService.DontDropServer.MapSelection)
 local names = require(game.ReplicatedStorage.DontDrop.Config).MapNames
 local rng = Random.new(71129)
 local seenSets, validDraws = {}, true
 for _ = 1, 60 do
  local choices = Selection.draw(names, rng)
  local seen = {}
  validDraws = validDraws and #choices == 3
  for _, name in ipairs(choices) do
   validDraws = validDraws and Selection.offered(names, name) and not seen[name]
   seen[name] = true
  end
  table.sort(choices)
  seenSets[table.concat(choices, "|")] = true
 end
 local variation = 0;for _ in pairs(seenSets) do variation += 1 end
 check("Each selection draws three unique maps from the four active arenas", validDraws)
 check("Random ballots vary across selection cycles", variation > 1)
 local choices = {names[1], names[2], names[3]}
 local votes = {[players[1]] = choices[1], [players[2]] = choices[2], [players[3]] = "Not an offered map"}
 local counts = Selection.tally(choices, votes)
 check("Tally excludes forged unoffered votes", counts[choices[1]] == 1 and counts[choices[2]] == 1 and counts[choices[3]] == 0 and counts["Not an offered map"] == nil)
 check("Unqueued votes cannot elect a map", Selection.choose(choices, votes, {[players[2]] = true}, rng) == choices[2])
 local validTie, variedTie, noVoteValid = true, {}, true
 for _ = 1, 40 do
  local tied = Selection.choose(choices, votes, nil, rng)
  validTie = validTie and (tied == choices[1] or tied == choices[2])
  variedTie[tied] = true
  noVoteValid = noVoteValid and Selection.offered(choices, Selection.choose(choices, {}, nil, rng))
 end
 check("Ties choose only the offered maps with the highest vote", validTie)
 check("Ties do not always favor the first offered map", variedTie[choices[1]] and variedTie[choices[2]])
 check("No-vote winner always belongs to the offered three", noVoteValid)

 -- Isolate the voting state. Running this suite must never open a ballot for
 -- connected players, modify the live roster, or overwrite their vote packets.
 local first,second=players[1],players[2]
 local observer=players[3]
 local eligible={[first]=true,[second]=true}
 local id=81
 local updates=0
 local ballot=setmetatable({
  Phase="Voting",SelectionId=id,MapChoices=choices,Votes={},Packets={},
  Ballot={Eligible=eligible},EndsAt=workspace:GetServerTimeNow()+12,
  broadcast=function() updates+=1 end,
 },{__index=Round})
 local a,b,c=table.unpack(choices)
 ballot:handle(first,"Vote",{Map=a,SelectionId=id})
 check("A participant can vote through the remote handler",ballot.Votes[first]==a and updates>0)
 check("A replacement changes only that participant's vote",ballot:vote(first,b,id)
  and Selection.tally(choices,ballot.Votes,eligible)[a]==0 and ballot.Votes[first]==b)
 check("The other side can vote",ballot:vote(second,c,id) and ballot.Votes[second]==c and ballot.Votes[first]==b)
 local before=updates
 check("A bystander cannot cast a vote",not ballot:vote(observer,a,id) and ballot.Votes[observer]==nil)
 check("An unoffered map cannot receive votes",not ballot:vote(first,names[4],id))
 check("Missing selection ID is rejected",not ballot:vote(first,a,nil))
 check("Stale selection ID is rejected",not ballot:vote(first,a,id-1))
 check("Non-string map payload is rejected",not ballot:vote(first,{},id))
 for _,phase in ipairs({"Lobby","Intermission","Preparation","Playing","Results"}) do
  ballot.Phase=phase
  check("Voting is closed during "..phase,not ballot:vote(first,a,id))
 end
 ballot.Phase="Voting"
 ballot.SelectedMap=b
 check("Revealing the winner locks the tally",not ballot:vote(first,a,id))
 ballot.SelectedMap=nil
 ballot.EndsAt=workspace:GetServerTimeNow()-1
 check("Votes arriving after the deadline are rejected",not ballot:vote(first,a,id))
 check("Ignored votes leave the tally and broadcast unchanged",updates==before
  and ballot.Votes[first]==b and ballot.Votes[second]==c and ballot.Votes[observer]==nil)
end
return Test
