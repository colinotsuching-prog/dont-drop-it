local UIS=game:GetService("UserInputService")
local Provider=game:GetService("ContentProvider")
local Theme=require(script.Parent.UITheme)
local Icons=require(script.Parent.UIIcons)
local Sky=require(script.Parent.SkyTheme)
local Nav={};Nav.__index=Nav
local px,rel,hex=UDim2.fromOffset,UDim2.fromScale,Color3.fromHex
local navy,white=hex("07132C"),hex("FFFEFF")
local make=Theme.make
local middle=Vector2.new(.5,.5)
local atlas="rbxassetid://135255255973025"
-- Keep targets wide on phones by shortening the captions before shrinking type.
local buttons={
 {id="Inventory",art="Nav_Inventory",accent="FF9A51",short="Items",tile=Vector2.new(512,0)},
 {id="Abilities",art="Nav_Ability",accent="44C2FF",short="Skills",tile=Vector2.new(0,512)},
 {id="Styles",art="Ability_QuickDash",accent="C389FF"},
 {id="Shop",art="Nav_Shop",accent="FF748B"},
 {id="Career",art="MapEmblem",accent="63EAFF",short="Stats"},
 {id="Leaderboard",art="Nav_Trophy",accent="FFD056",label="Rankings",short="Ranks"},
 {id="Friends",target="Party",accent="50ECAF",short="Party"},
 {id="Settings",art="Nav_Settings",accent="B8C9EE",short="Setup",tile=Vector2.new(512,512)},
}

local function gloss(parent,name,pos,size,color,radius)
 local face=make("Frame",{Name=name,Position=pos,Size=size,BackgroundColor3=color},parent)
 Theme.corner(face).CornerRadius=UDim.new(radius,0)
 return face
end
local function title(parent,name,str,pos,size)
 local t=Theme.label(parent,name,str,pos,size,17,white,true)
 t.TextScaled=true
 t.TextXAlignment=Enum.TextXAlignment.Center
 return t
end
local function finish(parent,stops)
 local keys={}
 for i,stop in ipairs(stops) do keys[i]=ColorSequenceKeypoint.new(stop[1],hex(stop[2])) end
 return make("UIGradient",{Rotation=90,Color=ColorSequence.new(keys)},parent)
end

-- A single repeated twill layer per surface, independent of resolution. Keep
-- plain bevels on clients without support for the newer gradient modes.
local function weave(parent,radius,scale,opacity)
 local fabric=gloss(parent,"Twill",rel(0,0),rel(1,1),white,radius)
 fabric.BackgroundTransparency=1
 local g=Sky.gradient(fabric,white,white,32)
 g.Transparency=NumberSequence.new({
  NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(.32,1),
  NumberSequenceKeypoint.new(.37,0),NumberSequenceKeypoint.new(.84,0),NumberSequenceKeypoint.new(.9,1),
  NumberSequenceKeypoint.new(1,1),
 })
 local ok=pcall(function()
  g.Scale=scale
  g.TileMode=Enum.GradientTileMode.Repeat
 end)
 if ok then fabric.BackgroundTransparency=1-opacity else fabric:Destroy() end
end

local function depth(obj,offset,softness)
 if not pcall(function()
  make("UIShadow",{Color=hex("030C26"),BlurRadius=UDim.new(0,softness),Offset=px(0,offset),Transparency=.36},obj)
 end) then
  local shade=Theme.shadow(obj,offset)
  shade.BackgroundColor3=navy
  shade.BackgroundTransparency=.48
 end
end

-- A pair of enamel player pins. No thumbnail fetch or dependency on avatar
-- permissions, and the silhouette remains legible at 32px.
local function friendsIcon(button)
 local pair=make("Frame",{Name="PartyIcon",AnchorPoint=middle,BackgroundTransparency=1,ZIndex=7},button)
 local function pin(x,y,size,top,mid,base)
  local body=make("Frame",{Name="Member",Size=rel(size,size),Position=rel(x,y),BackgroundTransparency=1},pair)
  local bust=gloss(body,"Jersey",rel(0,.60),rel(1,.4),white,.45)
  Theme.stroke(bust,navy,1.25,.12)
  finish(bust,{{0,top},{.3,mid},{1,base}})
  local head=gloss(body,"Head",rel(.16,0),rel(.68,.68),white,.37)
  head.ZIndex=bust.ZIndex+1
  Theme.stroke(head,navy,1.35,.1)
  finish(head,{{0,top},{.24,mid},{.7,mid},{1,base}})
  local glint=gloss(head,"Glint",rel(.14,.09),rel(.36,.12),white,.5)
  glint.BackgroundTransparency=.32
  for _,u in {.28,.60} do gloss(head,"Eye",rel(u,.36),rel(.12,.25),navy,.5) end
 end
 pin(.36,.05,.61,"CAFCFF","68CAFF","3476E8")
 pin(.04,.16,.76,"EEFFD8","62FFBC","00A880")
 return pair
