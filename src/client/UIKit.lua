-- The one design system for 2D screens: tokens, controls and layout helpers.
-- Outlines are drawn inside each frame, so a gap in code is the gap on screen.
-- See docs/rebuild/CONTRACTS.md for the rules these numbers come from.
local UIS=game:GetService("UserInputService")
local Provider=game:GetService("ContentProvider")
local Theme=require(script.Parent.UITheme)
local Icons=require(script.Parent.UIIcons)
local Motion=Theme.Motion
local make=Theme.make
local px,rel,hex=UDim2.fromOffset,UDim2.fromScale,Color3.fromHex
local middle=Vector2.new(.5,.5)
local Kit={Motion=Motion}

Kit.Colors={
 Ink=hex("17233F"),Paper=hex("FFFFFF"),Mist=hex("EAF2FB"),Muted=hex("51617F"),Track=hex("D3DFEE"),
 Red=hex("FF3B4E"),Teal=hex("12B5A6"),Sun=hex("FFC531"),Sky=hex("5DB4FF"),Go=hex("4FE08A"),Grape=hex("8A5CFF"),
 TeamBlue=hex("2F7BFF"),TeamRed=hex("FF3B4E"),
}
local C=Kit.Colors
Kit.Space={XS=4,S=8,M=12,L=16,XL=24,XXL=32}
Kit.Radius={Panel=18,Card=12}
Kit.Line={Panel=4,Card=3,Fine=2}
Kit.Lip=4
Kit.IconSize={S=24,M=32,L=48,XL=72}
Kit.Touch=44
Kit.Type={Display=40,Title=28,Heading=20,Button=18,Body=16,Small=14}
Kit.Fonts={
 Display=Font.fromName("FredokaOne"),
 Body=Font.fromName("BuilderSans",Enum.FontWeight.Medium),
 Strong=Font.fromName("BuilderSans",Enum.FontWeight.Bold),
}

-- Layout -------------------------------------------------------------------

-- A preview can draw a full-size screen inside a small viewport by zooming a
-- parent and recording that zoom here. The game never sets the attribute.
function Kit.size(root)
 return root.AbsoluteSize/(root:GetAttribute("UIKitZoom") or 1)
end

-- Design at 1280x720. Large monitors scale up. Small ones never scale down:
-- they get tighter layouts at full type size, so text stays readable.
-- The ScreenGui already keeps these screens inside the device safe area.
function Kit.screen(size)
 local portrait=size.Y>size.X*1.06
 local compact=size.Y<560 or size.X<(portrait and 700 or 900)
 local scale=compact and 1 or math.clamp(math.min(size.X/1280,size.Y/720),1,1.75)
 return {Portrait=portrait,Compact=compact,Scale=scale,W=size.X/scale,H=size.Y/scale,
  Margin=compact and 12 or 16,Gap=compact and 8 or 12,Pad=compact and 12 or 16}
end

function Kit.scale(object,value)
 local scale=object:FindFirstChild("LayoutScale") or make("UIScale",{Name="LayoutScale"},object)
 scale.Scale=value
 return scale
end

-- Position from the top left while keeping the pivot in the centre, so that
-- hover and press grow evenly.
function Kit.place(object,x,y,w,h)
 object.AnchorPoint=middle
 object.Position=px(x+w*.5,y+h*.5)
 object.Size=px(w,h)
 return object
end

function Kit.corner(object,radius)
 return Theme.corner(object,radius or Kit.Radius.Card)
end

function Kit.outline(object,width,color)
 local line=Theme.stroke(object,color or C.Ink,width or Kit.Line.Card,0)
 line.LineJoinMode=Enum.LineJoinMode.Round
 pcall(function() line.BorderStrokePosition=Enum.BorderStrokePosition.Inner end)
 return line
end

local function box(parent,name,props)
 local f=make("Frame",{Name=name,BackgroundColor3=C.Paper},parent)
 for key,value in props or {} do f[key]=value end
 return f
end
Kit.box=box

local function clear(parent,name,props)
 local f=box(parent,name,props)
 f.BackgroundTransparency=1
 return f
end
Kit.clear=clear

-- Text ---------------------------------------------------------------------

