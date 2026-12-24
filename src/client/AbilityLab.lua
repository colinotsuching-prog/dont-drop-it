-- The starlight fountain and the ability bag share this one loadout screen.
-- Left: the picked ability. Right: four slots, the full list, then the roll.
local Shared=game.ReplicatedStorage.DontDrop
local Defs=require(Shared.AbilityDefinitions)
local Config=require(Shared.Config)
local Unlocks=require(Shared.AbilityUnlocks)
local Theme=require(script.Parent.UITheme)
local Kit=require(script.Parent.UIKit)
local Icons=require(script.Parent.UIIcons)
local Loader=require(script.Parent.VisualAssetLoader)
local Sound=require(script.Parent.AudioController)
local Input=game:GetService("UserInputService")
local Gui=game:GetService("GuiService")
local m,C,Motion=Theme.make,Kit.Colors,Theme.Motion
local px,rel=UDim2.fromOffset,UDim2.fromScale
local Lucky=require(script.Parent.LuckyRewards)
local Lab={}
Lab.__index=Lab
local function box(o,x,y,w,h)
 o.Position=px(math.round(x),math.round(y))
 o.Size=px(math.round(w),math.round(h))
end
local hex=Color3.fromHex
local center=Vector2.new(.5,.5)
local middle=Enum.TextXAlignment.Center
local edge=Kit.Line.Card
local night,dusk=hex("241A5E"),C.Grape
local tiers={Common=hex("8188C2"),Rare=hex("4088F0"),Epic=hex("9454EE"),Legendary=hex("ECA025"),Mythic=hex("E0489C")}

