-- Lobby-only plates live outside the avatar so character clones never inherit
-- a nameplate. The server remains the source of both rank and winter flair.
local Players = game:GetService("Players")
local Run = game:GetService("RunService")
local Theme = require(script.Parent.UITheme)
local make, px, hex = Theme.make, UDim2.fromOffset, Color3.fromHex
local me = Players.LocalPlayer
local center = Vector2.new(.5,.5)
local ink, white = hex("08172E"), hex("FAFDFF")
local mint, aqua, gold = hex("62F0CD"), hex("74CCFF"), hex("FFCA50")
local none = Enum.HumanoidDisplayDistanceType.None
local Names = {}

-- Draw the medal without depending on platform emoji or a thumbnail request.
local function snowflake(row)
 local disc = make("Frame",{Name="WinterMedal",BackgroundColor3=ink,LayoutOrder=3,Size=px(24,24)},row)
 Theme.corner(disc,12)
 Theme.stroke(disc,gold,1,0)
 for a = 0,300,60 do
  local arm = make("Frame",{Name="Branch",Size=px(20,20),Position=UDim2.fromScale(.5,.5),
   AnchorPoint=center,Rotation=a,BackgroundTransparency=1},disc)
  make("Frame",{Name="Ice",Position=px(9,1),Size=px(2,10),BackgroundColor3=gold},arm)
  for _,side in ipairs({-1,1}) do
   make("Frame",{Name="Tip",Position=px(10+side*1.5,3.5),AnchorPoint=center,
    Size=px(2,5),Rotation=side*46,BackgroundColor3=white},arm)
  end
 end
 return disc
end

local function newPlate(folder,player,head,humanoid)
 local gui = make("BillboardGui",{Name="Player_"..player.UserId,Adornee=head,
  AlwaysOnTop=false,LightInfluence=0,MaxDistance=76,Size=px(380,42),
  StudsOffsetWorldSpace=Vector3.new(0,1.85,0)},folder)
 local row = make("Frame",{Name="Line",BackgroundTransparency=1,AnchorPoint=center,
  Position=UDim2.fromScale(.5,.5),Size=px(324,32)},gui)
 local zoom = make("UIScale",{},row)
 make("UIListLayout",{FillDirection=Enum.FillDirection.Horizontal,SortOrder=Enum.SortOrder.LayoutOrder,
  HorizontalAlignment=Enum.HorizontalAlignment.Center,VerticalAlignment=Enum.VerticalAlignment.Center,
  Padding=UDim.new(0,6)},row)
 local level = Theme.label(row,"Level","",UDim2.new(),px(0,21),14,ink)
 level.LayoutOrder = 1
 level.AutomaticSize = Enum.AutomaticSize.X
 level.TextXAlignment = Enum.TextXAlignment.Center
 level.BackgroundTransparency = 0
 make("UIPadding",{PaddingLeft=UDim.new(0,6),PaddingRight=UDim.new(0,6)},level)
 Theme.corner(level,5)
 Theme.stroke(level,ink,2,0)
 make("UIGradient",{Color=ColorSequence.new(white,hex("CADFF2")),Rotation=90},level)
 local name = Theme.label(row,"Username","@"..player.Name,UDim2.new(),px(0,26),18,white)
 name.AutomaticSize = Enum.AutomaticSize.X
 name.LayoutOrder = 2
 Theme.Lettering.outline(name,.118,ink)
 local entry = {Gui=gui,Row=row,Zoom=zoom,Level=level,Humanoid=humanoid,Original=humanoid.DisplayDistanceType}
 humanoid.DisplayDistanceType = none
 return entry
end

local function remove(plates,player)
 local plate = plates[player]
 if not plate then return end
 if plate.Humanoid.Parent and plate.Humanoid.DisplayDistanceType == none then
  plate.Humanoid.DisplayDistanceType = plate.Original
 end
 plate.Gui:Destroy()
 plates[player] = nil
end

