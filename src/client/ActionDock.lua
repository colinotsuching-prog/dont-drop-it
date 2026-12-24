-- The three match actions. HIT is the largest. A bright tile can be used now, a
-- dark one refills from the bottom around a large countdown, a grey one waits.
-- Mouse and controller players get a row at the bottom edge. Touch screens and
-- small windows get a thumb cluster in the bottom right corner.
local UIS=game:GetService("UserInputService")
local Theme=require(script.Parent.UITheme)
local Kit=require(script.Parent.UIKit)
local Icons=require(script.Parent.UIIcons)
local Controls=require(script.Parent.KeybindController)
local Loader=require(script.Parent.VisualAssetLoader)
local Config=require(game.ReplicatedStorage.DontDrop.Config)
local Dock={}
Dock.__index=Dock
local px,rel=UDim2.fromOffset,UDim2.fromScale
local C=Kit.Colors
local middle=Vector2.new(.5,.5)
local waiting={WAIT=true,FROZEN=true}
local live={CHARGING=true,ACTIVE=true}

local function look(tile,mood)
 if tile.Mood==mood then return end
 local before=tile.Mood
 tile.Mood=mood
 local cooling=mood=="Cooling"
 local color=mood=="Live" and C.Go or mood=="Waiting" and C.Track or cooling and tile.Color:Lerp(C.Ink,.15) or tile.Color
 tile.Fill.BackgroundColor3=color
 tile.Button.BackgroundColor3=(cooling and tile.Dark or color):Lerp(C.Ink,.26)
 tile.Icon.ImageTransparency=(cooling or mood=="Waiting") and .5 or 0
 tile.Timer.TextSize=cooling and tile.Big or 14
 tile.Timer.Position=cooling and rel(0,0) or UDim2.new(0,0,1,-20)
 tile.Timer.Size=cooling and rel(1,1) or UDim2.new(1,0,0,18)
 -- One small bounce says the wait is over.
 if before=="Cooling" and mood=="Ready" and not Theme.Motion.Reduced() then
  tile.Pop.Scale=1.25
  Theme.Motion.tween(tile.Pop,{Scale=1},.25,Enum.EasingStyle.Back,"ready")
 end
end

local function action(parent,id,title,icon,color)
 local button=Theme.make("TextButton",{Name=id,Text="",AutoButtonColor=false},parent)
 Kit.corner(button)
 Kit.outline(button)
 local dark=color:Lerp(C.Ink,.6)
 local edge=Kit.Line.Card
 local plate=Kit.box(button,"Plate",{Position=px(edge,edge),Size=UDim2.new(1,-edge*2,1,-edge*2-Kit.Lip),BackgroundColor3=dark})
 Theme.corner(plate,Kit.Radius.Card-edge)
 local fill=Kit.box(plate,"Fill",{AnchorPoint=Vector2.new(0,1),Position=rel(0,1),Size=rel(1,1),ZIndex=1})
 Theme.corner(fill,Kit.Radius.Card-edge)
 local image=Icons.add(plate,icon,UDim2.new(),px(48,48))
 local pop=Theme.make("UIScale",{Name="ReadyScale"},image)
 local timer=Kit.text(plate,"Cooldown","READY","Button",{TextSize=14,TextXAlignment=Enum.TextXAlignment.Center,ZIndex=image.ZIndex+2})
 -- Key and name share one line above the tile, so nothing covers the picture.
 local header=Kit.clear(button,"Header")
 local row=Theme.make("UIListLayout",{FillDirection=Enum.FillDirection.Horizontal,VerticalAlignment=Enum.VerticalAlignment.Center,
  HorizontalAlignment=Enum.HorizontalAlignment.Center,Padding=UDim.new(0,Kit.Space.XS),SortOrder=Enum.SortOrder.LayoutOrder},header)
 local cap,key=Kit.pill(header,"KeyCap","",C.Paper,{LayoutOrder=1,Visible=false})
 local name=Kit.text(header,"ActionName",title,"Button",{TextSize=16,LayoutOrder=2,AutomaticSize=Enum.AutomaticSize.X,Size=UDim2.new(0,0,1,0)})
 key.Name="Key"
 key.TextSize=14
 Theme.corner(cap,8)
 Kit.press(button,plate)
 Kit.focus(button)
 local item={Button=button,Title=name,Header=header,Row=row,Cap=cap,Key=key,Timer=timer,Fill=fill,Icon=image,Pop=pop,Color=color,Dark=dark,Big=28}
 look(item,"Ready")
 return item
