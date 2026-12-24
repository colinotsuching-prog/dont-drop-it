-- Friends can join the experience through the native Roblox picker. This
-- server's party is opt-in and lets teammates find each other between games.
local Players = game:GetService("Players")
local Social = game:GetService("SocialService")
local Gui = game:GetService("GuiService")
local Input = game:GetService("UserInputService")
local Run = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local Theme = require(script.Parent.UITheme)
local Kit = require(script.Parent.UIKit)
local make, motion, C = Theme.make, Theme.Motion, Kit.Colors
local px, scale = UDim2.fromOffset, UDim2.fromScale
local me = Players.LocalPlayer
local center = Vector2.new(.5,.5)
local Party = {}
Party.__index = Party

local function host(player)
 return player:GetAttribute("DDArenaPartyLeader")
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
 local tag = Kit.pill(self.Root,"PartyBeacon",player.DisplayName,C.Go,{AnchorPoint=center,Size=px(152,36)})
 Theme.corner(tag,18)
 local words = tag.Label
 words.TextSize, words.TextTruncate = 16, Enum.TextTruncate.AtEnd
 words.Position, words.Size = px(12,0), UDim2.new(1,-24,1,0)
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
  words.Text = (x < bx and "<  " or "") .. player.DisplayName .. (x > screen.X-bx and "  >" or "")
 end)
end

function Party:notice(text)
 if self.Layer.Visible then
  self.Note.Text = text
  self.Note.BackgroundColor3 = C.Sun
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
 self.Note.BackgroundColor3 = C.Paper
end

local function priority(self, player)
 if table.find(self.Incoming,player.UserId) then return 1 end
 if player == me then return 2 end
 if host(me) and host(player) == host(me) then return 3 end
 if table.find(self.Platform,player.UserId) then return 4 end
 if self.Friends[player] then return 5 end
 return 6
end

-- One player: portrait, name, what they are to you, then what you can do.
function Party:addRow(player,order)
 local myHost, theirHost = host(me), host(player)
 local member = myHost and myHost == theirHost
 local friend = self.Friends[player]
 local id = player.UserId
 local incoming = table.find(self.Incoming,id)
 local tint = incoming and C.Sun or member and C.Go
 local row = Kit.card(self.List,"Player_"..id,{Size=UDim2.new(1,0,0,64),LayoutOrder=order,
  BackgroundColor3=tint and tint:Lerp(C.Paper,.65) or C.Paper})
 local avatar = make("ImageLabel",{Name="Portrait",Position=px(12,10),Size=px(44,44),
  BackgroundColor3=tint or C.Sky,Image="rbxthumb://type=AvatarHeadShot&id="..id.."&w=100&h=100"},row)
 Theme.corner(avatar,22)
 Kit.outline(avatar,2)
 local status = incoming and "Party invite" or theirHost == id and "Host" or member and "In party"
  or player == me and "You" or theirHost and "In another party"
  or table.find(self.Platform,id) and "Roblox party" or friend and "Friend" or "Player"
 local actions = 0
 local function add(key, style, callback)
  local b = Kit.button(row,key.."_"..id,key,style,{TextSize=16},callback or function()
   self.Remote:FireServer(key,player)
  end)
  b.AnchorPoint, b.Size = center, px(96,44)
  b.Position = UDim2.new(1,-12-actions-48,.5,0)
  actions += 104
 end
 if player == me then
  if member then add("Leave","secondary",function() self.Remote:FireServer("Leave") end) end
 elseif incoming then
  add("Accept","primary")
  add("Decline","secondary")
 elseif table.find(self.Outgoing,id) then
  add("Cancel","secondary")
  status = "Invite sent"
 elseif member then
  add("Find","sky",function() self:find(player) end)
  if myHost == me.UserId then add("Remove","secondary") end
 elseif not theirHost and (not myHost or myHost == me.UserId) then
  add("Invite","sky")
 end
 local width = -68-12-actions
 Kit.text(row,"Display",player.DisplayName,"Number",{Position=px(68,10),Size=UDim2.new(1,width,0,24),
  TextTruncate=Enum.TextTruncate.AtEnd})
 Kit.text(row,"PlayerInfo",status.."  ·  @"..player.Name,"Small",{Position=px(68,34),Size=UDim2.new(1,width,0,20),
  TextColor3=tint and C.Ink or C.Muted,TextTruncate=Enum.TextTruncate.AtEnd})
