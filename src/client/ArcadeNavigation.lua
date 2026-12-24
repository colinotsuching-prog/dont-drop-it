-- Lobby HUD. PLAY is the one large action, everything else is an equal tile
-- or a matching card on the same grid. Behaviour lives in UI.lua.
local UIS=game:GetService("UserInputService")
local Run=game:GetService("RunService")
local Theme=require(script.Parent.UITheme)
local Kit=require(script.Parent.UIKit)
local Nav={};Nav.__index=Nav
local px,rel=UDim2.fromOffset,UDim2.fromScale
local make,C=Theme.make,Kit.Colors
local middle=Vector2.new(.5,.5)
-- Short captions keep 14 px type on narrow tiles.
local buttons={
 {id="Inventory",short="Items"},
 {id="Abilities",short="Skills"},
 {id="Styles"},
 {id="Shop"},
 {id="Career",tiny="Stats"},
 {id="Leaderboard",label="Rankings",short="Ranks"},
 {id="Friends",target="Party",tiny="Party"},
 {id="Settings",tiny="Setup"},
}

-- Two player figures. No thumbnail fetch or dependency on avatar permissions.
local function friendsIcon(parent)
 local pair=Kit.clear(parent,"PartyIcon",{Size=px(48,48),AnchorPoint=middle})
 local function player(x,y,size,color)
  local body=Kit.clear(pair,"Member",{Size=rel(size,size),Position=rel(x,y)})
  local bust=Kit.box(body,"Jersey",{Position=rel(0,.58),Size=rel(1,.42),BackgroundColor3=color})
  Theme.corner(bust).CornerRadius=UDim.new(.42,0)
  Kit.outline(bust,2)
  local head=Kit.box(body,"Head",{Position=rel(.17,0),Size=rel(.66,.66),BackgroundColor3=color:Lerp(C.Paper,.28),ZIndex=bust.ZIndex+1})
  Theme.corner(head).CornerRadius=UDim.new(.36,0)
  Kit.outline(head,2)
  for _,u in {.27,.59} do
   Theme.corner(Kit.box(head,"Eye",{Position=rel(u,.38),Size=rel(.14,.26),BackgroundColor3=C.Ink})).CornerRadius=UDim.new(.5,0)
  end
 end
 player(.4,.06,.56,C.Sky)
 player(.04,.2,.74,C.Go)
 return pair
end

local function invitationBadge(button,root)
 local disk,count=Kit.pill(button,"PartyInvites","",C.Red,{Size=px(24,24),AnchorPoint=middle,Position=UDim2.new(1,-8,0,8),ZIndex=12})
 Kit.voice(count,"Button",14)
 local function update()
  local n=tonumber(root:GetAttribute("PartyInvites")) or 0
  disk.Visible=n>0
  count.Text=n>9 and "9+" or tostring(n)
 end
 root:GetAttributeChangedSignal("PartyInvites"):Connect(update)
 update()
end

-- Older controls were built with a soft drop shadow beside them. The outline
-- replaces it, so keep the instance and stop drawing it.
local function flat(object)
 local shadow=object.Parent and object.Parent:FindFirstChild(object.Name.."Shadow")
 if shadow then shadow.BackgroundTransparency=1 end
end
local function chip(object,color)
 object:SetAttribute("SkyStyle","kit")
 local gloss=object:FindFirstChild("Gloss")
 if gloss then gloss.Visible=false end
 local wash=object:FindFirstChildOfClass("UIGradient")
 if wash then wash:Destroy() end
 object.BackgroundColor3=color or C.Paper
 object.BackgroundTransparency=0
 Kit.corner(object)
 Kit.outline(object)
 flat(object)
 if object:IsA("GuiButton") then Kit.focus(object) end
end

