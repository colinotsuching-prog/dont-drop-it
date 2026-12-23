-- Run on the Studio Play server. No real data store or player profiles.
assert(game:GetService("RunService"):IsStudio() and game:GetService("RunService"):IsServer())
local server=game.ServerScriptService.DontDropServer
local Access=require(server.StyleAccess)
local Owners=require(server.OwnerPrivileges)
local source=server.DataService:Clone()
source.Parent=server
local D=require(source)
source:Destroy()
local packets,saves={},{}
D.Remote={FireClient=function(_,p,kind,data)if kind=="Profile" then packets[p]=data end end}
D.Store={UpdateAsync=function(_,key,transform)
 local result=transform(saves[key])
 if result then saves[key]=result end
 return result
end}
local passed=0
local function check(ok,what)
 assert(ok,what)
 passed+=1
end
local function makePlayer(id)
 return {Name="Vomplair",DisplayName="Vomplair",UserId=id,Parent=true,SetAttribute=function(self,k,v)self[k]=v end}
end
local owner=makePlayer(2552259454)
local guest=makePlayer(2552259455)
saves.u_2552259454={StyleSlots={["1"]="Flint",["2"]="Aero"},StyleSlot=2}
saves.u_2552259454.XP=19600
saves.u_2552259455={IsOwner=true,UnlimitedGold=true,DDStyleSlot4=true}
local d=D.load(owner).Data
local ordinary=D.load(guest).Data
check(Owners.isOwner(owner) and not Owners.isOwner(guest),"exact user ID")
check(not Owners.isOwner(makePlayer(-1)) and not Owners.isOwner(makePlayer(0)),"Studio test IDs")
check(packets[owner].UnlimitedGold and not packets[guest].UnlimitedGold,"profile spoof")
check(d.Style=="Aero" and d.StyleSlot==2 and d.StyleSlots["1"]=="Flint","preserve both original slots")
check(d.Styles.Volt and d.Styles.Phantom and d.StyleSlots["3"]=="Volt" and d.StyleSlots["4"]=="Phantom","both gifts")
check(not ordinary.Styles.Volt and not ordinary.Styles.Phantom,"other players receive no gifts")
for i=1,4 do
 check(Access.allowed(owner,i,1),"owner slot "..i)
 check(Access.allowed(guest,i,1)==(i==1),"normal slot "..i)
end
check(Access.allowed(guest,2,15),"earned level unlock remains available")
check(not Access.allowed(owner,5,100) and not Access.allowed(owner,0,1),"four slot maximum")
check(D.styleAction(guest,"EquipStyle",3).Status=="Slot locked","server rejects unpaid slots")
check(D.styleAction(owner,"EquipStyle",3).Id=="Volt","equip Volt")
check(D.styleAction(owner,"EquipStyle",4).Id=="Phantom","equip Phantom")
check(D.save(owner,true),"save owner")
D.Profiles[owner]=nil
d=D.load(owner).Data
check(d.Style=="Phantom" and d.StyleSlot==4 and d.StyleSlots["3"]=="Volt","rejoin keeps equipped Mythic")
local existing=D.sanitize({StyleSlots={["1"]="Phantom",["2"]="Mako",["3"]="Flint"}})
Owners.grantStyles(owner,existing)
check(existing.StyleSlots["4"]=="Volt" and existing.StyleSlots["3"]=="Flint","fill remaining slot with missing gift")
local full=D.sanitize({StyleSlots={["1"]="Dash",["2"]="Zen",["3"]="Mako",["4"]="Echo"}})
Owners.grantStyles(owner,full)
check(full.StyleSlots["3"]=="Mako" and full.StyleSlots["4"]=="Echo","full roster remains intact")
return game:GetService("HttpService"):JSONEncode({Passed=passed})