-- Outlined white is the voice of titles and actions. Ink is for amounts and
-- sentences, where an outline would only add noise.
local voices={
 Display={Size=40,Outline=true},Title={Size=28,Outline=true},Heading={Size=20,Outline=true},
 Button={Size=18,Outline=true},Number={Size=18},
 Body={Size=16,Face="Body"},Strong={Size=16,Face="Strong"},Small={Size=14,Face="Strong",Color="Muted"},
}
function Kit.voice(label,voice,size,color)
 local v=assert(voices[voice],"Unknown text voice "..tostring(voice))
 for _,child in label:GetChildren() do
  if child:IsA("UITextSizeConstraint") then child:Destroy() end
 end
 label.TextScaled=false
 label.TextSize=size or v.Size
 local rim=label:FindFirstChild("LetterOutline")
 if v.Outline then
  rim=Theme.Lettering.outline(label,.115)
  rim.Color=C.Ink
  rim.Enabled=true
 else
  if rim then rim.Enabled=false end
  label.FontFace=Kit.Fonts[v.Face or "Display"]
  label.TextStrokeTransparency=1
 end
 label.TextColor3=color or v.Outline and C.Paper or C[v.Color or "Ink"]
 return label
end

function Kit.text(parent,name,value,voice,props)
 local label=make("TextLabel",{Name=name,Text=value,BackgroundTransparency=1,Size=rel(1,1),
  TextXAlignment=Enum.TextXAlignment.Left,TextYAlignment=Enum.TextYAlignment.Center},parent)
 props=props or {}
 Kit.voice(label,voice or "Body",props.TextSize,props.TextColor3)
 for key,v in props do label[key]=v end
 return label
end

-- Motion -------------------------------------------------------------------

-- Hover lifts, press squashes to .95 and closes the lower lip. All of it goes
-- through UIMotion, so the Reduced motion setting applies.
function Kit.press(button,face)
 local scale=make("UIScale",{Name="PressScale"},button)
 local rest=face and face.Position
 local over,focus,down=false,false,false
 local function update()
  local live=button.Active
  local factor=(Motion.Reduced() or not live) and 1 or down and .95 or (over or focus) and 1.03 or 1
  Motion.tween(scale,{Scale=factor},down and .12 or .2,down and Enum.EasingStyle.Quad or Enum.EasingStyle.Back,"press")
  if face then
   Motion.tween(face,{Position=rest+px(0,down and live and Kit.Lip or 0)},.12,nil,"lip")
  end
 end
 local function pressed(input)
  return input.UserInputType==Enum.UserInputType.MouseButton1 or input.UserInputType==Enum.UserInputType.Touch
   or input.KeyCode==Enum.KeyCode.ButtonA
 end
 button.MouseEnter:Connect(function() over=true;update() end)
 button.MouseLeave:Connect(function() over=false;down=false;update() end)
 button.SelectionGained:Connect(function() focus=true;update() end)
 button.SelectionLost:Connect(function() focus=false;down=false;update() end)
 button.InputBegan:Connect(function(input) if pressed(input) then down=true;update() end end)
 button.InputEnded:Connect(function(input) if pressed(input) then down=false;update() end end)
 button:GetPropertyChangedSignal("Visible"):Connect(function()
  if not button.Visible and (over or focus or down) then over=false;focus=false;down=false;update() end
 end)
end

-- One shared focus ring for controllers: sun yellow, outside the ink line.
local ring
function Kit.focus(button)
 if not ring or not pcall(function() ring.Name="FocusRing" end) then
  ring=Instance.new("Frame")
  ring.Name="FocusRing"
  ring.BackgroundTransparency=1
  ring.Position=px(-3,-3)
  ring.Size=UDim2.new(1,6,1,6)
  local corner=Instance.new("UICorner")
  corner.CornerRadius=UDim.new(0,Kit.Radius.Card+3)
  corner.Parent=ring
  local line=Instance.new("UIStroke")
  line.Color=C.Sun
  line.Thickness=4
  line.Parent=ring
 end
 button.SelectionImageObject=ring
 return button
end

-- A slow drift for one hero balloon per screen. It rests with Reduced motion.
function Kit.float(object,rise,seconds)
 local base,tilt=object.Position,object.Rotation
 local up=false
 local function step()
  if not object.Parent then return end
  if Motion.Reduced() then
   object.Position=base
   object.Rotation=tilt
   task.delay(1,step)
   return
  end
  up=not up
  local tween=Motion.tween(object,{Position=base-px(0,up and rise or 0),Rotation=tilt+(up and 2 or -2)},
   seconds or 1.6,Enum.EasingStyle.Sine,"float")
  tween.Completed:Once(function(state)
   if state==Enum.PlaybackState.Completed then step() end
  end)
 end
 task.defer(step)
end

-- Brand art ----------------------------------------------------------------

