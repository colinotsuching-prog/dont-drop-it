-- The play menu. Quick play is the one large action, the five team sizes and
-- practice share one grid. The server confirms queue membership and opens the
-- shared map ballot after both teams are formed.
local Gui = game:GetService("GuiService")
local Input = game:GetService("UserInputService")
local Actions = game:GetService("ContextActionService")
local Theme = require(script.Parent.UITheme)
local Kit = require(script.Parent.UIKit)
local Loader = require(script.Parent.VisualAssetLoader)
local make, motion, C = Theme.make, Theme.Motion, Kit.Colors
local px, rel, hex = UDim2.fromOffset, UDim2.fromScale, Color3.fromHex
local center = Vector2.new(.5,.5)
local ink, white, pop = C.Ink, C.Paper, C.Red
local modes = {"Solo","Duos","Trios","Squads","Full teams"}
local edge = Kit.Line.Card
local View = {}
View.__index = View

-- Clients without image creation can still see a court, team sizes and a
-- balloon. This small static scene uses no live characters or world physics.
local function nativeScene(card,mode)
 if card:FindFirstChild("Court") then return end
 local hero=mode==5
 local scene=make("ViewportFrame",{Name="Court",Size=rel(1,1),BackgroundColor3=hex("445575"),
  LightDirection=Vector3.new(-.4,-1,-.7),LightColor=hex("FFF7EC"),Ambient=hex("A2B9DC"),ZIndex=1},card)
 Theme.corner(scene,card.UICorner.CornerRadius.Offset)
 local v,cf=Vector3.new,CFrame.new
 local eye=hero and v(0,4,10.5) or v(0,5,11.5)
 local camera=make("Camera",{CFrame=CFrame.lookAt(eye,v(0,hero and 5.35 or 4,-3)),FieldOfView=46},scene)
 scene.CurrentCamera=camera
 local function model(transform,size,color,isBall)
  local item=Instance.new("Part")
  item.Anchored=true
  item.CanCollide=false
  item.CanTouch=false
  item.CanQuery=false
  item.Size=size
  item.CFrame=transform
  item.Color=color
  item.Material=Enum.Material.SmoothPlastic
  if isBall then item.Shape=Enum.PartType.Ball end
  item.Parent=scene
 end
 local steel=hex("1E2B48")
 model(cf(0,-.22,0),v(58,.4,48),hex("E6A36C"))
 model(cf(0,4,-17),v(58,8,.4),hex("445278"))
 model(cf(0,12,-17),v(58,7,.4),hex("92BDFA"))
 model(cf(0,15.5,-2),v(58,1,40),steel)
 for i=-3,3 do model(cf(i*7,7,-16.7),v(.43,16,.4),steel) end
 for i=1,3 do
  model(cf(0,.5*i,-10-i),v(42,i,1.3),hex("3152A1"))
  model(cf(0,14,-13+i*6),v(48,.48,.48),hex("44577F"))
  for _,x in {-8,0,8} do model(cf(x,13.5,-13+i*6),v(3,.22,2),white) end
 end
 for _,x in {-9,9} do model(cf(x,.01,0),v(.13,.02,24),white) end
 model(cf(0,.01,-3),v(38,.02,.14),white)
 local skin=hex("E5AF87")
 local function player(x,z,home,reach)
  local base=cf(x,0,z)*CFrame.Angles(0,home and 0 or math.pi,0)
  local shirt=home and white or ink
  model(base*cf(0,2.9,0),v(1.92,2,1),shirt)
  model(base*cf(0,4.45,0),v(1.23,1.23,1.16),skin)
  model(base*cf(0,4.95,0)*CFrame.Angles(.1,.2,.08),v(1.55,.68,1.5),ink)
  model(base*cf(-.29,5.25,0)*CFrame.Angles(0,.44,-.19),v(1.2,.44,1.23),steel)
  for _,side in {-1,1} do
   local arm=base*cf(1.34*side,3.72,0)*CFrame.Angles(0,0,side*(reach and side==1 and 2.48 or .24))
   model(arm*cf(0,-.36,0),v(.76,.98,1),shirt)
   model(arm*cf(0,-1.31,0),v(.72,1.02,.9),skin)
   model(base*cf(.56*side,1,0)*CFrame.Angles(.21*side,0,.1*side),v(.86,2,.96),steel)
  end
 end
 for i=1,mode do
  player((i-(mode+1)/2)*3.84,-8+(i%2),false,false)
  if i>1 then player((i%2==0 and 1 or -1)*(3.4+math.floor((i-2)/2)*2.7),-.5,true,false) end
 end
 player(hero and -1.42 or -1.6,hero and 5.45 or 3.5,true,true)
 local pos=hero and v(1.07,6.06,5) or v(.5,6.86,-.8)
 local radius=hero and 1.07 or .88
 model(cf(pos),v(2,2,2)*radius,hex("FF172D"),true)
 model(cf(pos+v(-.37,.5,.73)*radius),v(.22,.29,.21)*radius,white,true)
 model(cf(pos+v(0,-1.04,0)*radius),v(.23,.21,.23),pop)
