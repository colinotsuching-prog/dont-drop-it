-- Balloon shop, balloon inventory, score effects and reward codes. The left
-- card shows the picked item large with its one action; the right side browses.
local Theme=require(script.Parent.UITheme)
local Kit=require(script.Parent.UIKit)
local Visual=require(script.Parent.BalloonVisual)
local Catalog=require(game.ReplicatedStorage.DontDrop.CosmeticCatalog)
local Preview=require(script.Parent.ScorePreview)
local Rarity=require(script.Parent.SkyTheme).Rarities
local filters={"All",table.unpack(Catalog.Rarities)}
local scoreTab="Score Effects"
local codeTab="Codes"
local tabNames={"Balloons",scoreTab,codeTab}
local Shop={};Shop.__index=Shop
local make,C=Theme.make,Kit.Colors
local px,rel,hex=UDim2.fromOffset,UDim2.fromScale,Color3.fromHex
local center=Vector2.new(.5,.5)
local edge=Kit.Line.Card
local lineup=Enum.TextXAlignment.Center

-- A painted court circle behind every balloon, so cards read as one set.
local function scene(parent,name)
 local art=Kit.box(parent,name,{Position=px(edge,edge),BackgroundColor3=C.Paper,ClipsDescendants=true})
 make("UIGradient",{Rotation=90,Color=ColorSequence.new(C.Sky,C.Sky:Lerp(C.Paper,.55))},art)
 local ring=Kit.clear(art,"Circle",{AnchorPoint=center,Position=rel(.5,1),Size=rel(.9,.9)})
 make("UIAspectRatioConstraint",{AspectRatio=1,DominantAxis=Enum.DominantAxis.Width},ring)
 make("UICorner",{CornerRadius=UDim.new(.5,0)},ring)
 make("UIStroke",{Color=C.Paper,Thickness=4,Transparency=.5},ring)
 return art
end
local function stageColor(frame,item)
 frame.BackgroundColor3=C.Paper
 local g=frame:FindFirstChildOfClass("UIGradient") or make("UIGradient",{Rotation=70},frame)
 g.Color=ColorSequence.new(hex("121738"),hex("1A2040"):Lerp(item.Color,.34))
end

local function ticket(parent,name,color)
 local frame=Kit.card(parent,name,{BackgroundColor3=color})
 local label=Kit.text(frame,"Label","Lucky "..name.." Spins","Button",{TextXAlignment=lineup,TextSize=16,TextWrapped=true})
 local amount=Kit.text(frame,"Amount","0","Display",{TextXAlignment=lineup})
 return {Card=frame,Amount=amount,Label=label}
end

local function codePage(self)
 local wall=Kit.clear(self.Panel,"CodeBalances",{Visible=false})
 self.CodeSky=wall
 self.StyleTicket=ticket(wall,"Style",C.Grape)
 self.AbilityTicket=ticket(wall,"Ability",C.TeamBlue)
 local pane=Kit.card(self.Panel,"CodeRedemption",{Visible=false})
 self.CodePane=pane
 self.CodeHeading=Kit.text(pane,"Heading","REDEEM A CODE","Title",{TextXAlignment=lineup})
 self.CodeHint=Kit.text(pane,"Hint","Each code works once per account.","Body",{TextXAlignment=lineup,TextColor3=C.Muted})
 local input=make("TextBox",{Name="Code",Text="",PlaceholderText="Enter code",ClearTextOnFocus=false,
  MultiLine=false,FontFace=Kit.Fonts.Display,TextSize=20,TextColor3=C.Ink,PlaceholderColor3=C.Muted,BackgroundColor3=C.Mist},pane)
 self.CodeInput=input
 Kit.corner(input)
 local line=Kit.outline(input)
 self.CodeStatus=Kit.text(pane,"Status","","Strong",{TextXAlignment=lineup,TextWrapped=true})
 local function submit()
  if self.Root.Visible and self.Category==codeTab then
   require(script.Parent.LuckyRewards).submitCode(self.UI,input)
  end
 end
 input.Focused:Connect(function()
  line.Color=C.TeamBlue
  self.CodeStatus.Text=""
 end)
 input.FocusLost:Connect(function(enter)
  line.Color=C.Ink
  if enter then submit() end
 end)
 self.Redeem=Kit.button(pane,"Redeem","REDEEM","primary",{TextSize=24},submit)
