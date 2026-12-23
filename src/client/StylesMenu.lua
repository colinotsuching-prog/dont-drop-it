-- Slot selection and spins use the server's saved profile.
local Players=game:GetService("Players")
local Run=game:GetService("RunService")
local Tween=game:GetService("TweenService")
local Market=game:GetService("MarketplaceService")
local Lightning=require(script.Parent.StyleLightning)
local Progression=require(game.ReplicatedStorage.DontDrop.Progression)
local Config=require(game.ReplicatedStorage.DontDrop.StyleConfig)
local Theme=require(script.Parent.UITheme)
local make,rel,hex=Theme.make,UDim2.fromScale,Color3.fromHex
local player=Players.LocalPlayer
local center=Vector2.new(.5,.5)
local black,white,cyan,gold,violet=hex("080B19"),hex("FFFFFF"),hex("25F7FF"),hex("FFCF4A"),hex("C550FF")
local display=Font.fromName("Montserrat",Enum.FontWeight.Heavy,Enum.FontStyle.Italic)
local bold=Font.fromName("Montserrat",Enum.FontWeight.ExtraBold)
local rarity={Common=hex("DDE7F4"),Rare=hex("56BFFF"),Epic=hex("BB86FF"),Legendary=gold,Mythic=violet}
local Lucky=require(script.Parent.LuckyRewards)
local luckyList={}
for _,d in Config.List do if d.Rarity~="Common" then table.insert(luckyList,d) end end
local Menu={}
Menu.__index=Menu
local function place(node,x,y,w,h)
 node.AnchorPoint=center
 node.Position=rel(x,y)
 node.Size=rel(w,h)
 return node
end
local function box(parent,name,x,y,w,h,color)
 return place(make("Frame",{Name=name,BackgroundColor3=color or white,BackgroundTransparency=color and 0 or 1},parent),x,y,w,h)
end
local function text(parent,name,value,x,y,w,h,color,font)
 return place(make("TextLabel",{Name=name,BackgroundTransparency=1,FontFace=font or display,
  TextColor3=color or white,Text=value,TextScaled=true,TextWrapped=false},parent),x,y,w,h)
end
local function round(node,size)
 make("UICorner",{CornerRadius=UDim.new(size,0)},node)
end
local function gradient(node,a,b,angle)
 return make("UIGradient",{Rotation=angle or 90,Color=ColorSequence.new(a,b)},node)
end
local function panel(parent,name,x,y,w,h,color,callback)
 local p=callback and make("TextButton",{Name=name,Text="",AutoButtonColor=false},parent)
  or make("Frame",{Name=name},parent)
 place(p,x,y,w,h)
 p.BackgroundColor3=white
 round(p,.16)
 local g=gradient(p,black:Lerp(color,.18),black,72)
 local border=Theme.stroke(p,color,2,.04)
 if callback then
  p.Activated:Connect(callback)
  p.MouseEnter:Connect(function()border.Thickness=3 end)
  p.MouseLeave:Connect(function()border.Thickness=2 end)
 end
 return p,border,g
end
local function gleam(node,color)
 local rim=box(node,"Radiance",.5,.5,1,1)
 round(rim,.16)
 return Theme.stroke(rim,color,6,.74)
end

local function penumbra(parent,x,y,width,height)
 local shade=box(parent,"SoftShadow",x,y,width,height,hex("02061A"))
 shade.ZIndex=parent.ZIndex
 local feather=gradient(shade,white,white)
 if pcall(function() feather.Type=Enum.GradientType.Elliptical end) then
  feather.Transparency=NumberSequence.new({
   NumberSequenceKeypoint.new(0,.18),NumberSequenceKeypoint.new(.48,.4),
   NumberSequenceKeypoint.new(.8,.81),NumberSequenceKeypoint.new(1,1),
  })
 else
  -- Older renderers still get a soft, rounded contact patch.
  round(shade,.5)
  feather.Rotation=0
  feather.Transparency=NumberSequence.new({
   NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(.5,.61),NumberSequenceKeypoint.new(1,1),
  })
 end
end

local function elevate(node,depth)
 -- A single backing follows the source during a resize, selection or title pulse.
 local backing=Theme.shadow(node,0)
 backing.BackgroundTransparency=1
 penumbra(backing,.51,.5+depth*1.55,1.34,1.67)
 for i,layer in {{1.9,1.032,.72},{1,1.008,.19}} do
  local lip=box(backing,"Shadow"..i,.508,.5+depth*layer[1],layer[2],1,hex("030719"))
  lip.ZIndex=backing.ZIndex
  lip.BackgroundTransparency=layer[3]
  round(lip,.16)
 end
end

local function ramp(startColor,middle,endColor)
 return ColorSequence.new({
  ColorSequenceKeypoint.new(0,startColor),
  ColorSequenceKeypoint.new(.49,middle),
  ColorSequenceKeypoint.new(1,endColor),
 })
end