local function lockChip(button)
 chip(button)
 local icon=Kit.clear(button,"Padlock",{AnchorPoint=middle,Position=UDim2.new(0,24,.5,0),Size=px(18,22)})
 local hook=Kit.clear(icon,"Shackle",{Position=rel(.18,0),Size=rel(.64,.7)})
 Theme.corner(hook).CornerRadius=UDim.new(.5,0)
 Kit.outline(hook,3)
 local case=Kit.box(icon,"Case",{Position=rel(0,.4),Size=rel(1,.6),BackgroundColor3=C.Sun})
 Theme.corner(case,4)
 Kit.outline(case,2)
 Kit.text(button,"State","","Number",{TextSize=16,Position=px(40,0),Size=UDim2.new(1,-48,1,0)})
end
function Nav:setLock(enabled)
 local button=self.UI.ShiftLockToggle
 button.Text=""
 if self.LockOn==enabled then return end
 self.LockOn=enabled
 button.State.Text=enabled and "Lock: On" or "Lock: Off"
 button.BackgroundColor3=enabled and C.Go or C.Paper
end

-- The balloon tied to the main button is the lobby's signature.
local function playButton(parent,ui)
 local play=Kit.button(parent,"FindMatch","PLAY","primary",{TextSize=Kit.Type.Display},function()ui:open("FindMatch")end)
 play.SelectionOrder=-1
 local tether=Kit.clear(play,"Tether",{Size=px(48,96),AnchorPoint=Vector2.new(.5,1),Position=px(28,8),ZIndex=1})
 local balloon=Kit.balloon(tether,"Balloon",56,{String=true,Position=px(24,34)})
 balloon.Rotation=-6
 Kit.float(balloon,4,1.7)
 return play,tether
end

local function tile(parent,row,i,ui)
 local button=Kit.card(parent,row.id,{LayoutOrder=i,SelectionOrder=i},true)
 button.Activated:Connect(function() ui:open(row.target or row.id) end)
 local icon
 if row.id=="Friends" then
  icon=friendsIcon(button)
  invitationBadge(button,ui.Gui.Root)
 else
  icon=Kit.icon(button,row.id,48)
 end
 Theme.Motion.art(button,icon,nil,i%2==0 and 5 or -5)
 Kit.text(button,"NavLabel",row.label or row.id,"Number",{TextXAlignment=Enum.TextXAlignment.Center,ZIndex=icon.ZIndex+2})
 return button,icon
end

function Nav.new(ui)
 local self=setmetatable({UI=ui,Buttons={},Icons={}},Nav)
 self.Root=make("Frame",{Name="Navigation",AnchorPoint=Vector2.new(.5,1),BackgroundTransparency=1},ui.Gui.Root)
 lockChip(ui.ShiftLockToggle)
 self:setLock(false)
 self.Play,self.Tether=playButton(self.Root,ui)
 self.Base=Kit.clear(self.Root,"Dock")
 for i,row in ipairs(buttons) do
  self.Buttons[i],self.Icons[i]=tile(self.Base,row,i,ui)
 end
 return self
end

-- The effects lab is a developer tool. VFXLab only builds it in Studio; the
-- second check keeps it away from players if that ever changes.
function Nav:attachLab(button)
 if not Run:IsStudio() then button:Destroy();return end
 self.LabButton=button
 button:SetAttribute("SkyStyle","kit")
 local rim=button:FindFirstChild("LetterOutline")
 if rim then rim.Enabled=false end
 flat(button)
 button.BackgroundColor3=C.Ink
 button.BackgroundTransparency=.4
 button.TextColor3=C.Paper
 button.TextSize=14
 Kit.corner(button,8)
 self:resize()
end

-- Coins, level, daily tasks and the event are owned by CoinCounter, CareerView
-- and ArenaFeed, which keep writing text and fills. Only the look changes here.
local function dressCoins(counter)
 chip(counter.Top)
 Kit.amount(counter.Amount,20,14)
 -- CoinCounter still sets a limit on resize; the kit decides the size now.
 counter.AmountLimit=Instance.new("UITextSizeConstraint")
 Kit.fit(counter.Coin,"Coin")