end

function Shop:codeResult(result)
 if self.Category~=codeTab or not self.Root.Visible then return false end
 self.CodeStatus.Text=result.Text
 self.CodeStatus.TextColor3=result.Success and hex("136432") or hex("A52745")
 if result.Success then self.CodeInput.Text="" end
 return true
end

function Shop.new(ui)
 local self=setmetatable({UI=ui,Selected="Classic",Filter="All",Mode="Shop",Category="Balloons",Cards={},Clock=0},Shop)
 self.Root=make("Frame",{Name="CosmeticShop",Size=rel(1,1),BackgroundTransparency=1,Visible=false,Active=true,ZIndex=20},ui.Gui.Root)
 Kit.backdrop(self.Root)
 local sheet=Kit.panel(self.Root,"Panel",{Title="BALLOON SHOP",Color=C.Red,OnClose=function()ui:close()end,
  Art=function(header)
   local holder=Kit.clear(header,"HeaderIcon",{Size=px(48,48)})
   self.ShopIcon=Kit.icon(holder,"Shop",48,{Size=rel(1,1)})
   self.BagIcon=Kit.icon(holder,"Inventory",48,{Size=rel(1,1),Visible=false})
   return holder
  end})
 self.Sheet,self.Panel,self.Title,self.Close=sheet,sheet.Root,sheet.Title,sheet.Close
 self.BalancePlate,self.Balance,self.Coin=Kit.coins(self.Panel,"Purse",ui.Currency)

 local details=Kit.card(self.Panel,"Details")
 self.Details=details
 self.HeroBack=scene(details,"Scene")
 self.Hero=make("ViewportFrame",{Name="BalloonPreview",BackgroundTransparency=1,Ambient=Color3.fromRGB(217,216,232),
  LightColor=Color3.fromRGB(255,250,233),LightDirection=Vector3.new(-.5,-1,-.6)},details)
 self.Hero.ZIndex=self.HeroBack.ZIndex+4
 local camera=make("Camera",{FieldOfView=40,CFrame=CFrame.lookAt(Vector3.new(0,.3,9.3),Vector3.new(0,-.6,0))},self.Hero)
 self.Hero.CurrentCamera=camera
 self.World=make("WorldModel",{},self.Hero)
 self.ScoreBack=Kit.box(details,"ScoreStage",{Position=px(edge,edge),Visible=false,ClipsDescendants=true})
 self.Rule=Kit.box(details,"Rule",{BackgroundColor3=C.Ink})
 self.Rarity=Kit.pill(details,"Rarity","COMMON",C.Muted,{Size=px(120,28),ZIndex=self.Hero.ZIndex+4})
 Theme.corner(self.Rarity,14)
 Kit.voice(self.Rarity.Label,"Button",14)
 self.Name=Kit.text(details,"SelectedName","Classic Balloon","Heading",{TextWrapped=true})
 self.Description=Kit.text(details,"Description","","Body",{TextWrapped=true,TextYAlignment=Enum.TextYAlignment.Top})
 self.PriceTag,self.Price,self.SetPrice=Kit.state(details,"Price")
 self.Action=Kit.button(details,"Purchase","EQUIPPED","primary",{TextSize=24},function()self:act()end)

 self.Tabs={}
 for _,tab in tabNames do
  self.Tabs[tab]=Kit.button(self.Panel,tab,tab,"secondary",nil,function()self:category(tab)end)
 end
 self.Filters=Kit.clear(self.Panel,"RarityFilters")
 for _,name in filters do
  Kit.button(self.Filters,name,name,"secondary",{TextSize=14},function()self.Filter=name;self:rebuild()end)
 end
 -- A stepper avoids a clipped strip of rarity buttons on narrow screens.
 local function filter(delta)
  local index=table.find(filters,self.Filter) or 1
  self.Filter=filters[(index-1+delta)%#filters+1]
  self:rebuild()
 end
 self.Step=Kit.clear(self.Panel,"FilterStepper")
 self.Prev=Kit.button(self.Step,"Previous","","secondary",{Mark="Back",IconSize=16},function()filter(-1)end)
 self.Next=Kit.button(self.Step,"Next","","secondary",{Mark="Chevron",IconSize=16},function()filter(1)end)
 self.RarityName=Kit.button(self.Step,"Filter","All","secondary",{TextSize=14},function()filter(1)end)
 self.Grid=make("ScrollingFrame",{Name="Catalog",BackgroundTransparency=1,CanvasSize=UDim2.new(),ScrollBarThickness=8,
  ScrollBarImageColor3=C.Ink,ElasticBehavior=Enum.ElasticBehavior.WhenScrollable},self.Panel)
 make("UIPadding",{PaddingTop=UDim.new(0,4),PaddingLeft=UDim.new(0,4),PaddingBottom=UDim.new(0,4)},self.Grid)
 self.Layout=make("UIGridLayout",{SortOrder=Enum.SortOrder.LayoutOrder},self.Grid)
 self.Layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()self:fitCanvas()end)
 self.Grid:GetPropertyChangedSignal("CanvasPosition"):Connect(function()self.RefreshCards=true end)
 self.Empty=Kit.text(self.Panel,"Empty","No balloons in this filter yet.","Strong",{TextWrapped=true,TextXAlignment=lineup,Visible=false})
 self.Root:GetPropertyChangedSignal("Visible"):Connect(function()
  if not self.Root.Visible then
   self:clearScores();self:streamCards()
   if self.CodeInput and self.CodeInput:IsFocused() then self.CodeInput:ReleaseFocus(false) end
  end
 end)
 self.Root:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()self:resize()end)
 codePage(self)
 self:resize()
 task.spawn(function()
  self.Model=Visual.create(self.World,"Classic")
  if self.Category=="Balloons" then Visual.setSkin(self.Model,self.Selected) end
 end)
 return self
