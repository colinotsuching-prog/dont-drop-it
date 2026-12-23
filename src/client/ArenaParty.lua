-- Friends can join the experience through the native Roblox picker. This
-- server's party is opt-in and lets teammates find each other between games.
local Players = game:GetService("Players")
local Social = game:GetService("SocialService")
local Gui = game:GetService("GuiService")
local Input = game:GetService("UserInputService")
local Run = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local Theme = require(script.Parent.UITheme)
local make, label, motion = Theme.make, Theme.label, Theme.Motion
local px, scale, hex = UDim2.fromOffset, UDim2.fromScale, Color3.fromHex
local me = Players.LocalPlayer
local center = Vector2.new(.5,.5)
local navy, board, muted = hex("08162E"), hex("152B4B"), hex("B3CBE3")
local mint, gold, white = hex("62F0CD"), hex("FFC861"), hex("F2FAFF")
local Party = {}
Party.__index = Party

local function host(player)
 return player:GetAttribute("DDArenaPartyLeader")
end

local function action(parent, key, text, right, y, w, color, callback)
 local b = make("TextButton", {Name=key,Text=text,FontFace=Theme.Fonts.Heading,TextSize=17,
  AnchorPoint=center,Position=UDim2.new(1,-right-w/2,0,y),Size=px(w,44),BackgroundColor3=color,
  AutoButtonColor=false,TextColor3=color == board and white or navy}, parent)
 Theme.corner(b,7)
 Theme.stroke(b, white, 1, .78)
 motion.button(b)
 b.Activated:Connect(callback)
 return b
end

local function isPad()
 return Input.PreferredInput == Enum.PreferredInput.Gamepad
end

local function location(player)
 local part = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
 return part and part.Position
end

-- Temporary, local compass marker. Never point into other matches or move
-- either avatar. Screen coordinates include the same top inset as the HUD.
function Party:find(player)
 local function position()
  if not host(me) or host(me) ~= host(player) or player.Parent ~= Players then return end
  local here, there = location(me), location(player)
  if here and there and (here-there).Magnitude < 250 then return there end
  return nil
 end
 if not position() then self:notice("Teammate unavailable in the lobby.");return end
 self.UI:close()
 local tag = label(self.Root, "PartyBeacon", player.DisplayName, UDim2.new(),px(144,30),16,mint)
 tag.BackgroundColor3, tag.BackgroundTransparency, tag.AnchorPoint = navy, .06, center
 tag.TextXAlignment, tag.TextTruncate = Enum.TextXAlignment.Center, Enum.TextTruncate.AtEnd
 Theme.corner(tag,6)
 Theme.stroke(tag,mint,1.5,0)
 local finish = os.clock()+10
 local connection
 connection = Run.RenderStepped:Connect(function()
  local dest = position()
  if not dest or os.clock() >= finish or self.UI.Panel or self.UI.State.InMatch or self.UI.CourtActive then
   connection:Disconnect()
   tag:Destroy()
   return
  end
  local screen = self.Root.AbsoluteSize
  local cam = workspace.CurrentCamera
  local p = cam:WorldToScreenPoint(dest + Vector3.new(0,6,0))
  local x, y = p.X, p.Y
  if p.Z <= 0 then
   x = cam.CFrame:PointToObjectSpace(dest).X < 0 and 0 or screen.X
   y = screen.Y*.5
  end
  local bx, by = math.min(84,screen.X*.5), math.min(54,screen.Y*.3)
  tag.Position = px(math.clamp(x,bx,screen.X-bx),math.clamp(y,by,screen.Y-2*by))
  tag.Text = (x < bx and "<  " or "") .. player.DisplayName .. (x > screen.X-bx and "  >" or "")
 end)
end

function Party:notice(text)
 if self.Layer.Visible then
  self.Note.Text = text
  self.Note.TextColor3 = gold
  self.Expiry = os.clock()+3
  task.delay(3,function()
   if os.clock() >= self.Expiry then self:hint() end
  end)
 elseif not self.UI.State.InMatch and not self.UI.CourtActive and not self.UI.Panel then
  self.UI:toast(text,"blue")
 end
end

function Party:hint()
 self.Note.Text = host(me) and "Meet at a match pad to play together."
  or self.RowCount == 1 and "Bring a friend here, then invite them to your party."
  or "Invite a player here to start a party."
 self.Note.TextColor3 = muted
end

local function priority(self, player)
 if table.find(self.Incoming,player.UserId) then return 1 end
 if player == me then return 2 end
 if host(me) and host(player) == host(me) then return 3 end
 if table.find(self.Platform,player.UserId) then return 4 end
 if self.Friends[player] then return 5 end
 return 6
