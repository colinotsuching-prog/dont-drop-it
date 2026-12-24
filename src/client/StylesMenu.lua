-- Slot selection and spins use the server's saved profile.
-- Slots on the left, your avatar in the middle, odds and stats on the right.
local Players=game:GetService("Players")
local Run=game:GetService("RunService")
local Tween=game:GetService("TweenService")
local Market=game:GetService("MarketplaceService")
local Gui=game:GetService("GuiService")
local Input=game:GetService("UserInputService")
local Lightning=require(script.Parent.StyleLightning)
local Progression=require(game.ReplicatedStorage.DontDrop.Progression)
local Config=require(game.ReplicatedStorage.DontDrop.StyleConfig)
local Theme=require(script.Parent.UITheme)
local Kit=require(script.Parent.UIKit)
local make,rel,px,hex=Theme.make,UDim2.fromScale,UDim2.fromOffset,Color3.fromHex
local C=Kit.Colors
local player=Players.LocalPlayer
local center=Vector2.new(.5,.5)
local edge=Kit.Line.Card
local lineup=Enum.TextXAlignment.Center
local white,cyan,gold=C.Paper,C.Sky,C.Sun
local rarity={Common=hex("8188C2"),Rare=hex("4088F0"),Epic=hex("9454EE"),Legendary=hex("ECA025"),Mythic=hex("E0489C")}
local luckyList={}
for _,d in Config.List do if d.Rarity~="Common" then table.insert(luckyList,d) end end
local Menu={}
Menu.__index=Menu
local function box(object,x,y,w,h)
 object.Position=px(math.round(x),math.round(y))
 object.Size=px(math.round(w),math.round(h))
end

local function stat(parent,key,n,special)
 local card=Kit.clear(parent,key)
 local label=Kit.text(card,"Label",key,"Strong",{Size=UDim2.new(1,0,0,16),TextSize=14})
 local boost=special and Config.Awakened[key]
 local value=Kit.text(card,"Value",boost and (n.." → "..boost) or tostring(n),"Number",{Size=UDim2.new(1,0,0,16),TextSize=14,
  TextXAlignment=Enum.TextXAlignment.Right})
 local track=Kit.box(card,"Track",{AnchorPoint=Vector2.new(0,1),Position=UDim2.new(0,2,1,-2),Size=UDim2.new(1,-4,0,8)})
 local fill=Kit.box(track,"Fill",{Size=rel(n/10,1)})
 Kit.dressMeter(track,fill,special and C.Grape or n<=3 and C.Red or n<=5 and C.Sun or C.Go)
 if not special then return end
 fill.BackgroundColor3=white
 return make("UIGradient",{Color=ColorSequence.new({ColorSequenceKeypoint.new(0,C.Grape),
  ColorSequenceKeypoint.new(.5,C.Grape:Lerp(white,.7)),ColorSequenceKeypoint.new(1,C.Grape)})},fill)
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
 for _,shine in self.Special do shine.Offset=Vector2.new(t%1.4/1.4*1.5-.75,0) end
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
 for _,child in self.Bars:GetChildren() do if child:IsA("GuiObject") and child~=self.StatsTitle then child:Destroy() end end
 self.Special={}
 local d=self.Selected
 for _,key in {"Reach","Speed","Power","Charge"} do
  local shine=stat(self.Bars,key,d[key],d.Id=="Phantom" and (key=="Speed" or key=="Power"))
  if shine then table.insert(self.Special,shine) end
 end
 if d.Dash then stat(self.Bars,"Dash",d.Dash,false) end
 self:layout()
end

local function paint(self,name,tier,color)
 self.Title.Text=name:upper()
 self.Rarity.Text=tier:upper()
 self.Nameplate.Tier.BackgroundColor3=rarity[tier]
 self.Sky.Color=ColorSequence.new(color:Lerp(C.Ink,.35),color:Lerp(white,.35))
end
function Menu:select(d)
 if self.Busy or self.Dead then return end
 self.Selected=d
 paint(self,d.Name,d.Rarity,d.Color)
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
  self:notice("REPLACE "..current.Name:upper().."? SPIN AGAIN",gold)
  return
 end
 self.Confirm=nil
 self:request(action,slot)
