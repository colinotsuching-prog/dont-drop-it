-- Normalize actual body height, not hats or the player's choice of body package.
-- The same measurement works for R6, R15, and upgraded AnimationConstraint joints.
local RunService=game:GetService("RunService")
local Config=require(game.ReplicatedStorage.DontDrop.Config)
local Height={Pending=setmetatable({},{__mode="k"})}
local bodyNames={Head=true,Torso=true,UpperTorso=true,LowerTorso=true,
 ["Left Arm"]=true,["Right Arm"]=true,["Left Leg"]=true,["Right Leg"]=true,
 LeftUpperArm=true,LeftLowerArm=true,LeftHand=true,RightUpperArm=true,RightLowerArm=true,RightHand=true,
 LeftUpperLeg=true,LeftLowerLeg=true,LeftFoot=true,RightUpperLeg=true,RightLowerLeg=true,RightFoot=true}
function Height.measure(character)
 local root=character:FindFirstChild("HumanoidRootPart");if not root then return end
 -- Reconstruct the standing pose from joint offsets so a jump, lean, or hit pose
 -- cannot change the measured height when appearance loading finishes late.
 local poses={[root]=CFrame.identity};local joints={}
 for _,joint in ipairs(character:GetDescendants()) do
  if (joint:IsA("Motor6D") or joint:IsA("AnimationConstraint")) and joint.Part0 and joint.Part1 then table.insert(joints,joint) end
 end
 for _=1,#joints do
  local changed=false
  for _,joint in ipairs(joints) do
   if poses[joint.Part0] and not poses[joint.Part1] then
    poses[joint.Part1]=poses[joint.Part0]*joint.C0*joint.C1:Inverse();changed=true
   end
  end
  if not changed then break end
 end
 local low,high=math.huge,-math.huge;local count=0
 for _,part in ipairs(character:GetChildren()) do
  if part:IsA("BasePart") and bodyNames[part.Name] then
   local pose=poses[part];if not pose then return end
   local size=part.Size
   local half=(math.abs(pose.RightVector.Y)*size.X+math.abs(pose.UpVector.Y)*size.Y+math.abs(pose.LookVector.Y)*size.Z)*.5
   low=math.min(low,pose.Y-half);high=math.max(high,pose.Y+half);count+=1
  end
 end
 if count<6 or not poses[character:FindFirstChild("Head")] then return end
 return high-low
end
function Height.normalize(character)
 local humanoid=character:FindFirstChildOfClass("Humanoid");local measured=Height.measure(character)
 if not humanoid or not measured or measured<.1 then return false end
 local factor=Config.AvatarHeight/measured
 humanoid.AutomaticScalingEnabled=false
 if math.abs(measured-Config.AvatarHeight)>.015 then
  local hipHeight=humanoid.HipHeight*factor
  character:ScaleTo(character:GetScale()*factor)
  humanoid.HipHeight=hipHeight
 end
 character:SetAttribute("DDHeightReady",true)
 character:SetAttribute("DDBodyHeight",Height.measure(character))
 return true
end
function Height.queue(player,character)
 if Height.Pending[character] then return end;Height.Pending[character]=true
 task.spawn(function()
  local deadline=os.clock()+10
  while player.Character==character and os.clock()<deadline do
   if character:IsDescendantOf(workspace) and player:HasAppearanceLoaded() then break end
   task.wait(.1)
  end
  -- AppearanceLoaded can precede the engine's final rig assembly and scaling.
  RunService.Heartbeat:Wait();RunService.Heartbeat:Wait()
  for _=1,20 do
   if player.Character~=character or not character.Parent then break end
   if Height.normalize(character) then break end
   task.wait(.1)
  end
  Height.Pending[character]=nil
 end)
end
return Height