end

function Party:addRow(player,y)
 local myHost, theirHost = host(me), host(player)
 local member = myHost and myHost == theirHost
 local friend = self.Friends[player]
 local id = player.UserId
 local incoming = table.find(self.Incoming,id)
 local row = make("Frame",{Name="Player_"..id,Position=px(0,y),Size=UDim2.new(1,-8,0,66),
  BackgroundColor3=member and hex("123D46") or board},self.List)
 Theme.corner(row,7)
 local avatar = make("ImageLabel",{Name="Portrait",Position=px(10,9),Size=px(48,48),
  BackgroundColor3=navy,Image="rbxthumb://type=AvatarHeadShot&id="..id.."&w=100&h=100"},row)
 Theme.corner(avatar,24)
 Theme.stroke(avatar,incoming and gold or member and mint or muted,1.5,.26)
 local status = incoming and "Party invite" or theirHost == id and "Host" or member and "In party"
  or player == me and "You" or theirHost and "In another party"
  or table.find(self.Platform,id) and "Roblox party" or friend and "Friend" or "Player"
 local actions = 0
 local function add(key, text, color, callback)
  local b = action(row,key,text,10+actions,33,88,color,callback or function()
   self.Remote:FireServer(key,player)
  end)
  b.Name = key.."_"..id
  actions += 96
 end
 if player == me then
  if member then add("Leave","Leave",board,function() self.Remote:FireServer("Leave") end) end
 elseif incoming then
  add("Accept","Accept",mint)
  add("Decline","Decline",board)
 elseif table.find(self.Outgoing,id) then
  add("Cancel","Cancel",board)
  status = "Invite sent"
 elseif member then
  add("Find","Find",mint,function() self:find(player) end)
  if myHost == me.UserId then add("Remove","Remove",board) end
 elseif not theirHost and (not myHost or myHost == me.UserId) then
  add("Invite","Invite",mint)
 end
 local nameWidth = UDim2.new(1,-82-actions,0,24)
 local name = label(row,"Display",player.DisplayName,px(70,10),nameWidth,19,white)
 name.TextTruncate = Enum.TextTruncate.AtEnd
 local info = label(row,"PlayerInfo",status.."   ·   @"..player.Name,px(70,33),nameWidth,14,
  incoming and gold or member and mint or muted)
 info.TextTruncate = Enum.TextTruncate.AtEnd
end