-- Leave the lobby and character visible through the center of the menu.
local function shadeEdges(menu)
 local root=menu.Root
 local screen=root:FindFirstAncestorOfClass("ScreenGui")
 -- Only this non-interactive wash extends behind the top bar and phone safe areas.
 local layer=make("ScreenGui",{Name="StyleLighting",ResetOnSpawn=false,ScreenInsets=Enum.ScreenInsets.None,
  ClipToDeviceSafeArea=false,DisplayOrder=screen.DisplayOrder-1},screen.Parent)
 local parent=root.Parent
 local function refresh()
  layer.Enabled=screen.Enabled and (parent==screen or parent.Visible) and root.Visible
 end
 local function watch(node,property)
  table.insert(menu.Links,node:GetPropertyChangedSignal(property):Connect(refresh))
 end
 watch(screen,"Enabled")
 watch(root,"Visible")
 if parent~=screen then watch(parent,"Visible") end
 refresh()
 menu.Lighting=layer
 local shade=box(layer,"EdgeShade",.5,.5,1,1,hex("02091F"))
 local fade=gradient(shade,white,white,0)
 fade.Transparency=NumberSequence.new({
  NumberSequenceKeypoint.new(0,.19),NumberSequenceKeypoint.new(.26,.75),
  NumberSequenceKeypoint.new(.48,.97),NumberSequenceKeypoint.new(.65,.83),
  NumberSequenceKeypoint.new(1,.23),
 })
 local top=box(layer,"CrownShade",.5,.24,1,.48,hex("040D2B"))
 gradient(top,white,white).Transparency=NumberSequence.new(.39,1)
end

local function highlight(parent,level,width)
 local line=box(parent,"Highlight",.5,level,width,.026,white)
 line.Size=UDim2.new(width,0,0,2)
 gradient(line,white,white,0).Transparency=NumberSequence.new({
  NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(.48,.32),NumberSequenceKeypoint.new(1,1),
 })
 return line
end

-- The header carries the emblem. Slot buttons contain text only.
local marks={
 Kairo={1,5,5,1,9,5,5,9,1,5,5,4,6,5,5,6},
 Flint={1,8,2,5,5,1,5,5,8,3,9,7,7,9,3,9,1,8},
 Zen={1,8,2,4,6,2,9,1,8,6,5,9,1,8,6,5},
 Aero={1,4,7,1,5,4,9,3,3,9,5,5,1,4},
 Echo={1,5,3,3,5,7,7,1,8,6,9,5},
 Mako={1,7,4,4,7,2,9,3,6,4,5,6,7,8,9,7,6,9,1,7},
 Dash={1,3,4,5,1,8,6,5,3,2,6,2,9,5,6,8},
 Rook={1,2,3,4,5,1,7,4,9,2,8,8,2,8,1,2},
 Atlas={1,8,5,1,9,8,1,8,5,5,9,8},
 Nova={5,0,6,4,10,5,6,6,5,10,4,6,0,5,4,4,5,0},
 Volt={7,0,2,5,5,5,3,10,8,4,5,4,7,0},
 Phantom={1,9,2,4,5,1,8,4,9,9,6,7,5,9,4,7,1,9},
}
local function emblem(parent,d,x,y,height)
 local shape=box(parent,"Emblem",x,y,1,height)
 make("UIAspectRatioConstraint",{AspectRatio=1,DominantAxis=Enum.DominantAxis.Height},shape)
 local points=marks[d.Id] or marks.Kairo
 local color=d.Id=="Volt" and gold or d.Color
 for i=3,#points,2 do
  local ax,ay,bx,by=points[i-2],points[i-1],points[i],points[i+1]
  local length=math.sqrt((bx-ax)^2+(by-ay)^2)/10
  local blade=box(shape,"Facet",(ax+bx)/20,(ay+by)/20,length+.06,.093,color:Lerp(white,i%4==3 and .36 or 0))
  blade.Rotation=math.deg(math.atan2(by-ay,bx-ax))
  round(blade,.45)
 end
 return shape
end

local function stat(parent,key,n,special,x,y,w)
 local color=key=="Dash" and white or special and violet or n<=3 and hex("FF822C") or n<=5 and hex("FFDE26") or hex("72F62D")
 local card,_,surface=panel(parent,key,x,y,w,.263,special and violet or hex("788EBC"))
 elevate(card,.095)
 surface.Rotation=72
 surface.Color=special and ramp(hex("512681"),hex("241244"),hex("140A29"))
  or ramp(hex("314573"),hex("18274D"),hex("080F26"))
 local label=text(card,"Label",key:upper(),.31,.295,.5,.46)
 label.TextXAlignment=Enum.TextXAlignment.Left
 local boost=special and Config.Awakened[key]
 local value=text(card,"Value",boost and (n.." → "..boost) or tostring(n).."/10",.75,.295,.38,.46)
 value.TextXAlignment=Enum.TextXAlignment.Right
 local track=box(card,"Track",special and .42 or .5,.725,special and .73 or .88,.26,black)
 round(track,.13)
 Theme.stroke(track,color,1,.35)
 local fill=box(track,"Fill",n/20,.5,n/10,1,white)
 round(fill,.13)
 local energy=gradient(fill,color:Lerp(white,.38),color,90)
 energy.Color=ramp(color:Lerp(white,.56),color,color:Lerp(black,.24))
 for j=1,9 do
  local mark=box(track,"Notch",j/10,.5,.007,1,black)
  mark.Rotation=16
  mark.BackgroundTransparency=.32
 end
 if special then
  energy.Color=ColorSequence.new({
   ColorSequenceKeypoint.new(0,hex("8625FF")),ColorSequenceKeypoint.new(.35,hex("CF12FF")),
   ColorSequenceKeypoint.new(.5,hex("F3CDFF")),ColorSequenceKeypoint.new(.65,hex("CE30FF")),
   ColorSequenceKeypoint.new(1,hex("8625FF"))})
  local arrows=text(card,"Expertise",">>>",.88,.71,.18,.41,white)
  local glow=gleam(card,violet)
  return {energy,arrows,glow}
 end
 return nil