end

-- A picture above a white name strip. Every mode uses the same shape.
local function pictureCard(self,key,mode,backing)
 local b=Kit.card(self.Panel,key,nil,true)
 b.Activated:Connect(function()self:queue(mode)end)
 local art=Kit.box(b,"Picture",{Position=px(edge,edge),BackgroundColor3=backing,ClipsDescendants=true})
 local curve=Theme.corner(art,Kit.Radius.Card-edge)
 pcall(function()curve.BottomLeftRadius=UDim.new();curve.BottomRightRadius=UDim.new()end)
 local rule=Kit.box(b,"Rule",{BackgroundColor3=ink})
 local strip=Kit.box(b,"Strip",{AnchorPoint=Vector2.new(0,1),Position=UDim2.new(0,edge,1,-edge)})
 local base=Theme.corner(strip,Kit.Radius.Card-edge)
 pcall(function()base.TopLeftRadius=UDim.new();base.TopRightRadius=UDim.new()end)
 local title=Kit.text(b,"Mode","","Heading",{TextSize=24,ZIndex=40})
 local caption=Kit.text(b,"Caption","","Strong",{TextSize=14,TextColor3=C.Muted,TextXAlignment=Enum.TextXAlignment.Right,ZIndex=40})
 return {Button=b,Picture=art,Rule=rule,Strip=strip,Title=title,Caption=caption}
end

local function modeCard(self,mode)
 local item=pictureCard(self,"Mode"..mode,mode,hex("334360"))
 item.Art=make("ImageLabel",{Name="Artwork",BackgroundTransparency=1,Size=rel(1,1),
  Active=false,ScaleType=Enum.ScaleType.Crop,ZIndex=2},item.Picture)
 local curve=Theme.corner(item.Art,Kit.Radius.Card-edge)
 pcall(function()curve.BottomLeftRadius=UDim.new();curve.BottomRightRadius=UDim.new()end)
 item.Title.Text=mode.."V"..mode
 item.Caption.Text=modes[mode]
 item.Count,item.CountText=Kit.pill(item.Button,"QueueCount","",C.Sun,{Size=px(48,24),AnchorPoint=Vector2.new(1,0),
  Position=UDim2.new(1,-8,0,8),Visible=false,ZIndex=41})
 return item
end

