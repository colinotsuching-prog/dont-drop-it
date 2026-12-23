-- Run in Studio Edit. The cloned module and fake profiles never open a store.
assert(game.PlaceId==0 and game:GetService("RunService"):IsStudio() and not game:GetService("RunService"):IsRunning())
local folder=game.ServerScriptService.DontDropServer:Clone()
folder.Parent=game.ServerStorage
local ok,result=xpcall(function()
 local Data=require(folder.DataService)
 local defs=require(game.ReplicatedStorage.DontDrop.AbilityDefinitions)
 local balance=require(folder.Balance).Values
 assert(not Data.Store)
 local function makePlayer(uid)
  local p={UserId=uid}
  local profile=Data.sanitize(nil)
  profile.Coins=balance.RollCost
  Data.Profiles[p]={Loaded=true,Data=profile}
  return p,profile
 end
 local user,d=makePlayer(-3)
 local other,e=makePlayer(-4)
 local owner,x=makePlayer(require(folder.OwnerPrivileges).LocalProjectOwner)
 x.Coins=0
 assert(Data.roll(owner) and x.Coins==0)
 local r=assert(Data.roll(user,false,2))
 assert(d.Coins==0 and r.Refund==0 and d.Owned[r.Id] and r.Duplicate==(r.Id=="DoubleJump"))
 assert(r.Slot==2 and d.AbilitySlot==2 and d.AbilitySlots[2]==r.Id and d.Equipped==r.Id)
 assert(not Data.roll(user))
 -- A normal roll can also return the default skill. Test isolation using a
 -- guaranteed non-default ability after the first player owns the full set.
 for _,def in ipairs(defs.List) do d.Owned[def.Id]=true end
 assert(not Data.equip(other,"Curveball",2))
 assert(e.Equipped=="DoubleJump" and not e.Owned.Curveball and e.Coins==balance.RollCost)
 Data.equip(user,r.Id)
 assert(d.Equipped==r.Id)
 Data.equip(user,"MissingAbility")
 assert(d.Equipped==r.Id)
 d.Coins=balance.RollCost
 Data.Profiles[user].LockLost=true
 assert(not Data.roll(user) and d.Coins==balance.RollCost)
 Data.Profiles[user].LockLost=nil
 local repeated=assert(Data.roll(user))
 assert(repeated.Duplicate and repeated.Refund==0 and d.Coins==0)
 assert(d.AbilitySlots[2]==repeated.Id and d.Equipped==repeated.Id)
 d.LuckyAbilitySpins=1
 local lucky=assert(Data.roll(user,true,4))
 assert(lucky.Duplicate and lucky.Refund==0 and defs.ById[lucky.Id].Rarity~="Common")
 assert(d.LuckyAbilitySpins==0 and d.Coins==0 and d.AbilitySlots[4]==lucky.Id and d.Equipped==lucky.Id)
 return "PASS owner, ordinary spend, locked profile, account isolation, equip, normal and lucky repeats without refunds"
end,debug.traceback)
folder:Destroy()
assert(ok,result)
return result