end

function Menu:avatar()
 self.World:ClearAllChildren()
 self.AuraLayer:ClearAllChildren()
 self.Aura=nil
 self.Rig=nil;self.Joints={};self.Bolts=nil
 local character=player.Character
 if not character or not character:FindFirstChild("HumanoidRootPart") then return end
 local before=character.Archivable
 character.Archivable=true
 local rig=character:Clone()
 character.Archivable=before
 if not rig then return end
 -- Hide only the local viewer's world copy. Never alter the actual outfit.
 for _,v in character:GetDescendants() do
  if v:IsA("BasePart") or v:IsA("Decal") then
   if self.Hidden[v]==nil then self.Hidden[v]=v.LocalTransparencyModifier end
   v.LocalTransparencyModifier=1
  end
 end
 local d=self.Selected
 local root=rig.HumanoidRootPart
 for _,v in rig:GetDescendants() do
  if v:IsA("BaseScript") or v:IsA("Tool") or v:IsA("LayerCollector") or v:IsA("Animator")
    or v:IsA("Sound") or v:IsA("Highlight") or v:IsA("ParticleEmitter") or v:IsA("Beam") or v:IsA("Trail") then
   v:Destroy()
  elseif v:IsA("Motor6D") then
   v.Transform=CFrame.identity
   if v.Name:find("Shoulder") or v.Name:find("Elbow") then self.Joints[v]=v.C0 end
  elseif v:IsA("BasePart") then
   v.Anchored=v==root;v.CanCollide=false;v.LocalTransparencyModifier=0
  elseif v:IsA("Decal") then v.LocalTransparencyModifier=0 end
 end
 local hum=rig:FindFirstChildOfClass("Humanoid")
 if hum then hum.DisplayDistanceType=Enum.HumanoidDisplayDistanceType.None end
 rig.PrimaryPart=root
 rig.Parent=self.World
 rig:PivotTo(CFrame.identity)
 local bounds,size=rig:GetBoundingBox()
 self.Rig=rig
 self.Pivot=CFrame.new(-bounds.Position)
 self.Height=math.clamp(math.max(size.Y,size.X*.94),4,14)
 self.View.Ambient=hex("DBDEF9")
 self.View.LightColor=hex("FFF3DC")
 if d.Id=="Volt" then
  self.Bolts=Lightning(self.World,true,rig)
 elseif d.Id=="Phantom" then
  self.Aura=require(script.Parent.StyleAura).preview(rig,self.AuraLayer,(self.Profile.Settings or {}).LowEffects)
 end
end
function Menu:animate(t)
 local d=self.Selected
 local reduced=(self.Profile.Settings or {}).ReducedMotion
 if reduced then t=.5 end
 for _,bar in self.Special do
  bar[1].Offset=Vector2.new(t%1.4/1.4*1.5-.75,0)
  bar[2].Position=rel(.88+math.sin(t*6)*.012,.71)
  bar[3].Transparency=.73+math.sin(6*t)*.13
 end
 if not self.Rig then return end
 local size=self.View.AbsoluteSize
 local distance=self.Height*2.05*math.max(1,size.Y/math.max(1,size.X)*.96)
 self.Camera.CFrame=CFrame.lookAt(Vector3.new(0,.05,-distance),Vector3.zero)
 local phantom,volt=d.Id=="Phantom",d.Id=="Volt"
 self.Rig:PivotTo(CFrame.new(0,(phantom and .19 or .04)*math.sin(2.3*t),0)*CFrame.Angles(0,.23*math.sin(t),0)*self.Pivot)
 for joint,base in self.Joints do
  local side=joint.Name:find("Left") and -1 or 1
  local lift=volt and .55 or phantom and .61 or .16
  if joint.Name:find("Elbow") then
   joint.C0=base*CFrame.Angles(volt and .53 or .08,0,0)
  else
   joint.C0=base*CFrame.Angles(volt and .32 or 0,0,side*(lift+.07*math.sin(t*3+side)))
  end
 end
 if self.Aura then self.Aura(self.Camera,(self.Profile.Settings or {}).ReducedFlashes and .5 or t) end
 if self.Bolts then
  self.Bolts(self.Rig:GetPivot(),(self.Profile.Settings or {}).ReducedFlashes and .5 or t,.75)
 end
end

function Menu:stats()
 self.Bars:ClearAllChildren()
 self.Special={}
 local d=self.Selected
 for i,key in {"Reach","Speed","Power","Charge"} do
  local special=d.Id=="Phantom" and (key=="Speed" or key=="Power")
  local n=d[key]
  local bar=stat(self.Bars,key,n,special,i%2==1 and .245 or .755,i>2 and .48 or .145,.476)
  if bar then table.insert(self.Special,bar) end
 end
 if d.Dash then stat(self.Bars,"Dash",d.Dash,false,.5,.815,.72) end
 self:layout()
end

