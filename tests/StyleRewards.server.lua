-- Run in Studio Play on the server. A cloned service and an in-memory
-- store keep all of these profiles separate from players in the session.
assert(game:GetService("RunService"):IsStudio())
local server=game.ServerScriptService.DontDropServer
local source=server.DataService:Clone()
source.Name="StyleRewardsTest"
source.Parent=server
local Data=require(source)
source:Destroy()
local StyleConfig=require(game.ReplicatedStorage.DontDrop.StyleConfig)

-- Shared checks
local passed=0
local function check(condition,label)
 assert(condition,label)
 passed+=1
end
local saved,packets={},{}
Data.Store={UpdateAsync=function(_,key,transform)
 local row=transform(saved[key])
 if row then saved[key]=row end
 return row
end}
Data.Remote={FireClient=function(_,player,event,packet)
 if event=="Profile" then packets[player]=packet end
end}
local function actor(id)
 return {UserId=id,Parent=true,SetAttribute=function(self,k,v) self[k]=v end,
  GetAttribute=function(self,k) return self[k] end}
end
local a,b=actor(73912995),actor(73912996)
local p=Data.load(a)
local d=p.Data
local other=Data.load(b).Data
local function action(name,id) return Data.styleAction(a,name,id) end
local coins=d.Coins
check(d.Style=="Kairo" and d.StyleSlot==1 and d.StyleSlots["1"]=="Kairo" and a.DDStyle=="Kairo","Initial slot")
local old=Data.sanitize({XP=8100,LevelClaimed=10,Style="Rook",Styles={Rook=true,Volt=true}})
check(old.Style=="Rook" and old.Styles.Volt and old.StyleSlots["1"]=="Rook" and not old.StyleSlots["2"],"Single-slot migration")
check(old.StyleMilestone==0,"Pre-style XP remains eligible")
local savedSlots=Data.sanitize({StyleSlots={["1"]="Aero",["3"]="Phantom",["4"]="Volt",["5"]="Rook"},StyleSlot=4})
check(savedSlots.Style=="Volt" and savedSlots.StyleSlot==4 and savedSlots.Styles.Phantom and not savedSlots.StyleSlots["5"],"Restore four valid slots")
local bad=Data.sanitize({Style="Volt",Styles={Volt=1,Invalid=true},StyleMilestone=55,
 StyleSlots={["2"]="Fake",["4"]=32},StyleSlot=2,HardQuests={Charged=math.huge,Wins=-9},HardClaimed={Other=true,Wins="yes"}})
check(bad.Style=="Kairo" and not bad.Styles.Invalid and not bad.Styles.Volt and not bad.StyleSlots["2"],"Malformed style ownership")
check(bad.StyleMilestone==0 and bad.HardQuests.Charged==0 and bad.HardQuests.Wins==0
 and not bad.HardClaimed.Wins and not bad.HardClaimed.Other,"Malformed claim state")
packets[a].StyleSlots["2"]="Volt"
for _,id in {0,-1,1.25,0/0,math.huge,5,"Volt","2.0","01",{Slot=1}} do
 check(action("SpinStyle",id).Status=="Invalid slot" and action("EquipStyle",id).Status=="Invalid slot" and d.Coins==coins,"Invalid slot")
end
for i=2,4 do
 check(action("EquipStyle",i).Status=="Slot locked" and action("SpinStyle",i).Status=="Slot locked" and d.Coins==coins,"Locked slot "..i)