-- The red balloon, built from a few flat shapes so it stays crisp at any size.
-- Size is its height without the string.
function Kit.balloon(parent,name,height,props)
 props=props or {}
 local color=props.Color or C.Red
 local width=height*.8
 local shade=color:Lerp(C.Ink,.24)
 local item=clear(parent,name,{Size=px(width,height),AnchorPoint=middle,Position=props.Position or rel(.5,.5)})
 local line=props.Line or math.clamp(height*.05,1.5,4)
 local function shape(key,x,y,w,h,tint,z,round,turn)
  local f=box(item,key,{AnchorPoint=middle,Position=rel(x,y),Size=rel(w,h),BackgroundColor3=tint,ZIndex=z,Rotation=turn or 0})
  Theme.corner(f).CornerRadius=UDim.new(round,0)
  return f
 end
 if props.String then
  -- Short overlapping links along a wave. All ink goes under all white.
  -- Small balloons get two links; more would blur into a rope.
  local links=height>=100 and 6 or 2
  local drop,points=height*.62,{}
  for i=0,links do
   local t=i/links
   points[i]=Vector2.new(math.sin(t*6.3+(links==2 and 1.6 or 0))*height*.035*math.min(t*2,1),t*drop)
  end
  for i=1,links do
   local from,to=points[i-1],points[i]
   local at,span=(from+to)*.5,to-from
   for pass=1,2 do
    local thick=pass==1 and line+3 or math.max(1.5,line-1)
    local link=box(item,"String",{AnchorPoint=middle,ZIndex=pass-1,Rotation=-math.deg(math.atan2(span.X,span.Y)),
     Position=UDim2.new(.5,at.X,.97,at.Y),Size=px(thick,span.Magnitude+thick),BackgroundColor3=pass==1 and C.Ink or C.Paper})
    Theme.corner(link,8)
   end
  end
 end
 local grow=line/height
 -- Stacked circles make the egg. Ink silhouette first, then colour
 -- inset by the line width.
 for pass=1,2 do
  local z=pass==1 and 2 or 3
  local cut=pass==2 and grow*2 or 0
  local tint=pass==1 and C.Ink or shade
  shape("Knot",.5,.945,(.15-cut)/.8,.15-cut,tint,z,.2,45)
  for _,c in {{.4,.8},{.48,.735},{.56,.645},{.635,.53},{.7,.4}} do
   shape("Bulb",.5,c[1],(c[2]-cut)/.8,c[2]-cut,tint,z,.5)
  end
 end
 shape("Light",.46,.375,.86-grow*2,.69-grow*1.6,color,4,.5)
 local glint=shape("Glint",.27,.23,.15,.2,C.Paper,5,.5,28)
 glint.BackgroundTransparency=.08
 if height>=40 then shape("Spark",.19,.4,.07,.055,C.Paper,5,.5).BackgroundTransparency=.2 end
 return item
end

-- Header texture: halftone rows that fade upwards and three drifting balloons.
-- Text bullets draw a whole row of dots with one instance.
local dots=string.rep("•  ",70)
function Kit.pattern(parent,options)
 options=options or {}
 local layer=clear(parent,"Pattern",{Size=rel(1,1),ClipsDescendants=true,ZIndex=options.ZIndex or 2})
 for i,size in {24,18,12} do
  local row=make("TextLabel",{Name="Halftone",Text=dots,FontFace=Kit.Fonts.Display,TextSize=size,TextColor3=C.Paper,
   TextTransparency=options.Fade or .8,BackgroundTransparency=1,TextXAlignment=Enum.TextXAlignment.Left,
   TextWrapped=false,ClipsDescendants=true,
   Size=UDim2.new(1,0,0,24),AnchorPoint=Vector2.new(0,1),Position=UDim2.new(0,i%2==0 and 6 or 0,1,4-(i-1)*12)},layer)
  row.ZIndex=1
 end
 if options.Balloons~=false then
  for _,b in {{.52,.62,26,-9},{.61,.28,18,7},{.69,.74,34,11}} do
   local f=box(layer,"FaintBalloon",{AnchorPoint=middle,Position=rel(b[1],b[2]),Size=px(b[3],b[3]*1.2),
    BackgroundTransparency=.8,Rotation=b[4],ZIndex=2})
   Theme.corner(f).CornerRadius=UDim.new(.5,0)
   local string_=box(f,"String",{AnchorPoint=Vector2.new(.5,0),Position=rel(.5,1),Size=px(2,24),BackgroundTransparency=.8})
   string_.ZIndex=1
  end
 end
 return layer
end

-- Icons --------------------------------------------------------------------