-- The free-throw circle from a painted street court, with the balloon over it.
local function courtArt(parent)
 local floor=Kit.clear(parent,"Paint",{Size=rel(1,1)})
 local function line(name,shape,x,y,w,h)
  local f=Kit.clear(floor,name,{AnchorPoint=center,Position=rel(x,y),Size=px(w,h)})
  if shape=="Ring" then
   make("UICorner",{CornerRadius=UDim.new(.5,0)},f)
   make("UIStroke",{Color=white,Thickness=5,Transparency=.45},f)
  else
   f.BackgroundTransparency=.45
  end
  return f
 end
 line("Outer","Ring",.5,1,300,300)
 line("Inner","Ring",.5,1,150,150)
 line("Half","Line",.5,.98,900,5)
 return floor
end

local function heroCard(self)
 local hero=Kit.card(self.Panel,"QuickPlay")
 local art=Kit.box(hero,"Picture",{Position=px(edge,edge),BackgroundColor3=C.Teal,ClipsDescendants=true})
 local curve=Theme.corner(art,Kit.Radius.Card-edge)
 pcall(function()curve.BottomLeftRadius=UDim.new();curve.BottomRightRadius=UDim.new()end)
 courtArt(art)
 Kit.pattern(art,{Balloons=false,Fade=.86})
 self.HeroArt=art
 self.HeroRule=Kit.box(hero,"Rule",{BackgroundColor3=ink})
 self.HeroTitle=Kit.text(hero,"Title","QUICK PLAY","Title",{ZIndex=6})
 self.HeroText=Kit.text(hero,"Body","","Body",{TextWrapped=true,TextYAlignment=Enum.TextYAlignment.Top,ZIndex=6})
 self.HeroClock=Kit.text(hero,"Clock","","Display",{TextXAlignment=Enum.TextXAlignment.Right,Visible=false,ZIndex=6})
 self.HeroMeter,self.SetMeter=Kit.meter(hero,"Players",{Visible=false},C.Go)
 self.Quick=Kit.button(hero,"Action","PLAY NOW","primary",{TextSize=24},function()
  if self.Searching then self:queue(self.Selected) else self:queue(self:quickMode()) end
 end)
 return hero
end

function View.new(ui)
 local self=setmetatable({UI=ui,Cards={},NextAction=0},View)
 local root=make("Frame",{Name="FindMatch",BackgroundTransparency=1,Size=rel(1,1),ZIndex=21},ui.Gui.Root)
 self.Root=root
 root.Visible=false
 root.Active=true
 -- Tint past the safe area so notches and the top bar are covered too.
 local shade=Kit.box(root,"Backdrop",{Position=px(-120,-120),Size=UDim2.new(1,240,1,240),BackgroundColor3=hex("1F4E93"),
  BackgroundTransparency=.4,ZIndex=1})
 make("UIGradient",{Rotation=90,Color=ColorSequence.new(hex("BFE0FF"),hex("6C86C4"))},shade)
 root.Destroying:Once(function()
  Actions:UnbindAction("DontDropCloseFindMatch")
 end)
 local sheet=Kit.panel(root,"Panel",{Title="PLAY",Color=C.Sky,OnClose=function()ui:close()end,
  Art=function(header)return Kit.balloon(header,"HeaderBalloon",44,{Line=3})end})
 self.Sheet=sheet
 self.Panel=sheet.Root
 self.Play=sheet.Title
 self.Close=sheet.Close
 self.Hero=heroCard(self)
 for i=1,5 do
  self.Cards[i]=modeCard(self,i)
  -- Use lobby time to warm the five hosted cards. No wait on menu input.
  local key="Mode"..i
  if Loader.publishedTexture(key) then task.defer(Loader.texture,key) end
 end
 local practice=pictureCard(self,"Practice",0,C.Grape)
 self.PracticeCard=practice
 self.Practice=practice.Button
 self.PracticeText=practice.Title
 self.PracticeQueued=false
 Kit.pattern(practice.Picture,{Balloons=false,Fade=.84})
 self.PracticeIcon=Kit.icon(practice.Picture,"Play",72,{ZIndex=40})
 self.Balance,self.Amount,self.Coin=Kit.coins(self.Panel,"Balance",ui.Currency)
 root:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()self:resize()end)
 return self
