-- Always split each tier over its full roster. The server and the Lab
-- share this distribution, including for players who own every ability.
local Unlocks={}
function Unlocks.options(list,tiers,weights)
 local counts,groups,odds={},{},{}
 for _,def in list do counts[def.Rarity]=(counts[def.Rarity] or 0)+1 end
 local total=0
 for i,tier in tiers do
  if counts[tier] then total+=weights[i] end
 end
 assert(total>0,"Empty ability draw")
 for i,tier in tiers do
  if counts[tier] then groups[tier]=weights[i]/total end
 end
 for _,def in list do
  odds[def.Id]=groups[def.Rarity]/counts[def.Rarity]
 end
 return odds,groups
end
function Unlocks.choose(list,odds,sample)
 local last
 for _,def in list do
  local chance=odds[def.Id]
  if chance>0 then
   last=def.Id
   if sample<chance then return last end
   sample-=chance
  end
 end
 return last
end
return Unlocks