local atlas="rbxassetid://135255255973025"
local tiles={
 Inventory={"Nav_Inventory",Vector2.new(512,0)},Abilities={"Nav_Ability",Vector2.new(0,512)},
 Settings={"Nav_Settings",Vector2.new(512,512)},
}
local art={Styles="Ability_QuickDash",Shop="Nav_Shop",Career="MapEmblem",Leaderboard="Nav_Trophy",
 Trophy="Nav_Trophy",Play="Nav_Play",Coin="Coin"}
-- Scale and nudge per picture, so different silhouettes look the same size and
-- sit on the same centre line inside equal boxes.
local optical={
 Inventory={1,0,0},Abilities={1,0,0},Settings={1,0,0},Styles={1.14,0,0},Shop={1,0,0},
 Career={1,0,0},Leaderboard={1,0,0},Trophy={1,0,0},Play={1.2,0,0},Coin={1,0,0},
}
Kit.Optical=optical
local waiting,atlasState=setmetatable({},{__mode="k"}),nil
local function useFallback(label,name)
 label.Image=""
 Icons.add(label,tiles[name][1],UDim2.new(),rel(1,1))
end
local function checkAtlas(label)
 if atlasState then return end
 atlasState="Loading"
 task.spawn(function()
  local ready=false
  pcall(function()
   Provider:PreloadAsync({label},function(_,status) ready=ready or status==Enum.AssetFetchStatus.Success end)
  end)
  atlasState=(ready or label.IsLoaded) and "Ready" or "Missing"
  if atlasState=="Missing" then
   for item,name in waiting do if item.Parent then useFallback(item,name) end end
  end
  table.clear(waiting)
 end)
end

function Kit.fit(image,name)
 local o=optical[name] or {1,0,0}
 image.AnchorPoint=middle
 image.Position=rel(.5+o[2],.5+o[3])
 image.Size=rel(o[1],o[1])
end

-- Returns the fixed box and the picture inside it. Resize only the box.
function Kit.icon(parent,name,size,props)
 local holder=clear(parent,name.."Icon",{Size=px(size,size),AnchorPoint=middle,Position=rel(.5,.5)})
 for key,value in props or {} do holder[key]=value end
 local image
 if tiles[name] then
  image=make("ImageLabel",{Name="Art",BackgroundTransparency=1,ScaleType=Enum.ScaleType.Fit,Image=atlas,
   ImageRectOffset=tiles[name][2],ImageRectSize=Vector2.new(512,512)},holder)
  if atlasState=="Missing" then useFallback(image,name)
  elseif atlasState~="Ready" then waiting[image]=name;checkAtlas(image) end
 else
  image=Icons.add(holder,art[name] or name,UDim2.new(),rel(1,1))
 end
 Kit.fit(image,name)
 return holder,image
end

-- Plain marks for close, done and go. Ink edge, white core.
local marks={
 Close={{.5,.5,.86,45},{.5,.5,.86,-45}},
 Check={{.3,.62,.42,45},{.61,.5,.74,-48}},
 Chevron={{.5,.35,.5,45},{.5,.65,.5,-45}},
 Back={{.5,.35,.5,-45},{.5,.65,.5,45}},
 -- A sparkle: two thin rays and a small diamond. The fifth value is thickness.
 Star={{.5,.5,1,0,.16},{.5,.5,1,90,.16},{.5,.5,.4,45,.4}},
}
function Kit.mark(parent,name,size,props,color)
 local holder=clear(parent,name.."Mark",{Size=px(size,size),AnchorPoint=middle,Position=rel(.5,.5)})
 for key,value in props or {} do holder[key]=value end
 for pass=1,2 do
  for _,b in marks[name] do
   local bar=box(holder,pass==1 and "Edge" or "Core",{AnchorPoint=middle,Position=rel(b[1],b[2]),Rotation=b[4],ZIndex=pass+1,
    BackgroundColor3=pass==1 and C.Ink or color or C.Paper,
    Size=pass==1 and UDim2.new(b[3],3,b[5] or .24,3) or UDim2.new(b[3],-1,b[5] or .24,-1)})
   Theme.corner(bar).CornerRadius=UDim.new(.3,0)
  end
 end
 return holder
end

-- Buttons ------------------------------------------------------------------

local styles={
 primary={Face=C.Go,Voice="Button"},danger={Face=C.Red,Voice="Button"},
 sky={Face=C.Sky,Voice="Button"},sun={Face=C.Sun,Voice="Button"},
 secondary={Face=C.Paper,Voice="Number"},
}
local parts=setmetatable({},{__mode="k"})
Kit.Parts=parts

