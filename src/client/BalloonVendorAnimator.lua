local Collection=game:GetService("CollectionService")
local Run=game:GetService("RunService")
local Players=game:GetService("Players")
local Motion=require(script.Parent.UIMotion)
local Animator={Models={}}
function Animator:bind(model)
 if self.Models[model]then return end
 local state={Joints={},Yaw=0};self.Models[model]=state
 local function add(joint)
  if joint:IsA("Motor6D")then state.Joints[joint]={Rest=joint:GetAttribute("VendorRestC0")or joint.C0,Name=joint.Name}end
 end
 for _,joint in ipairs(model:GetDescendants())do add(joint)end
 state.Connection=model.DescendantAdded:Connect(add)
end
function Animator:init()
 for _,model in Collection:GetTagged("DDBalloonVendor")do self:bind(model)end
 Collection:GetInstanceAddedSignal("DDBalloonVendor"):Connect(function(model)self:bind(model)end)
 Run:BindToRenderStep("DontDropBalloonVendor",Enum.RenderPriority.Camera.Value+1,function(dt)
  local now=workspace:GetServerTimeNow();local camera=workspace.CurrentCamera
  local character=Players.LocalPlayer.Character;local playerRoot=character and character:FindFirstChild("HumanoidRootPart")
  for model,state in pairs(self.Models)do
   if not model.Parent then state.Connection:Disconnect();self.Models[model]=nil;continue end
   local root=model:FindFirstChild("HumanoidRootPart")
   if not root or not camera or (camera.CFrame.Position-root.Position).Magnitude>110 then continue end
   local near=playerRoot and (playerRoot.Position-root.Position).Magnitude<16
   local direction=near and root.CFrame:VectorToObjectSpace(playerRoot.Position-root.Position)
   local reduced=Motion.Reduced()
   local yaw=not reduced and direction and math.clamp(math.atan2(-direction.X,-direction.Z),-.45,.45)or 0
   state.Yaw+=(yaw-state.Yaw)*(1-math.exp(-5*dt))
   local cycle=now%8
   local wave=not reduced and near and cycle<2.8 and math.sin(cycle/2.8*math.pi)^2 or 0
   local breath=not reduced and math.sin(now*1.6)*.012 or 0
   local poses={
    Neck=CFrame.Angles(breath,state.Yaw,0),
    ["Right Shoulder"]=CFrame.Angles(-.04,0,.08+wave*(1.65+math.sin(cycle*9)*.16)),
    ["Left Shoulder"]=CFrame.Angles(-.04,0,-.08),
    RootJoint=CFrame.Angles(breath,0,0),
   }
   for joint,data in pairs(state.Joints)do
    if not joint.Parent then state.Joints[joint]=nil;continue end
    -- Rotate in torso space while preserving R6's joint attachment basis.
    local pose=poses[data.Name]or CFrame.identity
    joint.C0=CFrame.new(data.Rest.Position)*pose*data.Rest.Rotation
   end
  end
 end)
end
return Animator
