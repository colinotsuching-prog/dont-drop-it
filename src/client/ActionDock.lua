local UIS=game:GetService("UserInputService")
local Theme=require(script.Parent.UITheme)
local Sky=require(script.Parent.SkyTheme)
local Icons=require(script.Parent.UIIcons)
local Controls=require(script.Parent.KeybindController)
local Loader=require(script.Parent.VisualAssetLoader)
local Config=require(game.ReplicatedStorage.DontDrop.Config)
local Dock={}
Dock.__index=Dock
local px,hex=UDim2.fromOffset,Color3.fromHex

local function caption(parent,name,text,pos,size,limit)
 local label=Theme.label(parent,name,text,pos,size,limit,Sky.White,true)
 label.TextScaled=true
 label.TextXAlignment=Enum.TextXAlignment.Center
 Theme.make("UITextSizeConstraint",{MinTextSize=9,MaxTextSize=limit},label)
 Theme.Lettering.outline(label,.101)
 return label
end

local function tile(parent,x,id,title,icon,top,bottom)
 local button=Theme.make("TextButton",{Name=id,Text="",AutoButtonColor=false,Position=px(x,26),Size=px(100,94),BackgroundTransparency=1},parent)
 local face=Theme.make("Frame",{Name="Plate",Rotation=3,Position=px(2,0),Size=px(95,91),BackgroundColor3=Sky.White},button)
 Theme.corner(face,15)
 Theme.stroke(face,hex("D3F4FF"),2,0)
 Sky.gradient(face,hex(top),hex(bottom),67)
 local shadow=Theme.shadow(face,6)
 shadow.Rotation=face.Rotation;shadow.BackgroundColor3=hex("0C195F");shadow.BackgroundTransparency=.1
 local titleLabel=caption(button,"ActionName",title,px(-10,-27),px(120,25),21)
 local image=Icons.add(button,icon,px(11,4),px(72,68))
 Theme.Motion.art(button,image,nil,-6)
 local key=caption(button,"Key","",px(64,3),px(37,29),18)
 key.ZIndex=image.ZIndex+2;key.BackgroundTransparency=.05;key.BackgroundColor3=hex("161846")
 Theme.corner(key,7);Theme.stroke(key,hex("99D0FF"),1.5,.1)
 local timer=caption(button,"Cooldown","READY",px(2,65),px(96,22),16)
 timer.ZIndex=image.ZIndex+1
 local track=Theme.make("Frame",{Name="Track",Size=px(74,5),Position=px(13,88),BackgroundColor3=Sky.Ink},button)
 Theme.corner(track,3)
 local fill=Theme.make("Frame",{Name="Fill",Size=UDim2.fromScale(1,1),BackgroundColor3=hex("7AFFDB")},track)
 Theme.corner(fill,3)
 return {Button=button,Title=titleLabel,Key=key,Timer=timer,Fill=fill,Icon=image}
end

function Dock.new(ui)
 local self=setmetatable({UI=ui},Dock)
 self.Root=Theme.make("Frame",{Name="Actions",AnchorPoint=Vector2.new(.5,1),Position=UDim2.new(.5,0,1,-20),Size=px(352,128),BackgroundTransparency=1,Visible=false},ui.Hud)
 self.Scale=Theme.make("UIScale",{},self.Root)
 self.Hit=tile(self.Root,0,"TouchCharge","HIT","MapEmblem","75D9FF","1C65E5")
 self.Hit.Title.Position=px(-18,-27)
 self.Hit.Title.Size=px(136,25)
 self.Dash=tile(self.Root,126,"Dash","DASH","Ability_QuickDash","7CCBFF","314EEE")
 self.Ability=tile(self.Root,252,"Ability","ABILITY","Ability_DoubleJump","B899FF","5539E1")
 ui.AbilityButton=self.Ability.Button
 ui.TouchCharge=self.Hit.Button
 ui.DashButton=self.Dash.Button
 ui.AbilityCooldown=self.Ability.Timer
 ui.DashCooldown=self.Dash.Timer
 return self
end

function Dock:setAbility(definition)
 if not definition or self.Definition==definition then return end
 self.Definition=definition
 self.Ability.Title.Text=string.upper(definition.Name)
 Loader.apply(self.Ability.Icon,"ImageContent",Icons.AbilityNames[definition.Id])
end

function Dock:resize(size)
 local small=size.Y<510 or size.X<550
 local usable=math.max(175,size.X-(UIS.TouchEnabled and 210 or 36))
 local scale=math.clamp(math.min(usable/352,size.Y/615),.52,1.18)
 self.Scale.Scale=scale
 local margin=small and 8 or 18
 if UIS.TouchEnabled and size.X<470 then margin=107;self.Scale.Scale=math.clamp((size.X-50)/352,.58,.78)end
 self.Root.Position=UDim2.new(.5,0,1,-margin)
 local meter=self.UI.PowerMeter
 local meterScale=meter:FindFirstChildOfClass("UIScale") or Theme.make("UIScale",{},meter)
 meterScale.Scale=math.min(size.X/325,small and .65 or 1)
 meter.Position=UDim2.new(.5,0,1,-margin-math.ceil(128*self.Scale.Scale)-6)
end

local function paint(tile,key,seconds,duration,status)
 tile.Key.Visible=key~=nil
 if key then tile.Key.Text=key end
 local cooling=seconds>0
 tile.Timer.Text=cooling and string.format("%.1fs",math.ceil(seconds*10)/10) or status
 tile.Icon.ImageTransparency=(cooling or status=="WAIT") and .47 or 0
 tile.Fill.Size=UDim2.fromScale(math.clamp(1-seconds/math.max(duration or 1,.1),0,1),1)
 tile.Fill.BackgroundColor3=cooling and Theme.Colors.Gold or hex("7AFFDB")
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
 self.Hit.Title.Text=(touch or pad) and "HIT" or "LEFT CLICK TO HIT"
 local stop=ui.TimeStopped
 if stop then
  local mine=stop.Caster==game.Players.LocalPlayer.UserId
  paint(self.Hit,pad and "RT" or nil,0,1,"FROZEN")
  paint(self.Dash,key("Dash","X"),0,1,"FROZEN")
  paint(self.Ability,key("Ability","Y"),0,1,mine and "ACTIVE" or "FROZEN")
  return
 end
 local ready=touch and "HOLD" or pad and "HOLD RT" or "READY"
 paint(self.Hit,pad and "RT" or nil,(ui.HitUntil or 0)-stamp,Config.HitCooldown,ui.Charging and "CHARGING" or canHit and ready or "WAIT")
 paint(self.Dash,key("Dash","X"),dashUntil-stamp,ui.DashDuration or Config.DashCooldown,ui.Profile.Style=="Volt" and "HOLD" or "READY")
 if def and def.Passive then
  paint(self.Ability,nil,0,1,"PASSIVE")
 elseif armed then
  paint(self.Ability,key("Ability","Y"),0,1,string.format("%.1fs  ON",state.Until-stamp))
 else
  paint(self.Ability,key("Ability","Y"),abilityUntil-stamp,def and def.Cooldown,"READY")
 end
end
return Dock
