-- The concourse dispenser and the ability bag share this one loadout screen.
local Shared=game.ReplicatedStorage.DontDrop
local Defs=require(Shared.AbilityDefinitions)
local Config=require(Shared.Config)
local Unlocks=require(Shared.AbilityUnlocks)
local Theme=require(script.Parent.UITheme)
local Icons=require(script.Parent.UIIcons)
local Loader=require(script.Parent.VisualAssetLoader)
local Sound=require(script.Parent.AudioController)
local Input=game:GetService("UserInputService")
local Gui=game:GetService("GuiService")
local m,C,Motion=Theme.make,Theme.Colors,Theme.Motion
local px,rel=UDim2.fromOffset,UDim2.fromScale
local Lucky=require(script.Parent.LuckyRewards)
local Lab={}
Lab.__index=Lab
local function box(o,x,y,w,h)
 o.Position=px(x,y)
 o.Size=px(w,h)
end
local hex=Color3.fromHex
local center=Vector2.new(.5,.5)
local display=Font.fromName("Montserrat",Enum.FontWeight.Heavy,Enum.FontStyle.Italic)
local bold=Font.fromName("Montserrat",Enum.FontWeight.ExtraBold)
local bodyFont=Font.fromName("Montserrat",Enum.FontWeight.Bold)
local navy,ice,frost,subtle=hex("081127"),hex("76EAFF"),hex("EFF8FF"),hex("C4D7F7")
local accents={Common=hex("BED6FF"),Rare=hex("59D9FF"),Epic=hex("CC96FF"),
 Legendary=hex("FFCD52"),Mythic=hex("FF82D4")}
local function accent(def)
 return def.Id=="TimeStop" and hex("FFE487") or accents[def.Rarity] or ice
end
local function ramp(a,b,c)
 return ColorSequence.new({
  ColorSequenceKeypoint.new(0,a),ColorSequenceKeypoint.new(.46,b),ColorSequenceKeypoint.new(1,c),
 })
end
local function shade(o,a,b,c,angle)
 o.BackgroundColor3=C.White
 return m("UIGradient",{Rotation=angle or 90,Color=ramp(a,b,c)},o)
end
local function shine(parent)
 local line=m("Frame",{Name="Sheen",Position=rel(.5,.025),Size=UDim2.new(.89,0,0,2),
  AnchorPoint=center,BackgroundColor3=C.White},parent)
 m("UIGradient",{Transparency=NumberSequence.new({
  NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(.39,.45),NumberSequenceKeypoint.new(1,1),
 })},line)
end
local function label(parent,name,text,size,color,font)
 local o=m("TextLabel",{Name=name,Text=text,TextColor3=color,BackgroundTransparency=1,
  FontFace=font or bold,TextScaled=true,TextXAlignment=Enum.TextXAlignment.Left},parent)
 m("UITextSizeConstraint",{MinTextSize=9,MaxTextSize=size},o)
 return o
end
local function action(parent,name,title,fn)
 local b=Theme.button(parent,name,title,UDim2.new(),UDim2.new(),C.White,fn)
 Theme.corner(b,12)
 Theme.stroke(b,hex("94B4F3"),1.6,.1)
 -- Keep the bright lettering independent of the button's gradient.
 b.TextTransparency=1
 b.LetterOutline.Enabled=false
 local caption=label(b,"Caption",title,name=="Close" and 30 or 19,C.White,display)
 caption.Position=rel(.04,.05)
 caption.Size=rel(.92,.9)
 caption.TextXAlignment=Enum.TextXAlignment.Center
 caption.TextStrokeTransparency=.36
 caption.TextStrokeColor3=navy
 b:GetPropertyChangedSignal("Text"):Connect(function()caption.Text=b.Text end)
 shine(b)
 shade(b,hex("576DAB"),hex("2C4174"),hex("122448"),72)
 return b
