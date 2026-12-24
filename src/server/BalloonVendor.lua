local Shared=game.ReplicatedStorage.DontDrop
local Vendor={}
function Vendor.canTalk(player,model,phase)
 local character=player.Character;local root=character and character:FindFirstChild("HumanoidRootPart")
 local hum=character and character:FindFirstChildOfClass("Humanoid")
 local anchor=model and model:FindFirstChild("HumanoidRootPart")
 return (phase=="Lobby"or phase=="Intermission") and root~=nil and hum~=nil and hum.Health>0
  and anchor~=nil and (root.Position-anchor.Position).Magnitude<=10 and anchor.CFrame:PointToObjectSpace(root.Position).Z < -2
end
-- at is optional: the vendor's ground frame, looking out over the counter.
function Vendor.create(parent,origin,at)
 local Catalog=require(script.Parent.BalloonVendorCatalog)
 local storage=game:GetService("ServerStorage")
 local assets=storage:FindFirstChild("DontDropAssets")
 if not assets then assets=Instance.new("Folder");assets.Name="DontDropAssets";assets.Parent=storage end
 local template=assets:FindFirstChild("PipR6")
 if not template or template:GetAttribute("CatalogVersion")~=Catalog.Version then
  local replacement=Catalog.build()
  if template then template:Destroy()end
  replacement.Parent=assets;template=replacement
 end
 local model=template:Clone();model.Name="PipBalloonVendor"
 -- Classic R6 body, facing the rotunda from behind the counter.
 local shop=CFrame.new(origin)*CFrame.Angles(0,math.rad(-126),0)
 local base=shop*CFrame.new(0,3.035,-32.4*parent:GetScale())*CFrame.Angles(0,math.pi,0)
 if at then base=at*CFrame.new(0,3.035,0)end
 local root=model.HumanoidRootPart
 model.PrimaryPart=root;model:PivotTo(base)
 for _,part in ipairs(model:GetDescendants())do
  if part:IsA("BasePart")then
   part.Anchored=part==root;part.CanCollide=false;part.CanTouch=false;part.CanQuery=false;part.Massless=part~=root
  elseif part:IsA("Motor6D")then part:SetAttribute("VendorRestC0",part.C0)end
 end
 local hum=model.Humanoid;hum.DisplayName="Pip";hum.DisplayDistanceType=Enum.HumanoidDisplayDistanceType.None;hum.AutoRotate=false;hum.WalkSpeed=0;hum.JumpPower=0
 model.PrimaryPart=root;model:SetAttribute("VendorBase",base);model:SetAttribute("VendorName","Pip");model.ModelStreamingMode=Enum.ModelStreamingMode.Persistent
 local attachment=Instance.new("Attachment");attachment.Position=Vector3.new(0,.45,-1);attachment.Parent=root
 local prompt=Instance.new("ProximityPrompt");prompt.Name="BalloonVendorPrompt";prompt.ObjectText="Pip · Balloon seller";prompt.ActionText="Browse balloons"
 prompt.KeyboardKeyCode=Enum.KeyCode.E;prompt.GamepadKeyCode=Enum.KeyCode.ButtonX;prompt.MaxActivationDistance=9;prompt.RequiresLineOfSight=false;prompt.HoldDuration=0;prompt.Parent=attachment
 local function updateEnabled()local phase=Shared:GetAttribute("Phase");prompt.Enabled=phase==nil or phase=="Lobby"or phase=="Intermission"end
 local connection=Shared:GetAttributeChangedSignal("Phase"):Connect(updateEnabled);model.Destroying:Once(function()connection:Disconnect()end);updateEnabled()
 prompt.Triggered:Connect(function(player)
  if Vendor.canTalk(player,model,Shared:GetAttribute("Phase"))then Shared.Action:FireClient(player,"VendorShop",{Name="Pip"})end
 end)
 model.Parent=parent;game:GetService("CollectionService"):AddTag(model,"DDBalloonVendor")
 return model
end
return Vendor
