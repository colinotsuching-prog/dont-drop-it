-- Isolated Studio integration test. No network requests or real profiles.
assert(game:GetService("RunService"):IsStudio())
local server=game.ServerScriptService.DontDropServer
local src=server.DataService:Clone()
src.Parent=server
local Data=require(src)
src:Destroy()
local Spins=require(server.SpinRewards)
local shared=game.ReplicatedStorage.DontDrop
local styles=require(shared.StyleConfig)
local abilities=require(shared.AbilityDefinitions)
local passed=0
local function check(value,line)
 assert(value,line)
 passed+=1
end
local rows,packets={},{}
Data.Store={UpdateAsync=function(_,k,fn)
 local v=fn(rows[k])
 if v then rows[k]=v end
 return v
end}
Data.Remote={FireClient=function(_,player,event,v)
 if event=="Profile" then packets[player]=v end
end}
local function player(name,id)
 return {UserId=id,Name=name,Parent=true,SetAttribute=function(self,k,v)self[k]=v end,GetAttribute=function(self,k)return self[k]end}
end
local owner=player("Owner",require(server.OwnerPrivileges).LocalProjectOwner)
local target=player("Player_17",54398150)
local d=Data.load(target).Data
local people={target,owner}
check(game:GetService("TextChatService").DDGiveSpins.PrimaryAlias=="/givespins","Chat binding")
check(d.LuckyStyleSpins==0 and d.LuckyAbilitySpins==0,"No starting Lucky Spins")
local initial=d.Coins
check(not Data.roll(target,true) and not Data.styleAction(target,"LuckySpinStyle",1).Id and d.Coins==initial,"No conversion")
for _,kind in {"Style","Ability"} do
 local tally={}
 local list=if kind=="Style" then styles else abilities
 for ticket=1,100 do
  local rng={NextInteger=function(_,a,b)return b==100 and ticket or b end}
  local id=Spins.draw(kind,{},rng)
  if kind=="Ability" then
   assert(Spins.draw(kind,{[id]=true},rng)==id,"Owned reward changed a Lucky ticket")
  end
  local rarity=list.ById[id].Rarity
  tally[rarity]=(tally[rarity] or 0)+1
 end
 check(not tally.Common and tally.Rare==70 and tally.Epic==20 and tally.Legendary==8 and tally.Mythic==2,kind.." 100 exact tickets")
end
local command="/givespins @PLAYER_17 lucky style 2"
check(not Spins.grant(Data,target,command,people),"Owner only")
for _,bad in {"","player lucky style 1","Player_17 lucky style -2","Player_17 lucky style 0","Player_17 normal style 2.5","Player_17 lucky style 9999999","Player_17 normal coins 5"} do
 check(not Spins.grant(Data,owner,"/givespins "..bad,people),"Invalid syntax "..bad)
end
check(d.LuckyStyleSpins==0,"No forged grant")
check(Spins.grant(Data,owner,command,people) and d.LuckyStyleSpins==2,"Exact name")
check(not Data.styleAction(target,"LuckySpinStyle",4).Id and d.LuckyStyleSpins==2,"Locked slot")
check(not Data.roll(target,true) and d.LuckyStyleSpins==2,"No cross currency")
local result=Data.styleAction(target,"LuckySpinStyle",1)
check(result.Lucky and styles.ById[result.Id].Rarity~="Common" and d.LuckyStyleSpins==1,"Style debit")
for _,tail in {"lucky ability 3","normal ability 4","normal style 5"} do
 check(Spins.grant(Data,owner,"/givespins Player_17 "..tail,people),"Grant "..tail)
end
local a=Data.roll(target,true)
check(a.Lucky and abilities.ById[a.Id].Rarity~="Common" and d.LuckyAbilitySpins==2,"Ability debit")
check(Data.roll(target) and Data.styleAction(target,"SpinStyle",1).Id and d.NormalStyleSpins==4 and d.NormalAbilitySpins==3 and d.Coins==initial,"Free normal grants before coins")
local codes={FROST={Currency="Style",Amount=2},COMET={Currency="Ability",Amount=3}}
check(Spins.redeem(d," frost ",codes) and not Spins.redeem(d,"FROST",codes) and d.LuckyStyleSpins==3,"One code per player")
check(Spins.redeem(d,"Comet",codes) and d.LuckyAbilitySpins==5,"Ability code")
check(not Data.spinReward(target,"RedeemLuckyCode",{Code="FORGED",Amount=9,Currency="Ability",Catalog=codes}),"No client grant")
check(not Data.spinReward(target,"ClaimLuckyQuest",{Period="Daily",Stamp=d.LuckyQuests.Daily.Stamp}),"No early claim")
Data.reward(target,{Training=true},true)
Data.reward(target,{Practice=true},true)
Data.reward(target,{},false)
check(d.LuckyQuests.Daily.Wins==0,"Real multiplayer wins only")
for _=1,20 do Data.reward(target,{},true) end
for _,period in {"Daily","Weekly"} do
 local q=d.LuckyQuests[period]
 local payload={Period=period,Stamp=q.Stamp}
 check(not Data.spinReward(target,"ClaimLuckyQuest",{Period=period,Stamp="old"}),"No stale claim")
 check(Data.spinReward(target,"ClaimLuckyQuest",payload) and not Data.spinReward(target,"ClaimLuckyQuest",payload),"One "..period.." claim")
end
check(d.LuckyStyleSpins==5 and d.LuckyAbilitySpins==8,"Correct quest totals")
d.XP=8100
for level=2,10 do
 local ok,_,award=Data.claim(target,"Level",level)
 check(ok and award==(level%5==0 and 3 or 0) and not Data.claim(target,"Level",level),"Level "..level)
end
check(d.LuckyStyleSpins==11 and d.LuckyAbilitySpins==14,"Only levels 5 and 10")
check(not packets[target].ClaimedSpinCodes,"Codes stay private")
check(Data.release(target),"Save")
local saved=Data.load(target).Data
check(saved.LuckyStyleSpins==11 and saved.LuckyAbilitySpins==14 and saved.NormalStyleSpins==4 and saved.NormalAbilitySpins==3,"Balances survive reload")
check(saved.LuckyQuests.Daily.Claimed and saved.LuckyQuests.Weekly.Claimed and not Spins.redeem(saved,"FROST",codes) and not Data.claim(target,"Level",10),"Claims survive reload")
for _,def in abilities.List do if def.Rarity~="Common" then saved.Owned[def.Id]=true end end
local repeatRoll=Data.roll(target,true)
check(repeatRoll and repeatRoll.Duplicate and saved.LuckyAbilitySpins==13 and saved.Equipped==repeatRoll.Id,"One Lucky debit and same repeat in slot")
Spins.refresh(saved,3*86400)
saved.LuckyQuests.Weekly.Wins=3
saved.LuckyQuests.Daily.Claimed=true
Spins.refresh(saved,4*86400)
check(not saved.LuckyQuests.Daily.Claimed and saved.LuckyQuests.Weekly.Wins==0,"Monday rollover")
saved.LuckyQuests.Weekly.Wins=1
Spins.refresh(saved,5*86400)
check(saved.LuckyQuests.Weekly.Wins==1,"Tuesday keeps weekly progress")
Data.Profiles[target].LockLost=true
check(not Spins.grant(Data,owner,command,people) and not Data.roll(target) and not Data.styleAction(target,"LuckySpinStyle",1).Id,"Locked profile")
return {Passed=passed}