-- Night sky over the fountain. Star places are fixed, so every card matches
-- and nothing jumps when the screen opens again.
local places={{.10,.16,16},{.86,.12,20},{.25,.42,10},{.93,.44,12},{.06,.66,12},{.72,.28,10},{.42,.10,10},{.80,.70,16},{.18,.86,10},{.60,.84,8}}
local function starlight(parent,count,glow)
 local g=m("UIGradient",{Rotation=90,Color=ColorSequence.new({ColorSequenceKeypoint.new(0,night),
  ColorSequenceKeypoint.new(.6,dusk),ColorSequenceKeypoint.new(1,C.Sky)})},parent)
 parent.BackgroundColor3=C.Paper
 local stars={}
 for i=1,count do
  local s=places[i]
  local star=Kit.clear(parent,"Star",{AnchorPoint=center,Position=rel(s[1],s[2]),Size=px(s[3],s[3])})
  for turn=0,1 do
   local ray=Kit.box(star,"Ray",{AnchorPoint=center,Position=rel(.5,.5),Rotation=turn*90,
    Size=UDim2.new(1,0,.2,0),BackgroundColor3=i%3==0 and C.Sun or C.Paper})
   m("UICorner",{CornerRadius=UDim.new(.5,0)},ray)
  end
  local core=Kit.box(star,"Core",{AnchorPoint=center,Position=rel(.5,.5),Rotation=45,Size=rel(.38,.38),
   BackgroundColor3=i%3==0 and C.Sun or C.Paper})
  Theme.corner(core,2)
  stars[i]=star
 end
 if glow then
  -- Ripples of the basin under the ability.
  for i,d in {.55,.85,1.15} do
   local ripple=Kit.clear(parent,"Ripple",{AnchorPoint=center,Position=rel(.5,.94),Size=rel(d,d*.24)})
   m("UICorner",{CornerRadius=UDim.new(.5,0)},ripple)
   m("UIStroke",{Color=C.Paper,Thickness=3,Transparency=.3+i*.17},ripple)
  end
 end
 return stars,g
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
 self.Root=m("Frame",{Name="AbilityLab",Size=rel(1,1),ZIndex=21,Active=true,Visible=false,BackgroundTransparency=1},ui.Gui.Root)
 Kit.backdrop(self.Root,hex("3B2A8C"),hex("D9C8FF"),hex("8FA6FF"),.32)
 local sheet=Kit.panel(self.Root,"Panel",{Title="STARLIGHT FOUNTAIN",Icon="Abilities",Color=C.Grape,OnClose=function()ui:close()end})
 self.Sheet,self.Paper,self.Title,self.Close=sheet,sheet.Root,sheet.Title,sheet.Close
 self.Wallet,self.Balance=Kit.coins(self.Paper,"Wallet",ui.Currency)

 self.Tray=Kit.clear(self.Paper,"Slots")
 for i=1,Defs.SlotCount do
  local b=Kit.card(self.Tray,"Slot"..i,nil,true)
  b.Activated:Connect(function()self:pickSlot(i)end)
  local art=Kit.clear(b,"Art",{AnchorPoint=center})
  local number=Kit.text(b,"Slot","","Small")
  local title=Kit.text(b,"Ability","","Number",{TextSize=16,TextTruncate=Enum.TextTruncate.AtEnd})
  self.Slots[i]={Button=b,Art=art,Number=number,Title=title}
 end

 self.Hero=Kit.card(self.Paper,"Preview")
 self.Sky=Kit.box(self.Hero,"Sky",{Position=px(edge,edge),ClipsDescendants=true})
 self.Stars,self.HeroTint=starlight(self.Sky,8,true)
 self.HeroRule=Kit.box(self.Hero,"Rule",{BackgroundColor3=C.Ink})
 self.Socket=Kit.clear(self.Hero,"Socket",{AnchorPoint=center,ZIndex=self.Sky.ZIndex+4})
 self.Tier,self.Rarity=Kit.pill(self.Hero,"Tier","",C.Grape,{Size=px(104,28),ZIndex=self.Sky.ZIndex+6})
 Theme.corner(self.Tier,14)
 Kit.voice(self.Rarity,"Button",14)
 self.Name=Kit.text(self.Hero,"Ability","","Heading",{TextSize=24})
 self.Cooldown=Kit.text(self.Hero,"Cooldown","","Small")
 self.Description=Kit.text(self.Hero,"Description","","Body",{TextWrapped=true,TextYAlignment=Enum.TextYAlignment.Top})
 self.Equip=Kit.button(self.Paper,"Equip","Equip","sky",nil,function()self:equip()end)
 self.Try=Kit.button(self.Paper,"Practice","Try free","secondary",nil,function()self:practice()end)

 self.List=m("ScrollingFrame",{Name="Abilities",ScrollBarThickness=8,ScrollingDirection=Enum.ScrollingDirection.Y,
  BackgroundTransparency=1,ScrollBarImageColor3=C.Ink,CanvasSize=UDim2.new()},self.Paper)
 self.Layout=m("UIGridLayout",{SortOrder=Enum.SortOrder.LayoutOrder,CellPadding=px(8,8)},self.List)
 m("UIPadding",{PaddingTop=UDim.new(0,4),PaddingLeft=UDim.new(0,4),PaddingBottom=UDim.new(0,4)},self.List)

 self.Policy=Kit.text(self.Paper,"Policy","","Strong",{TextTruncate=Enum.TextTruncate.AtEnd})
 self.Odds=Kit.text(self.Paper,"Odds","","Small",{TextWrapped=true,TextYAlignment=Enum.TextYAlignment.Top})
 self.Lucky=Kit.clear(self.Paper,"LuckyAbility")
 self.LuckySpin=Kit.button(self.Lucky,"LuckySpin","","sun",{Mark="Star",IconSize=24},function()self:roll(true)end)
 self.LuckyPlus=Kit.button(self.Lucky,"GetLuckySpins","+","secondary",{TextSize=24},function()
  if not self.Reel then Lucky.open(ui,"Ability") end
 end)
 self.Roll=Kit.button(self.Paper,"Roll","ROLL","primary",{TextSize=24},function()self:roll()end)
 self.Root.Destroying:Connect(function()self:hide()end)
 self.Root:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()self:resize()end)
 return self
