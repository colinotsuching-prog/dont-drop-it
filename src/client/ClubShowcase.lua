-- Local, non-physical exhibits. The inventory and shop retain all equip and purchase logic.
local Run = game:GetService("RunService")
local Player = game:GetService("Players").LocalPlayer
local Shared = game.ReplicatedStorage.DontDrop
local Lettering = require(Shared.Lettering)
local Abilities = require(Shared.AbilityDefinitions)
local FX = require(script.Parent.Effects)
local Icons = require(script.Parent.UIIcons)
local Motion = require(script.Parent.UIMotion)

local Showcase = {}
local exhibits = {
 Ability = {"QuickDash","BalloonFreeze","SuperHit"},
}
local promptRange = 7.5
local center = UDim2.fromScale(.5,.5)
local full = UDim2.fromScale(1,1)

local function canBrowse(ui)
 local phase = ui.State and ui.State.Phase
 return (phase=="Lobby" or phase=="Intermission") and not ui.Panel and not ui.CourtActive and not ui.Results.Visible
end

local function inspect(ui,item)
 ui:open("Abilities")
 ui.AbilityLab:select(item.Id)
end

local function plaque(item)
 local plane = Instance.new("Part")
 plane.Name = "Display plaque"
 plane.Anchored = true
 plane.Transparency = 1
 plane.CanCollide = false
 plane.CanQuery = false
 plane.CanTouch = false
 plane.CastShadow = false
 plane.Size = Vector3.new(3.98,.72,.04)
 plane.CFrame = item.Base*CFrame.new(0,-3.68,-2.31)
 plane.Parent = item.Folder
 local gui = Instance.new("SurfaceGui")
 gui.Face = Enum.NormalId.Front
 gui.CanvasSize = Vector2.new(480,86)
 gui.LightInfluence = 0
 gui.MaxDistance = 54
 gui.Parent = plane
 local label = Instance.new("TextLabel")
 label.Size = UDim2.fromScale(.98,.9)
 label.AnchorPoint = Vector2.new(.5,.5)
 label.Position = center
 label.BackgroundColor3 = Color3.fromRGB(24,29,46)
 label.TextColor3 = Color3.fromRGB(255,249,238)
 Lettering.outline(label)
 label.Text = item.Name:upper()
 label.TextScaled = true
 local fit = Instance.new("UITextSizeConstraint")
 fit.MaxTextSize = 42
 fit.Parent = label
 label.Parent = gui
 local corner = Instance.new("UICorner")
 corner.CornerRadius = UDim.new(.24,0)
 corner.Parent = label
 local line = Instance.new("UIStroke")
 line.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
 line.Color = Color3.fromRGB(234,194,153)
 line.Thickness = 2
 line.Parent = label
end

local function abilityDisplay(item)
 local gui = Instance.new("BillboardGui")
 gui.Name = item.Name
 gui.Adornee = item.Anchor
 gui.MaxDistance = 100
 gui.LightInfluence = 0
 gui.Size = UDim2.fromScale(4.45,4.45)
 gui.Parent = item.Folder
 local frame = Instance.new("Frame")
 frame.Size = full
 frame.BackgroundTransparency = 1
 frame.Parent = gui
 item.Gui = gui
 Icons.add(frame,Icons.AbilityNames[item.Id],UDim2.fromScale(.06,.06),UDim2.fromScale(.88,.88))
end

local function animate(item,time)
 local beat = time*1.38+item.Phase
 local bob = .13*math.sin(beat)
 if item.Gui then
  item.Gui.StudsOffsetWorldSpace = Vector3.new(0,bob,0)
 end
end

local function remove(item)
 if item.Prompt then item.Prompt:Destroy() end
 item.Folder:Destroy()
end

function Showcase:destroy()
 if self.Connection then self.Connection:Disconnect();self.Connection=nil end
 for _,item in pairs(self.Items or {}) do remove(item) end
 self.Items = {}
 self.Nearest = nil
 self.Lobby = nil
end

function Showcase:add(anchor,kind,index,id,ui)
 local folder = Instance.new("Folder")
 folder.Name = "LocalExhibit"
 folder.Parent = anchor
 local name = Abilities.ById[id].Name
 local item = {Id=id,Kind=kind,Name=name,Anchor=anchor,Base=anchor.CFrame,Folder=folder,Phase=index*2.39}
 self.Items[anchor] = item
 plaque(item)
 abilityDisplay(item)
 local prompt = Instance.new("ProximityPrompt")
 prompt.Name = "Inspect"
 prompt.Enabled = false
 prompt.KeyboardKeyCode = Enum.KeyCode.E
 prompt.GamepadKeyCode = Enum.KeyCode.ButtonX
 prompt.ClickablePrompt = true
 prompt.RequiresLineOfSight = false
 prompt.MaxActivationDistance = promptRange
 prompt.UIOffset = Vector2.new(0,-76)
 prompt.ObjectText = name
 prompt.ActionText = "View ability"
 prompt.Parent = anchor
 item.Prompt = prompt
 prompt.Triggered:Connect(function(player)
  if (player and player~=Player) or self.Nearest~=item or not canBrowse(ui) then return end
  prompt.Enabled = false
  self.Nearest = nil
  inspect(ui,item)
 end)
end

function Showcase:bind(lobby,ui)
 if self.Lobby==lobby then return end
 self:destroy()
 if not lobby then return end
 self.Lobby = lobby
 local elapsed,rescan,time = 0,0,0
 self.Connection = Run.Heartbeat:Connect(function(dt)
  if not lobby.Parent then self:destroy();return end
  elapsed += dt
  local low = FX.Settings.LowEffects or FX.Settings.VFXQuality=="Low"
  if elapsed < (low and 1/15 or 1/30) then return end
  dt,elapsed = math.min(.12,elapsed),0
  time += dt
  rescan -= dt
  local displays = lobby:FindFirstChild("Showcase")
  if rescan<=0 and displays then
   rescan = .6
   -- Anchors can arrive later than the Lobby itself on a streaming client.
   for _,anchor in displays:GetChildren() do
    local kind,number = anchor.Name:match("^(%a+)(%d+)$")
    local index = tonumber(number)
    local id = exhibits[kind] and exhibits[kind][index]
    if id and not self.Items[anchor] and anchor:IsA("BasePart") then self:add(anchor,kind,index,id,ui) end
   end
  end
  local root = Player.Character and Player.Character:FindFirstChild("HumanoidRootPart")
  local allowed = root and canBrowse(ui)
  local moving = allowed and not Motion.Reduced()
  local nearest,closest = nil,promptRange
  for anchor,item in pairs(self.Items) do
   if not displays or anchor.Parent~=displays then
    if self.Nearest==item then self.Nearest=nil end
    remove(item)
    self.Items[anchor] = nil
    continue
   end
   local relative = allowed and root.Position-item.Base.Position
   local distance = relative and relative.Magnitude or math.huge
   if distance<closest and relative:Dot(item.Base.LookVector)>.1 then nearest,closest = item,distance end
   item.Distance = distance
  end
  if nearest~=self.Nearest then
   if self.Nearest then self.Nearest.Prompt.Enabled = false end
   if nearest then nearest.Prompt.Enabled = true end
   self.Nearest = nearest
  end
  for _,item in pairs(self.Items) do
   local play = moving and item.Distance<(low and 38 or 72)
   if play then animate(item,time) end
  end
 end)
end

return Showcase
