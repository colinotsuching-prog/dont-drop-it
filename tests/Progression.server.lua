-- Run in Studio on the server. A fresh module and in-memory store isolate the
-- test from the active players, profile locks and production DataStore.
local source = game.ServerScriptService.DontDropServer.DataService:Clone()
source.Parent = game.ServerScriptService.DontDropServer
local Data = require(source)
source:Destroy()
local Progression = require(game.ReplicatedStorage.DontDrop.Progression)

-- Shared checks
local checks = 0
local function check(success, message)
 assert(success, message)
 checks += 1
end
local function user(id)
 return {
  UserId=id, Parent=true,
  SetAttribute=function(self, key, value) self[key]=value end,
 }
end
local player, other = user(73912000), user(73912001)
local rows = {}
Data.Store = {
 UpdateAsync = function(_, key, fn)
  local nextValue = fn(rows[key])
  if nextValue ~= nil then rows[key] = nextValue end
  return nextValue
 end,
}
local packets = {}
Data.Remote = {FireClient=function(_, owner, event, packet)
 if event=="Profile" then packets[owner] = packet end
end}
local p = Data.load(player)
local d = p.Data
local otherData = Data.load(other).Data
local initial = d.Coins
for _, scenario in {{0,1,0,100},{99,1,99,100},{100,2,0,300},{399,2,299,300},{400,3,0,500}} do
 local level, progress, need = Progression.level(scenario[1])
 check(level==scenario[2] and progress==scenario[3] and need==scenario[4], "Level threshold "..scenario[1])
end
check(not Data.claim(player,"Level",2), "Cannot claim a locked level")
check(not Data.claim(player,"Hits") and not Data.claim(player,"_invalid"), "Cannot claim early or forged tasks")
check(not Data.claim(player,{}), "Table cannot stand in for a reward")
check(not Data.claim(player,"Gift") and not Data.claim(player,"Favorite"), "No direct claim")
check(not Data.finishFavorite(player,"x",true),"Unexpected response")
local request=Data.beginFavorite(player)
check(request and not Data.beginFavorite(player),"One prompt at a time")
check(not Data.finishFavorite(other,request,true),"Cannot claim another player's prompt")
check(not Data.finishFavorite(player,request,false) and not Data.finishFavorite(player,request,true),"Cancellation consumes request")
p.NextFavorite=nil
request=Data.beginFavorite(player)
p.FavoriteUntil=-1
check(not Data.finishFavorite(player,request,true) and d.Coins==initial,"Expired prompt")
p.NextFavorite=nil
request=Data.beginFavorite(player)
check(Data.finishFavorite(player,request,true)==100 and d.FavoriteClaimed and d.Coins==initial+100, "Single favorite bonus")
check(not Data.finishFavorite(player,request,true) and d.Coins==initial+100, "Duplicate confirmation")
check(Data.sanitize({GiftClaimed=true}).FavoriteClaimed,"Prior lobby gift honored")
for _,info in ipairs(Progression.Tasks) do
 check(info.Coins<=100 and info.Coins==({Easy=50,Medium=75,Hard=100})[info.Difficulty], "Daily quest difficulty and cap")
