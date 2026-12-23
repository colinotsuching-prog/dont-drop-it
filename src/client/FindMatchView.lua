-- The lobby shows game modes. The server confirms queue membership and
-- opens the shared map ballot after both teams are formed.
local Gui = game:GetService("GuiService")
local Input = game:GetService("UserInputService")
local Actions = game:GetService("ContextActionService")
local Theme = require(script.Parent.UITheme)
local Sky = require(script.Parent.SkyTheme)
local Loader = require(script.Parent.VisualAssetLoader)
local Icons = require(script.Parent.UIIcons)
local make, motion = Theme.make, Theme.Motion
local px, rel, hex = UDim2.fromOffset, UDim2.fromScale, Color3.fromHex
local center = Vector2.new(.5,.5)
local ink, white, pop, ice = Sky.Ink, Sky.White, hex("F82935"), hex("C9F6FF")
local heavy = Theme.Fonts.Heading
local modes = {"SOLO","DUOS","TRIOS","SQUADS","FULL TEAMS"}
local View = {}
View.__index = View

local function box(object,x,y,w,h)
 object.Position = px(math.round(x),math.round(y))
 object.Size = px(math.round(w),math.round(h))
end

local function frame(parent,name,color,z)
 return make("Frame",{Name=name,BackgroundColor3=color or white,BackgroundTransparency=color and 0 or 1,
  Size=rel(1,1),ZIndex=z or 2},parent)
end

local function lettering(parent,name,text,font,color,align)
 return make("TextLabel",{Name=name,Text=text,TextScaled=true,FontFace=font or heavy,
  TextXAlignment=align or Enum.TextXAlignment.Left,TextColor3=color or white,BackgroundTransparency=1,
  Size=rel(1,1),ZIndex=8},parent)
end

local function edge(text,width)
 return make("UIStroke",{Thickness=width,Color=ink,LineJoinMode=Enum.LineJoinMode.Round},text)
end

local function gradient(parent,first,last,angle,opacity)
 local gradient = make("UIGradient",{Color=ColorSequence.new(first,last),Rotation=angle},parent)
 if opacity then
  local points = {}
  for i,p in ipairs(opacity) do points[i]=NumberSequenceKeypoint.new(p[1],p[2]) end
  gradient.Transparency=NumberSequence.new(points)
 end
 return gradient
end

local function button(parent,name,color,callback)
 local b=make("TextButton",{Name=name,Text="",AnchorPoint=center,AutoButtonColor=false,
  BackgroundColor3=color,Selectable=true,ZIndex=4},parent)
 b.Activated:Connect(callback)
 motion.button(b)
 return b
end

-- An outlined wordmark with a balloon and a tapered sweep under DROP.
local function brand(parent)
 local mark=frame(parent,"Wordmark")
 local shade=lettering(mark,"Depth","DON'T DROP IT!",heavy,ink,Enum.TextXAlignment.Center)
 shade.Position=rel(0,.075)
 shade.ZIndex=3
 local shadow=edge(shade,5)
 local title=lettering(mark,"Title","DON'T <font color='#FF2936'>DROP</font> IT!",heavy,white,Enum.TextXAlignment.Center)
 title.RichText=true
 local rim=edge(title,3)
 local ribbon=frame(mark,"Ribbon")
 ribbon.Position=rel(.42,.86)
 ribbon.Size=rel(.32,.28)
 ribbon.Rotation=-9
 local arc=frame(ribbon,"Sweep",pop)
 Theme.corner(arc,100)
 local cut=frame(ribbon,"Inner",ink,3)
 cut.Size=rel(1,.78)
 cut.Position=rel(.004,-.05)
 Theme.corner(cut,100)
 local balloon=frame(mark,"Balloon",white,7)
 balloon.AnchorPoint=center
 balloon.Position=rel(.725,-.05)
 balloon.Rotation=23
 balloon.Size=rel(.12,.81)
 Theme.corner(balloon,100)
 local collar=Theme.stroke(balloon,ink,2,0)
 local g=gradient(balloon,white,pop,94)
 g.Color=ColorSequence.new({
  ColorSequenceKeypoint.new(0,hex("FFBBC5")),ColorSequenceKeypoint.new(.27,hex("FF4D54")),
  ColorSequenceKeypoint.new(.58,pop),ColorSequenceKeypoint.new(1,hex("A70623")),
 })
 local glint=frame(balloon,"Highlight",white)
 glint.Size=rel(.18,.31)
 glint.Position=rel(.125,.13)
 glint.Rotation=16
 Theme.corner(glint,100)
 local knot=frame(balloon,"Knot",pop)
 knot.Size=rel(.19,.15)
 knot.Position=rel(.405,.93)
 knot.Rotation=45
 Theme.corner(knot,2)
 return function(x,y,w,h)
  box(mark,x,y,w,h)
  shadow.Thickness=math.clamp(h*.094,2,8)
  rim.Thickness=math.clamp(h*.078,1.5,7)
  collar.Thickness=math.clamp(h*.045,1,3.5)
 end
