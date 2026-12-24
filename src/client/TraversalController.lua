local Players=game:GetService("Players")
local CAS=game:GetService("ContextActionService")
local Controls=require(script.Parent.KeybindController)
local UIS=game:GetService("UserInputService")
local RunService=game:GetService("RunService")
local Probe=require(game.ReplicatedStorage.DontDrop.Traversal)
local Kit=require(script.Parent.UIKit)
local Motion=require(script.Parent.TraversalMotion)
local Traversal={Plans={}}
function Traversal:canMove()
 local ui=self.UI;local player=Players.LocalPlayer;local character=player.Character
 if not ui or ui.TimeStopped or not character or character:GetAttribute("DDTraversing") or ui.Panel or ui.Results.Visible or ui.Menu.Visible or UIS:GetFocusedTextBox() then return false end
 local root=character:FindFirstChild("HumanoidRootPart");local hum=character:FindFirstChildOfClass("Humanoid")
 if not root or root.Anchored or not hum or hum.Health<=0 then return false end
 local phase=ui.State.Phase
 if phase~="Lobby" and phase~="Intermission" and phase~="Playing" then return false end
 if phase=="Playing" then
  for _,entry in ipairs(ui.State.Entries or {}) do if entry.Id==player.UserId then return entry.Alive==true end end
  return false
 end
 return true
end
function Traversal:clearPlans()
 self.Plans={}
 for _,button in pairs(self.Buttons or {}) do button.Visible=false end
end
function Traversal:init(ui,remote)
 self.UI=ui;self.Remote=remote
 local player=Players.LocalPlayer
 local function disableJump(character)
  local hum=character:WaitForChild("Humanoid")
  hum.UseJumpPower=true;hum.JumpPower=0;hum.JumpHeight=0;hum.AutoJumpEnabled=false;hum.Jump=false
  hum:SetStateEnabled(Enum.HumanoidStateType.Jumping,false)
 end
 player.CharacterAdded:Connect(disableJump);if player.Character then task.spawn(disableJump,player.Character) end
 local function hideNativeJump(o)
  if o:IsA("GuiObject") and o.Name=="JumpButton" and o:FindFirstAncestor("TouchGui") then o.Visible=false end
 end
 for _,o in ipairs(player.PlayerGui:GetDescendants()) do hideNativeJump(o) end
 player.PlayerGui.DescendantAdded:Connect(hideNativeJump)
 -- Only the prompts that apply are shown, side by side in the middle.
 local holder=Kit.clear(ui.Gui.Root,"NearbyTraversal",{Size=UDim2.fromOffset(312,48),AnchorPoint=Vector2.new(.5,1),Position=UDim2.new(.5,0,1,-122)})
 local row=Instance.new("UIListLayout")
 row.FillDirection=Enum.FillDirection.Horizontal
 row.HorizontalAlignment=Enum.HorizontalAlignment.Center
 row.VerticalAlignment=Enum.VerticalAlignment.Center
 row.SortOrder=Enum.SortOrder.LayoutOrder
 row.Padding=UDim.new(0,Kit.Space.S)
 row.Parent=holder
 local buttons={}
 for i,kind in ipairs({"Vault","Slide"})do
  local vault=kind=="Vault"
  local b=Kit.button(holder,kind,"",vault and "primary" or "sky",{Mark="Chevron",IconSize=20,TextSize=16},function()self:activate(kind)end)
  Kit.say(b,vault and "Vault over" or "Slide under")
  -- The arrow points the way the player will go: up and over, or down and under.
  Kit.Parts[b].Icon.Rotation=vault and -90 or 90
  b.Size=UDim2.fromOffset(152,48);b.LayoutOrder=i;b.Visible=false;buttons[kind]=b
 end
 self.Holder=holder;self.Buttons=buttons
 CAS:BindActionAtPriority("DontDropVaultInsteadOfJump",function(_,state)
  if UIS:GetFocusedTextBox() or ui.Panel or ui.Results.Visible or ui.Menu.Visible then return Enum.ContextActionResult.Pass end
  if state==Enum.UserInputState.Begin then self:activate("Vault") end
  return Enum.ContextActionResult.Sink
 end,false,Enum.ContextActionPriority.High.Value+1,Enum.KeyCode.Space,Enum.KeyCode.ButtonA)
 for _,kind in ipairs({"Vault","Slide"}) do
  Controls.bind(kind,function(_,state)
   if not self:canMove() then return Enum.ContextActionResult.Pass end
   if state==Enum.UserInputState.Begin then self:activate(kind) end
   return Enum.ContextActionResult.Sink
  end,kind=="Vault" and Enum.KeyCode.ButtonB or Enum.KeyCode.ButtonL3)
 end
 local elapsed=0
 RunService.Heartbeat:Connect(function(dt)
  -- Keyboard and controller requests probe on press. Only phones need a
  -- continuing proximity check for the contextual buttons.
  elapsed+=dt;if elapsed<.08 then return end;elapsed=0
  if not UIS.TouchEnabled then self:clearPlans();return end
  local character=Players.LocalPlayer.Character
  local canMove=self:canMove()
  holder.Position=UDim2.new(.5,0,1,ui.Compact and -94 or -122)
  local world=workspace:FindFirstChild("DontDropWorld")
  for kind,b in pairs(buttons) do
   self.Plans[kind]=canMove and Probe.find(character,world,kind) or nil
   b.Visible=UIS.TouchEnabled and self.Plans[kind]~=nil
  end
 end)
end
function Traversal:activate(kind)
 -- Eligibility may have changed since the last 10 Hz prompt refresh (chat, modal,
 -- respawn, or movement). Recompute before sending any traversal request.
 if not self:canMove() then self:clearPlans();return end
 local character=Players.LocalPlayer.Character
 local plan=Probe.find(character,workspace:FindFirstChild("DontDropWorld"),kind)
 self:clearPlans()
 if not plan then return end
 local ui=self.UI
 local payload={Kind=kind,Direction=plan.Direction,Court=ui.CourtSession,MatchId=ui.State.MatchId,RoundId=ui.State.RoundId}
 if kind=="Vault" then
  payload.Takeoff=plan.Start
  payload.PressedAt=workspace:GetServerTimeNow()
  Motion:anticipate(character,plan,payload.PressedAt)
 end
 self.Remote:FireServer("Traverse",payload)
 if kind=="Vault" then
  -- When sprinting from rest, the remote can arrive before the server
  -- even sees the first running step. Buffer this press for one retry.
  -- Recheck input, the same obstacle and the round before sending it.
  local hum=character:FindFirstChildOfClass("Humanoid")
  if not hum or hum.MoveDirection:Dot(plan.Direction)<.8 then return end
  self.Buffered=payload
  task.delay(.10,function()
   if self.Buffered~=payload then return end
   self.Buffered=nil
   if Players.LocalPlayer.Character~=character or not self:canMove() or hum.MoveDirection:Dot(plan.Direction)<.8
    or ui.CourtSession~=payload.Court or ui.State.MatchId~=payload.MatchId or ui.State.RoundId~=payload.RoundId then return end
   local nextPlan=Probe.find(character,workspace:FindFirstChild("DontDropWorld"),kind,plan.Direction)
   if nextPlan and nextPlan.Obstacle==plan.Obstacle then self.Remote:FireServer("Traverse",payload) end
  end)
 end
end
return Traversal