end
check(not otherData.FavoriteClaimed and otherData.Coins==initial, "Independent players")
check(Data.reward(player,{Practice=true,Hits=20},true)==0, "Solo practice")
check(Data.reward(player,{Training=true,Hits=20},true)==0, "Bot training")
Data.setPractice(player,true)
check(Data.reward(player,{Hits=20},true)==0 and d.Matches==0 and d.XP==0, "Practice state overrides payload")
Data.setPractice(player,false)
local coins, xp = Data.reward(player,{Hits=20,Perfect=2,Rally=15},true)
check(coins==75 and xp==290 and d.Wins==1 and d.WinStreak==1 and d.BestStreak==1, "One win, fixed coins and earned XP")
check(packets[player].Level==2 and player.DDLevel==2, "Level delivered to client")
check(d.Hits==20 and d.Perfect==2 and d.BestRally==15, "Career hit totals")
check(not Data.claim(player,"Hits",nil,"stale"), "Stale day")
coins,xp=Data.claim(player,"Hits",nil,d.Day)
check(coins==75 and xp==75 and d.XP==365, "Hit task pays coins and XP")
check(d.Daily.Wins==1 and not Data.claim(player,"Wins"), "First match win only advances the quest")
Data.reward(player,{},true)
check(d.Daily.Wins==2 and not Data.claim(player,"Wins"), "Two wins cannot unlock the quest")
check(Data.release(player), "Save partial quest progress")
p=Data.load(player)
d=p.Data
check(d.Daily.Wins==2 and not Data.claim(player,"Wins"), "Two wins persist across a rejoin")
Data.reward(player,{},true)
check(d.Daily.Wins==3 and d.Wins==3, "Three multiplayer match wins")
coins,xp=Data.claim(player,"Wins",nil,d.Day)
check(coins==100 and xp==125 and d.XP==790 and packets[player].Level==3, "Three-win quest pays 100 coins and 125 XP")
check(not Data.claim(player,"Hits") and not Data.claim(player,"Wins"), "Daily tasks cannot be replayed")
check(not Data.claim(player,"Level",3), "Cannot skip a level")
check(Data.claim(player,"Level",2)==100 and not Data.claim(player,"Level",2), "Level reward once")
check(Data.claim(player,"Level",3)==125 and not Data.claim(player,"Level",4), "Next reward then locked")
check(Data.reward(player,{Hits=129,Perfect=121,Rally=130},false)==25, "Loss never gets bonus coins")
check(d.Hits==149 and d.Perfect==123 and d.BestRally==130, "Career stats above XP cap")
check(d.WinStreak==0 and d.BestStreak==3 and d.Losses==1, "Loss ends streak")
check(Data.reward(player,{Draw=true},false)==25 and d.Draws==1 and d.Losses==1 and d.Matches==5, "Draw keeps participation coins")
check(Data.claim(player,"Matches")==50, "Third daily task")
local expected = initial+100+3*75+75+100+100+125+25+25+50
check(d.Coins==expected and packets[player].Coins==expected, "Exact combined balance")
Data.forfeit(player)
check(d.Forfeits==1 and d.Matches==5 and d.Coins==expected, "Disconnect cannot farm rewards")
check(Data.release(player), "Profile release")
p=Data.load(player)
d=p.Data
check(d.Coins==expected and d.LevelClaimed==3 and d.FavoriteClaimed, "Claim markers saved alongside coins")
check(not Data.beginFavorite(player) and not Data.claim(player,"Wins") and not Data.claim(player,"Level",3), "No duplicate grants after rejoin")
check(d.Matches==5 and d.Wins==3 and d.Losses==1 and d.Draws==1 and d.Forfeits==1, "Career history restored")
d.Day="yesterday"
check(Data.daily(player) and not Data.daily(player), "UTC rollover happens once")
check(d.Daily.Hits==0 and d.Daily.Matches==0 and d.Daily.Wins==0 and next(d.Claimed)==nil, "Only daily tasks reset")
check(d.LevelClaimed==3 and d.FavoriteClaimed and d.Wins==3 and d.Coins==expected, "Permanent grants survive rollover")
check(not Data.claim(player,"Wins"), "Lifetime wins cannot satisfy a new day's quest")
local old = Data.sanitize({XP=12100,Matches=24,Wins=15,WinStreak=4,PlaytimeSeconds=10000001})
check(old.LevelClaimed==1 and Progression.level(old.XP)==12 and old.BestStreak==4, "Existing XP and streaks retained")
check(old.PlaytimeSeconds==10000001 and old.Matches==24 and old.Wins==15, "Lifetime stats retained")
local bad = Data.sanitize({Day=d.Day,Daily={Wins=math.huge},LevelClaimed=99,FavoriteClaimed="yes",XP=0/0})
check(bad.XP==0 and bad.LevelClaimed==1 and bad.Daily.Wins==0 and not bad.FavoriteClaimed, "Invalid counters ignored")
check(Data.release(player) and Data.release(other), "Test records closed")
return {Passed=checks}