end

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

local function modeCard(self,mode)
 local b=button(self.Panel,"Mode"..mode,hex("334360"),function()self:queue(mode)end)
 Theme.corner(b,15)
 local border=Theme.stroke(b,white,2,.17)
 Theme.shadow(b,4).BackgroundColor3=Sky.Purple
 local art=make("ImageLabel",{Name="Artwork",BackgroundTransparency=1,Size=rel(1,1),
  Active=false,ScaleType=Enum.ScaleType.Crop,ZIndex=2},b)
 Theme.corner(art,15)
 local shade=frame(b,"Shade",ink,3)
 Theme.corner(shade,15)
 gradient(shade,white,white,90,{{0,1},{.4,1},{.75,.68},{1,.17}})
 local sweep=frame(b,"Edge",white,4)
 Theme.corner(sweep,15)
 gradient(sweep,hex("AD87FF"),Sky.Purple,64,{{0,1},{.85,1},{.94,.48},{.954,0},{1,.13}})
 local flare=frame(b,"Tint",Sky.Purple,5)
 Theme.corner(flare,15)
 gradient(flare,white,white,112,{{0,1},{.65,1},{1,.2}})
 local title=lettering(b,"Mode",mode.."V"..mode,heavy)
 local caption=lettering(b,"Caption",modes[mode],heavy)
 Theme.Lettering.title(title).Color=ink
 Theme.Lettering.outline(caption).Color=ink
 local badge=lettering(b,"QueueCount","",heavy,white,Enum.TextXAlignment.Center)
 badge.AnchorPoint=Vector2.new(1,0)
 badge.BackgroundTransparency=.1
 badge.BackgroundColor3=ink
 badge.Visible=false
 Theme.corner(badge,10)
 local item={Button=b,Art=art,Title=title,Caption=caption,Count=badge,Border=border}
 local function focus()
  local bright=item.Hover or item.Focus
  motion.tween(border,{Transparency=bright and 0 or item.Selected and 0 or .17,
   Thickness=item.LineWidth+(bright and 1 or 0)},.13)
  motion.tween(art,{ImageColor3=bright and white or hex("F4F5FF")},.19)
 end
 art.ImageColor3=hex("F4F5FF")
 b.MouseEnter:Connect(function()item.Hover=true;focus()end)
 b.MouseLeave:Connect(function()item.Hover=false;focus()end)
 b.SelectionGained:Connect(function()item.Focus=true;focus()end)
 b.SelectionLost:Connect(function()item.Focus=false;focus()end)
 item.LineWidth=2
 return item
end