function Names.start(ui)
 local folder = make("Folder",{Name="ArenaNameplates"},workspace)
 local plates = {}
 local function clear()
  for player in pairs(plates) do remove(plates,player) end
 end
 local leaving = Players.PlayerRemoving:Connect(function(player) remove(plates,player) end)
 local elapsed = 0
 -- BillboardGui follows the actual head every frame. Only recheck roster,
 -- distance and attributes here, including streamed-in or replaced characters.
 local step = Run.Heartbeat:Connect(function(dt)
  elapsed += dt
  if elapsed < .12 then return end
  elapsed = 0
  local world = workspace:FindFirstChild("DontDropWorld")
  local lobby = world and world:FindFirstChild("Lobby")
  local spawn = lobby and lobby:FindFirstChild("LobbySpawn")
  local camera = workspace.CurrentCamera
  if not spawn or not camera or ui.State.InMatch or ui.CourtActive or me:GetAttribute("DDTraining") then
   clear()
   return
  end
  local beacon = ui.Gui.Root:FindFirstChild("PartyBeacon")
  local group = me:GetAttribute("DDArenaPartyLeader")
  local factor = math.clamp(camera.ViewportSize.Y/880,.79,1.12)
  -- Let the walk-on instructions win when two billboards would overlap.
  local pad = lobby:FindFirstChild("FreeForAllPad")
  local deck = pad and pad:FindFirstChild("Deck")
  local sign = deck and deck:FindFirstChild("Queue")
  local signPos, halfW, halfH
  if sign and sign.Enabled then
   local point = deck.Position + sign.StudsOffsetWorldSpace
   local v, shown = camera:WorldToViewportPoint(point)
   if shown and v.Z < sign.MaxDistance then
    local scale = camera.ViewportSize.Y / (2 * v.Z * math.tan(math.rad(camera.FieldOfView * .5)))
    signPos,halfW,halfH = v,sign.Size.X.Scale*scale*.5,sign.Size.Y.Scale*scale*.5
   end
  end
  for _,player in ipairs(Players:GetPlayers()) do
   local character = player.Character
   local head = character and character:FindFirstChild("Head")
   local human = character and character:FindFirstChildOfClass("Humanoid")
   if not head or not human or human.Health <= 0 or player:GetAttribute("DDTraining")
    or (head.Position-spawn.Position).Magnitude > 200 then
    remove(plates,player)
    continue
   end
   local tag = plates[player]
   if not tag or tag.Gui.Adornee ~= head or tag.Humanoid ~= human then
    remove(plates,player)
    tag = newPlate(folder,player,head,human)
    plates[player] = tag
   end
   local distance = (head.Position-camera.CFrame.Position).Magnitude
   local visible = not ui.Panel and not ui.Results.Visible and distance > 3 and distance < 76
   if visible and beacon then
    local at = camera:WorldToScreenPoint(head.Position+tag.Gui.StudsOffsetWorldSpace)
    if math.abs(at.X-beacon.Position.X.Offset)<178 and math.abs(at.Y-beacon.Position.Y.Offset)<36 then visible=false end
   end
   if visible and signPos then
    local v = camera:WorldToViewportPoint(head.Position+tag.Gui.StudsOffsetWorldSpace)
    if math.abs(v.X-signPos.X)<halfW+90*factor and math.abs(v.Y-signPos.Y)<halfH+16*factor then
     visible=false
    end
   end
   tag.Gui.Enabled = visible
   if not visible then continue end
   local level = player:GetAttribute("DDLevel")
   tag.Level.Visible = level ~= nil
   tag.Level.Text = "LV "..tostring(level or 1)
   local party = group and player:GetAttribute("DDArenaPartyLeader") == group
   tag.Level.BackgroundColor3 = (player == me or party) and mint or aqua
   tag.Zoom.Scale = math.round(20*factor*math.clamp(1.13-distance*.006,.76,1))/20
   local earned = (tonumber(player:GetAttribute("DDWinterBest")) or 0) > 0
   if earned and not tag.Medal then tag.Medal = snowflake(tag.Row) end
   if tag.Medal then tag.Medal.Visible = earned end
  end
 end)
 ui.Gui.Destroying:Once(function()
  step:Disconnect()
  leaving:Disconnect()
  clear()
  folder:Destroy()
 end)
end

return Names