local function paint(button)
 local p=parts[button]
 local s=styles[p.Style]
 local off=not button.Active
 local face=off and C.Mist or s.Face
 p.Face.BackgroundColor3=face
 button.BackgroundColor3=face:Lerp(C.Ink,off and .12 or .26)
 Kit.voice(p.Label,off and "Number" or s.Voice,p.TextSize,off and C.Muted or nil)
end

-- options: Icon, IconSize, Mark, TextSize, Name order as in Theme.button.
function Kit.button(parent,name,value,style,options,callback)
 options=options or {}
 local b=make("TextButton",{Name=name,Text="",AutoButtonColor=false,Selectable=true,Size=px(160,48)},parent)
 Kit.corner(b)
 Kit.outline(b)
 local edge=Kit.Line.Card
 local face=box(b,"Face",{Position=px(edge,edge),Size=UDim2.new(1,-edge*2,1,-edge*2-Kit.Lip)})
 Theme.corner(face,Kit.Radius.Card-edge)
 local content=clear(face,"Content",{Size=rel(1,1)})
 make("UIListLayout",{FillDirection=Enum.FillDirection.Horizontal,HorizontalAlignment=Enum.HorizontalAlignment.Center,
  VerticalAlignment=Enum.VerticalAlignment.Center,Padding=UDim.new(0,Kit.Space.S),SortOrder=Enum.SortOrder.LayoutOrder},content)
 local p={Face=face,Content=content,Style=style or "secondary",TextSize=options.TextSize or Kit.Type.Button}
 if options.Icon then p.Icon=Kit.icon(content,options.Icon,options.IconSize or 24,{LayoutOrder=1}) end
 if options.Mark then p.Icon=Kit.mark(content,options.Mark,options.IconSize or 24,{LayoutOrder=1}) end
 p.Label=Kit.text(content,"Label",value or "","Button",{AutomaticSize=Enum.AutomaticSize.X,Size=UDim2.new(0,0,1,0),
  LayoutOrder=2,Visible=value~=nil and value~=""})
 parts[b]=p
 paint(b)
 Kit.press(b,face)
 Kit.focus(b)
 if callback then b.Activated:Connect(callback) end
 return b
end
function Kit.setText(button,value,size)
 local p=parts[button]
 if size then p.TextSize=size;p.Label.TextSize=size end
 if p.Label.Text~=value then p.Label.Text=value end
 p.Label.Visible=value~=""
end
function Kit.setStyle(button,style)
 if parts[button].Style==style then return end
 parts[button].Style=style
 paint(button)
end
function Kit.setEnabled(button,enabled)
 button.Active=enabled
 button.Selectable=enabled
 button.Interactable=enabled
 paint(button)
end

function Kit.close(parent,callback)
 return Kit.button(parent,"Close","","danger",{Mark="Close",IconSize=24},callback)
end

-- Surfaces -----------------------------------------------------------------

function Kit.card(parent,name,props,button)
 local f=make(button and "TextButton" or "Frame",{Name=name,BackgroundColor3=C.Paper},parent)
 if button then f.Text="";f.AutoButtonColor=false;f.Selectable=true;Kit.press(f);Kit.focus(f) end
 Kit.corner(f)
 Kit.outline(f)
 for key,value in props or {} do f[key]=value end
 return f
end

-- options: Icon or Art(parent) for the header picture, Title, Color, OnClose.
-- Use panel:layout(w,h,compact); it returns the body origin and size.
local Panel={}
Panel.__index=Panel
function Kit.panel(parent,name,options)
 local line=Kit.Line.Panel
 local root=box(parent,name,{BackgroundColor3=C.Mist,AnchorPoint=middle,Position=rel(.5,.5),Active=true})
 Theme.corner(root,Kit.Radius.Panel)
 Kit.outline(root,line)
 local color=options.Color or C.Sky
 local header=box(root,"Header",{Position=px(line,line)})
 local curve=Theme.corner(header,Kit.Radius.Panel-line)
 if not pcall(function()
  curve.BottomLeftRadius=UDim.new(0,0)
  curve.BottomRightRadius=UDim.new(0,0)
 end) then
  box(header,"Square",{AnchorPoint=Vector2.new(0,1),Position=rel(0,1),Size=rel(1,.5),BackgroundColor3=color,ZIndex=1})
 end
 local hue,sat,value=color:ToHSV()
 make("UIGradient",{Rotation=90,Color=ColorSequence.new(color:Lerp(C.Paper,.2),Color3.fromHSV(hue,math.min(1,sat*1.12),value*.95))},header)
 Kit.pattern(header)
 local rule=box(root,"HeaderLine",{BackgroundColor3=C.Ink})
 local self=setmetatable({Root=root,Header=header,Rule=rule,Options=options},Panel)
 if options.Art then self.Icon=options.Art(header)
 elseif options.Icon then self.Icon=Kit.icon(header,options.Icon,48) end
 self.Title=Kit.text(header,"Title",options.Title or "","Title",{ZIndex=6})
 if options.OnClose then self.Close=Kit.close(root,options.OnClose) end
 return self