end
local function dressLevel(career)
 local level=career.Level.Parent
 chip(level)
 local old=level:FindFirstChild("Nav_TrophyIcon")
 if old then old.Visible=false end
 Kit.icon(level,"Trophy",32,{Position=UDim2.new(0,24,.5,0)})
 Kit.voice(career.Level,"Number",16)
 Kit.voice(career.XP,"Small")
 Kit.dressMeter(career.Fill.Parent,career.Fill,C.Teal)
 career.Level.Position,career.Level.Size=px(48,8),px(64,16)
 career.XP.Position,career.XP.Size=px(108,8),px(80,16)
 career.Fill.Parent.Position,career.Fill.Parent.Size=px(48,28),px(140,8)
 local ready=career.Rewards
 Kit.voice(ready,"Button",14)
 ready.BackgroundColor3=C.Go
 ready.AnchorPoint=middle
 ready.Position,ready.Size=px(4,4),px(32,24)
 Theme.corner(ready,12)
 Kit.outline(ready,2)
end
local function dressDaily(career)
 local daily=career.Daily
 chip(daily)
 career.DailyAnchor.AnchorPoint=Vector2.zero
 local page=daily.Calendar
 page.BackgroundTransparency=0
 page.BackgroundColor3=C.Paper
 page.Rotation=0
 page.AnchorPoint=middle
 page.Position,page.Size=px(28,28),px(28,28)
 Theme.corner(page,6)
 Kit.outline(page,2)
 for _,mark in page:GetChildren() do if mark:IsA("GuiObject") then mark.Visible=false end end
 Theme.corner(Kit.box(page,"Band",{Position=px(2,2),Size=px(24,8),BackgroundColor3=C.Red}),4)
 Kit.mark(page,"Check",14,{Position=px(14,18)},C.Go)
 Kit.voice(daily.Heading,"Heading",18)
 local status=career.Status
 Kit.voice(status,"Number",14)
 status.TextXAlignment=Enum.TextXAlignment.Center
 status.BackgroundTransparency=0
 Theme.corner(status,12)
 Kit.outline(status,2)
 local function tint()
  local claim=status.Text:find("CLAIM")~=nil
  status.BackgroundColor3=claim and C.Go or C.Mist
  local wide=claim and 80 or 48
  status.Position,status.Size=UDim2.new(1,-12-wide,0,16),px(wide,24)
  daily.Heading.Size=px(240-52-12-wide-4,20)
 end
 status:GetPropertyChangedSignal("Text"):Connect(tint)
 tint()
 for i,row in ipairs(career.Rows) do
  local y=48+(i-1)*36
  local track=row.Fill.Parent
  for _,name in career.TaskRows:GetChildren() do
   if name:IsA("TextLabel") and name.Name.."Progress"==row.Value.Name then
    Kit.voice(name,"Strong",14)
    name.Position,name.Size=px(12,y),px(140,16)
   end
  end
  Kit.voice(row.Value,"Number",14)
  row.Value.Size=px(64,16)
  Kit.voice(row.Check,"Number",16,C.Teal)
  row.Check.Position,row.Check.Size=px(212,y),px(16,16)
  local function align() row.Value.Position=px(row.Check.Visible and 140 or 164,y) end
  row.Check:GetPropertyChangedSignal("Visible"):Connect(align)
  align()
  track.Position,track.Size=px(12,y+20),px(216,8)
  Kit.dressMeter(track,row.Fill,C.Go)
 end
end
local function dressEvent(feed)
 local card=feed.Title.Parent
 chip(card)
 local flake=card:FindFirstChild("Crystal")
 if flake then
  flake.Position,flake.Size=px(28,28),px(32,32)
  for _,ray in flake:GetDescendants() do
   if ray:IsA("Frame") and ray.BackgroundTransparency<1 then ray.BackgroundColor3=C.Sky end
  end
 end
 Kit.voice(feed.Title,"Heading",18)
 Kit.voice(feed.Sub,"Small")
 if card:FindFirstChild("Open") then card.Open.Visible=false end
 Kit.mark(card,"Chevron",20,{Position=UDim2.new(1,-22,.5,0)},C.Sun)
 Kit.voice(feed.Reset,"Small")
