-- Ownership lives with Roblox. Never restore paid access from a profile
-- snapshot, a client purchase result, or a value supplied by a remote.
local Market=game:GetService("MarketplaceService")
local Players=game:GetService("Players")
local Config=require(game.ReplicatedStorage.DontDrop.StyleConfig)
local Owners=require(script.Parent.OwnerPrivileges)
local Access={}
local function check(player,slot,id,purchase)
 local key="DDStyleSlot"..slot
 for attempt=1,3 do
  if player.Parent~=Players then return false end
  local ok,owned=pcall(Market.UserOwnsGamePassAsync,Market,player.UserId,id)
  if player.Parent~=Players then return false end
  if ok and (owned or not purchase or attempt==3) then
   -- A join query can finish after the purchase callback.
   if owned or player:GetAttribute(key)==nil then player:SetAttribute(key,owned==true) end
   return true
  end
  if attempt<3 then task.wait(attempt*.45) end
 end
 return false
end
function Access.load(player)
 if typeof(player)~="Instance" or not player:IsA("Player") then return false end
 if Owners.isOwner(player) then
  for slot=2,Config.SlotCount do player:SetAttribute("DDStyleSlot"..slot,true) end
  return true
 end
 local complete=true
 for slot=2,Config.SlotCount do
  local id=Config.Passes[slot]
  if not id or id<=0 or game.GameId~=Config.UniverseId then complete=false
  elseif not check(player,slot,id) then
   complete=false
   task.delay(8,function()
    if player.Parent==Players and player:GetAttribute("DDStyleSlot"..slot)==nil then check(player,slot,id) end
   end)
  end
 end
 return complete
end
function Access.allowed(player,slot,level)
 if type(slot)~="number" or slot%1~=0 or slot<1 or slot>Config.SlotCount then return false end
 if slot==1 or (slot==2 and level>=Config.FreeSlotLevel) or Owners.isOwner(player) then return true end
 return typeof(player)=="Instance" and player:IsA("Player") and player:GetAttribute("DDStyleSlot"..slot)==true
end
-- Recheck a paid slot with Roblox before using it. Replicated attributes
-- drive the menu, but cannot authorize a new spend on their own.
function Access.verify(player,slot,level)
 if not Access.allowed(player,slot,level) then return false end
 if slot==1 or (slot==2 and level>=Config.FreeSlotLevel) or Owners.isOwner(player) then return true end
 local id=Config.Passes[slot]
 if not id or id<=0 or game.GameId~=Config.UniverseId or player.Parent~=Players then return false end
 local ok,owned=pcall(Market.UserOwnsGamePassAsync,Market,player.UserId,id)
 if not ok or player.Parent~=Players then return false end
 player:SetAttribute("DDStyleSlot"..slot,owned==true)
 return owned==true
end
Market.PromptGamePassPurchaseFinished:Connect(function(player,id,purchased)
 if not purchased or not id or id<=0 or game.GameId~=Config.UniverseId then return end
 for slot,passId in Config.Passes do
  if id==passId then check(player,slot,id,true);break end
 end
end)
return Access