end
-- AbsoluteContentSize is in screen pixels, the canvas is in design units.
function Shop:fitCanvas()
 self.Grid.CanvasSize=px(0,self.Layout.AbsoluteContentSize.Y/(self.Zoom or 1)+8)
 self.RefreshCards=true
end
function Shop:clearScores()
 if self.ScoreView then self.ScoreView:destroy();self.ScoreView=nil end
 for _,card in self.Cards do
  if card.Preview then card.Preview:destroy();card.Preview=nil end
 end
end
function Shop:category(tab)
 if not self.Tabs[tab] then return end
 if self.CodeInput:IsFocused() then self.CodeInput:ReleaseFocus(false) end
 self.Category=tab
 self.Filter="All"
 local profile=self.UI.Profile
 self.Selected=tab==scoreTab and Catalog.score(profile.ScoreEffect).Id or profile.Skin or "Classic"
 self:rebuild()
 if tab~=codeTab then self:select(self.Selected) end
end
function Shop:entries()
 return self.Category==scoreTab and Catalog.Scores or Catalog.List
end
function Shop:owned(id)
 local profile=self.UI.Profile
 if self.Category==scoreTab then
  return id==Catalog.DefaultScore or (profile.ScoreEffects or {})[id]==true
 end
 return id=="Classic" or (profile.Cosmetics or {})[id]==true
end