end
function Panel:layout(w,h,compact)
 local line=Kit.Line.Panel
 local band=compact and 60 or 72
 local pad=compact and 12 or 16
 local gap=compact and 8 or 12
 local icon=compact and 32 or 48
 self.Root.Size=px(w,h)
 self.Header.Size=UDim2.new(1,-line*2,0,band)
 self.Rule.Position=px(line,line+band)
 self.Rule.Size=UDim2.new(1,-line*2,0,line)
 local left=pad
 if self.Icon then
  self.Icon.AnchorPoint=middle
  self.Icon.Position=UDim2.new(0,left+icon*.5,.5,0)
  if self.Options.Icon then self.Icon.Size=px(icon,icon) end
  left+=icon+gap
 end
 self.Title.Position=px(left,0)
 self.Title.TextSize=compact and 24 or 32
 local close=compact and 44 or 48
 self.Title.Size=UDim2.new(1,-left-close-pad*2,1,0)
 if self.Close then Kit.place(self.Close,w-line-pad-close,line+(band-close)*.5,close,close) end
 self.Band,self.CloseSize=band,close
 local top=line*2+band+pad
 return line+pad,top,w-(line+pad)*2,h-top-pad-line
end

function Kit.pill(parent,name,value,color,props)
 local p=box(parent,name,{BackgroundColor3=color or C.Sun,Size=px(64,24)})
 Theme.corner(p,12)
 Kit.outline(p,Kit.Line.Fine)
 local label=Kit.text(p,"Label",value or "","Number",{TextSize=14,TextXAlignment=Enum.TextXAlignment.Center})
 for key,v in props or {} do p[key]=v end
 return p,label
end

function Kit.meter(parent,name,props,color)
 local track=box(parent,name,{BackgroundColor3=C.Track,Size=UDim2.new(1,0,0,12)})
 for key,v in props or {} do track[key]=v end
 local fill=box(track,"Fill",{Size=rel(0,1)})
 Kit.dressMeter(track,fill,color)
 return track,function(value) Motion.tween(fill,{Size=rel(math.clamp(value,0,1),1)},.25,nil,"fill") end
end
function Kit.dressMeter(track,fill,color)
 track.BackgroundColor3=C.Track
 track.BackgroundTransparency=0
 Theme.corner(track,6)
 local line=Kit.outline(track,Kit.Line.Fine)
 pcall(function() line.BorderStrokePosition=Enum.BorderStrokePosition.Outer end)
 local old=fill:FindFirstChildOfClass("UIGradient")
 if old then old:Destroy() end
 fill.BackgroundColor3=color or C.Go
 Theme.corner(fill,6)
end

-- Balances keep one size and step down once for very long numbers.
function Kit.amount(label,large,small)
 Kit.voice(label,"Number",large)
 local function fit() label.TextSize=#label.Text>8 and small or large end
 label:GetPropertyChangedSignal("Text"):Connect(fit)
 fit()
end

-- Live balances: pass ui.Currency and it stays in step with the HUD.
function Kit.coins(parent,name,currency)
 local chip=box(parent,name)
 Kit.corner(chip)
 Kit.outline(chip)
 local icon=Kit.icon(chip,"Coin",32,{Position=UDim2.new(0,24,.5,0)})
 local amount=Kit.text(chip,"Coins","","Number",{Position=px(44,0),Size=UDim2.new(1,-56,1,0),TextSize=20,
  TextXAlignment=Enum.TextXAlignment.Center})
 if currency then currency:bind(amount) end
 Kit.amount(amount,20,14)
 return chip,amount,icon
end

-- Lists and tabs -----------------------------------------------------------

-- Scroll area whose padding leaves room for outlines, focus rings and the bar.
function Kit.list(parent,name,gap)
 local list=make("ScrollingFrame",{Name=name,Size=rel(1,1),BackgroundTransparency=1,CanvasSize=UDim2.new(),
  AutomaticCanvasSize=Enum.AutomaticSize.Y,ScrollingDirection=Enum.ScrollingDirection.Y,ScrollBarThickness=8,
  ScrollBarImageColor3=C.Ink,ElasticBehavior=Enum.ElasticBehavior.WhenScrollable},parent)
 make("UIPadding",{PaddingLeft=UDim.new(0,8),PaddingRight=UDim.new(0,16),PaddingTop=UDim.new(0,8),PaddingBottom=UDim.new(0,8)},list)
 make("UIListLayout",{Padding=UDim.new(0,gap or 12),SortOrder=Enum.SortOrder.LayoutOrder},list)
 return list