end

local function layoutCard(item,x,y,w,h,compact)
 local strip=compact and 40 or 48
 Kit.place(item.Button,x,y,w,h)
 local pw,ph=w-edge*2,h-strip-edge*2
 item.Picture.Size=px(pw,ph)
 item.Rule.Position,item.Rule.Size=px(edge,edge+ph-edge),px(pw,edge)
 item.Strip.Size=px(pw,strip)
 item.Title.TextSize=compact and 20 or 24
 item.Title.Position,item.Title.Size=UDim2.new(0,12,1,-edge-strip),px(w-24,strip)
 item.Caption.Visible=w>=124
 item.Caption.Position,item.Caption.Size=UDim2.new(0,64,1,-edge-strip),px(w-76,strip)
 return pw,ph
end

-- Wide screens put quick play beside a 3 x 2 grid. Portrait puts it on top of
-- a 2 x 3 grid. The type stays the same size; only boxes change.
function View:resize()
 local size=Kit.size(self.UI.Gui.Root)
 if size.X<1 or size.Y<1 then return end
 local view=Kit.screen(size)
 local compact,portrait=view.Compact,view.Portrait
 local gap=view.Gap
 self.Portrait=portrait
 local margin=compact and 8 or 24
 local w=math.floor(math.min(view.W-margin*2,portrait and 640 or 992))
 local h=math.floor(math.min(view.H-margin*2,portrait and 960 or compact and 440 or 552))
 self.Position=rel(.5,.5)
 self.Panel.Position=self.Position
 Kit.scale(self.Panel,view.Scale)
 local x,y,bw,bh=self.Sheet:layout(w,h,compact)
 local band,close=self.Sheet.Band,self.Sheet.CloseSize
 local coinW=compact and 124 or 152
 self.Balance.Visible=w>=340
 Kit.place(self.Balance,w-4-view.Pad-close-gap-coinW,4+(band-close)*.5,coinW,close)

 local columns=portrait and 2 or 3
 local rows=6/columns
 local lip=compact and 48 or 60
 -- Title, one line of help, the player meter and the button always fit; the
 -- court picture takes whatever height is left.
 local copy=view.Pad+32+4+20+gap+12+gap+lip+view.Pad
 local heroW=portrait and bw or compact and 232 or 296
 local heroH=portrait and math.max(copy+edge,math.min(math.floor(bh*.38),340)) or bh
 local picture=heroH-copy-edge
 local showArt=picture>=48
 Kit.place(self.Hero,x,y,heroW,heroH)
 self.HeroArt.Visible=showArt
 self.HeroRule.Visible=showArt
 self.HeroArt.Size=px(heroW-edge*2,math.max(0,picture))
 self.HeroRule.Position,self.HeroRule.Size=px(edge,picture),px(heroW-edge*2,edge)
 local balloonH=math.clamp(math.floor(picture*.62),32,168)
 if showArt and self.BalloonHeight~=balloonH then
  self.BalloonHeight=balloonH
  if self.HeroBalloon then self.HeroBalloon:Destroy() end
  self.HeroBalloon=Kit.balloon(self.HeroArt,"Balloon",balloonH,{String=true,Position=rel(.5,.43)})
  self.HeroBalloon.ZIndex=40
  Kit.float(self.HeroBalloon,4,1.8)
 end
 local top=(showArt and picture+edge or edge)+view.Pad
 local inner=heroW-view.Pad*2
 self.HeroTitle.TextSize=compact and 24 or 28
 self.HeroTitle.Position,self.HeroTitle.Size=px(view.Pad,top),px(inner,32)
 self.HeroClock.TextSize=compact and 24 or 28
 self.HeroClock.Position,self.HeroClock.Size=px(view.Pad,top),px(inner,32)
 self.HeroText.TextSize=compact and 14 or 16
 self.HeroText.Position,self.HeroText.Size=px(view.Pad,top+36),px(inner,20)
 self.HeroMeter.Position,self.HeroMeter.Size=px(view.Pad,top+56+gap),px(inner,12)
 -- The idle button also fills the row the meter uses while searching.
 self.PlaceQuick=function(searching)
  local tall=searching and lip or lip+gap+12
  Kit.place(self.Quick,view.Pad,heroH-view.Pad-tall,inner,tall)
 end
 self.PlaceQuick(self.Searching)

 local gx=portrait and x or x+heroW+view.Pad
 local gy=portrait and y+heroH+gap or y
 local cw=math.floor(((portrait and bw or bw-heroW-view.Pad)-gap*(columns-1))/columns)
 local ch=math.floor(((portrait and bh-heroH-gap or bh)-gap*(rows-1))/rows)
 self.LeaveText=cw<190 and "Leave" or "Leave queue"
 for i=1,6 do
  local item=self.Cards[i] or self.PracticeCard
  local cx,cy=gx+((i-1)%columns)*(cw+gap),gy+math.floor((i-1)/columns)*(ch+gap)
  local pw,ph=layoutCard(item,cx,cy,cw,ch,compact)
  if item.Art then
   -- Keep the balloon in frame. The packed renders have headroom at the top
   -- and extra court below the players.
   local iw,ih=i==5 and 756 or 624,i==5 and 712 or 384
   item.Art.ImageRectSize=Vector2.new(iw,math.clamp(math.round(iw*ph/pw),1,ih))
  else
   local box=ph>=96 and 72 or ph>=56 and 48 or 32
   self.PracticeIcon.Size=px(box,box)
  end
 end
 self:link(columns,portrait)