end

local function invitationBadge(button,root)
 local disk=gloss(button,"PartyInvites",rel(.78,.13),rel(.256,.256),white,.5)
 disk.ZIndex=12
 disk.AnchorPoint=middle
 make("UIAspectRatioConstraint",{AspectRatio=1},disk)
 make("UISizeConstraint",{MinSize=Vector2.new(15,15),MaxSize=Vector2.new(23,23)},disk)
 Theme.stroke(disk,navy,1.5,.04)
 Sky.gradient(disk,hex("FF7559"),hex("EA2155"))
 local count=title(disk,"Count","",rel(.1,.08),rel(.8,.8))
 local function update()
  local n=tonumber(root:GetAttribute("PartyInvites")) or 0
  disk.Visible=n>0
  count.Text=n>9 and "9+" or tostring(n)
 end
 root:GetAttributeChangedSignal("PartyInvites"):Connect(update)
 update()
end
local function lockChip(button)
 button:SetAttribute("SkyStyle","dock")
 Theme.corner(button).CornerRadius=UDim.new(.23,0)
 Theme.stroke(button,hex("A9DDFF"),1.4,.1)
 button.BackgroundColor3=white
 local icon=make("Frame",{Name="Padlock",BackgroundTransparency=1,AnchorPoint=middle,Position=rel(.19,.5),Size=rel(.127,.49)},button)
 make("UIAspectRatioConstraint",{AspectRatio=.87},icon)
 local hook=gloss(icon,"Shackle",rel(.21,.06),rel(.58,.68),white,.47)
 hook.BackgroundTransparency=1;Theme.stroke(hook,white,1.7,0)
 gloss(icon,"Case",rel(0,.41),rel(1,.59),white,.25)
 gloss(icon,"Hole",rel(.426,.59),rel(.148,.25),navy,.5)
 title(button,"State","",rel(.29,.22),rel(.61,.56))
end
function Nav:setLock(enabled)
 local button=self.UI.ShiftLockToggle
 button.Text=""
 if self.LockOn==enabled then return end
 self.LockOn=enabled
 button.State.Text=enabled and "LOCK: ON" or "LOCK: OFF"
 Sky.gradient(button,enabled and hex("099B91") or hex("28496D"),enabled and hex("00506F") or navy)
 button.Padlock.Case.BackgroundColor3=enabled and hex("74FFCF") or white
end

local function highlight(button,callback)
 local over,focused=false,false
 local function update()
  callback((over or focused) and button.Parent.Visible and button.Visible)
 end
 button.MouseEnter:Connect(function() over=true;update() end)
 button.MouseLeave:Connect(function() over=false;update() end)
 button.SelectionGained:Connect(function() focused=true;update() end)
 button.SelectionLost:Connect(function() focused=false;update() end)
 button.Parent:GetPropertyChangedSignal("Visible"):Connect(function()
  if not button.Parent.Visible and (over or focused) then
   over=false
   focused=false
   update()
  end
 end)
end

