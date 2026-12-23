local Defaults=require(game.ReplicatedStorage.DontDrop.Config)
local Balance={Values=table.clone(Defaults)}
function Balance.init()
 if game.GameId==0 then return end
 task.spawn(function()
  local ok,snapshot=pcall(function() return game:GetService("ConfigService"):GetConfigAsync() end)
  if ok then Balance.Snapshot=snapshot end
 end)
end
function Balance.refresh()
 local snapshot=Balance.Snapshot
 if not snapshot then return end
 pcall(function()
  snapshot:Refresh()
  for _,key in ipairs({"MapVoteDuration","RoundDuration","RollCost","WinCoins","HitCoins"}) do
   local value=snapshot:GetValue("DontDrop_"..key)
   if type(value)=="number" and value==value then Balance.Values[key]=math.clamp(value,1,1000) end
  end
  local weights={};local previous=math.huge;local valid=true
  for i,rarity in ipairs(Defaults.Rarities)do
   local value=snapshot:GetValue("DontDrop_Rarity_"..rarity)or Defaults.RarityWeights[i]
   if type(value)~="number"or value~=value or value<=0 or value>=previous then valid=false;break end
   weights[i]=value;previous=value
  end
  if valid then Balance.Values.RarityWeights=weights end
 end)
end
return Balance