end
local function ring(parent,scale,width,angle)
 local orb=m("Frame",{Name="Orbit",Position=rel(.5,.5),AnchorPoint=center,Size=rel(scale,scale),BackgroundTransparency=1},parent)
 Theme.corner(orb,200)
 local stroke=Theme.stroke(orb,C.White,width,.28)
 m("UIGradient",{Rotation=angle,Transparency=NumberSequence.new({
  NumberSequenceKeypoint.new(0,.05),NumberSequenceKeypoint.new(.41,.97),
  NumberSequenceKeypoint.new(.68,.97),NumberSequenceKeypoint.new(1,.34),
 })},stroke)
 return stroke
end
local function percent(value)
 if value>0 and value<.0001 then return "<0.01%" end
 return (("%.2f"):format(value*100):gsub("0+$",""):gsub("%.$","")).."%"
end
local function gamepad()
 return Input:GetLastInputType().Name:match("^Gamepad")~=nil
end
function Lab.new(ui)
 local self=setmetatable({UI=ui,Rows={},Slots={},Slot=1,Serial=0,Next=0},Lab)
 self.Root=m("Frame",{Name="AbilityLab",Size=rel(1,1),ZIndex=21,Active=true,Visible=false,BackgroundColor3=navy,BackgroundTransparency=.38},ui.Gui.Root)
 local paper=Theme.frame(self.Root,"Panel",rel(.5,.5),px(940,610),C.White,true)
 paper.AnchorPoint=center
 shade(paper,hex("264384"),hex("101C40"),hex("22164A"),38)
 local edge=Theme.stroke(paper,C.White,2,.05)
 m("UIGradient",{Color=ramp(ice,hex("94ACFE"),hex("C090FF")),Rotation=28},edge)
 self.Paper=paper
 self.Scale=m("UIScale",{},paper)
 self.Title=label(paper,"Title","ABILITY LAB",34,C.White,display)
 m("UIGradient",{Rotation=90,Color=ramp(C.White,frost,ice)},self.Title)
 self.Loadout=label(paper,"Loadout","",15,ice)
 self.Wallet=Theme.frame(paper,"Wallet",UDim2.new(),UDim2.new(),C.White)
 shade(self.Wallet,hex("FFFBD7"),hex("FFE795"),hex("FFBB2F"),25)
 Theme.stroke(self.Wallet,hex("FFDC70"),1.5,.15)
 self.Balance=Theme.label(self.Wallet,"Balance","",px(39,1),UDim2.new(1,-47,1,-2),20,navy,true)
 ui.Currency:bind(self.Balance)
 self.Balance.TextXAlignment=Enum.TextXAlignment.Center
 Icons.add(self.Wallet,"Coin",px(5,3),px(32,32))
 self.Close=action(paper,"Close","×",function()ui:close()end)
 self.Tray=m("Frame",{Name="Slots",BackgroundTransparency=1},paper)
 for i=1,Defs.SlotCount do
  local b=Theme.button(self.Tray,"Slot"..i,"",UDim2.new(),UDim2.new(),C.White,function()self:pickSlot(i)end)
  Theme.corner(b,11)
  local tint=shade(b,navy,navy,navy,56)
  local icon=m("Frame",{Name="Art",BackgroundTransparency=1},b)
  local number=label(b,"Slot","",12,subtle)
  local title=label(b,"Ability","",17,frost)
  self.Slots[i]={Button=b,Art=icon,Number=number,Title=title,Tint=tint}
 end
 self.Hero=Theme.frame(paper,"Preview",UDim2.new(),UDim2.new(),C.White)
 self.Hero.ClipsDescendants=true
 self.HeroTint=shade(self.Hero,C.Blue,navy,navy,65)
 self.Rings=m("Frame",{Name="OrbitArt",BackgroundTransparency=1,AnchorPoint=center},self.Hero)
 self.Inner=ring(self.Rings,.94,3,-27)
 self.Outer=ring(self.Rings,1.13,1.4,36)
 self.Socket=m("Frame",{Name="Socket",BackgroundTransparency=1,AnchorPoint=center},self.Hero)
 self.Rarity=label(self.Hero,"Rarity","",14,ice)
 self.Name=label(self.Hero,"Ability","",28,C.White,display)
 self.Description=label(self.Hero,"Description","",16,frost,bodyFont)
 self.Description.TextWrapped=true
 self.Description.TextYAlignment=Enum.TextYAlignment.Top
 self.Equip=action(paper,"Equip","Equip",function()self:equip()end)
 self.Try=action(paper,"Practice","Try in practice",function()self:practice()end)
 self.List=m("ScrollingFrame",{Name="Abilities",ScrollBarThickness=4,ScrollingDirection=Enum.ScrollingDirection.Y,
  BackgroundTransparency=1,ScrollBarImageColor3=ice,CanvasSize=UDim2.new()},paper)
 self.Layout=m("UIGridLayout",{SortOrder=Enum.SortOrder.LayoutOrder,CellPadding=px(8,8)},self.List)
 m("UIPadding",{PaddingTop=UDim.new(0,3),PaddingLeft=UDim.new(0,3)},self.List)
 self.Layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
  self.List.CanvasSize=px(0,self.Layout.AbsoluteContentSize.Y/self.Scale.Scale+9)
 end)
 self.Odds=label(paper,"Odds","",14,subtle,bodyFont)
 self.Policy=label(paper,"Policy","",17,frost)
 self.Policy.TextWrapped=true
 self.Lucky,self.LuckyText=Lucky.button(paper,"Ability",function()self:roll(true)end,function()
  if not self.Reel then Lucky.open(ui,"Ability") end
 end)
 self.Roll=action(paper,"Roll","Roll",function()self:roll()end)
 self.Root.Destroying:Connect(function()self:hide()end)
 self.Root:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()self:resize()end)
 return self