-- One item: picture, name, then the state pill. Always in that order.
local function itemCard(self,item)
 local card=Kit.card(self.Grid,item.Id,{LayoutOrder=item.Order},true)
 card.Activated:Connect(function()self:select(item.Id)end)
 local world,effectView,art
 if self.Category==scoreTab then
  art=Kit.box(card,"Artwork",{Position=px(edge,edge),ClipsDescendants=true})
  stageColor(art,item)
  effectView=Preview.new(art,item.Order,false)
 else
  art=scene(card,"Scene")
  local preview=make("ViewportFrame",{Name="Preview",BackgroundTransparency=1,AnchorPoint=center,Position=rel(.5,.5),Size=rel(1,1),
   Ambient=Color3.fromRGB(217,216,232),LightColor=Color3.fromRGB(255,249,230),LightDirection=Vector3.new(-.4,-1,-.6)},art)
  Theme.Motion.art(card,preview,nil,5)
  local camera=make("Camera",{FieldOfView=30,CFrame=CFrame.lookAt(Vector3.new(0,.4,9.5),Vector3.new(0,-.55,0))},preview)
  preview.CurrentCamera=camera
  world=make("WorldModel",{},preview)
 end
 Kit.cap(art,"Top")
 local rule=Kit.box(card,"Rule",{BackgroundColor3=C.Ink})
 -- Every balloon is a balloon. The short name leaves room for larger type.
 local name=Kit.text(card,"Name",(item.Name:gsub(" Balloon$","")),"Number",{TextXAlignment=lineup,TextTruncate=Enum.TextTruncate.AtEnd})
 local dot=Kit.box(card,"RarityDot",{BackgroundColor3=hex(Rarity[item.Rarity] or "121738"),Visible=item.Rarity~="Score Effect",
  Position=px(edge+8,edge+8),Size=px(16,16),ZIndex=art.ZIndex+8})
 Theme.corner(dot,8)
 Kit.outline(dot,2)
 local tag,info,set=Kit.state(card,"Ownership",{AnchorPoint=Vector2.new(.5,1)})
 return {Button=card,Item=item,Info=info,Tag=tag,Set=set,World=world,Name=name,Preview=effectView,Art=art,Rule=rule}
end

function Shop:styleTabs()
 for _,name in filters do Kit.setStyle(self.Filters[name],name==self.Filter and "sky" or "secondary") end
 Kit.setText(self.RarityName,self.Filter)
 for name,b in self.Tabs do Kit.setStyle(b,name==self.Category and "sky" or "secondary") end
end

