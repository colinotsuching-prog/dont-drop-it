-- Install before triggering Long Arms on the actual local player.
local p=game.Players.LocalPlayer
while not p.Character or not p.Character:GetAttribute("DDStandardAvatar")do task.wait(.1)end
local c=p.Character;local original={};local result={Passed=0,Failures={}}
for _,side in ipairs({"Left","Right"})do
 for _,bone in ipairs({"UpperArm","LowerArm"})do local part=c[side..bone];original[part]={Size=part.Size,Massless=part.Massless,CanCollide=part.CanCollide}end
end
local rootSize=c.HumanoidRootPart.Size;local hip=c.Humanoid.HipHeight
local function check(name,ok,value)if ok then result.Passed+=1 else table.insert(result.Failures,{Name=name,Detail=tostring(value)})end end
workspace:SetAttribute("ReachMorphQAReady",true)
local deadline=os.clock()+45
repeat task.wait(.05)until (c:GetAttribute("DDReachUntil")or 0)>workspace:GetServerTimeNow()or os.clock()>deadline
task.wait(.4)
local rules=require(game.ReplicatedStorage.DontDrop.Rules)
for _,side in ipairs({"Left","Right"})do
 local a,b=c[side.."UpperArm"],c[side.."LowerArm"]
 local extra=a.Size.Y+b.Size.Y-original[a].Size.Y-original[b].Size.Y
 result[side.."Extension"]=extra
 check(side.." arm visibly grows by six studs",math.abs(extra-6)<.03,extra)
 check(side.." limbs keep original thickness",a.Size.X==original[a].Size.X and b.Size.Z==original[b].Size.Z)
 local from=c.UpperTorso.CFrame:PointToObjectSpace(c[side.."Hand"].Position)
 check(side.." hand is held ahead of the avatar",from.Z< -4,from)
end
check("Avatar height and traversal root stay unchanged",c.HumanoidRootPart.Size==rootSize and c.Humanoid.HipHeight==hip)
for part in pairs(original)do check("Extended presentation limbs do not collide",not part.CanCollide and part.Massless)end
local untilTime=c:GetAttribute("DDReachUntil")or 0
repeat task.wait(.1)until workspace:GetServerTimeNow()>untilTime+.25
for part,data in pairs(original)do
 check("Original arm dimensions restore on expiry",(part.Size-data.Size).Magnitude<.001)
 check("Original limb properties restore on expiry",part.Massless==data.Massless and part.CanCollide==data.CanCollide)
end
check("Reach validation expires with the visible morph",rules.reachBonus(c:GetAttribute("DDReachStarted"),untilTime,workspace:GetServerTimeNow())==0)
workspace:SetAttribute("DontDropReachMorphQA",game.HttpService:JSONEncode(result))