local function playButton(parent,ui)
 local play=make("TextButton",{Name="FindMatch",Text="",BackgroundColor3=white,AutoButtonColor=false,
  AnchorPoint=middle,Selectable=true,SelectionOrder=-1},parent)
 Theme.corner(play).CornerRadius=UDim.new(.235,0)
 local rim=Theme.stroke(play,hex("052549"),2,0)
 depth(play,5,8)
 finish(play,{{0,"FAFFEA"},{.36,"85FFED"},{.71,"018FBC"},{1,"02519D"}})
 local face=gloss(play,"Surface",px(2,2),UDim2.new(1,-4,1,-6),white,.2)
 finish(face,{{0,"61FFE5"},{.19,"20E4D8"},{.54,"03B7D9"},{.56,"00A4CD"},{1,"0074D7"}})
 weave(face,.2,.065,.075)
 local gleam=gloss(face,"Specular",rel(.04,.025),rel(.92,.048),white,.5)
 local shine=Sky.gradient(gleam,white,white,0)
 shine.Transparency=NumberSequence.new({
  NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(.29,.17),NumberSequenceKeypoint.new(.72,.15),NumberSequenceKeypoint.new(1,1),
 })
 local arrows={}
 for _,dir in {-1,1} do
  local arrow=make("Frame",{Name="Chevron",Position=rel(.5+.37*dir,.5),AnchorPoint=middle,
   Size=rel(.14,.54),BackgroundTransparency=1},face)
  make("UIAspectRatioConstraint",{AspectRatio=1},arrow)
  for i=1,2 do
   for _,sign in {-1,1} do
    local side=gloss(arrow,"Wing",rel(.5+(i==1 and -.15 or .23)*dir,.5+.185*sign),
     rel(.55,.18),i==1 and hex("FFFCA0") or white,.25)
    side.AnchorPoint=middle
    side.Rotation=dir*sign*53
    side.BackgroundTransparency=i==1 and .08 or .55
   end
  end
  arrows[dir]=arrow
 end
 local function lettering(name,y)
  local t=title(face,name,"PLAY",rel(.215,y),rel(.57,.82))
  t.FontFace=Font.fromName("Montserrat",Enum.FontWeight.Heavy,Enum.FontStyle.Italic)
  t.TextStrokeColor3=hex("034C87")
  t.TextStrokeTransparency=.38
  return t
 end
 local shadow=lettering("TypeDepth",.133)
 shadow.TextColor3=hex("004981")
 shadow.TextTransparency=.24
 lettering("PlayLabel",.085).ZIndex=shadow.ZIndex+1
 Theme.Motion.button(play)
 highlight(play,function(on)
  Theme.Motion.tween(rim,{Color=on and hex("FFFDA6") or hex("052549")},.14)
  if not Theme.Motion.Reduced() then
   for dir,arrow in pairs(arrows) do
    Theme.Motion.tween(arrow,{Position=rel(.5+(on and .335 or .37)*dir,.5)},.17)
   end
  end
 end)
 play.Activated:Connect(function()ui:open("FindMatch")end)
 return play
end

