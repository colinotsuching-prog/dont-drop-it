-- This game's owner benefits belong to one verified Roblox account.
-- The server supplies the Player. Saved flags, display names and roles
-- cannot grant these privileges.
local Owners={LocalProjectOwner=2552259454} -- Vomplair

function Owners.isOwner(player)
 return player~=nil and player.UserId==Owners.LocalProjectOwner
end

function Owners.grantStyles(player,data)
 if not Owners.isOwner(player) then return end
 local slots=data.StyleSlots
 local has={}
 for _,id in slots do has[id]=true end
 -- Keep the equipped style and existing rolls. Prefer the two extra slots
 -- so slot 2 remains available for the player's own level unlock or roll.
 for _,id in {"Volt","Phantom"} do
  data.Styles[id]=true
  if not has[id] then
   for _,key in {"3","4","2"} do
    if not slots[key] then
     slots[key]=id
     break
    end
   end
  end
 end
end

return table.freeze(Owners)