end

function View:link(columns,portrait)
 local grid={}
 for i=1,6 do grid[i]=(self.Cards[i] or self.PracticeCard).Button end
 for i,b in grid do
  local column=(i-1)%columns
  b.NextSelectionLeft=column>0 and grid[i-1] or not portrait and self.Quick or b
  b.NextSelectionRight=column<columns-1 and grid[i+1] or b
  b.NextSelectionUp=grid[i-columns] or portrait and self.Quick or self.Close
  b.NextSelectionDown=grid[i+columns] or b
 end
 self.Quick.NextSelectionRight=portrait and self.Quick or grid[1]
 self.Quick.NextSelectionDown=portrait and grid[1] or self.Quick
 self.Quick.NextSelectionUp=self.Close
 self.Quick.NextSelectionLeft=self.Quick
 self.Close.NextSelectionDown=portrait and self.Quick or grid[3]
 self.Close.NextSelectionLeft=self.Quick
end

-- Quick play joins the queue that is closest to full. With nobody waiting it
-- picks 1v1, which needs the fewest players. The server still decides.
function View:quickMode()
 local counts=self.UI.State.QueueCounts or {}
 local best,share=1,0
 for mode=1,5 do
  local value=(counts[tostring(mode)] or 0)/(mode*2)
  if value>share and value<1 then best,share=mode,value end
 end
 return best,share>0
end

function View:queue(mode)
 local stamp=os.clock()
 if not self.Root.Visible or self.UI.Panel~="FindMatch" or stamp<self.NextAction then return end
 self.NextAction=stamp+.28
 self.UI.Remote:FireServer("Queue",{Mode=self.UI.QueueMode==mode and -1 or mode})
end

local function mark(item,active,caption,leave)
 item.Strip.BackgroundColor3=active and C.Go or white
 item.Caption.Text=active and leave or caption
 item.Caption.TextColor3=active and ink or C.Muted
end