function View.new(ui)
 local self=setmetatable({UI=ui,Cards={},NextAction=0},View)
 local root=frame(ui.Gui.Root,"FindMatch",nil,21)
 self.Root=root
 root.Visible=false
 root.Active=true
 Sky.backdrop(root)
 root.Destroying:Once(function()
  Actions:UnbindAction("DontDropCloseFindMatch")
 end)
 local panel=frame(root,"Panel",white,3)
 self.Panel=panel
 panel.AnchorPoint=center
 panel.Position=rel(.5,.5)
 Sky.panel(panel)
 self.Play=lettering(panel,"Play","PLAY",heavy)
 Theme.Lettering.title(self.Play).Color=ink
 self.Underline=frame(panel,"Rule",Sky.Purple,4)
 Theme.corner(self.Underline,10)
 gradient(self.Underline,white,white,0,{{0,0},{.32,.08},{1,1}})
 self.Brand=brand(panel)
 self.Section=lettering(panel,"Section","GAME MODES",heavy,ink)
 self.Status=lettering(panel,"QueueStatus","",heavy,Sky.Purple,Enum.TextXAlignment.Right)
 self.Close=button(panel,"Close",white,function()ui:close()end)
 Sky.pill(self.Close,"close")
 local cross=lettering(self.Close,"X","X",heavy,Sky.Purple,Enum.TextXAlignment.Center)
 cross.Position=rel(.16,.19)
 cross.Size=rel(.68,.6)
 for i=1,5 do
  self.Cards[i]=modeCard(self,i)
  -- Use lobby time to warm the five hosted cards. No wait on menu input.
  local key="Mode"..i
  if Loader.publishedTexture(key) then task.defer(Loader.texture,key) end
 end
 self.Footer=lettering(panel,"Training","PRACTICE",heavy,ink)
 self.Practice=button(panel,"Practice",white,function()self:queue(0)end)
 self.PracticeQueued=false
 Sky.pill(self.Practice,"purple")
 self.PracticeText=lettering(self.Practice,"Label","BOT PRACTICE",heavy)
 Theme.Lettering.outline(self.PracticeText,.07).Color=ink
 self.PracticeIcon=Icons.add(self.Practice,"Nav_Play",px(12,0),px(40,40))
 self.Arrow=lettering(self.Practice,"Arrow","›",heavy,white,Enum.TextXAlignment.Center)
 local pill=frame(root,"Balance",white,2)
 self.Balance=pill
 Sky.pill(pill,"plain")
 self.Coin=Icons.add(pill,"Coin",px(4,0),px(44,44))
 self.Amount=Theme.label(pill,"Coins","",px(48,1),UDim2.new(1,-58,1,-2),23,ink)
 self.Amount.TextXAlignment=Enum.TextXAlignment.Center
 ui.Currency:bind(self.Amount)
 root:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()self:resize()end)
 return self
end

