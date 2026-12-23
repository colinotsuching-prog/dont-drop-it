-- Studio server fixture. The service is isolated, the store is in memory,
-- and no event is sent to a real player.
assert(game:GetService("RunService"):IsStudio())
local server=game.ServerScriptService.DontDropServer
local defs=require(game.ReplicatedStorage.DontDrop.AbilityDefinitions)
local http=game:GetService("HttpService")
local source=server.DataService:Clone()
source.Name="AbilitySlotFixture"
source.Parent=server
local passed=0
local function check(value,name)
 assert(value,name)
 passed+=1
end
local function clone(t)
 return t and http:JSONDecode(http:JSONEncode(t))
end
local function player(id)
 return {UserId=id,Parent=true,Name="Vomplair",SetAttribute=function(self,k,v)self[k]=v end}
end
local owner,guest=player(2552259454),player(70001234)
local ok,result=xpcall(function()
 local data=require(source)
 local rows={u_70001234={Owned={Curveball=true,Overcharge=true},Equipped="Curveball",UnlimitedGold=true}}
 data.Store={UpdateAsync=function(_,key,transform)
  local record=transform(clone(rows[key]))
  if record then rows[key]=clone(record) end
  return record
 end}
 data.Remote={FireClient=function(_,who,kind,packet)
  assert(kind=="Profile")
  who.Packet=packet
 end}
 local d=data.load(guest).Data
 local o=data.load(owner).Data
 check(#d.AbilitySlots==4 and table.concat(d.AbilitySlots,",")=="Curveball,,," and d.AbilitySlot==1,"Legacy ability")
 check(not d.Owned.TimeStop and guest.Packet.UnlimitedGold==false,"Name or forged flag cannot grant owner benefits")
 check(not data.equip(guest,"TimeStop",4) and d.Equipped=="Curveball","Unowned ability rejected")
 for _,def in ipairs(defs.List) do
  check(o.Owned[def.Id] and owner.Packet.Owned[def.Id] and data.equip(owner,def.Id,4),"Owner access to "..def.Id)
 end
 check(o.NormalAbilitySpins==0 and o.LuckyAbilitySpins==0,"Owner access needs no spins")
 check(data.equip(guest,"Overcharge",4) and guest.DDPassive=="Overcharge","Slot 4 activates passive")
 check(data.equip(guest,"DoubleJump",2) and guest.DDPassive=="","One active ability at a time")
 check(data.equip(guest,"Curveball",4) and table.concat(d.AbilitySlots,",")=="Overcharge,DoubleJump,,Curveball","Swap existing slot")
 check(data.equip(guest,"Overcharge",3) and d.AbilitySlots[1]=="","Move into empty slot")
 check(data.release(guest),"Release")
 d=data.load(guest).Data
 check(d.AbilitySlot==3 and d.Equipped=="Overcharge" and table.concat(d.AbilitySlots,",")==",DoubleJump,Overcharge,Curveball","Reload with gaps")
 guest.Packet.AbilitySlots[3]="TimeStop"
 check(d.AbilitySlots[3]=="Overcharge" and not d.Owned.TimeStop,"Profile packet isolation")
 local bad=data.sanitize({AbilitySlots={"DoubleJump","DoubleJump","TimeStop","FakeHit","Portal"},AbilitySlot=3})
 check(#bad.AbilitySlots==4 and table.concat(bad.AbilitySlots,",")=="DoubleJump,,," and bad.AbilitySlot==1,"Corrupt slots")
 local slow=data.sanitize({Owned={TimeSlow=true},Equipped="TimeSlow"})
 check(slow.AbilitySlots[1]=="TimeStop" and slow.Equipped=="TimeStop","Time Slow migration")
 d.NormalAbilitySpins=1
 d.LuckyAbilitySpins=1
 local coins=d.Coins
 for _,badSlot in {0,5,2.5,math.huge,0/0,"1",true,false,{}} do
  check(not data.equip(guest,"DoubleJump",badSlot) and not data.roll(guest,false,badSlot)
   and not data.roll(guest,true,badSlot),"Reject malformed slot")
 end
 local profile=data.Profiles[guest]
 for _,gate in {"Practice","OnCourt","LockLost","Closing"} do
  profile[gate]=true
  check(not data.roll(guest,false,2) and not data.equip(guest,"DoubleJump",2),gate)
  profile[gate]=false
 end
 check(d.Coins==coins and d.NormalAbilitySpins==1 and d.LuckyAbilitySpins==1 and d.AbilitySlot==3,"Rejected requests do not spend or equip")
 local function awarded(who,slot,lucky)
  local r=assert(data.roll(who,lucky,slot))
  local p=who.Packet
  local actual=data.Profiles[who].Data
  check(r.Slot==slot and r.Id==actual.AbilitySlots[slot] and r.Id==actual.Equipped and actual.AbilitySlot==slot
   and r.Id==p.Equipped and p.AbilitySlot==slot and p.AbilitySlots[slot]==r.Id and p.Owned[r.Id],"Reveal, grant and active slot agree")
  check(r.Lucky==lucky and (not lucky or defs.ById[r.Id].Rarity~="Common"),"Pool")
  return r
 end
 awarded(guest,1,false)
 awarded(guest,4,true)
 check(d.NormalAbilitySpins==0 and d.LuckyAbilitySpins==0 and d.Coins==coins,"Separate balances")
 local last=d.Equipped
 d.Coins=0
 check(not data.roll(guest,false,3) and not data.roll(guest,true,1) and d.AbilitySlot==4 and d.Equipped==last,"Empty balances")
 o.Coins=0
 o.LuckyAbilitySpins=1
 check(awarded(owner,1,false).Duplicate and awarded(owner,3,true).Duplicate and o.LuckyAbilitySpins==0,"Full collection can repeat")
 check(data.equip(owner,"TimeStop") and o.AbilitySlots[3]=="TimeStop","Legacy equip uses active slot")
 check(data.release(guest) and data.load(guest).Data.AbilitySlots[4]==last,"Roll persisted")
 return {Passed=passed,OwnerAbilities=#defs.List,Slots=#d.AbilitySlots}
end,debug.traceback)
source:Destroy()
assert(ok,result)
return result