end

-- Both chance tables stay on screen. The tabs only switch which one is shown.
local function chances(self)
 local card=Kit.card(self.Side,"RarityChances")
 Kit.text(card,"Heading","SPIN ODDS","Number",{Position=px(12,8),Size=UDim2.new(1,-24,0,20),TextSize=16})
 local tabs=Kit.clear(card,"OddsTabs")
 local rates,labels={},{}
 for _,tier in Progression.LuckyTiers do rates[tier.Name]=tier.Weight end
 self.Tiers={}
 for i,tier in ipairs(Config.Tiers) do
  local row=Kit.clear(card,tier.Name)
  local dot=Kit.box(row,"Accent",{AnchorPoint=Vector2.new(0,.5),Position=rel(0,.5),Size=px(12,12),BackgroundColor3=rarity[tier.Name]})
  Theme.corner(dot,6)
  Kit.outline(dot,2)
  Kit.text(row,"Tier",tier.Name,"Strong",{Position=px(20,0),Size=UDim2.new(1,-20,1,0),TextSize=14})
  labels[tier.Name]=Kit.text(row,"Chance",tostring(tier.Weight/1000).."%","Number",{TextSize=14,TextXAlignment=Enum.TextXAlignment.Right})
  self.Tiers[i]=row
 end
 local buttons={}
 local function show(lucky)
  for _,tier in Config.Tiers do
   labels[tier.Name].Text=tostring(lucky and (rates[tier.Name] or 0) or tier.Weight/1000).."%"
  end
  Kit.setStyle(buttons.Normal,lucky and "secondary" or "sky")
  Kit.setStyle(buttons.Lucky,lucky and "sky" or "secondary")
 end
 for i,id in {"Normal","Lucky"} do
  buttons[id]=Kit.button(tabs,id,id,"secondary",{TextSize=14},function()show(i==2)end)
 end
 self.OddsButtons={buttons.Normal,buttons.Lucky}
 show(false)
 return card,tabs
end

-- One card per saved slot: number, style, then its state in the same place.
local function slotCard(self,i)
 local b=Kit.card(self.Slots,"Slot"..i,{LayoutOrder=i},true)
 b.Activated:Connect(function()self:choose(i)end)
 local number=Kit.text(b,"Number","SLOT "..i,"Small")
 local name=Kit.text(b,"NameLabel","","Number",{TextSize=18,TextTruncate=Enum.TextTruncate.AtEnd})
 local tag,status=Kit.pill(b,"Tag","",C.Mist)
 local light=Kit.box(b,"Light",{Position=px(edge,edge),Size=UDim2.new(0,8,1,-edge*2)})
 Kit.cap(light,"Left")
 return {Button=b,Number=number,Name=name,Tag=tag,Status=status,Light=light}
end