-- Desktop keeps the full-teams hero to the left. A phone in portrait uses
-- the same card as a wide banner followed by a two-column grid.
function View:resize()
 local size=self.Root.AbsoluteSize
 if size.X<1 or size.Y<1 then return end
 local portrait=size.Y>size.X*1.06
 self.Portrait=portrait
 local compact=size.Y<525 or size.X<815
 local gap=compact and 9 or 15
 local w=math.floor(math.min(size.X-(compact and 20 or 62),portrait and 650 or 1190,
  size.Y*(compact and 2.06 or 1.56)))
 local h=math.floor(math.min(size.Y-(compact and 25 or 90),w*(portrait and 1.78 or compact and .6 or .585)))
 local pad=math.round(w*(portrait and .044 or .033))
 local span=w-2*pad
 local tiny=h<295
 local header=math.max(43,math.floor(h*(portrait and .126 or .16)))
 local section=tiny and 0 or math.max(23,math.round(h*.065))
 local bottom=math.max(37,math.round(h*.086))
 local footer=h<412 and gap or math.max(30,math.round(h*.072))
 local practiceY=h-bottom-math.round(h*.036)
 local deckY=header+section
 local deckH=practiceY-footer-deckY
 local balance=size.Y-h>78
 local offset=balance and 23 or 2
 self.Position=UDim2.new(.5,0,.5,offset)
 self.Panel.Size=px(w,h)
 self.Panel.Position=self.Position
 self.Balance.Visible=balance
 self.Balance.Size=px(154,42)
 self.Balance.AnchorPoint=center
 self.Balance.Position=UDim2.new(.5,0,.5,offset-h*.5-35)
 local close=math.clamp(math.round(header*.61),35,65)
 self.Close.Position=px(w-pad-close*.5,header*.52)
 self.Close.Size=px(close,close)
 self.Play.Visible=not portrait and not (tiny and self.Searching)
 self.Underline.Visible=self.Play.Visible
 box(self.Play,pad,header*.22,w*.141,header*.48)
 box(self.Underline,pad,header*.736,w*.17,math.max(2,header*.055))
 local logoW=math.min(w*(portrait and .69 or .44),header*4.7)
 self.Brand(portrait and pad or (w-logoW)*.5,header*.51-logoW*.079,logoW,logoW*.155)
 self.Section.Visible=not tiny
 box(self.Section,pad,header,span*.38,section*.69)
 self.Small=tiny
 if tiny then
  box(self.Status,pad,header*.25,w*.22,header*.45)
 else
  box(self.Status,pad+span*.4,header,span*.6,section*.65)
 end
 local heroW=portrait and span or math.round((span-2*gap)*.402)
 local heroH=portrait and math.round((deckH-2*gap)*.408) or deckH
 local smallW=math.floor((span-(portrait and gap or heroW+2*gap))*.5)
 local smallH=math.floor((deckH-(portrait and heroH+2*gap or gap))*.5)
 for i,item in ipairs(self.Cards) do
  local hero=i==5
  local x=pad
  local y=deckY
  if not hero then
   x+=(portrait and 0 or heroW+gap)+((i-1)%2)*(smallW+gap)
   y+=(portrait and heroH+gap or 0)+math.floor((i-1)/2)*(smallH+gap)
  end
  local cw,ch=hero and heroW or smallW,hero and heroH or smallH
  local b=item.Button
  b.Position=px(x+cw*.5,y+ch*.5)
  b.Size=px(cw,ch)
  -- Keep the balloon in frame on wider devices. The packed renders have
  -- headroom at the top and extra court below the players.
  local iw,ih=hero and 756 or 624,hero and 712 or 384
  item.Art.ImageRectSize=Vector2.new(iw,math.min(ih,math.round(iw*ch/cw)))
  local corner=math.clamp(math.round(cw*.046),7,20)
  Theme.corner(b,corner)
  for _,layer in ipairs(b:GetChildren())do
   if layer:IsA("GuiObject") and not layer:IsA("TextLabel") then Theme.corner(layer,corner) end
  end
  item.LineWidth=compact and 1.5 or 2.4
  item.Border.Thickness=item.LineWidth
  local margin=math.max(6,math.round(cw*.055))
  local idH=math.min(ch*.32,cw*.18,hero and 76 or 48)
  local labelH=math.min(ch*.183,cw*.084,hero and 29 or 23)
  local base=ch-math.max(5,math.round(ch*.057))
  box(item.Title,margin,base-labelH-idH-2,cw*.73,idH)
  box(item.Caption,margin,base-labelH,cw-margin*2,labelH)
  local badgeH=math.clamp(ch*.17,17,31)
  item.Count.Size=px(badgeH*2.38,badgeH)
  item.Count.Position=UDim2.new(1,-margin,0,margin*.72)
 end
 self.Footer.Visible=h>=412
 box(self.Footer,pad,practiceY-footer*.745,span*.4,footer*.565)
 self.Practice.Position=px(w*.5,practiceY+bottom*.5)
 self.Practice.Size=px(span,bottom)
 Icons.place(self.PracticeIcon,px(bottom*.24,bottom*.152),px(bottom*.696,bottom*.696))
 box(self.PracticeText,bottom*1.14,bottom*.262,span-bottom*2.3,bottom*.47)
 box(self.Arrow,span-bottom,0,bottom*.8,bottom*.88)
 local buttons={}
 for i,card in self.Cards do buttons[i]=card.Button end
 local function link(b,left,right,up,down)
  b.NextSelectionLeft=left
  b.NextSelectionRight=right
  b.NextSelectionUp=up
  b.NextSelectionDown=down
 end
 local upper=portrait and buttons[5] or self.Close
 link(buttons[1],portrait and buttons[1] or buttons[5],buttons[2],upper,buttons[3])
 link(buttons[2],buttons[1],buttons[2],upper,buttons[4])
 link(buttons[3],portrait and buttons[3] or buttons[5],buttons[4],buttons[1],self.Practice)
 link(buttons[4],buttons[3],buttons[4],buttons[2],self.Practice)
 link(buttons[5],buttons[5],buttons[1],self.Close,portrait and buttons[1] or self.Practice)
 link(self.Practice,self.Practice,self.Practice,buttons[3],self.Practice)
 link(self.Close,buttons[5],self.Close,self.Close,portrait and buttons[5] or buttons[2])