end

function Party:render()
 if not self.Layer.Visible then return end
 local selected = Gui.SelectedObject
 local focus = selected and selected:IsDescendantOf(self.List) and selected.Name
 for _,child in ipairs(self.List:GetChildren()) do
  if child:IsA("GuiObject") then child:Destroy() end
 end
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
 self.Summary.Text = count > 0 and "YOUR PARTY" or "THIS SERVER"
 self.Count.Text = tostring(count > 0 and count or #rows)
 for i,player in ipairs(rows) do self:addRow(player,i) end
 self.RowCount = #rows
 if os.clock() >= self.Expiry then self:hint() end
 self:resize()
 if focus and isPad() then Gui.SelectedObject = self.List:FindFirstChild(focus,true) or self.Invite end
end

-- As tall as the roster needs, up to five players or the screen.
function Party:resize()
 local size = Kit.size(self.Root)
 if size.X < 1 or size.Y < 1 then return end
 local view = Kit.screen(size)
 local compact, gap = view.Compact, view.Gap
 local w = math.floor(math.min(view.W-(compact and 16 or 48),720))
 local bar, note = 48, compact and 32 or 40
 local frame = (compact and 60+12*2 or 72+16*2)+Kit.Line.Panel*3
 local wanted = frame+bar+note+gap*2+math.clamp(self.RowCount,3,5)*72+8
 local h = math.floor(math.min(view.H-(compact and 16 or 48),wanted))
 Kit.scale(self.Panel,view.Scale)
 local x,y,bw,bh = self.Sheet:layout(w,h,compact)
 if self.Emblem then self.Emblem.Size = px(compact and 32 or 48,compact and 32 or 48) end
 local invite = 208
 Kit.place(self.Invite,x+bw-invite,y,invite,bar)
 self.Summary.Position, self.Summary.Size = px(x,y), px(144,bar)
 self.CountPill.Position = px(x+148,y+bar*.5-14)
 self.List.Position = px(x-8,y+bar+gap-8)
 self.List.Size = px(bw+16,bh-bar-note-gap*2+12)
 self.Note.Position, self.Note.Size = px(x,y+bh-note), px(bw,note)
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
  BackgroundTransparency=1,SelectionGroup=true},self.Root)
 Kit.backdrop(self.Layer)
 -- The header wears the same two figures as the lobby button.
 local source = self.Root:FindFirstChild("PartyIcon",true)
 local sheet = Kit.panel(self.Layer,"Panel",{Title="FRIENDS & PARTY",Color=C.Go,OnClose=function() ui:close() end,
  Art=function(header)
   if not source then return Kit.icon(header,"Career",48) end
   local icon = source:Clone()
   icon.Rotation, icon.ZIndex, icon.Parent = 0,6,header
   self.Emblem = icon
   return icon
  end})
 self.Sheet = sheet
 local panel = sheet.Root
 self.Panel = panel
 self.Summary = Kit.text(panel,"Summary","","Heading")
 self.CountPill, self.Count = Kit.pill(panel,"Count","",C.Sun,{Size=px(44,28)})
 Theme.corner(self.CountPill,14)
 self.Count.TextSize = 16
 self.Invite = Kit.button(panel,"Friends","+  Invite friends","primary",nil,function() self:inviteFriends() end)
 self.List = Kit.list(panel,"Roster",8)
 -- Rows line up with the button above; the bar runs in the margin beside them.
 self.List:FindFirstChildOfClass("UIPadding").PaddingRight = UDim.new(0,8)
 self.Note = Kit.text(panel,"Status","","Strong",{BackgroundTransparency=0,BackgroundColor3=C.Paper,TextSize=14,
  TextXAlignment=Enum.TextXAlignment.Center,TextTruncate=Enum.TextTruncate.AtEnd})
 Kit.corner(self.Note)
 Kit.outline(self.Note,Kit.Line.Fine)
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