function Menu:select(d)
 if self.Busy or self.Dead then return end
 self.Selected=d
 self.Title.Text=d.Name:upper()
 self.Rarity.Text=d.Rarity:upper()
 self.RarityEdge.Color=rarity[d.Rarity]
 self.Rarity.TextColor3=rarity[d.Rarity]:Lerp(white,.62)
 self.TierGradient.Color=ramp(black,black:Lerp(rarity[d.Rarity],.43),black)
 self.TitleEdge.Color=d.Color
 self.Halo.Color=d.Color
 self.Halo.Thickness=d.Special and 10 or 5
 self.Halo.Transparency=d.Special and .63 or .79
 self.InnerGlow.Color=d.Color
 self.InnerGlow.Transparency=d.Special and .4 or .84
 self.TitleGradient.Color=ramp(hex("172449"):Lerp(d.Color,.38),hex("0B1731"),hex("101533"):Lerp(d.Color,.29))
 self.Ink.Color=ramp(white,white,d.Color:Lerp(white,.48))
 self.Nameplate.Left:ClearAllChildren()
 self.Nameplate.Right:ClearAllChildren()
 for _,slot in {self.Nameplate.Left,self.Nameplate.Right} do emblem(slot,d,.5,.5,.83) end
 self:stats()
 self:avatar()
 self:update(self.Profile)
end

local function available(profile,slot)
 return slot==1 or (slot==2 and Progression.level(profile.XP or 0)>=Config.FreeSlotLevel)
  or player:GetAttribute("DDStyleSlot"..slot)==true
end
local function stored(profile,slot)
 local id=profile.StyleSlots and profile.StyleSlots[tostring(slot)]
 if not id and slot==1 then id=profile.Style or Config.Default end
 return Config.ById[id]
end
function Menu:choose(slot)
 if self.Busy or self.Dead then return end
 self.Slot=slot
 self.Confirm=nil
 self.Notice.Visible=false
 self:select(stored(self.Profile,slot) or Config.ById[self.Profile.Style] or Config.ById[Config.Default])
end
-- Quote the player-specific Roblox price. An off-sale or missing pass
-- never falls back to an advertised price that players cannot actually pay.
local function quote(slot)
 local id=Config.Passes[slot]
 if game.GameId~=Config.UniverseId or not id or id<=0 then return false end
 local ok,info=pcall(Market.GetProductInfoAsync,Market,id,Enum.InfoType.GamePass)
 if ok and type(info)=="table" and info.IsForSale and type(info.PriceInRobux)=="number"
  and info.PriceInRobux>0 and info.PriceInRobux<=Config.SlotPrice then
  return info.PriceInRobux
 end
 return false
end
function Menu:offer(slot)
 if player:GetAttribute("DDStyleSlot"..slot)==nil and (Config.Passes[slot] or 0)>0 then return nil end
 return self.Prices[slot]
end
function Menu:act()
 local slot=self.Slot
 if self.Dead or self.Busy then return end
 if available(self.Profile,slot) then
  if not stored(self.Profile,slot) then self:request("SpinStyle",slot)
  elseif self.Profile.StyleSlot~=slot then self:request("EquipStyle",slot)
  else self:choose(slot) end
  return
 end
 local previous=self:offer(slot)
 if previous==nil then self:notice("CHECKING SLOT…",gold);return end
 local id=Config.Passes[slot]
 local request=os.clock()
 self.Busy=request
 local price=quote(slot)
 if self.Dead or self.Busy~=request then return end
 self.Busy=nil
 self.Prices[slot]=price
 self:update(self.Profile)
 if self.Slot~=slot or available(self.Profile,slot) then return end
 if not price then self:notice("PURCHASE UNAVAILABLE",gold);return end
 if price~=previous then self:notice("PRICE UPDATED  •  TAP AGAIN",gold);return end
 if not pcall(Market.PromptGamePassPurchase,Market,player,id) then self:notice("PLEASE TRY AGAIN",gold) end
end
function Menu:spin(lucky)
 if self.Dead or self.Busy then return end
 if lucky and (self.Profile.LuckyStyleSpins or 0)<1 then self.ShowLucky();return end
 local slot=self.Slot
 if not available(self.Profile,slot) then self:act();return end
 local action=lucky and "LuckySpinStyle" or "SpinStyle"
 local current=stored(self.Profile,slot)
 if current and current.Rarity~="Common" and (self.ConfirmAction~=action or not self.Confirm or self.Confirm<os.clock()) then
  self.ConfirmAction=action
  self.Confirm=os.clock()+4
  self:notice("SPIN AGAIN TO REPLACE "..current.Name:upper(),gold)
  return
 end
 self.Confirm=nil
 self:request(action,slot)
end

