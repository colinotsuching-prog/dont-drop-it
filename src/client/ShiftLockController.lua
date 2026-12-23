-- Uses the normal Roblox camera/zoom with an optional shoulder offset and facing lock.
local Players=game:GetService("Players")
local UIS=game:GetService("UserInputService")
local Controls=require(script.Parent.KeybindController)
local RunService=game:GetService("RunService")
local GuiService=game:GetService("GuiService")
local VRService=game:GetService("VRService")
local Lock={Enabled=false,Active=false,Focused=true}
local player=Players.LocalPlayer

function Lock:set(enabled,persist)
 self.Enabled=enabled==true
 self.UI.Profile.Settings=self.UI.Profile.Settings or {}
 self.UI.Profile.Settings.ShiftLock=self.Enabled
 self.UI:updateShiftLock(self.Enabled)
 if persist then self.Remote:FireServer("Setting",{Key="ShiftLock",Value=self.Enabled}) end
end
function Lock:toggle()
 if UIS:GetFocusedTextBox() then return end
 self:set(not self.Enabled,true)
 if self.Enabled and not self.UI.Panel then self.UI.MenuCollapsed=true;self.UI:refreshNavigation() end
end
function Lock:restoreRotation()
 local pending=self.PendingRotation
 if not pending then return end
 if not pending.Humanoid.Parent or not pending.Character.Parent then self.PendingRotation=nil;return end
 local root=pending.Character:FindFirstChild("HumanoidRootPart")
 if pending.Character:GetAttribute("DDTraversing") or (root and root.Anchored) then return end
 pending.Humanoid.AutoRotate=pending.AutoRotate;self.PendingRotation=nil
end
function Lock:release()
 local held=self.Held
 if held then
  if held.Humanoid.Parent then
   held.Humanoid.CameraOffset=held.Offset
   -- Retain our baseline until traversal relinquishes the root, even if toggled off.
   self.PendingRotation=held;self:restoreRotation()
  end
  UIS.MouseIconEnabled=held.MouseIconEnabled
  UIS.MouseBehavior=Enum.MouseBehavior.Default
  self.Held=nil
 end
 self.Active=false;player:SetAttribute("DDShiftLockActive",false)
end
function Lock:update(dt)
 self:restoreRotation()
 local camera=workspace.CurrentCamera
 local character=player.Character
 local humanoid=character and character:FindFirstChildOfClass("Humanoid")
 local root=character and character:FindFirstChild("HumanoidRootPart")
 local traversing=character and character:GetAttribute("DDTraversing")
 local usable=self.Enabled and self.Focused and not VRService.VREnabled and not GuiService.MenuIsOpen
  and not UIS:GetFocusedTextBox() and not self.UI.Panel and not self.UI.Menu.Visible and not self.UI.Results.Visible
  and camera and camera.CameraType==Enum.CameraType.Custom and camera.CameraSubject==humanoid
  and humanoid and humanoid.Health>0 and not humanoid.Sit and root
  and ((not root.Anchored and not traversing) or (traversing and self.Active))
 if not usable then self:release();return end
 if self.Held and self.Held.Humanoid~=humanoid then self:release() end
 if not self.Held then
  self.Held={Character=character,Humanoid=humanoid,AutoRotate=humanoid.AutoRotate,Offset=humanoid.CameraOffset,MouseIconEnabled=UIS.MouseIconEnabled}
 end
 self.Active=true;player:SetAttribute("DDShiftLockActive",true)
 humanoid.AutoRotate=false
 local shoulder=self.Held.Offset+Vector3.new(1.6,0,0)
 humanoid.CameraOffset=humanoid.CameraOffset:Lerp(shoulder,1-math.exp(-18*math.min(dt,.1)))
 local look=camera.CFrame.LookVector;local flat=Vector3.new(look.X,0,look.Z)
 -- TraversalMotion positions the root before the camera step. Preserve the
 -- player's existing shoulder and mouse mode without fighting its rotation.
 if not traversing and flat.Magnitude>.01 then root.CFrame=root.CFrame:Lerp(CFrame.lookAt(root.Position,root.Position+flat),1-math.exp(-24*math.min(dt,.1))) end
 UIS.MouseBehavior=Enum.MouseBehavior.LockCenter;UIS.MouseIconEnabled=false
end
function Lock:init(ui,remote)
 self.UI=ui;self.Remote=remote;ui.ShiftLockController=self
 ui.ShiftLockToggle.Activated:Connect(function() self:toggle() end)
 Controls.bind("ShiftLock",function(_,state)
  if ui.Panel then return Enum.ContextActionResult.Pass end
  if state==Enum.UserInputState.Begin then self:toggle() end
  return Enum.ContextActionResult.Sink
 end)
 UIS.WindowFocusReleased:Connect(function() self.Focused=false;self:release() end)
 UIS.WindowFocused:Connect(function() self.Focused=true end)
 player.CharacterRemoving:Connect(function() self:release() end)
 RunService:BindToRenderStep("DontDropShiftLock",Enum.RenderPriority.Camera.Value+2,function(dt) self:update(dt) end)
 self:set(false,false)
 return self
end
return Lock
