-- Run with ../tools/bin/luau tests/AbilityUnlocks.lua
local Unlocks=require("../src/shared/AbilityUnlocks")
local defs=require("../src/shared/AbilityDefinitions").List
local tiers={"Common","Rare","Epic","Legendary","Mythic"}
local function exercise(weights)
 local owned={}
 local expected=Unlocks.options(defs,tiers,weights)
 local total=0
 for _,weight in weights do total+=weight end
 for count=0,#defs do
  local odds,group=Unlocks.options(defs,tiers,weights,owned)
  local sum=0
  local actual={}
  for _,def in ipairs(defs) do
   local n=odds[def.Id]
   assert(n>0 and n==expected[def.Id])
   assert(Unlocks.choose(defs,odds,sum+n*.5)==def.Id)
   actual[def.Rarity]=(actual[def.Rarity] or 0)+n
   sum+=n
  end
  assert(math.abs(sum-1)<1e-8)
  for i,tier in tiers do
   assert(math.abs(actual[tier]-weights[i]/total)<1e-8)
   assert(math.abs(group[tier]-actual[tier])<1e-8)
  end
  if count<#defs then owned[defs[count+1].Id]=true end
 end
end
exercise({70,22,6,1.7,.3})
exercise({50,21,10,3,.25})
print("PASS fixed ability odds, each skill, empty through complete collections and live overrides")