end

-- options: Icon, Subtitle, Action, Style, Callback, Order.
function Kit.row(parent,name,title,options)
 options=options or {}
 local row=Kit.card(parent,name,{Size=UDim2.new(1,0,0,64),LayoutOrder=options.Order or 0})
 local left=12
 if options.Icon then
  Kit.icon(row,options.Icon,48,{Position=UDim2.new(0,left+24,.5,0)})
  left+=56
 end
 local right=12
 local action
 if options.Action then
  action=Kit.button(row,"Action",options.Action,options.Style or "primary",nil,options.Callback)
  action.AnchorPoint=middle
  action.Position=UDim2.new(1,-12-56,.5,0)
  action.Size=px(112,44)
  right+=124
 end
 local label=Kit.text(row,"Title",title,"Heading",{Position=px(left,options.Subtitle and 8 or 0),
  Size=UDim2.new(1,-left-right,options.Subtitle and 0 or 1,options.Subtitle and 24 or 0),TextTruncate=Enum.TextTruncate.AtEnd})
 if options.Subtitle then
  Kit.text(row,"Subtitle",options.Subtitle,"Small",{Position=px(left,36),Size=UDim2.new(1,-left-right,0,16),
   TextTruncate=Enum.TextTruncate.AtEnd})
 end
 return row,action,label
end

-- items: {{Id,Label},...}. Returns the bar and a select(id) function.
function Kit.tabs(parent,name,items,selected,callback)
 local bar=clear(parent,name,{Size=UDim2.new(1,0,0,48)})
 local buttons={}
 local function select(id)
  for key,b in buttons do Kit.setStyle(b,key==id and "sky" or "secondary") end
 end
 for i,item in items do
  local b=Kit.button(bar,item[1],item[2],"secondary",nil,function() select(item[1]);callback(item[1]) end)
  local n=#items
  b.AnchorPoint=middle
  b.Size=UDim2.new(1/n,-8*(n-1)/n,1,0)
  b.Position=UDim2.new((i-.5)/n,(i-.5)*8-(8*n)*(i-.5)/n,.5,0)
  buttons[item[1]]=b
 end
 select(selected)
 return bar,select
end

-- Hints --------------------------------------------------------------------

local pads={[Enum.KeyCode.ButtonA]="A",[Enum.KeyCode.ButtonB]="B",[Enum.KeyCode.ButtonX]="X",[Enum.KeyCode.ButtonY]="Y"}
function Kit.keycap(parent,key,props)
 local pad=pads[key] or key.Name:match("^Button") or key.Name:match("^DPad")
 local cap=box(parent,"Keycap",{Size=px(32,32)})
 Theme.corner(cap,pad and 16 or 8)
 Kit.outline(cap,Kit.Line.Fine)
 for name,v in props or {} do cap[name]=v end
 local picture=pad and UIS:GetImageForKeyCode(key) or ""
 if picture~="" then
  make("ImageLabel",{Name="Glyph",Image=picture,BackgroundTransparency=1,AnchorPoint=middle,Position=rel(.5,.5),
   Size=px(24,24),ImageColor3=C.Ink},cap)
 else
  local value=pads[key] or UIS:GetStringForKeyCode(key)
  Kit.text(cap,"Key",value~="" and value or key.Name,"Number",{TextSize=16,TextXAlignment=Enum.TextXAlignment.Center})
 end
 return cap
end

local function bubble(root,name,value,color,z)
 local f=box(root,name,{BackgroundColor3=color or C.Paper,AutomaticSize=Enum.AutomaticSize.XY,Size=px(0,0),ZIndex=z})
 Kit.corner(f)
 Kit.outline(f)
 make("UIPadding",{PaddingLeft=UDim.new(0,16),PaddingRight=UDim.new(0,16),PaddingTop=UDim.new(0,12),PaddingBottom=UDim.new(0,12)},f)
 local t=Kit.text(f,"Label",value,"Strong",{Size=px(0,0),AutomaticSize=Enum.AutomaticSize.XY,TextWrapped=true})
 make("UISizeConstraint",{MaxSize=Vector2.new(320,200)},t)
 return f,t
end

