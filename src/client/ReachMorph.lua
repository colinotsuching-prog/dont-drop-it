-- Local presentation only. Server hit reach and this morph share the same
-- timed curve; neither the server avatar dimensions nor traversal hull change.
local Rules=require(game.ReplicatedStorage.DontDrop.Rules)
local Morph={}
local function scaledFrame(cf,scale)
 return CFrame.new(cf.Position*Vector3.new(1,scale,1))*cf.Rotation
end
function Morph.restore(rig)
 local state=rig.ReachMorph;if not state then return end
 for part,data in pairs(state.Parts)do
  if part.Parent then part.Size=data.Size;part.CanCollide=data.CanCollide;part.Massless=data.Massless end
 end
 for attachment,cf in pairs(state.Attachments)do if attachment.Parent then attachment.CFrame=cf end end
 for joint,data in pairs(state.Joints)do if joint.Parent then joint.C0=data.C0;joint.C1=data.C1 end end
 rig.ReachMorph=nil;rig.ReachAmount=0
end
local function capture(character)
 local state={Parts={},Attachments={},Joints={},ArmLengths={}}
 for _,side in ipairs({"Left","Right"})do
  local upper,lower=character:FindFirstChild(side.."UpperArm"),character:FindFirstChild(side.."LowerArm")
  if upper and lower and upper:IsA("BasePart")and lower:IsA("BasePart")then
   local length=upper.Size.Y+lower.Size.Y
   state.ArmLengths[side]=length
   for _,part in ipairs({upper,lower})do
    state.Parts[part]={Size=part.Size,CanCollide=part.CanCollide,Massless=part.Massless,Length=length}
    for _,attachment in ipairs(part:GetChildren())do
     if attachment:IsA("Attachment")then state.Attachments[attachment]=attachment.CFrame end
    end
   end
  end
 end
 for _,joint in ipairs(character:GetDescendants())do
  if joint:IsA("Motor6D")and (state.Parts[joint.Part0]or state.Parts[joint.Part1])then
   state.Joints[joint]={C0=joint.C0,C1=joint.C1}
  end
 end
 return state
end
function Morph.update(rig,now)
 local character=rig.Character;local hum=character:FindFirstChildOfClass("Humanoid")
 local bonus=hum and hum.Health>0 and not character:GetAttribute("DDTraversing")and
  Rules.reachBonus(character:GetAttribute("DDReachStarted"),character:GetAttribute("DDReachUntil"),now)or 0
 if bonus<=.0001 then Morph.restore(rig);return 0 end
 local state=rig.ReachMorph or capture(character);rig.ReachMorph=state
 for part,data in pairs(state.Parts)do
  if part.Parent then
   local scale=1+bonus/data.Length
   part.Size=data.Size*Vector3.new(1,scale,1)
   -- Long presentation limbs cannot catch furniture or change assembly mass.
   part.CanCollide=false;part.Massless=true
  end
 end
 for attachment,cf in pairs(state.Attachments)do
  local data=state.Parts[attachment.Parent]
  if data then attachment.CFrame=scaledFrame(cf,1+bonus/data.Length)end
 end
 for joint,data in pairs(state.Joints)do
  if joint.Parent then
   local a,b=state.Parts[joint.Part0],state.Parts[joint.Part1]
   joint.C0=scaledFrame(data.C0,a and 1+bonus/a.Length or 1)
   joint.C1=scaledFrame(data.C1,b and 1+bonus/b.Length or 1)
  end
 end
 rig.ReachAmount=bonus
 return bonus
end
return Morph
