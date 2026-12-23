-- Temporary Studio playtest: shared pose, planted feet, accessibility, run/stop blending.
local Players=game:GetService("Players")
local Run=game:GetService("RunService")
local player=Players.LocalPlayer
local client=player.PlayerScripts:WaitForChild("DontDropClient")
local Idle=require(client.UniversalIdle)
local Motion=require(client.MotionController)
local UI=require(client.UI)
local report={Passed=0,Failures={},RenderSamples=0,MaxFootDrift=0,MaxElbowStep=0}
local function check(name,condition,detail)
 if condition then report.Passed+=1 else table.insert(report.Failures,{Name=name,Detail=tostring(detail)})end
end
local fake={Character=Instance.new("Model"),Time=0,IdleWeight=0}
local hum={Health=100,FloorMaterial=Enum.Material.Concrete,MoveDirection=Vector3.zero}
local root={AssemblyLinearVelocity=Vector3.zero}
local function settle(suppressed,reduced)
 local pose
 for _=1,120 do fake.Time+=1/60;pose=Idle.sample(fake,hum,root,1/60,suppressed,reduced)end
 return pose
end
settle(false,false);check("Standing fully enters shared stance",fake.IdleWeight>.999)
hum.MoveDirection=Vector3.new(0,0,-1);settle(false,false);check("Movement intent releases idle before velocity arrives",fake.IdleWeight<.001)
hum.MoveDirection=Vector3.zero;root.AssemblyLinearVelocity=Vector3.new(12,0,0);settle(false,false);check("Moving avatars release idle",fake.IdleWeight<.001)
root.AssemblyLinearVelocity=Vector3.zero;settle(false,false)
fake.Character:SetAttribute("DDTraversing","Vault");settle(false,false);check("Vault takes priority",fake.IdleWeight<.001)
fake.Character:SetAttribute("DDTraversing",nil);settle(false,false)
hum.FloorMaterial=Enum.Material.Air;settle(false,false);check("Airborne avatar releases idle",fake.IdleWeight<.001)
hum.FloorMaterial=Enum.Material.Concrete;settle(false,false);settle(true,false);check("Priority actions release idle",fake.IdleWeight<.001)
local a=settle(false,true);local b=settle(false,true)
local static=true;for bone,cf in pairs(a)do if cf~=b[bone]then static=false end end
check("Reduced Motion retains a static shared stance",static)
a=settle(false,false);b=settle(false,false)
check("Breathing changes the chest pose",a.UpperTorso~=b.UpperTorso)
local fixed=true
for _,name in ipairs({"LowerTorso","RightUpperLeg","LeftUpperLeg","RightLowerLeg","LeftLowerLeg","RightFoot","LeftFoot"})do fixed=fixed and a[name]==CFrame.identity and b[name]==CFrame.identity end
check("Breathing does not move pelvis or legs",fixed)
fake.Character:Destroy()
local character=player.Character or player.CharacterAdded:Wait()
local liveRoot=character:WaitForChild("HumanoidRootPart");local humanoid=character:WaitForChild("Humanoid")
while not character:GetAttribute("DDStandardAvatar")or not Motion.Rigs[player.UserId]or not UI.MapSelection do task.wait(.1)end
UI:close();task.wait(1)
local rig=Motion.Rigs[player.UserId]
local beginning=liveRoot.Position
local left=character:FindFirstChild("LeftFoot");local right=character:FindFirstChild("RightFoot")
local feet=left and {liveRoot.CFrame:PointToObjectSpace(left.Position),liveRoot.CFrame:PointToObjectSpace(right.Position)}
local elapsed=0;local lastElbow
while elapsed<2.5 do
 local dt=Run.RenderStepped:Wait();elapsed+=dt;report.RenderSamples+=1
 if feet then
  report.MaxFootDrift=math.max(report.MaxFootDrift,(liveRoot.CFrame:PointToObjectSpace(left.Position)-feet[1]).Magnitude,(liveRoot.CFrame:PointToObjectSpace(right.Position)-feet[2]).Magnitude)
 end
 local elbow=rig.Motors.RightLowerArm.Joint.Transform
 if lastElbow then local _,angle=(lastElbow:Inverse()*elbow):ToAxisAngle();report.MaxElbowStep=math.max(report.MaxElbowStep,math.deg(angle))end
 lastElbow=elbow
end
local _,angle=rig.Motors.RightLowerArm.Joint.Transform:ToAxisAngle()
check("Actual Animator receives distinct bent-elbow idle",math.deg(angle)>22 and math.deg(angle)<26,math.deg(angle))
check("Rendered idle keeps feet planted",report.MaxFootDrift<.035,report.MaxFootDrift)
check("Idle motion has no per-frame pose jumps",report.MaxElbowStep<.5,report.MaxElbowStep)
check("Rendered player uses full idle weight",rig.IdleWeight>.99,rig.IdleWeight)
Run:BindToRenderStep("UniversalIdleQAMove",Enum.RenderPriority.Input.Value+5,function()humanoid:Move(Vector3.new(0,0,-1),false)end)
task.wait(1.2)
check("Run takes over smoothly",rig.RunWeight>.95 and rig.IdleWeight<.05,tostring(rig.RunWeight).."/"..tostring(rig.IdleWeight))
check("Player actually moved",(liveRoot.Position-beginning).Magnitude>4)
Run:UnbindFromRenderStep("UniversalIdleQAMove");humanoid:Move(Vector3.zero,false)
task.wait(1.1)
check("Stopping returns to the same shared idle",rig.IdleWeight>.98 and rig.RunWeight<.02,tostring(rig.IdleWeight).."/"..tostring(rig.RunWeight))
workspace:SetAttribute("DontDropUniversalIdleQA",game:GetService("HttpService"):JSONEncode(report))