-- Short help on hover or controller focus. root must be a full-screen layer.
function Kit.tooltip(button,root,value)
 local shown,token=nil,0
 local function hide()
  token+=1
  if shown then shown:Destroy();shown=nil end
 end
 local function show()
  token+=1
  local mine=token
  task.delay(.35,function()
   if mine~=token or not button.Parent or shown then return end
   shown=bubble(root,"Tooltip",value,nil,50)
   shown.AnchorPoint=Vector2.new(.5,1)
   local zoom=root:GetAttribute("UIKitZoom") or 1
   local at=(button.AbsolutePosition-root.AbsolutePosition)/zoom
   shown.Position=px(at.X+button.AbsoluteSize.X*.5/zoom,at.Y-8)
  end)
 end
 button.MouseEnter:Connect(show)
 button.MouseLeave:Connect(hide)
 button.SelectionGained:Connect(show)
 button.SelectionLost:Connect(hide)
 button.Destroying:Once(hide)
end

local tones={good=C.Go,bad=C.Red,reward=C.Sun,info=C.Paper}
function Kit.toast(root,value,tone,seconds)
 local old=root:FindFirstChild("KitToast")
 if old then old:Destroy() end
 local toast=bubble(root,"KitToast",value,tones[tone or "info"],60)
 toast.AnchorPoint=Vector2.new(.5,1)
 local at=UDim2.new(.5,0,1,-32)
 toast.Position=at
 Motion.pop(toast,at)
 task.delay(seconds or 3,function() if toast.Parent then toast:Destroy() end end)
 return toast
end

-- Screen helpers -----------------------------------------------------------

-- Tint the game behind a full-screen menu, past the safe area as well.
function Kit.backdrop(root,base,top,bottom,fade)
 local shade=box(root,"Backdrop",{Position=px(-120,-120),Size=UDim2.new(1,240,1,240),
  BackgroundColor3=base or hex("1F4E93"),BackgroundTransparency=fade or .4,ZIndex=1})
 make("UIGradient",{Rotation=90,Color=ColorSequence.new(top or hex("BFE0FF"),bottom or hex("6C86C4"))},shade)
 return shade
end

-- Round only the outer corners of something that fills one end of a card.
-- side: "Top", "Bottom", "Left" or "All".
function Kit.cap(object,side,radius)
 local curve=Theme.corner(object,radius or Kit.Radius.Card-Kit.Line.Card)
 local round,flat=curve.CornerRadius,UDim.new()
 pcall(function()
  curve.TopLeftRadius=side~="Bottom" and round or flat
  curve.TopRightRadius=(side=="Top" or side=="All") and round or flat
  curve.BottomLeftRadius=side~="Top" and round or flat
  curve.BottomRightRadius=(side=="Bottom" or side=="All") and round or flat
 end)
 return curve
end

-- Set a button's words and keep them on the instance too, so that tools and
-- tests can still read button.Text.
function Kit.say(button,value,size)
 button.TextTransparency=1
 if button.Text~=value then button.Text=value end
 Kit.setText(button,value,size)
end

-- The one place an item says equipped, owned or its price. Same shape, same
-- spot on every card. Returns the pill, its label and set(kind,text).
local states={Equipped=C.Go,Owned=C.Mist,Price=C.Paper,Locked=C.Track,Empty=C.Mist}
function Kit.state(parent,name,props)
 local tag=box(parent,name,{Size=px(0,28),AutomaticSize=Enum.AutomaticSize.X})
 Theme.corner(tag,14)
 Kit.outline(tag,Kit.Line.Fine)
 make("UIPadding",{PaddingLeft=UDim.new(0,8),PaddingRight=UDim.new(0,12)},tag)
 make("UIListLayout",{FillDirection=Enum.FillDirection.Horizontal,VerticalAlignment=Enum.VerticalAlignment.Center,
  HorizontalAlignment=Enum.HorizontalAlignment.Center,Padding=UDim.new(0,4),SortOrder=Enum.SortOrder.LayoutOrder},tag)
 local coin=Kit.icon(tag,"Coin",24,{LayoutOrder=1,Visible=false})
 local check=Kit.mark(tag,"Check",16,{LayoutOrder=1,Visible=false},C.Go)
 local label=Kit.text(tag,"Label","","Number",{TextSize=14,LayoutOrder=2,AutomaticSize=Enum.AutomaticSize.X,Size=UDim2.new(0,0,1,0)})
 for key,v in props or {} do tag[key]=v end
 local function set(kind,value)
  label.Text=value
  tag.BackgroundColor3=states[kind]
  coin.Visible=kind=="Price"
  check.Visible=kind=="Equipped"
 end
 return tag,label,set
end

return Kit