end
local function dressSearch(status)
 chip(status)
 local open,leave=status.Open,status.Leave
 for _,b in {open,leave} do
  flat(b)
  b:SetAttribute("SkyStyle","kit")
  local rim=b:FindFirstChild("LetterOutline")
  if rim then rim.Enabled=false end
 end
 open.BackgroundTransparency=1
 open:FindFirstChildOfClass("UIStroke").Enabled=false
 Kit.voice(open,"Number",16)
 Kit.focus(open)
 leave.Text=""
 leave.BackgroundColor3=C.Red
 Kit.corner(leave)
 Kit.outline(leave)
 Kit.focus(leave)
 Kit.mark(leave,"Close",20)
end
-- Lobby notices come up from the bottom. Keep them above PLAY at every scale.
local function liftToast(self,toast)
 local function lift()
  local rest=self.Clearance
  if not (rest and self.Root.Visible) or self.UI.Panel then return end
  local at=toast.Position
  if toast.AnchorPoint.Y==1 and at.Y.Offset>-rest then
   toast.Position=UDim2.new(at.X.Scale,at.X.Offset,1,-rest)
  end
 end
 toast:GetPropertyChangedSignal("Position"):Connect(lift)
end
function Nav:dress()
 local ui=self.UI
 self.Dressed=self.Dressed or {}
 local function once(key,source,fn)
  if source and not self.Dressed[key] then self.Dressed[key]=true;fn(source) end
 end
 once("Coins",ui.Currency,dressCoins)
 once("Search",ui.SearchStatus,dressSearch)
 once("Level",ui.Career,dressLevel)
 once("Daily",ui.Career,dressDaily)
 once("Event",ui.Arena,dressEvent)
 once("Toast",ui.Toast,function(toast) liftToast(self,toast) end)
end

function Nav:refresh(lobby)
 local ui=self.UI
 local playing=ui.State.Phase=="Playing" or ui.State.Phase=="Preparation"
 if lobby~=nil then self.Root.Visible=lobby end
 if ui.SearchStatus then ui.SearchStatus.Open.NextSelectionDown=self.Root.Visible and self.Buttons[self.Middle or 4] or nil end
 local action=ui.QueueMode~=nil and ui.SearchStatus and ui.SearchStatus.Open or self.Play
 if self.Primary~=action then
  self.Primary=action
  self.Play.Visible=action==self.Play
  self:link()
 end
 local w=Kit.size(ui.Gui.Root).X
 ui.Top.Visible=not ui.CourtActive and not ui.Panel and not ui.Results.Visible and ui.State.Phase~="Results" and (not playing or w>=670)
 if self.TopLeft then ui.ShiftLockToggle.Position=px(self.TopLeft.X,self.TopLeft.Y) end
end

-- Controller focus follows the grid, whichever number of columns it has.
function Nav:link()
 local columns=self.Columns or #buttons
 for i,b in ipairs(self.Buttons) do
  local column=(i-1)%columns
  b.NextSelectionLeft=column>0 and self.Buttons[i-1] or nil
  b.NextSelectionRight=column<columns-1 and self.Buttons[i+1] or nil
  b.NextSelectionUp=i>columns and self.Buttons[i-columns] or self.Primary
  b.NextSelectionDown=self.Buttons[i+columns]
 end
 self.Middle=math.ceil(columns*.5)
 self.Play.NextSelectionDown=self.Buttons[self.Middle]
end