local function dock(parent)
 local base=gloss(parent,"Dock",rel(0,1),rel(1,1),white,.17)
 base.AnchorPoint=Vector2.new(0,1)
 base.ZIndex=2
 base.BackgroundTransparency=.025
 finish(base,{{0,"304B70"},{.24,"1A3050"},{.7,"0D1C38"},{1,"09142D"}})
 weave(base,.17,.013,.035)
 local edge=Theme.stroke(base,white,1.65,0)
 finish(edge,{{0,"C8F7FF"},{.31,"79B0CD"},{.78,"446BA1"},{1,"121D42"}})
 depth(base,5,9)
 local line=make("Frame",{Name="TopSeam",Position=px(12,2),Size=UDim2.new(1,-24,0,1),BackgroundColor3=white},base)
 line.BackgroundTransparency=.7
 for i=1,#buttons-1 do
  local divider=make("Frame",{Name="Divider",Position=rel(i/#buttons,.56),AnchorPoint=middle,
   Size=UDim2.new(0,1,.75,0),Rotation=8,BackgroundColor3=hex("B0CEFF")},base)
  Sky.gradient(divider,white,white).Transparency=NumberSequence.new({
   NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(.5,.61),NumberSequenceKeypoint.new(1,1)})
 end
 return base
end

local function dockItem(parent,row,i,ui)
 local accent=hex(row.accent)
 local button=make("ImageButton",{Name=row.id,Image="",AutoButtonColor=false,BackgroundTransparency=1,
  Selectable=true,SelectionOrder=i,LayoutOrder=i,AnchorPoint=Vector2.new(.5,1),
  Position=rel((i-.5)/#buttons,1),ZIndex=4},parent)
 button.Activated:Connect(function() ui:open(row.target or row.id) end)
 local glow=make("Frame",{Name="Halo",Position=rel(.5,.49),Size=rel(1,.93),AnchorPoint=middle,
  BackgroundColor3=accent,BackgroundTransparency=.72,ZIndex=1},button)
 local wash=Sky.gradient(glow,white,white)
 if not pcall(function() wash.Type=Enum.GradientType.Elliptical end) then
  Theme.corner(glow).CornerRadius=UDim.new(.5,0)
 end
 wash.Transparency=NumberSequence.new(0,1)
 local stripe=gloss(button,"Accent",rel(.5,.992),rel(.43,.033),accent,.5)
 stripe.AnchorPoint=middle
 local icon
 if row.tile then
  icon=make("ImageLabel",{Name=row.art.."Icon",BackgroundTransparency=1,ZIndex=button.ZIndex+3,
   Image=atlas,ImageRectOffset=row.tile,ImageRectSize=Vector2.new(512,512),
   AnchorPoint=middle,ScaleType=Enum.ScaleType.Fit},button)
 elseif row.id=="Friends" then
  icon=friendsIcon(button)
  invitationBadge(button,ui.Gui.Root)
 else
  icon=Icons.add(button,row.art,UDim2.new(),UDim2.new())
 end
 Theme.Motion.art(button,icon,nil,i%2==0 and 5 or -5)
 local caption=title(button,"NavLabel",row.label or row.id,rel(.5,.788),rel(.94,.239))
 caption.AnchorPoint=middle
 caption.ZIndex=icon.ZIndex+1
 caption.TextStrokeColor3=navy
 caption.TextStrokeTransparency=.34
 highlight(button,function(on)
  Theme.Motion.tween(glow,{BackgroundTransparency=on and .4 or .72},.17)
  Theme.Motion.tween(caption,{TextColor3=on and accent:Lerp(white,.45) or white},.14)
  Theme.Motion.tween(stripe,{Size=rel(on and .82 or .43,on and .05 or .033)},.18)
 end)
 return button,icon
end

function Nav.new(ui)
 local self=setmetatable({UI=ui,Buttons={},Icons={}},Nav)
 self.Root=make("Frame",{Name="Navigation",AnchorPoint=Vector2.new(.5,1),BackgroundTransparency=1},ui.Gui.Root)
 lockChip(ui.ShiftLockToggle)
 self:setLock(false)
 self.Play=playButton(self.Root,ui)
 self.Base=dock(self.Root)
 for i,row in ipairs(buttons) do
  local button,icon=dockItem(self.Root,row,i,ui)
  self.Buttons[i]=button
  self.Icons[i]=icon
  if i>1 then
   button.NextSelectionLeft=self.Buttons[i-1]
   self.Buttons[i-1].NextSelectionRight=button
  end
 end
 self.Play.NextSelectionDown=self.Buttons[4]
 -- Fall back to the previous approved illustrations if the sheet is
 -- unavailable. The container still owns the press/hover animation.
 task.spawn(function()
  local loaded=false
  pcall(function()
   Provider:PreloadAsync({self.Icons[1]},function(_,status)loaded=status==Enum.AssetFetchStatus.Success end)
  end)
  if loaded or not self.Root.Parent then return end
  for i,row in ipairs(buttons) do
   if row.tile and not self.Icons[i].IsLoaded then
    local icon=self.Icons[i]
    icon.Image=""
    Icons.add(icon,row.art,UDim2.new(),rel(1,1))
   end
  end
 end)
 ui.Remaining.FontFace=Theme.Fonts.Amount
 ui.Remaining.TextWrapped=true
 ui.Remaining.TextXAlignment=Enum.TextXAlignment.Center
 ui.Room.TextXAlignment=Enum.TextXAlignment.Center
 ui.Room.FontFace=Theme.Fonts.Amount;ui.Room.TextColor3=Color3.fromHex('424C60')
 ui.Room.TextScaled=true
 Theme.make("UITextSizeConstraint",{MinTextSize=12,MaxTextSize=15},ui.Room)
 return self
end
function Nav:attachLab(button)
 self.LabButton=button
 button:SetAttribute("SkyStyle","dock")
 button.BackgroundColor3=navy;button.BackgroundTransparency=.16;button.TextColor3=white
 Theme.stroke(button,hex("B6D6FF"),1,.2)
 self:resize()
end

function Nav:refresh(lobby)
 local ui=self.UI
 local playing=ui.State.Phase=="Playing" or ui.State.Phase=="Preparation"
 if lobby~=nil then self.Root.Visible=lobby end
 if ui.SearchStatus then ui.SearchStatus.Open.NextSelectionDown=self.Root.Visible and self.Buttons[4] or nil end
 local action=ui.QueueMode~=nil and ui.SearchStatus and ui.SearchStatus.Open or self.Play
 if self.Primary~=action then
  self.Primary=action
  self.Play.Visible=action==self.Play
  for _,button in ipairs(self.Buttons) do button.NextSelectionUp=action end
 end
 local w=ui.Gui.Root.AbsoluteSize.X
 ui.Top.Visible=not ui.CourtActive and not ui.Panel and not ui.Results.Visible and ui.State.Phase~="Results" and (not playing or w>=670)
 if self.TopLeft then ui.ShiftLockToggle.Position=px(self.TopLeft.X,self.TopLeft.Y) end
end

function Nav:resize()
 local ui=self.UI
 local size=ui.Gui.Root.AbsoluteSize
 local w,h=size.X,size.Y
 if w<1 or h<1 then return end
 local compact=h<510 or w<450
 local small=compact or w<670
 local leftMargin=small and 10 or math.clamp(math.round(w*.023),16,40)
 local topY=small and 7 or 13
 local topH=small and 32 or math.clamp(math.round(h*.046),34,42)
 local lockWidth=math.round(topH*(small and 3.18 or 3.62))
 self.TopLeft=Vector2.new(leftMargin,topY)
 ui.ShiftLockToggle.Size=px(lockWidth,topH)
 ui.Currency:resize(size)

 -- Fit the illustrated dock between the mobile movement controls.
 local portrait=h>w
 local inset=compact and 10 or math.clamp(math.round(h*.037),16,50)
 if UIS.TouchEnabled and portrait then inset=math.clamp(h*.21,112,184) end
 local labAbove=UIS.TouchEnabled or w<520
 local reserve=UIS.TouchEnabled and not portrait and math.min(.34*w,290) or 16
 if self.LabButton and not labAbove then reserve=math.max(reserve,(leftMargin+102)*2) end
 local available=math.max(w-reserve,math.min(w-16,300))
 local width=math.floor(math.min(available,math.clamp(math.min(w*.62,h*1.06),474,850)))
 local slot=width/#buttons
 local height=math.clamp(math.floor(width*.083),43,70)
 local gap=math.clamp(math.floor(height*.57),21,40)
 local playH=math.clamp(math.floor(height*.86),40,58)
 local playW=math.clamp(math.floor(width*.29),144,234)
 local total=height+gap+playH
 self.Root.Size=px(width,total)
 self.Root.Position=UDim2.new(.5,0,1,-inset)
 self.Base.Size=UDim2.new(1,0,0,height)
 self.Play.Size=px(playW,playH)
 self.Play.Position=UDim2.new(.5,0,0,math.floor(playH*.5))
 for i,b in self.Buttons do
  local bh=math.round(height*1.25)
  b.Size=UDim2.new(1/#buttons,0,0,bh)
  local side=math.min(math.round(slot-5),math.round(height*(i==3 and .99 or .87)))
  self.Icons[i].Position=rel(.5,.315)
  self.Icons[i].Size=px(side,side)
  local row=buttons[i]
  b.NavLabel.Text=(slot<57 and row.short) or row.label or row.id
 end
 if ui.SearchStatus then
  ui.SearchStatus.Position=UDim2.new(.5,0,1,-inset-height-gap)
 end
 if self.LabButton then
  local lab=self.LabButton
  lab.Size=px(small and 76 or 94,small and 26 or 31)
  lab.TextSize=small and 12 or 14
  lab.Position=labAbove and px(leftMargin,topY+topH+7) or UDim2.new(0,leftMargin,1,-inset-32)
 end

 local match=ui.Hud.MatchTop
 local left=leftMargin+lockWidth+8
 local right=w-(w>=670 and (h<470 and 141 or 182) or 8)
 local barWidth=math.max(1,math.min(336,math.floor(right-left)))
 local barHeight=compact and 44 or 50
 local timerWidth=compact and 74 or 84
 local x=math.clamp(math.floor((w-barWidth)*.5),left,math.max(left,right-barWidth))
 match.Size=UDim2.fromOffset(barWidth,barHeight)
 match.Position=UDim2.fromOffset(x,compact and 6 or 12)
 local showRoom=barWidth>=288
 local timerX=math.floor((barWidth-timerWidth)/(showRoom and 2 or 1))
 ui.Timer.Position=UDim2.fromOffset(timerX,0);ui.Timer.Size=UDim2.fromOffset(timerWidth,barHeight)
 ui.Timer.TextXAlignment=Enum.TextXAlignment.Center;ui.Timer.TextSize=compact and 20 or 23
 ui.Remaining.Position=UDim2.fromOffset(5,0);ui.Remaining.Size=UDim2.fromOffset(timerX-10,barHeight)
 ui.Remaining.TextSize=compact and 13 or 15
 ui.Room.Visible=showRoom
 ui.Room.Position=UDim2.fromOffset(timerX+timerWidth+5,0)
 ui.Room.Size=UDim2.fromOffset(math.max(0,barWidth-timerX-timerWidth-10),barHeight)
 self.UI.Hud.PowerMeter.Size=UDim2.fromOffset(300,66);self.UI.PowerHint.TextSize=16;self.UI.PowerHint.Size=UDim2.fromOffset(208,23);self.UI.PowerText.Position=UDim2.fromOffset(236,6);self.UI.PowerText.Size=UDim2.fromOffset(46,23);self.UI.PowerText.TextSize=16
 self.UI.PowerMeter.Gradient.Position=UDim2.fromOffset(14,36);self.UI.PowerMeter.Gradient.Size=UDim2.new(1,-28,0,18)
 self:refresh()
end
return Nav
