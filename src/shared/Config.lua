local Catalog=require(script.Parent.CosmeticCatalog)
local skinColors,skinCosts={},{}
for _,d in Catalog.List do skinColors[d.Id]=d.Color;if d.Price>0 then skinCosts[d.Id]=d.Price end end
for old,id in Catalog.Aliases do skinColors[old]=skinColors[id];skinCosts[old]=skinCosts[id]end
return table.freeze({
    MaxPlayers = 16, MapVoteDuration = 12, MapRevealDuration = 1.5, Preparation = 5, RoundDuration = 210,
    ResultsDuration = 9, ChargeTime = 1.5, ContactDelay = 0.13, HitRange = 10,
    OverchargeTime = 4.5, ReachBonus = 6, ReachDuration = 5, ReachBlendTime = .18,
    CurveTurnRate = .85,
    SplitDuration = 4, SplitLateralSpeed = 15,
    HitCooldown = 1, WalkSpeed = 30, JumpPower = 0, DashSpeed = 104, DashDuration = .23,
    DashCooldown = 3, BalloonRadius = 1.35, Gravity = 9, Drag = 0.14,
    ServeTossSpeed = 10, MinimumHitLift = 9, HitChestClearance = .65, BalloonFallSpeed = 9,
    MinSpeed = 18, MaxSpeed = 44, SpeedCap = 66, Restitution = 0.77,
    FixedStep = 1/120, SnapshotRate = 20, RollCost = 100,
    ParticipationCoins = 25, WinCoins = 75, HitCoins = 0, PerfectCoins = 0,
    StartingCoins = 300, SaveInterval = 60,
    AvatarHeight = 5.6,
    SkinColors = skinColors, SkinCosts = skinCosts,
    MapNames = {"Classroom", "Living Room", "Supermarket", "Gym"},
    Rarities = {"Common", "Rare", "Epic", "Legendary", "Mythic"},
    RarityWeights = {70, 22, 6, 1.7, 0.3},
    RarityColors = {Common=Color3.fromRGB(172,190,214), Rare=Color3.fromRGB(58,191,255), Epic=Color3.fromRGB(179,105,255), Legendary=Color3.fromRGB(255,193,67), Mythic=Color3.fromRGB(255,75,162)},
})