-- Left column: lock, daily tasks, event. Right column: coins, level. Both use
-- one margin and an 8 px gap.
function Nav:resizeCards(view)
 local ui,s,margin=self.UI,view.Scale,view.Margin
 local small=view.Compact
 local topH=small and 44 or 48
 local left,top=margin*s,margin*s
 local chipW=small and 148 or 200
 local coins=ui.Currency
 Kit.scale(coins.Top,s)
 coins.Top.Size=px(chipW,topH)
 coins.Top.Position=UDim2.new(1,-left,0,top)
 coins.Coin.AnchorPoint=middle
 coins.Coin.Position,coins.Coin.Size=px(24,topH*.5),px(32,32)
 coins.Amount.Position,coins.Amount.Size=px(44,0),UDim2.new(1,-56,1,0)
 local below=top+(topH+8)*s
 local career,feed=ui.Career,ui.Arena
 if career then
  career.LevelScale.Scale=s
  -- The level chip always matches the coin chip. The narrow one drops the
  -- XP numbers; the bar and the level screen still show them.
  career.LevelAnchor.Size=px(chipW,topH)
  career.XP.Visible=not small
  career.Fill.Parent.Size=px(chipW-60,8)
  career.LevelAnchor.Position=UDim2.new(1,-left,0,below)
  local short=small
  -- A portrait phone has no room for both columns side by side.
  if small and view.Portrait then below+=(topH+8)*s end
  -- A very short phone moves the event up beside the lock.
  local beside=small and not view.Portrait and view.H<330
  if beside then below+=12*s end
  local height=short and 56 or 176
  career.DailyScale.Scale=s
  career.DailyAnchor.Size=px(240,height)
  career.DailyAnchor.Position=px(left,below)
  career.TaskRows.Visible=not short
  local reset=career.Daily:FindFirstChild("Reset")
  career.Daily.Heading.Position=px(52,short and 8 or 18)
  if reset then
   reset.Position,reset.Size=short and px(52,30) or px(12,152),px(160,16)
  end
  if feed then
   feed.EventScale.Scale=s
   feed.Event.Size=px(240,56)
   feed.Event.Position=beside and px(left+116*s,top) or px(left,below+(height+8)*s)
   feed.Title.Position,feed.Title.Size=px(52,8),px(144,20)
   feed.Sub.Position,feed.Sub.Size=px(52,30),px(144,16)
  end
 end
 return chipW*s
end