function Shop:rebuild()
 self:clearScores()
 for _,card in self.Cards do card.Button:Destroy()end
 self.Cards={}
 self:styleTabs()
 self.Serial=(self.Serial or 0)+1
 self.Grid.CanvasPosition=Vector2.zero
 local codes=self.Category==codeTab
 self.CodeSky.Visible=codes
 self.CodePane.Visible=codes
 self.Details.Visible=not codes
 self.Grid.Visible=not codes
 if codes then
  self.Action.Visible=false
  self.Hero.Visible=false
  self.Empty.Visible=false
  self.CodeStatus.Text=""
  self:refresh()
  self:resize()
  return
 end
 for _,item in self:entries()do
  if self.Category=="Balloons"and self.Filter~="All"and self.Filter~=item.Rarity then continue end
  if self.Category=="Balloons" and self.Mode=="Inventory" and not self:owned(item.Id) then continue end
  if item.Legacy and not self:owned(item.Id)then continue end
  self.Cards[#self.Cards+1]=itemCard(self,item)
 end
 self.Empty.Visible=#self.Cards==0
 local selected=false
 for _,card in self.Cards do
  if card.Item.Id==self.Selected then selected=true;break end
 end
 if not selected and self.Cards[1] then self:select(self.Cards[1].Item.Id) end
 self:refresh()
 self:resize()
end
function Shop:select(id)
 if self.Category==codeTab then return end
 local score=self.Category==scoreTab
 local item=score and Catalog.ScoreById[id] or not score and Catalog.resolve(id)
 if not item then return end
 self.Selected=item.Id
 self.Name.Text=item.Name
 self.Rarity.Label.Text=item.Rarity:upper()
 self.Rarity.BackgroundColor3=hex(Rarity[item.Rarity] or "6350BA")
 self.Description.Text=item.Description..(score and " Plays when your opponent drops your shot." or "")
 self.Hero.Visible=not score
 self.HeroBack.Visible=not score
 self.ScoreBack.Visible=score
 if self.ScoreView then self.ScoreView:destroy();self.ScoreView=nil end
 if score then
  stageColor(self.ScoreBack,item)
  self.ScoreView=Preview.new(self.ScoreBack,item.Order,true)
 elseif self.Model then Visual.setSkin(self.Model,item.Id) end
 self.Reveal=0;self:refresh()
end
function Shop:refresh()
 local profile=self.UI.Profile
 if self.Category==codeTab then
  self.StyleTicket.Amount.Text=tostring(profile.LuckyStyleSpins or 0)
  self.AbilityTicket.Amount.Text=tostring(profile.LuckyAbilitySpins or 0)
  return
 end
 local isScore=self.Category==scoreTab
 local equipped=isScore and Catalog.score(profile.ScoreEffect).Id or profile.Skin or "Classic"
 local owned=self:owned(self.Selected)
 local item=isScore and Catalog.ScoreById[self.Selected] or Catalog.resolve(self.Selected)
 local function mark(set,id,price)
  local has=self:owned(id)
  set(equipped==id and "Equipped" or has and "Owned" or "Price",
   equipped==id and "Equipped" or has and "Owned" or tostring(price).." coins")
 end
 Kit.say(self.Action,equipped==self.Selected and "EQUIPPED" or owned and "EQUIP" or isScore and "BUY EFFECT" or "BUY BALLOON")
 Kit.setEnabled(self.Action,equipped~=self.Selected and not self.Empty.Visible)
 -- Keep a controller on the button after an item is equipped.
 self.Action.Selectable=true
 self.Action.Interactable=true
 self.Action.Visible=not self.Empty.Visible
 mark(self.SetPrice,self.Selected,item and item.Price or 0)
 for _,c in self.Cards do
  mark(c.Set,c.Item.Id,c.Item.Price)
  local selected=self.Selected==c.Item.Id
  c.Button.BackgroundColor3=selected and C.Sun:Lerp(C.Paper,.35) or C.Paper
  c.Button.UIStroke.Thickness=selected and 5 or edge
 end
end
function Shop:act()
 if self.Category==codeTab or self.Empty.Visible or not self.Action.Active then return end
 if os.clock()<(self.PendingUntil or 0)then return end
 self.PendingUntil=os.clock()+.6
 local owned=self:owned(self.Selected)
 local action
 if self.Category==scoreTab then
  action=owned and "EquipScoreEffect" or "BuyScoreEffect"
 else
  action=owned and "EquipSkin" or "BuyCosmetic"
 end
 self.UI.Remote:FireServer(action,{Id=self.Selected})
end

function Shop:profile(profile)
 self:refresh();local extra=profile.Extra and profile.Extra.Cosmetic
 if extra then
  local score=Catalog.ScoreById[extra.Id]~=nil
  if extra.Status=="Purchased" then
   require(script.Parent.AudioController):play("Purchase",nil,.4)
   if self.Selected==extra.Id then
    self.Reveal=-.8
    Theme.Motion.pop(self.Name,self.Name.Position)
   end
   self.UI:toast(score and "Score effect unlocked!" or "Balloon unlocked!", "green")
  elseif extra.Status=="Insufficient"then self.UI:toast("You need "..extra.Price.." coins for this "..(score and "effect." or "balloon."),"gold")
  elseif extra.Status=="Unavailable"then self.UI:toast("Saving is unavailable. Please try again later.","gold")end
 end
 if self.Mode=="Inventory" and self.Category=="Balloons" and self.Root.Visible and extra then self:rebuild() end
end
function Shop:show(mode)
 self.Mode=mode or"Shop"
 self.Filter="All"
 self.Category="Balloons"
 self.Selected=self.UI.Profile.Skin or "Classic"
 local bag=self.Mode=="Inventory"
 self.Title.Text=bag and "YOUR COLLECTION" or "PIP’S SHOP"
 self.ShopIcon.Visible,self.BagIcon.Visible=not bag,bag
 self.Root.Visible=true;self:rebuild();self:select(self.Selected);Theme.Motion.pop(self.Panel,rel(.5,.5))
end
-- Stream the visible rows, including one row of overscan. Hidden cards never
-- keep a duplicate 3D model alive and stale jobs cannot fill a new category.
function Shop:streamCards()
 if self.Category~="Balloons" then return end
 local y=self.Grid.AbsolutePosition.Y
 local bottom=y+self.Grid.AbsoluteSize.Y
 for _,card in self.Cards do
  local c=card.Button
  local cy,h=c.AbsolutePosition.Y,c.AbsoluteSize.Y
  local visible=self.Root.Visible and cy+h>=y-h and cy<=bottom+h
  if visible and not card.Model and not card.Pending and (self.Loading or 0)<2 then
   self.Loading=(self.Loading or 0)+1
   card.Pending=true
   local serial=self.Serial
   task.spawn(function()
    local model=Visual.create(nil,card.Item.Id)
    self.Loading-=1
    self.RefreshCards=true
    card.Pending=false
    if serial~=self.Serial or not card.World.Parent or not self.Root.Visible then model:Destroy();return end
    model:PivotTo(CFrame.Angles(0,-.3,0))
    model.Parent=card.World
    card.Model=model
   end)
  elseif not visible and card.Model then
   card.Model:Destroy()
   card.Model=nil
  end
 end
end
function Shop:update(dt)
 if not self.Root.Visible or self.Category==codeTab then return end
 if self.Category==scoreTab then
  local settings=self.UI.Profile.Settings or {}
  if self.ScoreView then self.ScoreView:update(dt,settings.ReducedMotion or settings.ReducedFlashes or settings.VFXIntensity==0) end
  return
 end
 if not self.Model then return end
 if self.RefreshCards then
  self.RefreshCards=false
  self:streamCards()
 end
 self.Clock+=dt;self.Reveal=math.min(1,(self.Reveal or 0)+dt*3)
 local reduced=self.UI.Profile.Settings and self.UI.Profile.Settings.ReducedMotion
 local reveal=reduced and 1 or .92+.08*math.clamp(self.Reveal,0,1)
 local cf=CFrame.new(0,reduced and 0 or math.sin(self.Clock*1.6)*.1,0)*CFrame.Angles(0,reduced and 0 or math.sin(self.Clock*.4)*.45,0)
 Visual.animate(self.Model,cf,Vector3.one*reveal,self.Clock)
end


local function box(obj,x,y,w,h)
 obj.Position=px(math.round(x),math.round(y))
 obj.Size=px(math.round(w),math.round(h))
end
-- The picked item takes the left card; portrait lays that card on its side
-- above the grid. Name, state and button keep the same order everywhere.
function Shop:resizeDetails(x,y,w,h,view,portrait)
 local compact=view.Compact
 local pad=compact and 12 or 16
 local bar=compact and 48 or 60
 Kit.place(self.Details,x,y,w,h)
 local pw,ph,left,inner,top
 local roomy=not portrait and h>=360
 self.Name.TextSize=compact and 18 or 24
 if portrait then
  pw,ph=math.floor(w*.4),h-edge*2
  left=edge*2+pw+pad;inner=w-left-pad
  top=pad
  self.Rule.Position,self.Rule.Size=px(edge+pw,edge),px(edge,ph)
 else
  local copy=pad+28+8+28+(roomy and 8+44 or 0)+(compact and 8 or 12)+bar+pad
  pw,ph=w-edge*2,h-edge*2-copy
  left,inner=pad,w-pad*2
  top=edge*2+ph+pad
  self.Rule.Position,self.Rule.Size=px(edge,edge+ph),px(pw,edge)
 end
 for _,obj in {self.HeroBack,self.ScoreBack,self.Hero} do
  box(obj,edge,edge,pw,ph)
  Kit.cap(obj,portrait and "Left" or "Top")
 end
 self.Rarity.Position=px(edge+8,edge+8)
 -- A low picture has no room under the tag, so the balloon moves beside it.
 local low=ph<110
 self.Rarity.Size=low and px(96,24) or px(120,28)
 local seen=low and pw-104 or pw
 if low then box(self.Hero,edge+104,edge,seen,ph) end
 self.Hero.CurrentCamera.FieldOfView=math.clamp(34*math.max(1,ph/seen*.97),34,74)
 -- Long names wrap to a second line where there is a free one.
 local names=portrait and 44 or 28
 self.Name.TextWrapped=portrait
 box(self.Name,left,top,inner,names)
 self.Name.TextTruncate=Enum.TextTruncate.AtEnd
 self.PriceTag.Position=px(left,top+names+(portrait and 4 or 8))
 self.Description.Visible=roomy
 box(self.Description,left,top+names+44,inner,44)
 Kit.place(self.Action,left,h-pad-bar,inner,bar)
 Kit.Parts[self.Action].TextSize=inner<190 and 18 or compact and 20 or 24
 Kit.setText(self.Action,self.Action.Text,inner<190 and 18 or compact and 20 or 24)
end
function Shop:resizeCodes(x,y,w,h,compact,portrait)
 local gap=compact and 8 or 16
 local side=portrait and w or math.min(280,math.floor(w*.34))
 local tall=portrait and 104 or h
 box(self.CodeSky,x,y,side,tall)
 for i,t in {self.StyleTicket,self.AbilityTicket} do
  local tw=portrait and math.floor((side-gap)/2) or side
  local th=portrait and tall or math.floor((tall-gap)/2)
  box(t.Card,portrait and (i-1)*(tw+gap) or 0,portrait and 0 or (i-1)*(th+gap),tw,th)
  local block=portrait and 84 or 80
  box(t.Label,8,(th-block)*.5,tw-16,portrait and 40 or 24)
  box(t.Amount,8,(th-block)*.5+(portrait and 40 or 28),tw-16,44)
 end
 local cx,cy=portrait and x or x+side+gap,portrait and y+tall+gap or y
 local cw,ch=portrait and w or w-side-gap,portrait and h-tall-gap or h
 box(self.CodePane,cx,cy,cw,ch)
 local inner=math.min(cw-24,440)
 local left=(cw-inner)*.5
 local slim=ch<250
 local bar=slim and 44 or 60
 local s=slim and 4 or 12
 local block=32+4+20+s+bar+s+bar+4+20
 local top=math.max(8,(ch-block)*.5)
 self.CodeHeading.TextSize=cw<300 and 20 or 28
 box(self.CodeHeading,left,top,inner,32)
 box(self.CodeHint,left,top+36,inner,20)
 box(self.CodeInput,left,top+56+s,inner,bar)
 Kit.place(self.Redeem,left,top+56+s*2+bar,inner,bar)
 box(self.CodeStatus,left,top+60+s*2+bar*2,inner,20)
end
function Shop:resize()
 self.RefreshCards=true
 local vp=Kit.size(self.Root)
 if vp.X<1 or vp.Y<1 then vp=workspace.CurrentCamera.ViewportSize end
 local view=Kit.screen(vp)
 local portrait,compact,gap=view.Portrait,view.Compact,view.Gap
 self.Zoom=view.Scale*(self.Root:GetAttribute("UIKitZoom") or 1)
 local margin=compact and 8 or 24
 local w=math.floor(math.min(view.W-margin*2,portrait and 720 or 1120))
 local h=math.floor(math.min(view.H-margin*2,portrait and 1040 or compact and 480 or 632))
 Kit.scale(self.Panel,view.Scale)
 local x,y,bw,bh=self.Sheet:layout(w,h,compact)
 local band,close=self.Sheet.Band,self.Sheet.CloseSize
 local purse=compact and 112 or 152
 local wide=w>=340
 self.BalancePlate.Visible=wide
 Kit.place(self.BalancePlate,w-4-view.Pad-close-gap-purse,4+(band-close)*.5,purse,close)
 -- The title never runs under the balance on a narrow phone.
 local room=w-8-view.Pad*3-close-gap-(wide and purse+gap or 0)-(compact and 40 or 60)
 self.Title.TextSize=room<130 and 16 or room<190 and 18 or compact and 24 or 32
 self.Title.TextWrapped=room<190
 self.Title.Size=UDim2.new(0,room,1,0)

 local codes=self.Category==codeTab
 local bar=compact and 44 or 48
 local left=portrait and bw or compact and 196 or 296
 local hero=portrait and math.clamp(math.floor(bh*.26),152,240) or bh
 local gx,gw,gy=x,bw,y
 if not codes then
  self:resizeDetails(x,y,left,hero,view,portrait)
  if portrait then gy=y+hero+gap else gx=x+left+view.Pad;gw=bw-left-view.Pad end
 end
 local ball=self.Category=="Balloons"
 local full=ball and gw>=640
 local aside=ball and not full and gw>=400
 local stepWidth=not aside and gw or gw<500 and 180 or 204
 local tabsWidth=aside and gw-stepWidth-gap or gw
 local tx=gx
 for i,name in tabNames do
  local b=self.Tabs[name]
  local tw=math.floor((tabsWidth-gap*2)*({.36,.37,.27})[i])
  Kit.place(b,tx,gy,tw,bar)
  Kit.setText(b,name==scoreTab and tw<124 and "Effects" or name,tw<100 and 14 or tw<150 and 16 or 18)
  tx+=tw+gap
 end
 gy+=bar+gap
 self.Filters.Visible=full
 self.Step.Visible=ball and not full
 if full then
  box(self.Filters,gx,gy,gw,44)
  local fx,share=0,{.09,.15,.17,.12,.12,.18,.17}
  for i,name in filters do
   local fw=math.floor((gw-8*(#filters-1))*share[i])
   Kit.place(self.Filters[name],fx,0,fw,44)
   fx+=fw+8
  end
  gy+=44+gap
 elseif ball then
  local sw=stepWidth
  if aside then box(self.Step,gx+gw-sw,gy-bar-gap,sw,bar) else box(self.Step,gx,gy,sw,44) end
  local sh=aside and bar or 44
  Kit.place(self.Prev,0,0,44,sh)
  Kit.place(self.Next,sw-44,0,44,sh)
  Kit.place(self.RarityName,48,0,sw-96,sh)
  if not aside then gy+=44+gap end
 end
 local gh=y+bh-gy
 if codes then
  self:resizeCodes(gx,gy,gw,gh,compact,portrait)
  return
 end
 -- The grid's own padding lines the cards up with the tabs above.
 box(self.Grid,gx-4,gy-4,gw+8,gh+8)
 box(self.Empty,gx,gy,gw,math.min(56,gh))
 local columns=math.max(2,math.floor((gw-12+gap)/((compact and 120 or 168)+gap)))
 if not ball then columns=math.min(columns,3) end
 local cw=math.floor((gw-12-(columns-1)*gap)/columns)
 local text=compact and 14 or 16
 local copy=8+20+4+28+8
 local ch=math.floor(math.clamp(cw*.72,60,150))+copy+edge*3
 self.Layout.CellPadding=px(gap,gap)
 self.Layout.CellSize=px(cw,ch)
 for _,card in self.Cards do
  local ph=ch-copy-edge*3
  card.Art.Size=px(cw-edge*2,ph)
  card.Rule.Position,card.Rule.Size=px(edge,edge+ph),px(cw-edge*2,edge)
  card.Name.TextSize=text
  box(card.Name,8,edge*2+ph+8,cw-16,20)
  card.Tag.Position=UDim2.new(.5,0,1,-8-edge)
 end
 self:fitCanvas()
end
return Shop