local function chances(root)
 local container=box(root,"RarityChances",.82,.3,.28,.4)
 local tabs=box(root,"OddsTabs",.8,.06,.24,.05)
 local rates,labels={},{}
 for _,tier in Progression.LuckyTiers do rates[tier.Name]=tier.Weight end
 local colors={Common=hex("82F26A"),Rare=hex("38C6FF"),Epic=hex("BC80FF"),Legendary=hex("FFD24A"),Mythic=hex("FF5BCD")}
 for i,tier in ipairs(Config.Tiers) do
  local color=colors[tier.Name]
  local row,border,g=panel(container,tier.Name,.5,(i-.5)/#Config.Tiers,.97,.158,color)
  g.Color=ColorSequence.new(black:Lerp(color,.11),black)
  border.Thickness=1.6
  local glow=gleam(row,color);glow.Thickness=4;glow.Transparency=.81
  local accent=box(row,"Accent",.026,.5,.011,.59,color)
  round(accent,.48)
  local title=text(row,"Tier",tier.Name:upper(),.311,.5,.514,.56,white,bold)
  title.TextXAlignment=Enum.TextXAlignment.Left
  local chance=text(row,"Chance",tostring(tier.Weight/1000).."%",.76,.5,.396,.62,color,display)
  chance.TextXAlignment=Enum.TextXAlignment.Right
  labels[tier.Name]=chance
 end
 local function show(lucky)
  for _,tier in Config.Tiers do
   labels[tier.Name].Text=tostring(lucky and (rates[tier.Name] or 0) or tier.Weight/1000).."%"
  end
  tabs.Normal.UIStroke.Transparency=lucky and .72 or 0
  tabs.Lucky.UIStroke.Transparency=lucky and 0 or .72
  tabs.Normal.Caption.TextColor3=lucky and hex("B3B2C7") or gold
  tabs.Lucky.Caption.TextColor3=lucky and hex("EEAAFF") or hex("B3B2C7")
 end
 for i,id in {"Normal","Lucky"} do
  local tab=panel(tabs,id,(i-.5)/2,.5,.477,.91,i==1 and gold or violet,function()show(i==2)end)
  text(tab,"Caption",id:upper().." ODDS",.5,.5,.94,.68,white,bold)
 end
 show(false)
 return container,tabs
end

-- Arrange the slots in a shallow arc around the avatar. Only the selected
-- card advances. All four labels stay level, even on narrow screens.
local function arrangeSlots(self,portrait)
 local previous=self.LastSlot
 local animate=previous and previous~=self.Slot and not (self.Profile.Settings or {}).ReducedMotion
 local count=Config.SlotCount
 for i,row in self.Rows do
  local selected=self.Slot==i
  local t=2*(i-1)/math.max(1,count-1)-1
  local x=.47+(portrait and .124 or .33)*t*t+.018*t
  if selected then x+=portrait and .039 or .074 end
  local position=rel(x,(i-.5)/count)
  local size=rel(selected and 1 or .93,(selected and .875 or .835)/count)
  if row.Slide then row.Slide:Cancel();row.Slide=nil end
  if animate and (selected or i==previous) then
   row.Slide=Tween:Create(row.Button,TweenInfo.new(.18,Enum.EasingStyle.Quart,Enum.EasingDirection.Out),
    {Position=position,Size=size})
   row.Slide:Play()
  else
   row.Button.Position=position
   row.Button.Size=size
  end
 end
 self.LastSlot=self.Slot
end

function Menu:layout()
 local size=self.Root.AbsoluteSize
 local aspect=size.Y/math.max(1,size.X)
 local portrait=aspect>1/1.17
 local special=self.Selected and self.Selected.Dash
 if portrait then
  place(self.Nameplate,.32,.056,.42,.054)
  place(self.Bars,.31,.187,.54,.134)
  place(self.OddsTabs,.729,.047,.246,.048)
  place(self.Chances,.791,.183,.332,.198)
  place(self.View,.605,.453,.694,.326)
  place(self.Slots,.138,.505,.205,.385)
  place(self.Lucky,.605,.659,.615,.055)
  place(self.Spin,.605,.735,.615,.061)
  place(self.Details,.5,.853,.84,.112)
  place(self.Balance,.5,.948,.814,.043)
  place(self.Exit,.923,.047,.107,.054)
  place(self.Notice,.606,.582,.66,.053)
 else
  local compact=size.Y<=510
  if compact then
   -- Use spare top inset in the center only, clear of the core menu and chat.
   local inset=game:GetService("GuiService"):GetGuiInset()
   local lift=math.clamp(inset.Y/math.max(1,size.Y)-.035,0,.11)
   place(self.Nameplate,.48,.06-lift,.23,.076+lift*.19)
   place(self.Bars,.48,.234-lift*.29,.375,.174+lift*.75)
  else
   place(self.Nameplate,.48,.06,.20,.071)
   place(self.Bars,.48,.232,.314,.174)
  end
  place(self.View,.48,special and .543 or .521,math.clamp(aspect*.66,.29,.414),special and .4 or .437)
  if compact then
   place(self.Slots,.103,.482,.162,.829)
   place(self.Details,.846,.568,.268,.248)
   place(self.Balance,.846,.76,.268,.079)
  else
   place(self.Slots,.112,.509,math.clamp(.32*aspect,.121,.156),.731)
   place(self.Details,.85,.55,.245,.197)
   place(self.Balance,.85,.706,.245,.061)
  end
  place(self.Lucky,.48,.802,.27,.068)
  place(self.Spin,.48,.895,.27,.08)
  place(self.OddsTabs,.824,.065,.208,.055)
  place(self.Chances,.85,.27,.255,.30)
  place(self.Exit,.96,.061,.046,.066)
  place(self.Notice,.48,.708,.3,.059)
 end
 self.AuraLayer.Position=self.View.Position
 self.AuraLayer.Size=self.View.Size
 self.Footing.Position=self.View.Position
 self.Footing.Size=self.View.Size
 arrangeSlots(self,portrait)
end
function Menu:update(profile)
 if self.Dead then return end
 self.Profile=profile
 if self.AwaitingSpin then return end
 local active=profile.StyleSlot or 1
 local d=self.Selected
 for slot,row in self.Rows do
  local current=active==slot
  local saved=stored(profile,slot)
  local open=available(profile,slot)
  local focused=slot==self.Slot
  local accent=open and (saved and saved.Color or hex("96ACDC")) or hex("7D88B0")
  local hue=accent:Lerp(hex("508AF7"),.18)
  row.Number.Text=string.format("SLOT %02d",slot)
  row.Number.TextColor3=accent:Lerp(white,.6)
  row.Name.Text=open and (saved and saved.Name:upper() or "EMPTY SLOT") or "LOCKED"
  row.Surface.Color=ramp(hex("26335A"):Lerp(hue,focused and .52 or .26),
   hex("0C1B37"):Lerp(hue,focused and .23 or .065),hex("070E20"))
  row.Edge.Color=focused and accent or current and cyan or hue:Lerp(black,.25)
  row.Edge.Thickness=focused and 3 or 1.5
  row.Glow.Color=accent
  row.Glow.Transparency=focused and .62 or 1
  row.Light.BackgroundColor3=accent
  row.Light.BackgroundTransparency=focused and 0 or .38
  row.Ink.Color=ramp(white,white,accent:Lerp(white,.26))
  row.Ribbon.Color=current and ramp(hex("A7FFFF"),cyan,hex("2EB4FF"))
   or open and saved and ramp(hue:Lerp(black,.51),hue:Lerp(black,.81),hue:Lerp(black,.57))
   or ramp(hex("1B264A"),hex("354169"),hex("1B264A"))
  local offer=self:offer(slot)
  local price=offer and offer.." R$" or offer==nil and "CHECKING…" or "OFF SALE"
  row.Status.Text=current and "EQUIPPED" or open and (saved and "UNEQUIPPED" or "SPIN TO FILL")
   or slot==2 and ("LVL "..Config.FreeSlotLevel.."  /  "..price) or price
  row.Status.TextColor3=current and black or open and white or gold
 end
 local slot=self.Slot
 local saved=stored(profile,slot)
 local open=available(profile,slot)
 self.SpinText.Text=open and "SPIN STYLE" or "GET SLOT "..slot
 local free=profile.NormalStyleSpins or 0
 self.Lucky.Visible=open
 self.LuckyText.Text="Lucky Spins  ·  "..(profile.LuckyStyleSpins or 0)
 if open then
  self.Cost.Text=free>0 and free.." SPINS LEFT" or Config.SpinCost.." COINS"
  self.Info.Text=saved and "Spinning replaces "..saved.Name.." in slot "..slot or "Spin to fill slot "..slot
  self.ActionText.Text=not saved and (free>0 and "USE NORMAL SPIN" or "SPIN  •  "..Config.SpinCost.." COINS")
   or active==slot and ("EQUIPPED  •  "..saved.Name:upper()) or ("EQUIP "..saved.Name:upper())
 else
  local offer=self:offer(slot)
  self.Info.Text=slot==2 and ("Free at level "..Config.FreeSlotLevel.."  •  No spin included") or "Permanent slot  •  No spin included"
  self.Cost.Text=offer and offer.." ROBUX" or offer==nil and "CHECKING…" or "OFF SALE"
  self.ActionText.Text=offer and "BUY SLOT  •  "..offer.." ROBUX" or offer==nil and "CHECKING…" or "CHECK AGAIN"
  if not offer then self.SpinText.Text="SLOT "..slot end
 end
 local accent=open and (saved and saved.Color or cyan) or gold
 self.ActionEdge.Color=accent
 self.ActionGradient.Color=ramp(black:Lerp(accent,.47),hex("0F2045"),black:Lerp(accent,.29))
 self.DetailGradient.Color=ramp(hex("192745"):Lerp(accent,.21),hex("162143"),hex("080F24"))
 self.Odds.Text=("SLOT %d   •   %s"):format(slot,open and (saved and saved.Name:upper() or "EMPTY") or "LOCKED")
 self.Wallet.Text=(profile.UnlimitedGold and "∞" or tostring(profile.Coins or 0)).." COINS"
end

function Menu:notice(message,color)
 self.Notice.Visible=true
 self.NoticeText.Text=message
 self.NoticeText.TextColor3=color
 self.HideAt=os.clock()+3
end
function Menu:request(action,id)
 if self.Busy or self.Dead then return end
 local spinning=action=="SpinStyle" or action=="LuckySpinStyle"
 if spinning then
  if os.clock()<(self.NextSpin or 0) then return end
  self.NextSpin=os.clock()+1.1
  self.AwaitingSpin=true
 end
 self.Busy=os.clock()
 self:notice(spinning and "SPINNING…" or "SAVING…",white)
 self.Send(action,id)
end
function Menu:result(packet)
 if self.Dead then return end
 local d=Config.ById[packet.Id]
 local status=packet.Status
 if not d or not (status=="Equipped" or status=="Duplicate" or status=="Unlocked" or status=="Rolled") then
  self.Busy=nil;self.AwaitingSpin=nil;self:update(self.Profile)
  self:notice(status or "Try again",gold)
  return
 end
 local reduced=(self.Profile.Settings or {}).ReducedMotion
 if packet.Action=="SpinStyle" and d.Rarity=="Mythic" then
  self.Revealing=true
  self.AwaitingSpin=true
  self.Busy=os.clock()
  self.Notice.Visible=false
  local ok,err=pcall(function()
   require(script.Parent.MythicCinema).play(d.Id,self)
  end)
  self.Revealing=nil
  if not ok then warn("Mythic reveal failed",err) end
  if self.Dead then return end
 elseif packet.Action=="SpinStyle" and not reduced then
  self.Busy=os.clock()
  local reel=packet.Lucky and luckyList or Config.List
  local stop=table.find(reel,d)
  for i=1,10 do
   -- Backfill the lead-in from the server result so the last name stays put.
   local nextStyle=i==10 and d or reel[((stop or 1)-1+i-10)%#reel+1]
   self.Title.Text=nextStyle.Name:upper()
   self.Rarity.Text=nextStyle.Rarity:upper()
   self.TitleEdge.Color=nextStyle.Color
   task.wait(.055+.002*i*i)
   if self.Dead then return end
  end
 end
 self.Busy=nil;self.AwaitingSpin=nil
 self.Slot=packet.Slot or self.Slot
 self:select(d)
 if packet.Lucky and self.Profile.LuckyStyleSpins==0 then
  local slot=self.Slot
  task.delay(2.6,function()
   if not self.Dead and not self.Busy and not self.Confirm and self.Slot==slot and self.Profile.LuckyStyleSpins==0 then
    self.ShowLucky()
   end
  end)
 end
 if status=="Equipped" then self:notice("EQUIPPED  •  "..d.Name:upper(),cyan)
 elseif status=="Duplicate" then self:notice("ROLLED "..d.Name:upper().." AGAIN",gold)
 else
  self:notice((status=="Unlocked" and "NEW STYLE  •  " or "EQUIPPED  •  ")..d.Name:upper(),d.Color)
  if reduced then return end
  local pulse=make("UIScale",{Scale=.82},self.Nameplate)
  Tween:Create(pulse,TweenInfo.new(.45,Enum.EasingStyle.Back),{Scale=1}):Play()
  game:GetService("Debris"):AddItem(pulse,.52)
  for i=1,24 do
   local a=math.pi*i/12
   local p=box(self.View.Parent,"Unlock",.5,.5,.007,.021,i%2==0 and d.Color or gold)
   p.Position=self.View.Position
   local goal=self.View.Position+rel(math.sin(a)*.275,math.cos(a)*.365)
   Tween:Create(p,TweenInfo.new(.76,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),
    {Position=goal,Rotation=360+i*17,BackgroundTransparency=1}):Play()
   game:GetService("Debris"):AddItem(p,.8)
  end
 end
end

function Menu:destroy()
 if self.Dead then return end
 self.Dead=true
 if self.Revealing then require(script.Parent.MythicCinema).cancel(self) end
 for v,original in pairs(self.Hidden) do
  if v.Parent and v.LocalTransparencyModifier==1 then v.LocalTransparencyModifier=original end
 end
 for _,link in self.Links do link:Disconnect() end
 self.Lighting:Destroy()
 self.Root:Destroy()
end
function Menu.open(parent,profile,send,close,showLucky)
 local self=setmetatable({Profile=profile,Send=send,Links={},Rows={},Hidden={},Prices={}},Menu)
 local root=box(parent,"Styles",.5,.5,1,1)
 root.ZIndex=24;root.Active=true
 self.Root=root
 self.Slot=profile.StyleSlot or 1
 shadeEdges(self)
 self.Footing=box(root,"AvatarShadow",.5,.5,1,1)
 self.Footing.ZIndex=root.ZIndex+1
 penumbra(self.Footing,.505,.943,.67,.155)
 self.AuraLayer=box(root,"PhantomAura",.5,.5,1,1)
 self.View=make("ViewportFrame",{Name="Avatar",BackgroundTransparency=1,LightDirection=Vector3.new(-.6,-1,.65)},root)
 self.Camera=make("Camera",{FieldOfView=30},self.View)
 self.View.CurrentCamera=self.Camera
 self.World=make("WorldModel",{},self.View)
 local plate,edge,g=panel(root,"Nameplate",.5,.1,.25,.1,cyan)
 elevate(plate,.11)
 self.Nameplate=plate;self.TitleEdge=edge;self.TitleGradient=g
 self.Halo=gleam(plate,cyan)
 self.InnerGlow=gleam(plate,cyan);self.InnerGlow.Thickness=4
 g.Rotation=7
 highlight(plate,.047,.94)
 self.Title=text(plate,"NameLabel","",.5,.449,.75,.76)
 self.Title.TextStrokeTransparency=.22
 self.Title.TextStrokeColor3=black
 self.Ink=gradient(self.Title,white,cyan)
 box(plate,"Left",.072,.5,.27,1)
 box(plate,"Right",.928,.5,.27,1)
 local tier,tierEdge,tierGradient=panel(plate,"Tier",.5,1.105,.534,.39,violet)
 elevate(tier,.12)
 self.RarityEdge=tierEdge
 self.TierGradient=tierGradient
 tierGradient.Rotation=0
 self.Rarity=text(tier,"Rarity","",.5,.5,.91,.845)
 self.Slots=box(root,"Slots",.105,.512,.16,.835)
 for i=1,Config.SlotCount do
  local button,border,surface=panel(self.Slots,"Slot"..i,.5,(i-.5)/Config.SlotCount,.93,.224,cyan,function()self:choose(i)end)
  elevate(button,.067)
  surface.Rotation=49
  local glow=gleam(button,cyan)
  glow.Thickness=8
  local light=highlight(button,.03,.82)
  local number=text(button,"Number","",.5,.174,.8,.162,white,bold)
  local label=text(button,"NameLabel","",.5,.436,.88,.321)
  label.TextStrokeTransparency=.21
  label.TextStrokeColor3=black
  local ink=gradient(label,white,cyan)
  local strip=box(button,"Tag",.5,.778,.875,.235,white)
  round(strip,.28)
  local ribbon=gradient(strip,white,cyan,6)
  local status=text(strip,"Status","",.5,.5,.91,.735,black)
  self.Rows[i]={Button=button,Name=label,Glow=glow,Edge=border,Strip=strip,Status=status,
   Surface=surface,Number=number,Ink=ink,Light=light,Ribbon=ribbon}
 end
 self.Chances,self.OddsTabs=chances(root)
 self.Bars=box(root,"Stats",.8,.3,.35,.3)
 self.Details=panel(root,"Actions",.8,.8,.3,.2,hex("96ACDD"))
 elevate(self.Details,.054)
 self.DetailGradient=self.Details.UIGradient
 self.DetailGradient.Rotation=48
 highlight(self.Details,.016,.87)
 self.Odds=text(self.Details,"Slot", "",.5,.171,.92,.226)
 self.Info=text(self.Details,"Info","",.5,.417,.90,.16,hex("DADEF7"),bold)
 local action,border=panel(self.Details,"StyleAction",.5,.742,.9,.37,cyan,function()self:act()end)
 self.ActionEdge=border
 self.ActionGradient=action.UIGradient
 self.ActionGradient.Rotation=17
 highlight(action,.053,.94)
 self.ActionText=text(action,"Label","",.5,.5,.9,.72)
 self.ShowLucky=showLucky or function()end
 self.Lucky,self.LuckyText=Lucky.button(root,"Style",function()self:spin(true)end,self.ShowLucky)
 self.Spin=panel(root,"SpinStyle",.5,.9,.34,.12,cyan,function()self:spin()end)
 self.Spin.UIGradient.Color=ColorSequence.new(hex("80D914"),hex("079849"))
 self.Spin.UIStroke.Color=hex("C2FF69")
 gleam(self.Spin,hex("A5FF59"))
 self.SpinText=text(self.Spin,"Label","SPIN STYLE",.5,.43,.92,.7)
 self.SpinText.TextStrokeTransparency=.22;self.SpinText.TextStrokeColor3=black
 local price=panel(self.Spin,"Price",.5,.986,.68,.43,cyan)
 self.Cost=text(price,"Cost","",.5,.5,.91,.85,gold)
 self.Balance=panel(root,"Balance",.8,.94,.33,.066,gold)
 self.Balance.UIGradient.Color=ramp(hex("FFFBD7"),hex("FFE795"),hex("FFBB2F"))
 self.Balance.UIGradient.Rotation=25
 highlight(self.Balance,.064,.92)
 require(script.Parent.UIIcons).add(self.Balance,"Coin",rel(.03,.05),rel(.134,.9))
 self.Wallet=text(self.Balance,"Amount","",.538,.5,.73,.67,Color3.new(),bold)
 self.Exit=panel(root,"Close",.96,.06,.05,.076,hex("D6DDFF"),close)
 self.Exit.UIGradient.Color=ramp(hex("556FAC"),hex("293C72"),hex("0C1530"))
 highlight(self.Exit,.05,.87)
 text(self.Exit,"Cross","×",.5,.48,.93,.98,white,bold)
 self.Notice=panel(root,"Result",.49,.77,.32,.08,white)
 self.Notice.Visible=false
 self.NoticeText=text(self.Notice,"Message","",.5,.5,.94,.68)
 local function listen(event,callback)table.insert(self.Links,event:Connect(callback))end
 for i=2,Config.SlotCount do
  if not available(profile,i) then
   task.defer(function()
    if self.Dead then return end
    self.Prices[i]=quote(i)
    if not self.Dead and self.Selected then self:update(self.Profile) end
   end)
  end
  listen(player:GetAttributeChangedSignal("DDStyleSlot"..i),function()
   if not self.Dead and self.Selected then
    self:update(self.Profile)
    if self.Slot==i and player:GetAttribute("DDStyleSlot"..i) then self:notice("SLOT "..i.." READY",cyan) end
   end
  end)
 end
 listen(root:GetPropertyChangedSignal("AbsoluteSize"),function()self:layout()end)
 listen(player.CharacterAppearanceLoaded,function()self:avatar()end)
 listen(player.CharacterAdded,function(c)
  c:WaitForChild("HumanoidRootPart",5)
  if not self.Dead and player.Character==c then self:avatar() end
 end)
 task.defer(function()
  if not self.Dead then require(script.Parent.MythicCinema).preload() end
 end)
 self:layout()
 self:select(Config.ById[profile.Style] or Config.ById[Config.Default])
 local start=os.clock()
 listen(Run.RenderStepped,function()
  if not root.Parent then self:destroy();return end
  local now=os.clock()
  if self.HideAt and now>=self.HideAt then self.Notice.Visible=false;self.HideAt=nil end
  if self.Busy and not self.Revealing and now-self.Busy>8 then
   self.Busy=nil;self.AwaitingSpin=nil;self:update(self.Profile);self:notice("Try again",gold)
  end
  for v in pairs(self.Hidden) do if v.Parent and v.LocalTransparencyModifier~=1 then v.LocalTransparencyModifier=1 end end
  self:animate(now-start)
 end)
 return self
end
return Menu