function View:update(state)
 if not self.Root.Visible then return end
 local selected=self.UI.QueueMode
 local counts=state.QueueCounts or {}
 if self.Selected~=selected then
  self.Selected=selected
  self.Started=workspace:GetServerTimeNow()
 end
 self.Started=state.QueueSince or self.Started
 self.Busy=state.ArenaBusy
 self.Searching=selected~=nil
 for mode,item in ipairs(self.Cards) do
  local count=math.min(counts[tostring(mode)] or 0,mode*2)
  local active=selected==mode
  if active~=item.Selected then
   item.Selected=active
   mark(item,active,modes[mode],self.LeaveText)
  end
  if item.LastCount~=count then
   item.LastCount=count
   item.CountText.Text=count.."/"..(2*mode)
   item.Count.Visible=count>0
  end
 end
 local bots=state.BotsEnabled~=false
 self.PracticeText.Text=bots and "BOTS" or "TRAIN"
 self.PracticeQueued=selected==0
 mark(self.PracticeCard,self.PracticeQueued,"Practice",self.LeaveText)
 self:renderHero(counts)
 self.Second=nil
 self:tick()
end

function View:renderHero(counts)
 local mode=self.Selected
 local searching=self.Searching
 self.HeroClock.Visible=searching
 self.HeroMeter.Visible=searching and mode>0
 self.HeroArt.BackgroundColor3=searching and C.Sun or C.Teal
 Kit.setText(self.Quick,searching and "CANCEL" or "PLAY NOW")
 Kit.setStyle(self.Quick,searching and "danger" or "primary")
 self.PlaceQuick(searching)
 if not searching then
  local best,waiting=self:quickMode()
  local count=counts[tostring(best)] or 0
  self.HeroTitle.Text="QUICK PLAY"
  self.HeroText.Text=waiting and string.format("%d waiting in %dv%d. Jump in!",count,best,best) or "No one waiting. Start a 1v1!"
  self.Progress=""
 elseif mode==0 then
  self.HeroTitle.Text="PRACTICE"
  self.HeroText.Text=self.Busy and "Waiting for a free court." or "Setting up your court."
  self.Progress=""
 else
  local count=math.min(counts[tostring(mode)] or 0,mode*2)
  self.HeroTitle.Text=mode.."V"..mode
  self.HeroText.Text=self.Busy and "Waiting for a free court." or string.format("Finding players: %d of %d",count,mode*2)
  self.Progress=count.."/"..(mode*2)
  self.SetMeter(count/(mode*2))
 end
end

function View:tick()
 if not self.Root.Visible or not self.Searching then return end
 local elapsed=math.max(0,math.floor(workspace:GetServerTimeNow()-self.Started))
 if elapsed==self.Second then return end
 self.Second=elapsed
 self.HeroClock.Text=string.format("%d:%02d",math.floor(elapsed/60),elapsed%60)
end

function View:show()
 self.Root.Visible=true
 self:resize()
 self:update(self.UI.State)
 if not self.Loaded then
  self.Loaded=true
  for mode,item in ipairs(self.Cards) do
   local key="Mode"..mode
   if game.ReplicatedStorage.DontDrop.VisualTextureData:FindFirstChild(key) or Loader.publishedTexture(key) then
    Loader.apply(item.Art,"ImageContent",key,function()nativeScene(item.Picture,mode)end)
   else
    nativeScene(item.Picture,mode)
   end
  end
 end
 motion.pop(self.Panel,self.Position)
 if Input:GetLastInputType().Name:match("^Gamepad") then
  Gui.SelectedObject=self.Quick
 end
 Actions:BindActionAtPriority("DontDropCloseFindMatch",function(_,state)
  if state==Enum.UserInputState.Begin then self.UI:close() end
  return Enum.ContextActionResult.Sink
 end,false,Enum.ContextActionPriority.High.Value,Enum.KeyCode.ButtonB)
end

function View:hide()
 if not self.Root.Visible then return end
 Actions:UnbindAction("DontDropCloseFindMatch")
 self.Root.Visible=false
 if Gui.SelectedObject and Gui.SelectedObject:IsDescendantOf(self.Root) then Gui.SelectedObject=nil end
end

return View