end

-- UI.lua owns the power meter and keeps writing its text, mask and glow. Its
-- place depends on this dock, so its outline and colours are set here too.
local function dressMeter(ui)
 local meter=ui.PowerMeter
 local shadow=meter.Parent:FindFirstChild(meter.Name.."Shadow")
 if shadow then shadow.BackgroundTransparency=1 end
 meter.BackgroundTransparency=1
 Kit.corner(meter)
 -- The pulsing glow is the meter's own stroke. The ink line needs a plate.
 local plate=Kit.box(meter,"Plate",{Size=rel(1,1),ZIndex=1})
 Kit.corner(plate)
 Kit.outline(plate)
 ui.PowerGlow.Color=C.Sun
 Kit.voice(ui.PowerHint,"Number",16)
 Kit.voice(ui.PowerText,"Number",16)
 local rail=meter.Gradient
 Theme.corner(rail,9)
 Kit.outline(rail,Kit.Line.Fine)
 ui.PowerMask.BackgroundColor3=C.Track
 ui.PowerMask.BackgroundTransparency=.08
 Theme.corner(ui.PowerMask,9)
 ui.PowerIndicator.BackgroundColor3=C.Paper
 Kit.outline(ui.PowerIndicator,1)
end

function Dock.new(ui)
 local self=setmetatable({UI=ui},Dock)
 self.Root=Kit.clear(ui.Hud,"Actions",{Visible=false})
 self.Scale=Kit.scale(self.Root,1)
 self.Hit=action(self.Root,"TouchCharge","HIT","MapEmblem",C.Sun)
 self.Dash=action(self.Root,"Dash","DASH","Ability_QuickDash",C.Sky)
 self.Ability=action(self.Root,"Ability","ABILITY","Ability_DoubleJump",C.Grape)
 self.Hit.Big=32
 ui.AbilityButton=self.Ability.Button
 ui.TouchCharge=self.Hit.Button
 ui.DashButton=self.Dash.Button
 ui.AbilityCooldown=self.Ability.Timer
 ui.DashCooldown=self.Dash.Timer
 dressMeter(ui)
 return self
end

function Dock:setAbility(definition)
 if not definition or self.Definition==definition then return end
 self.Definition=definition
 self.Ability.Title.Text=string.upper(definition.Name)
 Loader.apply(self.Ability.Icon,"ImageContent",Icons.AbilityNames[definition.Id])
end

local function place(tile,x,y,size,line)
 Kit.place(tile.Button,x,y,size,size)
 local art=size>=96 and 64 or size>=80 and 48 or 40
 -- Sit the picture in the space above the status line.
 Icons.place(tile.Icon,px((size-6-art)*.5,(size-10-18-art)*.5+1),px(art,art))
 tile.Header.Position=px(0,-line)
 tile.Header.Size=px(size,line-4)
end

