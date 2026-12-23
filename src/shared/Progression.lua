-- One source for the career bar, reward previews and server-side grants.
-- Existing players keep their XP and the game's original quadratic thresholds.
local Progression = {FavoriteCoins = 100, MaxQuestCoins = 100}

-- Free rewards. Tier weights are shared for the odds labels, item draws
-- and all changes to inventory run on the server.
Progression.LuckyTiers = {
 {Name="Rare", Weight=70}, {Name="Epic", Weight=20},
 {Name="Legendary", Weight=8}, {Name="Mythic", Weight=2},
}
Progression.LuckyPerMilestone = 3
Progression.LuckyQuests = {
 Daily={Goal=5, Amount=2, Currency="Style"},
 Weekly={Goal=20, Amount=3, Currency="Ability"},
}

local questCoins = {Easy=50, Medium=75, Hard=100}
Progression.Tasks = {
 {Id="Matches", Difficulty="Easy", Name="One more round", Description="Finish 3 multiplayer matches", Goal=3, XP=100},
 {Id="Hits", Difficulty="Medium", Name="Safe hands", Description="Make 20 successful hits", Goal=20, XP=75},
 {Id="Wins", Difficulty="Hard", Name="Top of the class", Description="Win 3 multiplayer matches", Goal=3, XP=125},
}
local tasksById = {}
for _, taskInfo in ipairs(Progression.Tasks) do
 taskInfo.Coins = math.min(Progression.MaxQuestCoins, questCoins[taskInfo.Difficulty])
 tasksById[taskInfo.Id] = table.freeze(taskInfo)
end
table.freeze(Progression.Tasks)
Progression.ById = table.freeze(tasksById)

function Progression.level(xp)
 xp = math.max(0, math.floor(xp or 0))
 local completed = math.floor(math.sqrt(xp / 100))
 return completed + 1, xp - completed * completed * 100, (2 * completed + 1) * 100
end

function Progression.reward(level)
 if level < 2 then return 0 end
 local coins = math.min(300, 100 + 25 * (level - 2))
 return coins + (level % 5 == 0 and 100 or 0)
end

return table.freeze(Progression)