function Nav:resize()
 local ui=self.UI
 local size=Kit.size(ui.Gui.Root)
 local w,h=size.X,size.Y
 if w<1 or h<1 then return end
 local view=Kit.screen(size)
 local compact=view.Compact
 local s=view.Scale
 self:dress()
 ui.Currency:resize(size)
 local coinWidth=self:resizeCards(view)
 local leftMargin=view.Margin*s
 local topH=compact and 44 or 48
 local lockWidth=(compact and 108 or 120)*s
 self.TopLeft=Vector2.new(leftMargin,leftMargin)
 Kit.scale(ui.ShiftLockToggle,s)
 ui.ShiftLockToggle.Size=px(lockWidth/s,topH)

 -- Keep the tiles between the touch movement controls.
 local portrait=view.Portrait
 local touch=UIS.TouchEnabled
 local columns=portrait and compact and 4 or #buttons
 local rows=#buttons/columns
 local inset=compact and 12 or 24
 if touch and portrait then inset=math.clamp(h*.21,112,184) end
 local reserve=touch and not portrait and math.min(.34*w,290) or view.Margin*2
 local gap=Kit.Space.S
 local tileW=math.clamp(math.floor((view.W-reserve/s-gap*(columns-1))/columns),44,84)
 local tileH=compact and 64 or 80
 local iconSize=compact and 32 or 48
 local rowGap=compact and 8 or 16
 local playW,playH=compact and 176 or 264,compact and 52 or 72
 local width=tileW*columns+gap*(columns-1)
 local dock=tileH*rows+gap*(rows-1)
 Kit.scale(self.Root,s)
 self.Root.Size=px(width,playH+rowGap+dock)
 self.Root.Position=UDim2.new(.5,0,1,-inset*s)
 self.Clearance=(inset+dock+rowGap+playH+8)*s
 self.Base.Position,self.Base.Size=px(0,playH+rowGap),px(width,dock)
 self.Play.AnchorPoint=middle
 self.Play.Position=UDim2.new(.5,0,0,playH*.5)
 self.Play.Size=px(playW,playH)
 Kit.setText(self.Play,"PLAY",compact and 28 or 40)
 Kit.scale(self.Tether,compact and .7 or 1)
 for i,b in self.Buttons do
  local column,row=(i-1)%columns,math.floor((i-1)/columns)
  Kit.place(b,column*(tileW+gap),row*(tileH+gap),tileW,tileH)
  self.Icons[i].Position=px(tileW*.5,8+iconSize*.5)
  self.Icons[i].Size=px(iconSize,iconSize)
  local info=buttons[i]
  b.NavLabel.Text=(tileW<60 and info.tiny) or (tileW<76 and info.short) or info.label or info.id
  b.NavLabel.TextSize=compact and 14 or 16
  b.NavLabel.Position,b.NavLabel.Size=px(0,tileH-24),px(tileW,16)
 end
 if self.Columns~=columns then self.Columns=columns;self:link() end
 local status=ui.SearchStatus
 if status then
  Kit.scale(status,s)
  status.Size=px(math.min(344,view.W-view.Margin*2),56)
  status.Leave.AnchorPoint=middle
  status.Leave.Position,status.Leave.Size=UDim2.new(1,-30,.5,0),px(44,44)
  status.Position=UDim2.new(.5,0,1,-(inset+dock+rowGap)*s)
 end
 if self.LabButton then
  self.LabButton.AnchorPoint=Vector2.new(0,1)
  self.LabButton.Size=px(76,24)
  -- Narrow windows run the dock into the corner, so step up above PLAY.
  local covered=(w-width*s)*.5<8+76+8
  self.LabButton.Position=UDim2.new(0,8,1,covered and -self.Clearance or -8)
 end

 local match=ui.Hud.MatchTop
 local left=leftMargin+lockWidth+8
 local right=w-(w>=670 and coinWidth+leftMargin+8 or 8)
 local barWidth=math.max(1,math.min(336,math.floor(right-left)))
 local barHeight=compact and 44 or 50
 local timerWidth=compact and 74 or 84
 local x=math.clamp(math.floor((w-barWidth)*.5),left,math.max(left,right-barWidth))
 match.Size=UDim2.fromOffset(barWidth,barHeight)
 match.Position=UDim2.fromOffset(x,compact and 6 or 12)
 local showRoom=barWidth>=288
 local timerX=math.floor((barWidth-timerWidth)/(showRoom and 2 or 1))
 ui.Timer.Position=UDim2.fromOffset(timerX,0);ui.Timer.Size=UDim2.fromOffset(timerWidth,barHeight)
 ui.Timer.TextSize=compact and 20 or 24
 ui.Remaining.Position=UDim2.fromOffset(5,0);ui.Remaining.Size=UDim2.fromOffset(timerX-10,barHeight)
 ui.Room.Visible=showRoom
 ui.Room.Position=UDim2.fromOffset(timerX+timerWidth+5,0)
 ui.Room.Size=UDim2.fromOffset(math.max(0,barWidth-timerX-timerWidth-10),barHeight)
 self.UI.Hud.PowerMeter.Size=UDim2.fromOffset(300,66);self.UI.PowerHint.TextSize=16;self.UI.PowerHint.Size=UDim2.fromOffset(208,23);self.UI.PowerText.Position=UDim2.fromOffset(236,6);self.UI.PowerText.Size=UDim2.fromOffset(46,23);self.UI.PowerText.TextSize=16
 self.UI.PowerMeter.Gradient.Position=UDim2.fromOffset(14,36);self.UI.PowerMeter.Gradient.Size=UDim2.new(1,-28,0,18)
 self:refresh()
end
return Nav
