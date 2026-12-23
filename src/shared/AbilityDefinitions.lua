local portalRange = 30
local stopDuration = 4
local list = {
 {"DoubleJump","Quick Vault","Common",8,"↑↑","Vault nearby furniture faster. Requires a clear route.","vault"},
 {"SuperHit","Super Hit","Common",12,"✦","Arm your next hit for 5 seconds: 18% more speed, up to the speed limit.","power"},
 {"LongArms","Long Arms","Common",14,"↔","Grow your arms 6 studs longer for 5 seconds, extending your reach.","reach"},
 {"Curveball","Curveball","Rare",14,"↪","Arm for 5 seconds. Your next shot bends sharply right for 2.4 seconds.","curve"},
 {"QuickDash","Quick Dash","Rare",7,"»","Burst toward the balloon.","dash"},
 {"BalloonFreeze","Balloon Freeze","Rare",18,"❄","Suspend your incoming balloon for 1.2 seconds.","freeze"},
 {"Overcharge","Overcharge","Rare",0,"","Passive: charge to 200%. Above 100%, charging gets progressively slower.","overcharge",true},
 {"Teleport","Teleport","Epic",16,"◇","Blink up to 16 studs toward the balloon.","blink"},
 {"GravityFlip","Gravity Flip","Epic",18,"⇅","Lift your incoming balloon for 1.4 seconds.","gravity"},
 {"WallBounce","Wall Bounce","Legendary",16,"⌁","Arm for 5 seconds. Your next shot gains 25% speed on its first wall bounce.","bounce"},
 {"BalloonSplit","Balloon Split","Legendary",18,"◉","The real balloon is always the middle one at the split. The other two bounce away for 4s.","split"},
 {"Portal","Portal","Legendary",22,"◌","Pull your incoming balloon through a portal from up to "..portalRange.." studs away.","portal"},
 {"BlackHole","Black Hole","Mythic",22,"◎","Pull your incoming balloon toward your aimed point for 1.8 seconds.","pull"},
 {"ChaosHit","Chaos Hit","Mythic",20,"ϟ","Arm for 5s. Your next hit zigzags sharply seven times and exits at a new angle.","chaos"},
 {"TimeStop","Time Stop","Mythic",24,"◷","Freeze the incoming balloon and everyone else for "..stopDuration.."s. Reposition, then hit when time resumes.","stop"},
}
local definitions = {List={},ById={},SlotCount=4}
for _, row in ipairs(list) do
 local d={Id=row[1],Name=row[2],Rarity=row[3],Cooldown=row[4],Icon=row[5],Description=row[6],Effect=row[7],Passive=row[8]==true}
 table.insert(definitions.List,d); definitions.ById[d.Id]=d
end
definitions.ById.Portal.Range=portalRange
definitions.ById.TimeStop.Duration=stopDuration
return definitions
