-- In-memory profiles only. Never spend a player's actual code.
assert(game:GetService("RunService"):IsStudio())
local rewards=require(game.ServerScriptService.DontDropServer.SpinRewards)
local function load(saved)
 local data={}
 rewards.load(data,saved,function(n)return n or 0 end)
 return data
end
local code="dontdropitrelease"
local data=load({LuckyStyleSpins=2,LuckyAbilitySpins=8,NormalStyleSpins=3,NormalAbilitySpins=4})
for _,bad in {"", "dontdropitrelease!", "inactive", string.rep("A",49), 15, {}} do
 assert(not rewards.redeem(data,bad))
end
assert(next(data.ClaimedSpinCodes)==nil and data.LuckyStyleSpins==2 and data.LuckyAbilitySpins==8)
local ok,line=rewards.redeem(data,code)
assert(ok and line:find("15 Lucky Style Spins") and line:find("15 Lucky Ability Spins"))
assert(not rewards.redeem(data,"  DontDropItRelease  "))
local saved=load(data)
assert(not rewards.redeem(saved,code:upper()) and saved.ClaimedSpinCodes[code:upper()])
assert(saved.LuckyStyleSpins==17 and saved.LuckyAbilitySpins==23)
assert(saved.NormalStyleSpins==3 and saved.NormalAbilitySpins==4)
local full=load({LuckyAbilitySpins=2147483647})
assert(not rewards.redeem(full,code) and not next(full.ClaimedSpinCodes) and full.LuckyStyleSpins==0)
local other=load(nil)
assert(rewards.redeem(other,"  DontDropItRelease  ") and other.LuckyAbilitySpins==15 and other.LuckyStyleSpins==15)
return {Style=other.LuckyStyleSpins,Ability=other.LuckyAbilitySpins,DuplicateBlocked=true}