end
function Lab:buildRows()
 if #self.Rows>0 then return end
 for i,def in Defs.List do
  local b=Kit.card(self.List,def.Id,{LayoutOrder=i},true)
  b.Activated:Connect(function()self:select(def.Id)end)
  local art=Icons.add(b,Icons.AbilityNames[def.Id],px(0,0),px(48,48))
  Motion.art(b,art)
  local name=Kit.text(b,"Ability",def.Name,"Number",{TextTruncate=Enum.TextTruncate.AtEnd})
  local dot=Kit.box(b,"RarityDot",{Size=px(12,12),BackgroundColor3=tiers[def.Rarity]})
  Theme.corner(dot,6)
  Kit.outline(dot,2)
  local tier=Kit.text(b,"Tier",def.Rarity,"Small")
  local tag=Kit.text(b,"Chance","","Number",{TextSize=14,TextXAlignment=Enum.TextXAlignment.Right})
  local check=Kit.mark(b,"Check",16,{Visible=false},C.Go)
  self.Rows[i]={Button=b,Check=check,Icon=art,Name=name,Tier=tier,Dot=dot,Tag=tag,Def=def}
 end
end
function Lab:resize()
 local v=Kit.size(self.Root)
 if v.X<1 or v.Y<1 then return end
 local view=Kit.screen(v)
 local portrait,compact,gap=view.Portrait,view.Compact,view.Gap
 local margin=compact and 8 or 24
 local w=math.floor(math.min(view.W-margin*2,portrait and 720 or 1120))
 local h=math.floor(math.min(view.H-margin*2,portrait and 1040 or compact and 480 or 632))
 self.Zoom=view.Scale
 Kit.scale(self.Paper,view.Scale)
 local x,y,bw,bh=self.Sheet:layout(w,h,compact)
 local band,close=self.Sheet.Band,self.Sheet.CloseSize
 local purse=compact and 112 or 152
 self.Wallet.Visible=w>=340
 Kit.place(self.Wallet,w-4-view.Pad-close-gap-purse,4+(band-close)*.5,purse,close)
 self.Title.Text=w<620 and "FOUNTAIN" or "STARLIGHT FOUNTAIN"
 if w<390 then self.Title.TextSize=20 end

 local pad=compact and 12 or 16
 local bar=compact and 44 or 48
 local left=portrait and bw or compact and 216 or 312
 local hero=portrait and math.clamp(math.floor(bh*.22),136,200) or bh-bar-gap
 -- The picked ability: picture, name, one line of facts, what it does.
 box(self.Hero,x,y,left,hero)
 self.Name.TextSize=compact and 20 or 24
 self.Description.TextSize=compact and 14 or 16
 local pw,ph,tx,ty,tw
 local low=false
 if portrait then
  pw,ph=math.floor(left*.36),hero-edge*2
  tx,ty=edge*2+pw+pad,pad
  tw=left-tx-pad
  box(self.HeroRule,edge+pw,edge,edge,ph)
 else
  local copy=pad+28+20+(compact and 4 or 8)+(compact and 56 or 80)+pad
  pw,ph=left-edge*2,hero-edge*3-copy
  -- Too short for a picture: a low strip holds the tag and the icon.
  low=ph<72
  if low then ph=44 end
  tx,ty,tw=pad,edge*2+ph+(low and 4 or pad),left-pad*2
  box(self.HeroRule,edge,edge+ph,pw,edge)
 end
 self.Sky.Size=px(pw,ph)
 Kit.cap(self.Sky,portrait and "Left" or "Top")
 for _,star in self.Stars do star.Visible=not low end
 local icon=math.floor(math.clamp(math.min(pw,ph)*.72,40,192))
 self.Socket.Size=px(icon,icon)
 self.Socket.Position=px(low and edge+pw-icon*.5-12 or edge+pw*.5,edge+ph*(portrait and .58 or .52))
 self.Tier.Position=px(edge+8,edge+8)
 box(self.Name,tx,ty,tw,28)
 box(self.Cooldown,tx,ty+28,tw,20)
 local dy=ty+48+(low and 0 or compact and 4 or 8)
 box(self.Description,tx,dy,tw,hero-dy-(low and 4 or 8))
 local half=math.floor((left-gap)/2)
 local by=y+hero+gap
 local text=half<130 and 14 or 18
 Kit.place(self.Equip,x,by,half,bar)
 Kit.place(self.Try,x+half+gap,by,left-half-gap,bar)
 Kit.setText(self.Equip,self.Equip.Text,text)
 Kit.setText(self.Try,"Try free",text)

 local gx=portrait and x or x+left+view.Pad
 local gw=portrait and bw or bw-left-view.Pad
 local top=portrait and by+bar+gap or y
 local tall=compact and 48 or 72
 -- On phones the odds sit beside the slots, which leaves the list its height.
 local beside=not portrait and compact and gw>=440
 local tray=beside and math.floor(gw*.56) or gw
 box(self.Tray,gx,top,tray,tall)
 local cw=math.floor((tray-gap*(Defs.SlotCount-1))/Defs.SlotCount)
 for i,item in self.Slots do
  Kit.place(item.Button,(i-1)*(cw+gap),0,cw,tall)
  -- Narrow slots show the number over the picture; the card at the top
  -- already names the picked ability.
  local wide=cw>=136
  local size=wide and tall-24 or tall-24
  item.Title.Visible=wide
  if wide then
   item.Art.Position,item.Art.Size=px(12+size*.5,tall*.5),px(size,size)
   box(item.Number,size+20,tall*.5-20,cw-size-28,18)
   box(item.Title,size+20,tall*.5,cw-size-28,20)
  else
   item.Art.Position,item.Art.Size=px(cw*.5+10,tall*.5),px(size+8,size+8)
   box(item.Number,10,4,20,20)
  end
 end
 self.WideSlots=cw>=136
 -- The roll strip: what it costs and what it can do, then the two buttons.
 local roll=compact and 48 or 60
 local bottom=portrait and y+bh or y+bh
 local lines=portrait and 60 or 0
 local ry=bottom-roll
 local luckyW=portrait and math.floor((gw-gap)*.44) or compact and 144 or 188
 local rollW=portrait and gw-luckyW-gap or compact and 152 or 220
 box(self.Lucky,gx+gw-rollW-gap-luckyW,ry,luckyW,roll)
 Kit.place(self.LuckySpin,0,0,luckyW-52,roll)
 Kit.place(self.LuckyPlus,luckyW-44,0,44,roll)
 Kit.place(self.Roll,gx+gw-rollW,ry,rollW,roll)
 local small=rollW<190
 Kit.setText(self.LuckySpin,self.LuckySpin.Text,compact and 16 or 20)
 Kit.Parts[self.LuckySpin].Icon.Visible=luckyW>=170
 self.RollSize=small and 16 or 24
 Kit.setText(self.Roll,self.Roll.Text,self.RollSize)
 local tight=not portrait and gw-rollW-luckyW-gap*2<220
 self.Policy.TextWrapped=beside
 if beside then
  box(self.Policy,gx,ry+4,gw-rollW-luckyW-gap*2,roll-8)
  box(self.Odds,gx+tray+gap,top,gw-tray-gap,tall)
 elseif portrait or tight then
  -- Not enough room beside the buttons, so the odds sit above them.
  lines=tight and 40 or 60
  box(self.Policy,gx,ry-gap-lines,gw,20)
  box(self.Odds,gx,ry-gap-lines+20,gw,lines-20)
 else
  local tw2=gw-rollW-luckyW-gap*2
  box(self.Policy,gx,ry,tw2,20)
  box(self.Odds,gx,ry+20,tw2,roll-20)
 end
 self.ShortOdds=tight
 local ly=top+tall+gap
 local lh=ry-gap-ly-(lines>0 and lines+(compact and 4 or gap) or 0)
 box(self.List,gx-4,ly-4,gw+8,lh+8)
 local columns=math.max(1,math.floor((gw-12+8)/((compact and 196 or 224)+8)))
 local rw=math.floor((gw-12-8*(columns-1))/columns)
 local rh=beside and 52 or compact and 60 or 72
 self.Layout.CellSize=px(rw,rh)
 self.List.CanvasSize=px(0,math.ceil(#self.Rows/columns)*(rh+8))
 local s=compact and 40 or 48
 for _,row in self.Rows do
  Icons.place(row.Icon,px(10,(rh-s)/2),px(s,s))
  local rx=s+20
  row.Name.TextSize=compact and 16 or 18
  row.Check.Position=px(rw-18,rh*.5-11)
  box(row.Name,rx,rh*.5-22,rw-rx-32,22)
  row.Dot.Position=px(rx,rh*.5+5)
  box(row.Tier,rx+18,rh*.5+2,rw-rx-88,18)
  box(row.Tag,rw-70,rh*.5+2,60,18)
 end
 if self.Selected then self:refresh() end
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
 local tint=tiers[def.Rarity]
 self.Tier.BackgroundColor3=tint
 self.Rarity.Text=def.Rarity:upper()
 self.Cooldown.Text=def.Passive and "Always on" or def.Cooldown.."s cooldown"
 self.HeroTint.Color=ColorSequence.new({ColorSequenceKeypoint.new(0,night),
  ColorSequenceKeypoint.new(.6,dusk:Lerp(tint,.45)),ColorSequenceKeypoint.new(1,C.Sky:Lerp(tint,.2))})
 self:refresh()
end
-- Stars breathe while the screen is open. They rest with Reduced motion.
function Lab:twinkle()
 self.Twinkle=(self.Twinkle or 0)+1
 local serial=self.Twinkle
 task.spawn(function()
  local beat=0
  while self.Twinkle==serial and self.Root.Visible do
   beat+=1
   for i,star in self.Stars do
    local up=(i+beat)%3==0 and not Motion.Reduced()
    local size=places[i][3]*(up and 1.7 or 1)
    Motion.tween(star,{Size=px(size,size),Rotation=up and 20 or 0},.7,Enum.EasingStyle.Sine,"twinkle")
   end
   task.wait(.8)
  end
 end)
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
 for i,item in self.Slots do
  local def=Defs.ById[slots[i]]
  local picked=self.Slot==i
  local live=active==i
  if item.Id~=slots[i] then
   item.Id=slots[i]
   item.Art:ClearAllChildren()
   if def then
    Icons.add(item.Art,Icons.AbilityNames[def.Id],UDim2.new(),rel(1,1))
   else
    Kit.text(item.Art,"Empty","+","Number",{TextSize=24,TextXAlignment=middle,TextColor3=C.Muted})
   end
  end
  item.Number.Text=not self.WideSlots and tostring(i) or live and "Equipped" or "Slot "..i
  item.Number.TextColor3=C.Muted
  item.Title.Text=def and def.Name or "Empty"
  item.Title.TextColor3=def and C.Ink or C.Muted
  item.Button.BackgroundColor3=live and C.Go:Lerp(C.Paper,.5) or picked and C.Sun:Lerp(C.Paper,.35) or C.Paper
  item.Button.UIStroke.Thickness=picked and 5 or edge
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
  row.Button.BackgroundColor3=picked and C.Sun:Lerp(C.Paper,.35) or owned and C.Paper or C.Mist
  row.Button.UIStroke.Thickness=picked and 5 or edge
  row.Icon.ImageTransparency=owned and 0 or .35
 end
 local price=p.RollCost or Config.RollCost
 local free=p.NormalAbilitySpins or 0
 Kit.say(self.LuckySpin,"Lucky "..(p.LuckyAbilitySpins or 0))
 self.CanRoll=p.ProfileLoaded~=false and (free>0 or p.UnlimitedGold or (p.Coins or 0)>=price)
 Kit.say(self.Roll,free>0 and ("ROLL: "..free.." left") or (p.UnlimitedGold and "ROLL: ∞" or "ROLL: "..price.." coins"),self.RollSize)
 Kit.setStyle(self.Roll,self.CanRoll and "primary" or "secondary")
 local slot=self.Slot
 self.Policy.Text="Roll into slot "..slot..". Repeats possible."
 self.Odds.Text=self.ShortOdds and "Normal odds shown. Lucky is Rare or higher."
  or count.." / "..#Defs.List.." owned. Normal odds shown.\nLucky spins guarantee Rare or higher."
 local id=self.Selected
 local saved=table.find(slots,id)
 local title="Equip in "..slot
 if not p.Owned[id] then title="Locked"
 elseif saved==slot then title=active==slot and "Equipped" or "Equip"
 elseif saved then title=(Defs.ById[slots[slot]] and "Swap with " or "Move to ")..slot end
 Kit.say(self.Equip,title)
 Kit.setStyle(self.Equip,p.Owned[id] and title~="Equipped" and "sky" or "secondary")
end
function Lab:show()
 self:buildRows()
 self.Root.Visible=true
 self:resize()
 self.Slot=self.UI.Profile.AbilitySlot or 1
 self:select(self.UI.Profile.Equipped or "DoubleJump")
 self.List.CanvasPosition=Vector2.zero
 Motion.pop(self.Paper,rel(.5,.5))
 self:twinkle()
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
 local card=Kit.card(stage,"Candidate",{Position=rel(.5,.5),Size=rel(.392,.81),AnchorPoint=center})
 local sky=Kit.box(card,"Sky",{Position=px(edge,edge),Size=UDim2.new(1,-edge*2,.7,-edge),ClipsDescendants=true})
 Kit.cap(sky,"Top")
 starlight(sky,8)
 Kit.box(card,"Rule",{Position=UDim2.new(0,edge,.7,0),Size=UDim2.new(1,-edge*2,0,edge),BackgroundColor3=C.Ink})
 local socket=Kit.clear(card,"Art",{AnchorPoint=center,Position=rel(.5,.36),Size=rel(.7,.56),ZIndex=sky.ZIndex+4})
 local function line(name,voice,y,h,size)
  local label=Kit.text(card,name,"",voice,{TextXAlignment=middle,Position=rel(.05,y),Size=rel(.9,h)})
  label.TextScaled=true
  m("UITextSizeConstraint",{MinTextSize=10,MaxTextSize=size},label)
  return label
 end
 return {Panel=card,Sky=sky,Socket=socket,Name=line("Ability","Heading",.735,.13,26),Tier=line("Tier","Number",.87,.085,16)}
end
local function face(card,d)
 if card.Id==d.Id then return end
 card.Id=d.Id
 card.Socket:ClearAllChildren()
 Icons.add(card.Socket,Icons.AbilityNames[d.Id],UDim2.new(),rel(1,1))
 card.Name.Text=d.Name
 card.Tier.Text=d.Rarity:upper()
 card.Tier.TextColor3=tiers[d.Rarity]
 card.Sky.UIGradient.Color=ColorSequence.new({ColorSequenceKeypoint.new(0,night),
  ColorSequenceKeypoint.new(.6,dusk:Lerp(tiers[d.Rarity],.5)),ColorSequenceKeypoint.new(1,C.Sky)})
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
 local layer=m("Frame",{Name="AbilityReveal",BackgroundTransparency=.04,
  Active=true,ZIndex=60,Size=rel(1,1)},self.Root)
 starlight(layer,10)
 local reel={Layer=layer}
 self.Reel=reel
 local close=Kit.close(layer,function()self.UI:close()end)
 close.AnchorPoint=center
 close.Position=UDim2.new(1,-40,0,40)
 close.Size=px(48,48)
 close.ZIndex=100
 local frame=m("Frame",{Name="Stage",AnchorPoint=center,Position=rel(.5,.515),
  Size=rel(.94,.9),BackgroundTransparency=1},layer)
 m("UISizeConstraint",{MaxSize=Vector2.new(860,462)},frame)
 local stage=m("Frame",{Name="Carousel",AnchorPoint=center,Position=rel(.5,.5),
  Size=rel(1,1),BackgroundTransparency=1},frame)
 m("UIAspectRatioConstraint",{AspectRatio=1.86},stage)
 local rail=Kit.box(stage,"Rail",{Position=rel(.185,.955),Size=UDim2.new(.63,0,0,10)})
 local progress=Kit.box(rail,"Progress",{Size=rel(0,1)})
 Kit.dressMeter(rail,progress,C.Sun)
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
 local message=d.Name..(result.Duplicate and ": repeat" or " unlocked!").." Slot "..self.Slot
 if not self.Root.Visible then self.UI:toast(message,"green");return end
 self:select(d.Id)
 local serial=self.Serial
 self.Policy.Text=message
 Kit.setStyle(self.Equip,"primary")
 for _,row in self.Rows do
  if row.Def==d then
   local delta=(row.Button.AbsolutePosition.Y-self.List.AbsolutePosition.Y)/((self.Zoom or 1)*(self.Root:GetAttribute("UIKitZoom") or 1))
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
 local tint=C.Sun:Lerp(tiers[d.Rarity],.35)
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