function Dock:resize(size)
 local view=Kit.screen(size)
 local corner=UIS.TouchEnabled or view.Compact
 local s=corner and math.min(view.Scale,1.4) or view.Scale
 local margin=16
 local small,big=corner and 72 or 80,corner and 96 or 104
 local line=corner and 20 or 28
 local w,h
 if corner then
  w,h=small+8+big,line+small+4+line+big
  place(self.Dash,0,h-small,small,line)
  place(self.Hit,small+8,h-big,big,line)
  place(self.Ability,small+8+(big-small)*.5,line,small,line)
  self.Ability.Header.Size=px(small+(big-small)*.5,line-4)
 else
  w,h=small*2+big+48,line+big
  place(self.Dash,0,h-small,small,line)
  place(self.Hit,small+24,h-big,big,line)
  place(self.Ability,small+big+48,h-small,small,line)
 end
 -- Long ability names grow into free space: towards the court in the corner,
 -- away from HIT in the row.
 self.Ability.Row.HorizontalAlignment=corner and Enum.HorizontalAlignment.Right or Enum.HorizontalAlignment.Left
 for _,tile in {self.Hit,self.Dash,self.Ability} do tile.Title.TextSize=corner and 14 or 16 end
 self.Scale.Scale=s
 self.Root.Size=px(w,h)
 self.Root.AnchorPoint=Vector2.new(corner and 1 or .5,1)
 self.Root.Position=corner and UDim2.new(1,-margin,1,-margin) or UDim2.new(.5,0,1,-margin)

 -- The meter shares the bottom edge with the thumb cluster when there is room
 -- between the stick and the buttons. Otherwise it sits just above the dock.
 local meter=self.UI.PowerMeter
 local wide=300
 local room=(size.X*.5-margin-w*s-8)*2
 local beside=corner and room>=wide*.88
 local scale=beside and math.min(room/wide,s) or math.min((size.X-margin*2)/wide,s)
 Kit.scale(meter,scale)
 meter.Position=UDim2.new(.5,0,1,beside and -12 or -margin-math.ceil(h*s)-8)
end

local function paint(tile,key,seconds,duration,status)
 if tile.KeyText~=key then
  tile.KeyText=key
  tile.Cap.Visible=key~=nil
  if key then
   tile.Key.Text=key
   tile.Cap.Size=px(math.max(24,#key*9+12),24)
  end
 end
 local cooling=seconds>0
 look(tile,cooling and "Cooling" or waiting[status] and "Waiting" or (live[status] or status:find("ON$")) and "Live" or "Ready")
 tile.Timer.Text=cooling and string.format("%.1f",math.ceil(seconds*10)/10) or status
 tile.Fill.Size=rel(1,math.clamp(1-seconds/math.max(duration or 1,.1),0,1))
end
function Dock:update(active,canHit,stamp,dashUntil,abilityUntil,state)
 self.Root.Visible=active
 if not active then return end
 local kind=UIS:GetLastInputType()
 local pad=kind.Name:match("^Gamepad")
 local touch=kind==Enum.UserInputType.Touch or UIS.TouchEnabled and not UIS.KeyboardEnabled and not pad
 local ui=self.UI
 local function key(action,gamepad)
  if touch then return nil end
  return pad and gamepad or Controls.label(action)
 end
 local def=self.Definition
 local armed=state and state.Until>stamp
 local hitKey=not touch and (pad and "RT" or "CLICK") or nil
 local stop=ui.TimeStopped
 if stop then
  local mine=stop.Caster==game.Players.LocalPlayer.UserId
  paint(self.Hit,hitKey,0,1,"FROZEN")
  paint(self.Dash,key("Dash","X"),0,1,"FROZEN")
  paint(self.Ability,key("Ability","Y"),0,1,mine and "ACTIVE" or "FROZEN")
  return
 end
 local ready=touch and "HOLD" or pad and "HOLD RT" or "READY"
 paint(self.Hit,hitKey,(ui.HitUntil or 0)-stamp,Config.HitCooldown,ui.Charging and "CHARGING" or canHit and ready or "WAIT")
 paint(self.Dash,key("Dash","X"),dashUntil-stamp,ui.DashDuration or Config.DashCooldown,ui.Profile.Style=="Volt" and "HOLD" or "READY")
 if def and def.Passive then
  paint(self.Ability,nil,0,1,"PASSIVE")
 elseif armed then
  paint(self.Ability,key("Ability","Y"),0,1,string.format("%.1fs ON",state.Until-stamp))
 else
  paint(self.Ability,key("Ability","Y"),abilityUntil-stamp,def and def.Cooldown,"READY")
 end
end
return Dock