function Menu:layoutSide(x,y,w,h,compact,portrait)
 local dash=self.Selected and self.Selected.Dash
 local gap=compact and 8 or 12
 box(self.Side,x,y,w,h)
 local cw=portrait and math.floor((w-gap)/2) or w
 local inner=cw-24
 local line=compact and 18 or 24
 local tabs=44
 local oddsH=32+#self.Tiers*line+8+tabs+12
 box(self.Chances,0,0,cw,portrait and math.max(oddsH,h) or oddsH)
 for i,row in self.Tiers do box(row,12,32+(i-1)*line,inner,line) end
 box(self.OddsTabs,12,32+#self.Tiers*line+8,inner,tabs)
 for i,b in self.OddsButtons do Kit.place(b,(i-1)*(inner+8)/2,0,(inner-8)/2,tabs) end
 -- Stats fill whatever is left, two across when the column is short.
 local keys={"Reach","Speed","Power","Charge"}
 if dash then table.insert(keys,"Dash") end
 local free=portrait and h or h-oddsH-gap
 local columns=(not portrait and free<36+#keys*32) and 2 or 1
 local rows=math.ceil(#keys/columns)
 local top=columns==1 and 36 or 8
 self.StatsTitle.Visible=columns==1
 local rowH=math.clamp(math.floor((free-top-8)/rows),32,44)
 local statsH=math.max(free,top+rows*rowH+8)
 box(self.Bars,portrait and cw+gap or 0,portrait and 0 or oddsH+gap,cw,statsH)
 for i,key in keys do
  local bar=self.Bars:FindFirstChild(key)
  local wide=columns==1 and inner or (inner-16)/2
  if bar then box(bar,12+((i-1)%columns)*(wide+16),top+math.floor((i-1)/columns)*rowH+math.max(0,(rowH-32)*.5),wide,30) end
 end
 self.Side.CanvasSize=px(0,portrait and math.max(oddsH,statsH) or oddsH+gap+statsH)
end

function Menu:layoutSlots(x,y,w,h,columns,gap)
 box(self.Slots,x,y,w,h)
 local rows=Config.SlotCount/columns
 local cw=math.floor((w-gap*(columns-1))/columns)
 local ch=math.max(56,math.floor((h-gap*(rows-1))/rows))
 self.Slots.CanvasSize=px(0,ch*rows+gap*(rows-1))
 for i,row in self.Rows do
  local column=(i-1)%columns
  Kit.place(row.Button,column*(cw+gap),math.floor((i-1)/columns)*(ch+gap),cw,ch)
  local tall=ch>=96
  local left=edge+16
  local inner=cw-left-8
  row.Number.Visible=tall or cw>=150
  local head=tall and math.floor((ch-76)*.5) or math.floor((ch-(row.Number.Visible and 40 or 48))*.5)
  if tall then
   box(row.Number,left,head,inner,16)
   box(row.Name,left,head+18,inner,24)
   box(row.Tag,left,head+48,math.min(inner,120),28)
  elseif row.Number.Visible then
   -- A low, wide card has room for the state on the right.
   local tag=math.min(104,math.floor(inner*.5))
   row.Tag.Size=px(tag,22)
   box(row.Number,left,head,inner,16)
   box(row.Name,left,head+20,inner,22)
   row.Tag.Position=px(cw-tag-9,6)
  else
   box(row.Name,left,head,inner,20)
   box(row.Tag,left,head+24,inner,24)
  end
  row.Name.TextSize=cw<150 and 16 or 18
  row.Button.NextSelectionLeft=column>0 and self.Rows[i-1].Button or nil
  row.Button.NextSelectionUp=self.Rows[i-columns] and self.Rows[i-columns].Button or self.Exit
  row.Button.NextSelectionDown=self.Rows[i+columns] and self.Rows[i+columns].Button or nil
 end
end

function Menu:layout()
 local size=Kit.size(self.Root)
 if size.X<1 or size.Y<1 or not self.Side then return end
 local view=Kit.screen(size)
 local compact,portrait,gap=view.Compact,view.Portrait,view.Gap
 local margin=compact and 8 or 24
 local w=math.floor(math.min(view.W-margin*2,portrait and 720 or 1120))
 local h=math.floor(math.min(view.H-margin*2,portrait and 1040 or compact and 480 or 632))
 Kit.scale(self.Panel,view.Scale)
 local x,y,bw,bh=self.Sheet:layout(w,h,compact)
 local band,close=self.Sheet.Band,self.Sheet.CloseSize
 local purse=compact and 112 or 152
 self.Balance.Visible=w>=340
 Kit.place(self.Balance,w-4-view.Pad-close-gap-purse,4+(band-close)*.5,purse,close)

 local cx,cy,cw,ch=x,y,bw,bh
 if portrait then
  local slotH=56*2+gap
  self:layoutSlots(x,y,bw,slotH,2,gap)
  local sideH=32+5*(compact and 18 or 24)+8+44+12
  self:layoutSide(x,y+bh-sideH,bw,sideH,compact,true)
  cy=y+slotH+gap;ch=bh-slotH-sideH-gap*2
 else
  local slots=compact and 128 or 184
  local side=compact and 176 or 256
  self:layoutSlots(x,y,slots,bh,1,gap)
  self:layoutSide(x+bw-side,y,side,bh,compact,false)
  cx=x+slots+gap;cw=bw-slots-side-gap*2
 end
 -- Middle: avatar, one line of help, then equip, lucky and the big spin.
 local small=compact and 44 or 48
 local big=compact and 48 or 64
 local help=compact and 20 or 24
 local controls=help+8+small+8+big
 local ph=ch-controls-8
 Kit.place(self.Stage,cx+0,cy,cw,ph)
 box(self.Art,edge,edge,cw-edge*2,ph-edge*2)
 local tag=compact and 24 or 28
 box(self.Nameplate,edge+8,edge+8,cw-edge*2-16,compact and 28 or 36)
 self.Title.TextSize=compact and 24 or 32
 self.Title.Size=UDim2.new(1,-112,1,0)
 self.Nameplate.Tier.Size=px(104,tag)
 -- Short screens let the avatar stand between the name and the rarity tag.
 local viewTop=compact and edge or edge+52
 for _,obj in {self.View,self.AuraLayer} do box(obj,edge,viewTop,cw-edge*2,math.max(16,ph-edge-viewTop)) end
 box(self.Notice,8,ph-edge-8-36,cw-16,36)
 local base=cy+ph+8
 box(self.Details,cx,base,cw,help+8+small)
 box(self.Info,0,0,cw,help)
 self.Info.TextSize=compact and 14 or 16
 local plus=44
 local half=math.floor((cw-plus-16)/2)
 self.ActionBox={help+8,half,cw,small}
 box(self.Lucky,cx+half+8,base+help+8,half+8+plus,small)
 Kit.place(self.LuckySpin,0,0,half,small)
 Kit.place(self.LuckyPlus,half+8,0,plus,small)
 Kit.place(self.Spin,cx,base+help+8+small+8,cw,big)
 local text=half<130 and 14 or half<170 and 16 or 18
 self.TextSize=text
 Kit.setText(self.StyleAction,self.StyleAction.Text,text)
 self:placeAction()
 Kit.setText(self.LuckySpin,self.LuckySpin.Text,text)
 Kit.Parts[self.LuckySpin].Icon.Visible=half>=130
 self.SpinText.TextSize=compact and 20 or 28
 self.Cost.TextSize=compact and 14 or 16
end
-- A locked slot has no lucky spin, so its action takes the whole row.
function Menu:placeAction()
 local at=self.ActionBox
 if at then Kit.place(self.StyleAction,0,at[1],self.Lucky.Visible and at[2] or at[3],at[4]) end
end
function Menu:update(profile)
 if self.Dead then return end
 self.Profile=profile
 if self.AwaitingSpin then return end
 local active=profile.StyleSlot or 1
 for slot,row in self.Rows do
  local current=active==slot
  local saved=stored(profile,slot)
  local open=available(profile,slot)
  local focused=slot==self.Slot
  row.Name.Text=open and (saved and saved.Name:upper() or "EMPTY SLOT") or "LOCKED"
  row.Name.TextColor3=open and C.Ink or C.Muted
  row.Light.Visible=open and saved~=nil and not focused
  row.Light.BackgroundColor3=saved and saved.Color or C.Track
  row.Button.BackgroundColor3=focused and C.Sun:Lerp(white,.35) or open and white or C.Mist
  row.Button.UIStroke.Thickness=focused and 5 or edge
  local offer=self:offer(slot)
  local price=offer and offer.." R$" or offer==nil and "Checking" or "Off sale"
  row.Status.Text=current and "Equipped" or open and (saved and "Saved" or "Spin to fill")
   or slot==2 and (#price<7 and "Lvl "..Config.FreeSlotLevel.." / "..price or "Level "..Config.FreeSlotLevel) or price
  row.Tag.BackgroundColor3=current and C.Go or open and C.Mist or C.Track
 end
 local slot=self.Slot
 local saved=stored(profile,slot)
 local open=available(profile,slot)
 self.SpinText.Text=open and "SPIN STYLE" or "GET SLOT "..slot
 local free=profile.NormalStyleSpins or 0
 self.Lucky.Visible=open
 self:placeAction()
 local coins=tostring(math.floor(profile.Coins or 0)):reverse():gsub("(%d%d%d)","%1,"):reverse():gsub("^,","")
 self.Wallet.Text=profile.UnlimitedGold and "∞" or coins
 Kit.say(self.LuckySpin,"Lucky  "..(profile.LuckyStyleSpins or 0))
 if open then
  self.Cost.Text=free>0 and free.." SPINS LEFT" or Config.SpinCost.." COINS"
  self.Info.Text=saved and "Spinning replaces "..saved.Name.." in slot "..slot or "Spin to fill slot "..slot
  Kit.say(self.StyleAction,not saved and (free>0 and "Use spin" or Config.SpinCost.." coins") or active==slot and "Equipped" or "Equip")
 else
  local offer=self:offer(slot)
  self.Info.Text=slot==2 and ("Free at level "..Config.FreeSlotLevel..". No spin included.") or "Permanent slot. No spin included."
  self.Cost.Text=offer and offer.." ROBUX" or offer==nil and "CHECKING…" or "OFF SALE"
  Kit.say(self.StyleAction,offer and "Buy slot" or offer==nil and "Checking" or "Check again")
  if not offer then self.SpinText.Text="SLOT "..slot end
 end
 self.CostCoin.Visible=open and free==0
 local on=open and saved and active==slot
 Kit.setStyle(self.StyleAction,on and "secondary" or "sky")
end

function Menu:notice(message,color)
 self.Notice.Visible=true
 self.NoticeText.Text=message
 -- Bright tones colour the pill, the words stay ink.
 self.Notice.BackgroundColor3=(color==cyan or color==gold or color==white) and color or color:Lerp(white,.35)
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
   paint(self,nextStyle.Name,nextStyle.Rarity,nextStyle.Color)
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
   local p=Kit.box(self.Stage,"Unlock",{AnchorPoint=center,Position=rel(.5,.55),Size=px(8,16),ZIndex=self.View.ZIndex+1,
    BackgroundColor3=i%2==0 and d.Color or gold})
   Theme.corner(p,4)
   local goal=rel(.5+math.sin(a)*.42,.55+math.cos(a)*.42)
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
 if Gui.SelectedObject and Gui.SelectedObject:IsDescendantOf(self.Root) then Gui.SelectedObject=nil end
 self.Root:Destroy()
end
function Menu.open(parent,profile,send,close,showLucky)
 local self=setmetatable({Profile=profile,Send=send,Links={},Rows={},Hidden={},Prices={},Special={}},Menu)
 local root=make("Frame",{Name="Styles",Size=rel(1,1),BackgroundTransparency=1,ZIndex=24,Active=true},parent)
 self.Root=root
 self.Slot=profile.StyleSlot or 1
 Kit.backdrop(root)
 local sheet=Kit.panel(root,"Panel",{Title="STYLES",Icon="Styles",Color=C.Teal,OnClose=close})
 self.Sheet,self.Panel,self.Exit=sheet,sheet.Root,sheet.Close
 self.Balance,self.Wallet=Kit.coins(self.Panel,"Balance")
 self.Slots=make("ScrollingFrame",{Name="Slots",BackgroundTransparency=1,ScrollBarThickness=0,ScrollingDirection=Enum.ScrollingDirection.Y,
  CanvasSize=UDim2.new()},self.Panel)
 for i=1,Config.SlotCount do self.Rows[i]=slotCard(self,i) end
 self.Side=make("ScrollingFrame",{Name="Side",BackgroundTransparency=1,ScrollBarThickness=4,ScrollBarImageColor3=C.Ink,
  ScrollingDirection=Enum.ScrollingDirection.Y,CanvasSize=UDim2.new()},self.Panel)
 self.Chances,self.OddsTabs=chances(self)
 self.Bars=Kit.card(self.Side,"Stats")
 self.StatsTitle=Kit.text(self.Bars,"Heading","STATS","Number",{Position=px(12,8),Size=UDim2.new(1,-24,0,20),TextSize=16})

 local stage=Kit.card(self.Panel,"Stage")
 self.Stage=stage
 self.Art=Kit.box(stage,"Paint",{ClipsDescendants=true})
 Kit.cap(self.Art,"All")
 self.Sky=make("UIGradient",{Rotation=90},self.Art)
 for i,d in {300,150} do
  local ring=Kit.clear(self.Art,"Circle"..i,{AnchorPoint=center,Position=rel(.5,1),Size=px(d,d)})
  make("UICorner",{CornerRadius=UDim.new(.5,0)},ring)
  make("UIStroke",{Color=white,Thickness=4,Transparency=.55},ring)
 end
 self.AuraLayer=Kit.clear(stage,"PhantomAura",{ZIndex=stage.ZIndex+4})
 self.View=make("ViewportFrame",{Name="Avatar",BackgroundTransparency=1,LightDirection=Vector3.new(-.6,-1,.65),ZIndex=stage.ZIndex+5},stage)
 self.Camera=make("Camera",{FieldOfView=30},self.View)
 self.View.CurrentCamera=self.Camera
 self.World=make("WorldModel",{},self.View)
 self.Nameplate=Kit.clear(stage,"Nameplate",{ZIndex=stage.ZIndex+8})
 self.Title=Kit.text(self.Nameplate,"NameLabel","","Title")
 local tier,label=Kit.pill(self.Nameplate,"Tier","",C.Muted,{AnchorPoint=Vector2.new(1,.5),Position=rel(1,.5)})
 Theme.corner(tier,14)
 self.Rarity=label
 Kit.voice(label,"Button",14)
 self.Notice=Kit.box(stage,"Result",{Visible=false,ZIndex=stage.ZIndex+12})
 Theme.corner(self.Notice,18)
 Kit.outline(self.Notice)
 self.NoticeText=Kit.text(self.Notice,"Message","","Number",{TextSize=16,TextXAlignment=lineup,TextTruncate=Enum.TextTruncate.AtEnd})

 self.Details=Kit.clear(self.Panel,"Actions")
 self.Info=Kit.text(self.Details,"Info","","Strong",{TextXAlignment=lineup,TextColor3=C.Muted,TextTruncate=Enum.TextTruncate.AtEnd})
 self.StyleAction=Kit.button(self.Details,"StyleAction","","sky",nil,function()self:act()end)
 self.ShowLucky=showLucky or function()end
 self.Lucky=Kit.clear(self.Panel,"LuckyStyle")
 self.LuckySpin=Kit.button(self.Lucky,"LuckySpin","","sun",{Mark="Star",IconSize=24},function()self:spin(true)end)
 self.LuckyPlus=Kit.button(self.Lucky,"GetLuckySpins","+","secondary",{TextSize=24},function()self.ShowLucky()end)
 self.Spin=Kit.button(self.Panel,"SpinStyle","SPIN STYLE","primary",{TextSize=28},function()self:spin()end)
 self.SpinText=Kit.Parts[self.Spin].Label
 local cost=Kit.box(Kit.Parts[self.Spin].Content,"Price",{LayoutOrder=3,Size=px(0,28),AutomaticSize=Enum.AutomaticSize.X})
 Theme.corner(cost,14)
 Kit.outline(cost,2)
 make("UIPadding",{PaddingLeft=UDim.new(0,8),PaddingRight=UDim.new(0,12)},cost)
 make("UIListLayout",{FillDirection=Enum.FillDirection.Horizontal,VerticalAlignment=Enum.VerticalAlignment.Center,
  Padding=UDim.new(0,4),SortOrder=Enum.SortOrder.LayoutOrder},cost)
 self.CostCoin=Kit.icon(cost,"Coin",24,{LayoutOrder=1})
 self.Cost=Kit.text(cost,"Cost","","Number",{LayoutOrder=2,AutomaticSize=Enum.AutomaticSize.X,Size=UDim2.new(0,0,1,0),TextSize=16})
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
 if Input:GetLastInputType().Name:match("^Gamepad") then Gui.SelectedObject=self.Rows[self.Slot].Button end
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