function Party:render()
 if not self.Layer.Visible then return end
 local selected = Gui.SelectedObject
 local focus = selected and selected:IsDescendantOf(self.List) and selected.Name
 self.List:ClearAllChildren()
 local rows = {}
 local count = 0
 for _,player in ipairs(Players:GetPlayers()) do
  if player == me or not table.find(self.Blocked,player.UserId) then
   table.insert(rows,player)
   if host(me) and host(player) == host(me) then count += 1 end
  end
 end
 table.sort(rows,function(a,b)
  local x,y = priority(self,a),priority(self,b)
  if x == y then return a.Name < b.Name end
  return x < y
 end)
 self.Summary.Text = count > 0 and ("YOUR PARTY   /   "..count) or "THIS SERVER   /   "..#rows
 for i,player in ipairs(rows) do self:addRow(player,(i-1)*72) end
 self.List.CanvasSize = px(0,#rows*72)
 self.RowCount = #rows
 if os.clock() >= self.Expiry then self:hint() end
 self:resize()
 if focus and isPad() then Gui.SelectedObject = self.List:FindFirstChild(focus,true) or self.Invite end
end

function Party:resize()
 local view = self.Root.AbsoluteSize
 local factor = math.clamp((view.X-20)/428,.5,math.clamp((view.Y-18)/240,.5,1.22))
 local w = math.min(568,math.floor((view.X-20)/factor))
 local h = math.min(176+math.min(self.RowCount,5)*72,math.floor((view.Y-18)/factor))
 self.Scale.Scale = factor
 self.Panel.Size = px(math.max(408,w),math.max(230,h))
end

function Party:updateBlocked()
 local ok, blocked = pcall(function() return StarterGui:GetCore("GetBlockedUserIds") end)
 if ok and type(blocked) == "table" then self.Blocked = blocked end
end

function Party:show()
 self.Expiry = 0
 self:updateBlocked()
 self.Layer.Visible = true
 self.List.CanvasPosition = Vector2.zero
 self:render()
 motion.pop(self.Panel,scale(.5,.5))
 if isPad() then Gui.SelectedObject = self.Invite end
 self.Remote:FireServer("Sync")
end

function Party:hide()
 self.Layer.Visible = false
end

function Party:inviteFriends()
 if self.Busy then return end
 self.Busy = true
 local ok, allowed = pcall(function() return Social:CanSendGameInviteAsync(me) end)
 if self.Layer.Visible then
  if not ok or not allowed then
   self:notice("Roblox invites are unavailable here.")
  elseif not pcall(function() Social:PromptGameInvite(me) end) then
   self:notice("Couldn't open Roblox invites. Try again.")
  end
 end
 self.Busy = false
end

function Party.new(ui)
 local self = setmetatable({UI=ui,Root=ui.Gui.Root,Incoming={},Outgoing={},Platform={},Blocked={},
  Friends={},RowCount=1,Expiry=0},Party)
 self.Remote = game.ReplicatedStorage.DontDrop:WaitForChild("ArenaParty")
 self.Layer = make("Frame",{Name="ArenaParty",Visible=false,Active=true,ZIndex=16,Size=scale(1,1),
  BackgroundColor3=navy,BackgroundTransparency=.4,SelectionGroup=true},self.Root)
 local panel = make("Frame",{Name="Panel",AnchorPoint=center,Position=scale(.5,.5),BackgroundColor3=navy},self.Layer)
 self.Panel = panel
 self.Scale = make("UIScale",{},panel)
 Theme.corner(panel,12)
 Theme.stroke(panel,hex("559EC7"),1.6,.1)
 local stripe = make("Frame",{Name="Stripe",Position=px(20,0),Size=px(124,4),BackgroundColor3=mint},panel)
 make("UIGradient",{Color=ColorSequence.new(mint,hex("47B3FA"))},stripe)
 local emblem = self.Root:FindFirstChild("PartyIcon",true)
 if emblem then
  local icon = emblem:Clone()
  icon.Size,icon.Position,icon.Parent = px(45,45),px(40,33),panel
 end
 label(panel,"Heading","Friends & party",px(emblem and 72 or 20,8),UDim2.new(1,-140,0,50),28,white)
 action(panel,"Close","×",14,33,44,board,function() ui:close() end).TextSize = 30
 self.Summary = label(panel,"Summary","",px(20,67),px(198,44),16,gold)
 self.Invite = action(panel,"Friends","+  Invite friends",18,89,166,mint,function() self:inviteFriends() end)
 self.List = make("ScrollingFrame",{Name="Roster",Position=px(16,124),Size=UDim2.new(1,-26,1,-166),
  BackgroundTransparency=1,ScrollBarThickness=4,ScrollBarImageColor3=mint,CanvasSize=UDim2.new(),
  ScrollingDirection=Enum.ScrollingDirection.Y},panel)
 self.Note = label(panel,"Status","",UDim2.new(0,20,1,-40),UDim2.new(1,-40,0,36),15,muted)
 self.Note.TextWrapped = true
 self.Root:GetPropertyChangedSignal("AbsoluteSize"):Connect(function() if self.Layer.Visible then self:resize() end end)
 self.Remote.OnClientEvent:Connect(function(incoming,outgoing,platform,message)
  local previous = self.Incoming
  self.Incoming,self.Outgoing,self.Platform = {},outgoing,platform
  if #incoming > 0 then self:updateBlocked() end
  for _,id in ipairs(incoming) do
   if not table.find(self.Blocked,id) then
    table.insert(self.Incoming,id)
    local player = Players:GetPlayerByUserId(id)
    if player and not table.find(previous,id) then message = "@" .. player.Name .. " invited you to a party." end
   end
  end
  self.Root:SetAttribute("PartyInvites",#self.Incoming)
  self:render()
  if message then self:notice(message) end
 end)
 local function watch(peer)
  peer:GetAttributeChangedSignal("DDArenaPartyLeader"):Connect(function() self:render() end)
  self:render()
  if peer ~= me and peer.UserId > 0 then
   task.spawn(function()
    local success, connected = pcall(function() return me:IsFriendsWithAsync(peer.UserId) end)
    if success and connected and peer.Parent == Players then
     self.Friends[peer] = true
     self:render()
    end
   end)
  end
 end
 Players.PlayerAdded:Connect(watch)
 Players.PlayerRemoving:Connect(function(peer)
  self.Friends[peer] = nil
  task.defer(function() self:render() end)
 end)
 for _,peer in ipairs(Players:GetPlayers()) do watch(peer) end
 self.Remote:FireServer("Sync")
 return self
end

return Party