end
function Lab:buildRows()
 if #self.Rows>0 then return end
 for i,def in Defs.List do
  local b=Theme.button(self.List,def.Id,"",UDim2.new(),UDim2.new(),C.Paper,function()self:select(def.Id)end)
  Theme.corner(b,13)
  b.LayoutOrder=i
  local gradient=shade(b,navy,navy,navy,55)
  local a=Icons.add(b,Icons.AbilityNames[def.Id],px(0,0),px(44,44))
  Motion.art(b,a)
  local name=label(b,"Ability",def.Name,17,frost)
  local tier=label(b,"Tier",def.Rarity,13,accents[def.Rarity])
  local tag=label(b,"Chance","",13,subtle)
  tag.TextXAlignment=Enum.TextXAlignment.Right
  local check=Icons.add(b,"Equip",px(0,0),px(17,17))
  self.Rows[i]={Button=b,Check=check,Icon=a,Name=name,Tier=tier,Tag=tag,Def=def,Gradient=gradient}
 end
end
function Lab:resize()
 local v=self.Root.AbsoluteSize
 if v.X<1 or v.Y<1 then return end
 local portrait=v.X<590 and v.Y>v.X
 local scale=math.min(1,(v.X-16)/(portrait and 356 or 660),(v.Y-16)/(portrait and 552 or 412))
 scale=math.max(.3,scale)
 local w=math.floor(math.min((v.X-16)/scale,portrait and 530 or 964))
 local h=math.floor(math.min((v.Y-16)/scale,portrait and 814 or 680))
 self.Scale.Scale=scale
 self.Paper.Size=px(w,h)
 local tight=h<485 or portrait
 local pad=tight and 13 or 23
 local top=tight and 60 or 78
 local foot=tight and 93 or 120
 local bh=tight and 40 or 48
 local walletWidth=portrait and 109 or 134
 local headerWidth=w-2*pad-walletWidth-58
 box(self.Title,pad,tight and 5 or 9,headerWidth,tight and 28 or 38)
 box(self.Loadout,pad,tight and 33 or 47,headerWidth,18)
 box(self.Wallet,w-pad-walletWidth-51,tight and 9 or 16,walletWidth,38)
 box(self.Close,w-pad-40,tight and 8 or 15,40,40)
 local height=tight and 46 or 61
 local gap=portrait and 6 or 10
 box(self.Tray,pad,top,w-pad*2,height)
 local width=math.floor((w-pad*2-gap*(Defs.SlotCount-1))/Defs.SlotCount)
 for i,item in self.Slots do
  box(item.Button,(i-1)*(width+gap),0,width,height)
  local compact=width<135
  local icon=height-10
  item.Art.Visible=not compact
  box(item.Art,5,5,icon,icon)
  local x=compact and 3 or icon+10
  local align=compact and Enum.TextXAlignment.Center or Enum.TextXAlignment.Left
  item.Title.TextXAlignment=align
  item.Number.TextXAlignment=align
  box(item.Number,x,math.floor(height*.12),width-x-5,math.floor(height*.32))
  box(item.Title,x,math.floor(height*.46),width-x-5,math.floor(height*.42))
 end
 top+=height+(tight and 12 or 17)
 local left=portrait and w-2*pad or math.floor(w*.36)
 local body=h-top-foot
 local hero=portrait and math.min(160,math.floor(h*.23)) or body-bh-12
 box(self.Hero,pad,top,left,hero)
 local wide=not portrait and hero>280
 local icon=wide and math.min(hero-146,204) or math.min(104,math.floor(left*.3))
 self.Socket.Size=px(icon,icon)
 self.Socket.Position=px(wide and left*.5 or 10+icon*.5,wide and icon*.5+11 or hero*.5)
 self.Rings.Position=self.Socket.Position
 self.Rings.Size=self.Socket.Size
 local tx=wide and 20 or icon+14
 local ty=wide and icon+17 or math.max(9,(hero-148)*.36)
 local tw=left-tx-(wide and 20 or 10)
 box(self.Rarity,tx,ty,tw,18)
 box(self.Name,tx,ty+21,tw,wide and 36 or 28)
 local dy=ty+(wide and 62 or 51)
 box(self.Description,tx,dy,tw,hero-dy-8)
 box(self.Equip,pad,top+hero+9,math.floor(left*.42),bh)
 box(self.Try,pad+math.floor(left*.42)+8,top+hero+9,left-math.floor(left*.42)-8,bh)
 local gx=portrait and pad or left+2*pad
 local gy=portrait and top+hero+bh+29 or top
 local gw=w-gx-pad
 box(self.List,gx,gy,gw,h-gy-foot)
 local columns=if gw>=407 then 2 else 1
 local cw=math.floor((gw-12-8*(columns-1))/columns)
 local ch=tight and 62 or 76
 self.Layout.CellSize=px(cw,ch)
 self.List.CanvasSize=px(0,math.ceil(#self.Rows/columns)*(ch+8)+1)
 for _,row in self.Rows do
  local s=math.min(ch-12,math.floor(cw*.25))
  Icons.place(row.Icon,px(7,(ch-s)/2),px(s,s))
  Icons.place(row.Check,px(cw-24,ch/2-20),px(16,16))
  box(row.Name,s+15,ch/2-23,cw-s-41,23)
  box(row.Tier,s+15,ch/2+4,cw-s-89,18)
  box(row.Tag,cw-79,ch/2+4,69,18)
 end
 local rollWidth=portrait and math.floor(w*.46) or math.floor(w*.315)
 local bottom=tight and 33 or 43
 box(self.Policy,pad,h-foot+9,w-2*pad-rollWidth-12,tight and 29 or 38)
 box(self.Odds,pad,h-foot+(tight and 41 or 54),w-2*pad-rollWidth-12,tight and 39 or 48)
 self.Odds.TextWrapped=true
 box(self.Lucky,w-pad-rollWidth,h-foot+8,rollWidth,bottom)
 box(self.Roll,w-pad-rollWidth,h-foot+bottom+17,rollWidth,bottom)
end
function Lab:select(id)
 local def=Defs.ById[id]
 if not def or self.Reel or self.Pending then return end
 self.Serial+=1
 self.Selected=id
 self.Socket:ClearAllChildren()
 self.Preview=Icons.add(self.Socket,Icons.AbilityNames[id],UDim2.new(),rel(1,1))
 self.Name.Text=def.Name
 self.Description.Text=def.Description
 local tint=accent(def)
 self.Rarity.TextColor3=accents[def.Rarity]
 self.Rarity.Text=def.Rarity:upper().."   ·   "..(def.Passive and "PASSIVE" or def.Cooldown.."s cooldown")
 self.HeroTint.Color=ramp(hex("22355F"):Lerp(tint,.49),hex("142245"):Lerp(tint,.10),navy)
 self.Inner.Color=tint
 self.Outer.Color=tint:Lerp(C.White,.36)
 Theme.stroke(self.Hero,tint,2,.12)
 self:refresh()
end
-- Selecting a slot only changes the target. Save with Equip or roll into it.
function Lab:pickSlot(slot)
 if self.Pending or self.Reel or not self.Slots[slot] then return end
 self.Slot=slot
 local saved=(self.UI.Profile.AbilitySlots or {})[slot]
 if Defs.ById[saved] then self:select(saved) else self:refresh() end
end
function Lab:refresh()
 if not self.Root.Visible or self.Pending or self.Reel then return end
 local p=self.UI.Profile
 local odds=Unlocks.options(Defs.List,Config.Rarities,p.RarityWeights or Config.RarityWeights)
 local slots=p.AbilitySlots or {p.Equipped}
 local active=p.AbilitySlot or 1
 local equipped=Defs.ById[p.Equipped]
 self.Loadout.Text="Equipped  ·  "..(equipped and equipped.Name or "None")
 for i,item in self.Slots do
  local def=Defs.ById[slots[i]]
  local picked=self.Slot==i
  local live=active==i
  local tint=live and hex("61FFCF") or picked and ice or hex("9FAFE3")
  if item.Id~=slots[i] then
   item.Id=slots[i]
   item.Art:ClearAllChildren()
   if def then
    Icons.add(item.Art,Icons.AbilityNames[def.Id],UDim2.new(),rel(1,1))
   else
    local empty=label(item.Art,"Empty","+",24,hex("899ECC"))
    empty.Size=rel(1,1)
    empty.TextXAlignment=Enum.TextXAlignment.Center
   end
  end
  item.Number.Text=live and ("ACTIVE  "..i) or ("SLOT  0"..i)
  item.Number.TextColor3=tint
  item.Title.Text=def and def.Name or "Empty"
  item.Title.TextColor3=(def or picked) and C.White or hex("96A9D0")
  item.Tint.Color=ramp(navy:Lerp(tint,picked and .55 or .2),navy:Lerp(tint,picked and .21 or .06),navy)
  Theme.stroke(item.Button,tint,picked and 2.5 or 1.2,picked and 0 or live and .25 or .62)
 end
 local count=0
 for _,row in self.Rows do
  local id=row.Def.Id
  local picked=id==self.Selected
  local owned=p.Owned[id]==true
  if owned then count+=1 end
  row.Tag.Text=percent(odds[id])
  row.Check.Visible=owned
  row.Owned=owned
  local tint=accent(row.Def)
  row.Gradient.Color=ramp(hex("213864"):Lerp(tint,picked and .46 or .15),
   hex("0E1C39"):Lerp(tint,picked and .14 or .055),navy)
  Theme.stroke(row.Button,tint,picked and 2.5 or 1.1,picked and 0 or .53)
 end
 local price=p.RollCost or Config.RollCost
 local free=p.NormalAbilitySpins or 0
 self.LuckyText.Text="Lucky Spins  ·  "..(p.LuckyAbilitySpins or 0)
 self.CanRoll=p.ProfileLoaded~=false and (free>0 or p.UnlimitedGold or (p.Coins or 0)>=price)
 self.Roll.Text=free>0 and ("Spin  ·  "..free.." left") or (p.UnlimitedGold and "Roll  ·  ∞" or "Roll  ·  "..price.." coins")
 self.Roll.UIGradient.Color=self.CanRoll and ramp(hex("94DB3E"),hex("20B74D"),hex("05704F"))
  or ramp(hex("54618A"),hex("313D65"),hex("1F2746"))
 Theme.stroke(self.Roll,self.CanRoll and hex("A5FFAE") or C.Muted,1.6,.1)
 local slot=self.Slot
 self.Policy.Text="Roll into slot "..slot.."  ·  Repeats possible"
 self.Odds.Text=count.." / "..#Defs.List.." owned   ·   Normal odds shown\nLucky spins guarantee Rare or higher."
 local id=self.Selected
 local saved=table.find(slots,id)
 local title="Equip in "..slot
 if not p.Owned[id] then title="Locked"
 elseif saved==slot then title=active==slot and "Equipped" or "Equip"
 elseif saved then title=(Defs.ById[slots[slot]] and "Swap with " or "Move to ")..slot end
 self.Equip.Text=title
 self.Equip.UIGradient.Color=p.Owned[id] and ramp(hex("40CFF6"),hex("1F79D7"),hex("2140A2"))
  or ramp(hex("485881"),hex("2E3C66"),hex("192541"))
 Theme.stroke(self.Equip,p.Owned[id] and ice or subtle,1.6,.12)
end
function Lab:show()
 self:buildRows()
 self.Root.Visible=true
 self:resize()
 self.Slot=self.UI.Profile.AbilitySlot or 1
 self:select(self.UI.Profile.Equipped or "DoubleJump")
 self.List.CanvasPosition=Vector2.zero
 Motion.pop(self.Paper,rel(.5,.5))
 if gamepad() then Gui.SelectedObject=self.Rows[1].Button end
end
function Lab:hide()
 self.Serial+=1
 self.Pending=nil
 self:clearReel()
 self.Root.Visible=false
end
function Lab:equip()
 if self.Pending or self.Reel then return end
 local p=self.UI.Profile
 if p.Owned[self.Selected] and (p.Equipped~=self.Selected or self.Slot~=p.AbilitySlot) then
  self.UI.Remote:FireServer("Equip",{Id=self.Selected,Slot=self.Slot})
 elseif not p.Owned[self.Selected] then self.UI:toast("Try any ability for free in practice.","blue") end
end
function Lab:practice()
 if self.Pending or self.Reel then return end
 if self.UI.Ready then self.UI:toast("Leave the queue before entering practice.","blue");return end
 self.UI.Remote:FireServer("TryAbility",{Id=self.Selected})
end
function Lab:roll(lucky)
 if self.Pending or self.Next>os.clock() or self.UI.LuckySheet or self.Reel then return end
 if lucky then
  if (self.UI.Profile.LuckyAbilitySpins or 0)==0 then Lucky.open(self.UI,"Ability");return end
 elseif not self.CanRoll then
  self.UI:toast("Earn more coins in matches to roll an ability.","gold")
  return
 end
 -- The ownership packet precedes the result packet. Keep the previous card
 -- state in view until the result, or refresh after a rejected request.
 self.Next=os.clock()+1.15
 self.Pending=self.Next
 local token=self.Pending
 task.delay(1.15,function()
  if self.Pending==token then self.Pending=nil;self:refresh() end
 end)
 self.UI.Remote:FireServer(lucky and "LuckyRoll" or "Roll",{Slot=self.Slot})
end

-- The server has already saved the unlock. The reel only cycles eligible
-- artwork, and the result is shown after the motion settles.
local function reelCard(stage)
 local card=Theme.frame(stage,"Candidate",rel(.5,.5),rel(.392,.81),C.White)
 card.AnchorPoint=center
 local surface=shade(card,ice,navy,navy,55)
 shine(card)
 local socket=m("Frame",{Name="Art",AnchorPoint=center,Position=rel(.5,.368),
  Size=rel(.78,.64),BackgroundTransparency=1},card)
 local name=label(card,"Ability","",27,frost,display)
 name.TextXAlignment=Enum.TextXAlignment.Center
 name.Size=rel(.92,.139)
 name.Position=rel(.04,.707)
 local tier=label(card,"Tier","",16,ice)
 tier.TextXAlignment=Enum.TextXAlignment.Center
 tier.Size=rel(.91,.096)
 tier.Position=rel(.045,.855)
 return {Panel=card,Tint=surface,Socket=socket,Name=name,Tier=tier}
end
local function face(card,d)
 if card.Id==d.Id then return end
 card.Id=d.Id
 local tint=accent(d)
 card.Socket:ClearAllChildren()
 Icons.add(card.Socket,Icons.AbilityNames[d.Id],UDim2.new(),rel(1,1))
 card.Name.Text=d.Name
 card.Tier.Text=d.Rarity:upper()
 card.Tier.TextColor3=accents[d.Rarity]
 card.Tint.Color=ramp(navy:Lerp(tint,.6),navy:Lerp(tint,.18),navy)
 Theme.stroke(card.Panel,tint,2,.06)
end
local function bounce(card,slot)
 local focus=slot==0
 local panel=card.Panel
 panel.ZIndex=focus and 24 or 20
 panel.Size=focus and rel(.362,.738) or rel(.268,.556)
 panel.Rotation=slot*9
 panel.Position=rel(.5+slot*.313+.09,.575)
 Motion.tween(panel,{Position=rel(.5+slot*.313,focus and .465 or .514),
  Rotation=slot*6,Size=focus and rel(.392,.81) or rel(.25,.51)},.18,Enum.EasingStyle.Back)
end
function Lab:clearReel()
 local reel=self.Reel
 if not reel then return end
 self.Reel=nil
 if reel.Cancel then reel.Cancel() end
 reel.Layer:Destroy()
end
function Lab:reveal(result)
 local d=Defs.ById[result.Id]
 if not d then return end
 self.Pending=nil
 self:clearReel()
 if not self.Root.Visible or Motion.Reduced() then self:award(result);return end
 local layer=m("Frame",{Name="AbilityReveal",BackgroundTransparency=.08,
  Active=true,ZIndex=60,Size=rel(1,1)},self.Root)
 shade(layer,hex("242969"),navy,hex("211545"),43)
 local reel={Layer=layer}
 self.Reel=reel
 local close=action(layer,"Close","×",function()self.UI:close()end)
 close.Position=UDim2.new(1,-52,0,12)
 close.Size=px(40,40)
 close.ZIndex=100
 local frame=m("Frame",{Name="Stage",AnchorPoint=center,Position=rel(.5,.515),
  Size=rel(.94,.9),BackgroundTransparency=1},layer)
 m("UISizeConstraint",{MaxSize=Vector2.new(860,462)},frame)
 local stage=m("Frame",{Name="Carousel",AnchorPoint=center,Position=rel(.5,.5),
  Size=rel(1,1),BackgroundTransparency=1},frame)
 m("UIAspectRatioConstraint",{AspectRatio=1.86},stage)
 local rail=m("Frame",{Name="Rail",Position=rel(.185,.965),Size=rel(.63,.013),BackgroundColor3=hex("364673")},stage)
 Theme.corner(rail,5)
 local progress=m("Frame",{Name="Progress",Size=rel(0,1)},rail)
 Theme.corner(progress,5)
 shade(progress,hex("7761FF"),hex("46CBFF"),hex("ABFFF9"),0)
 local options={}
 for _,row in self.Rows do
  if not result.Lucky or row.Def.Rarity~="Common" then
   table.insert(options,row.Def)
  end
 end
 local function finish()
  if self.Reel~=reel then return end
  reel.Cancel=nil
  self:clearReel()
  self:award(result)
 end
 local function settle()
  if self.Reel~=reel then return end
  local clock=d.Id=="TimeStop" and not result.Duplicate
  if Motion.Reduced() or not (clock or d.Id=="BlackHole" or d.Id=="ChaosHit") then finish();return end
  frame:Destroy()
  local ok,cancel=pcall(function()
   if clock then return require(script.Parent.Effects).revealTimeStop(layer,finish) end
   return require(script.Parent.MythicAbilityReveal)(layer,d,finish,self.UI.Profile.Settings or {})
  end)
  if not ok then warn(d.Name.." reveal: "..tostring(cancel));finish();return end
  if self.Reel~=reel then return end
  reel.Cancel=cancel
  -- Recover the selection even if an interrupted cinematic misses its callback.
  task.delay(3.5,function()
   if self.Reel==reel then
    self:clearReel()
    self:award(result)
   end
  end)
 end
 -- Anchor the strip to the actual grant before displaying frame one.
 -- The right-hand card moves into the middle, then stays there on the last beat.
 if #options<=1 then settle();return end
 local cards={reelCard(stage),reelCard(stage),reelCard(stage)}
 local duration,steps=3,11
 local stop=assert(table.find(options,d),"Reward outside the server pool")
 local start=os.clock()
 Motion.tween(progress,{Size=rel(1,1)},duration,Enum.EasingStyle.Linear)
 local function step(index)
  if self.Reel~=reel then return end
  if index==steps or Motion.Reduced() then settle();return end
  for slot=-1,1 do
   local card=cards[(slot+index)%3+1]
   local visible=#options>2 or slot>=0
   card.Panel.Visible=visible
   if visible then
    face(card,options[(stop+index-steps+slot)%#options+1])
    bounce(card,slot)
   end
  end
  Sound:play("Click",nil,.11,1.8-index*.065)
  local u=(index+1)/steps
  local at=start+duration*(.615*u+.385*u^3)
  task.delay(math.max(0,at-os.clock()),step,index+1)
 end
 step(0)
end
local bursts={
 Common={"Spark",4,0},Rare={"Star",6,.4},Epic={"Wind",7,1.2},
 Legendary={"Star",10,-.65},Mythic={"Flash",12,1.8},
}
function Lab:award(result)
 local d=Defs.ById[result.Id]
 self.Last={Id=d.Id,Time=os.clock()}
 self.Slot=result.Slot or self.UI.Profile.AbilitySlot or self.Slot
 local message=d.Name..(result.Duplicate and "  ·  Repeat" or " unlocked").."  ·  Slot "..self.Slot
 if not self.Root.Visible then self.UI:toast(message,"green");return end
 self:select(d.Id)
 local serial=self.Serial
 self.Policy.Text=message
 self.Equip.UIGradient.Color=ramp(hex("55E5CD"),hex("009F8A"),hex("145E68"))
 for _,row in self.Rows do
  if row.Def==d then
   local delta=(row.Button.AbsolutePosition.Y-self.List.AbsolutePosition.Y)/self.Scale.Scale
   self.List.CanvasPosition=Vector2.new(0,math.max(0,self.List.CanvasPosition.Y+delta-6))
  end
 end
 if gamepad() then Gui.SelectedObject=self.Equip end
 local spec=bursts[d.Rarity]
 Sound:play("Purchase",nil,.34,1.06+spec[2]*.064)
 task.delay(1.6,function()
  if self.Serial~=serial or self.Reel or self.Pending then return end
  self:refresh()
  if result.Lucky and self.UI.Profile.LuckyAbilitySpins==0 then Lucky.open(self.UI,"Ability") end
 end)
 if Motion.Reduced() then return end
 local art=self.Preview
 local scale=m("UIScale",{Scale=.58},art)
 art.Rotation=-12
 Motion.tween(scale,{Scale=1},.41,Enum.EasingStyle.Back)
 Motion.tween(art,{Rotation=0},.34)
 if (self.UI.Profile.Settings or {}).LowEffects then return end
 local tint=self.Rarity.TextColor3
 for i=1,spec[2] do
  local a=math.pi*2*i/spec[2]
  local offset=Vector2.new(math.cos(a),math.sin(a))
  local at=Vector2.new(.5,.5)+offset*.22
  local o=m("ImageLabel",{Name="Mote",BackgroundTransparency=1,AnchorPoint=Vector2.new(.5,.5),
   ImageColor3=tint,Size=rel(.16,.16),Position=rel(at.X,at.Y),Rotation=math.deg(a)},self.Socket)
  Loader.apply(o,"ImageContent",spec[1])
  local f=a+spec[3]
  local r=if i%2==0 then .69 else .58
  Motion.tween(o,{Position=rel(.5+r*math.cos(f),.5+r*math.sin(f)),ImageTransparency=1,
   Rotation=math.deg(f),Size=rel(.04,.04)},.45+.06*(i%3))
  game:GetService("Debris"):AddItem(o,.7)
 end
end
return Lab