end
check(action("ClaimMilestone",500).Status~="Claimed" and d.Coins==coins,"Request cannot specify level")
d.XP=1599
check(action("ClaimMilestone").Status~="Claimed","Just before level five")
d.XP=1600
local first=action("ClaimMilestone")
coins+=100
check(first.Status=="Claimed" and first.Id==5 and first.Coins==100 and d.Coins==coins,"First milestone")
check(action("ClaimMilestone").Status~="Claimed" and d.Coins==coins,"Duplicate milestone")
d.XP=19599
check(action("SpinStyle","2").Status=="Slot locked" and d.Coins==coins,"Slot two still locked at level fourteen")
d.XP=19600
local catchUp=action("ClaimMilestone")
coins+=200
check(catchUp.Coins==200 and d.Coins==coins and d.StyleMilestone==15 and d.LevelClaimed==1,"Catch up without spending level rewards")
check(action("EquipStyle",2).Status~="Equipped" and d.StyleSlot==1,"Cannot equip an empty slot")
local second=action("SpinStyle","2")
coins-=100
check(second.Slot==2 and second.Id and d.StyleSlot==2 and d.Style==second.Id and d.StyleSlots["2"]==second.Id and d.Coins==coins,"Level fifteen spin fills second slot")
check(a.DDStyle==second.Id and packets[a].Style==second.Id and packets[a].StyleSlot==2 and d.StyleSlots["1"]=="Kairo","First slot retained")
check(action("EquipStyle","1").Status=="Equipped" and d.Style=="Kairo" and d.StyleSlot==1,"Switch to first slot")
check(action("EquipStyle","2").Status=="Equipped" and d.Style==second.Id and d.StyleSlot==2,"Switch back to second slot")
check(not other.StyleSlots["2"] and b.DDStyle=="Kairo" and other.StyleSlot==1,"Separate profiles")
check(not Data.styleProgress(a,"Rally",0/0) and not Data.styleProgress(a,"Other",1),"Invalid progress")
Data.setPractice(a,true)
check(not Data.styleProgress(a,"Rally",20) and action("EquipStyle",1).Status~="Equipped","No practice grants or switches")
Data.setPractice(a,false)
Data.styleProgress(a,"Rally",12)
Data.styleProgress(a,"Rally",11)
check(d.HardQuests.Rally==12,"Rallies do not add together")
local goals={Wins=10,Saves=25,Charged=50,Rally=20,Comebacks=5,Assists=50,Matches=100}
for id,goal in pairs(goals) do
 local q=StyleConfig.QuestById[id]
 check(q.Goal==goal and (q.Coins==50 or q.Coins==75 or q.Coins==100),id.." definition")
 Data.styleProgress(a,id,goal-1)
 check(action("ClaimHardQuest",id).Status~="Claimed",id.." too early")
 Data.styleProgress(a,id,id=="Rally" and goal or 1)
 check(d.HardQuests[id]==goal and not Data.styleProgress(a,id,99),id.." capped progress")
 local earned=action("ClaimHardQuest",id)
 coins+=q.Coins
 check(earned.Status=="Claimed" and earned.Coins==q.Coins and d.Coins==coins,id.." award")
 check(action("ClaimHardQuest",id).Status~="Claimed" and d.Coins==coins,id.." duplicate")
end
d.Day="yesterday"
check(Data.daily(a) and d.HardClaimed.Saves and d.HardQuests.Saves==25,"Hard quests survive daily reset")
Data.styleProgress(b,"Saves",12)
check(Data.release(a) and Data.release(b),"Save both players")
p=Data.load(a)
d=p.Data
other=Data.load(b).Data
check(d.Style==second.Id and d.StyleSlot==2 and d.StyleSlots["1"]=="Kairo" and d.Coins==coins and other.HardQuests.Saves==12,"Rejoin restores both progress records")
check(action("ClaimMilestone").Status~="Claimed" and action("ClaimHardQuest","Wins").Status~="Claimed"
 and d.Coins==coins,"Duplicate claims after rejoin")
d.Coins=99
check(action("SpinStyle",1).Status=="Not enough coins" and d.Coins==99,"Insufficient balance")
d.Coins=2000
p.SaveHealthy=false
check(action("SpinStyle",1).Status=="Progress unavailable" and d.Coins==2000,"Storage unavailable")
p.SaveHealthy=true
local odds=0
local expected={Common=62495,Rare=35000,Epic=2000,Legendary=495,Mythic=10}
for _,tier in ipairs(StyleConfig.Tiers) do
 check(tier.Weight==expected[tier.Name],"Rate for "..tier.Name)
 for _,ticket in {odds+.5,odds+tier.Weight-.5} do
  local id=StyleConfig.draw({NextNumber=function()return ticket/100000 end})
  check(StyleConfig.ById[id].Rarity==tier.Name,"Both boundaries of "..tier.Name)
 end
 odds+=tier.Weight
end
check(odds==100000 and StyleConfig.SpinCost==100,"Exact advertised odds and spin cost")
for i=1,12 do
 local known=table.clone(d.Styles)
 local previous=d.StyleSlots["1"]
 local before=d.Coins
 local spin=action("SpinStyle",1)
 check(StyleConfig.ById[spin.Id] and d.Styles[spin.Id] and d.Coins==before-100 and d.Style==spin.Id and d.StyleSlot==1,"Server draw replaces selected slot")
 local expected=spin.Id==previous and "Duplicate" or known[spin.Id] and "Rolled" or "Unlocked"
 check(spin.Status==expected and d.StyleSlots["2"]==second.Id,"Reroll preserves the other slot")
end
for _,style in ipairs(StyleConfig.List) do d.Styles[style.Id]=true end
local before=d.Coins
local spin=action("SpinStyle",1)
check((spin.Status=="Duplicate" or spin.Status=="Rolled") and d.Coins==before-100,"A full discovery history allows rerolls")
-- Mirror the temporary fallback after an incomplete entitlement check.
d.StyleSlots["4"]="Nova"
p.PendingSlot=4
check(Data.save(a,false) and saved.u_73912995.StyleSlot==4 and saved.u_73912995.Style=="Nova"
 and d.StyleSlot==1 and d.Style==spin.Id,"Save preserves pending paid selection")
check(action("EquipStyle",2).Status=="Equipped" and not p.PendingSlot and Data.save(a,false)
 and saved.u_73912995.StyleSlot==2 and saved.u_73912995.StyleSlots["4"]=="Nova","Explicit selection supersedes pending preference")
check(Data.release(a) and Data.release(b),"Release isolated profiles")
return {Passed=passed}