end

function View:queue(mode)
 local stamp=os.clock()
 if not self.Root.Visible or self.UI.Panel~="FindMatch" or stamp<self.NextAction then return end
 self.NextAction=stamp+.28
 self.UI.Remote:FireServer("Queue",{Mode=self.UI.QueueMode==mode and -1 or mode})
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
   item.Border.Color=active and Sky.Purple or white
   item.Border.Transparency=(active or item.Hover or item.Focus) and 0 or .17
   item.Caption.Text=active and "LEAVE QUEUE" or modes[mode]
   item.Caption.TextColor3=active and ice or white
  end
  if item.LastCount~=count then
   item.LastCount=count
   item.Count.Text=count.."/"..(2*mode)
   item.Count.Visible=count>0
  end
 end
 local bots=state.BotsEnabled~=false
 self.PracticeText.Text=selected==0 and "LEAVE QUEUE" or bots and "BOT PRACTICE" or "SOLO PRACTICE"
 if self.PracticeQueued~=(selected==0) then
  self.PracticeQueued=selected==0
  Sky.pill(self.Practice,self.PracticeQueued and "green" or "purple")
 end
 self.Status.Visible=self.Searching
 self.Play.Visible=not self.Portrait and not (self.Small and self.Searching)
 self.Underline.Visible=self.Play.Visible
 self.Progress=selected and selected>0 and self.Cards[selected].Count.Text or ""
 self.Second=nil
 self:tick()
end

function View:tick()
 if not self.Root.Visible or not self.Searching then return end
 local elapsed=math.max(0,math.floor(workspace:GetServerTimeNow()-self.Started))
 if elapsed==self.Second then return end
 self.Second=elapsed
 local clock=string.format("%d:%02d",math.floor(elapsed/60),elapsed%60)
 if self.Selected==0 then
  self.Status.Text="PRACTICE QUEUED"
 elseif self.Small then
  self.Status.Text=self.Progress.."  ·  "..clock
 else
  self.Status.Text=(self.Busy and "WAITING   " or "SEARCHING   ")..self.Progress.."   ·   "..clock
 end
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
    Loader.apply(item.Art,"ImageContent",key,function()nativeScene(item.Button,mode)end)
   else
    nativeScene(item.Button,mode)
   end
  end
 end
 motion.pop(self.Panel,self.Position)
 if Input:GetLastInputType().Name:match("^Gamepad") then
  local mode=self.UI.QueueMode or 1
  Gui.SelectedObject=mode==0 and self.Practice or self.Cards[mode].Button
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
