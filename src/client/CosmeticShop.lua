local Theme=require(script.Parent.UITheme)
local Icons=require(script.Parent.UIIcons)
local Visual=require(script.Parent.BalloonVisual)
local Catalog=require(game.ReplicatedStorage.DontDrop.CosmeticCatalog)
local Preview=require(script.Parent.ScorePreview)
local filters={"All",table.unpack(Catalog.Rarities)}
local scoreTab="Score Effects"
local codeTab="Codes"
local tabNames={"Balloons",scoreTab,codeTab}
local Shop={};Shop.__index=Shop
local C=Theme.Colors;local make=Theme.make


local Sky=require(script.Parent.SkyTheme)
local px,rel,hex=UDim2.fromOffset,UDim2.fromScale,Color3.fromHex
local function badge(parent,x,y,d,color)
 local mark=Icons.add(parent,"Equip",px(x,y),px(d,d))
 mark.BackgroundColor3=color
 Theme.stroke(mark,color,1,0)
 for _,bar in mark:GetChildren() do
  if bar:IsA("Frame") then bar.BackgroundColor3=C.White end
 end
 return mark
end

local function makeTabArt(button,name)
 local art=make("Frame",{Name="Mark",BackgroundTransparency=1},button)
 local function dot(x,y,w,h,rotation)
  local f=make("Frame",{Name="Detail",Position=rel(x,y),Size=rel(w,h),Rotation=rotation or 0,BackgroundColor3=C.White},art)
  Theme.corner(f,999)
 end
 if name==codeTab then
  for _,offset in {.24,.60} do
   dot(offset,.05,.15,.9,12)
   dot(.05,offset,.9,.15)
  end
 elseif name=="Balloons" then
  dot(.15,.04,.70,.78);dot(.42,.83,.16,.11)
 else
  dot(.42,.01,.16,.98,0)
  dot(.01,.42,.98,.16,0)
  dot(.43,.15,.14,.7,45)
  dot(.43,.15,.14,.7,-45)
 end
 return art
end
local function setupSky(self)
 local panel=self.Panel
 Sky.backdrop(self.Root)
 Sky.panel(panel)
 self.Ribbon=Theme.frame(panel,"Ribbon",UDim2.new(),UDim2.new(),C.White,true)
 self.Ribbon.ZIndex=panel.ZIndex+1
 panel.RibbonShadow.ZIndex=panel.ZIndex
 Theme.corner(self.Ribbon,999);Theme.stroke(self.Ribbon,C.White,3,0)
 local g=Sky.gradient(self.Ribbon,C.Purple,C.Ocean)
 g.Color=ColorSequence.new({
  ColorSequenceKeypoint.new(0,hex("F3DAFF")),ColorSequenceKeypoint.new(.42,hex("A381FF")),
  ColorSequenceKeypoint.new(.53,hex("7951F2")),ColorSequenceKeypoint.new(1,hex("4437C8")),
 })
 self.Title.LetterOutline.Color=hex("2A1E80")
 self.Title.TextScaled=true
 self.TitleLimit=make("UITextSizeConstraint",{MinTextSize=10,MaxTextSize=58},self.Title)
 self.BalancePlate=Theme.frame(panel,"Purse",UDim2.new(),UDim2.new(),C.White,true)
 self.BalancePlate.ZIndex=panel.ZIndex+1
 panel.PurseShadow.ZIndex=panel.ZIndex
 Theme.corner(self.BalancePlate,999);Theme.stroke(self.BalancePlate,C.White,3,0)
 Sky.gradient(self.BalancePlate,C.White,hex("DBDFFF"))
 self.Coin=self.Balance:FindFirstChildOfClass("ImageLabel")
 self.Close.ZIndex=panel.ZIndex+5
 Sky.pill(self.Close,"close")
 self.Hero.BackgroundTransparency=1
 self.Hero.ZIndex=panel.ZIndex+4
 self.HeroBack=Theme.frame(panel,"BlueSky",UDim2.new(),UDim2.new(),C.White,true)
 Theme.stroke(self.HeroBack,C.White,3,0)
 Sky.preview(self.HeroBack,false)
 self.Details=Theme.frame(panel,"Details",UDim2.new(),UDim2.new(),C.White,true)
 self.Details.ZIndex=panel.ZIndex+1
 panel.DetailsShadow.ZIndex=panel.ZIndex
 Theme.stroke(self.Details,C.White,2,0)
 Sky.gradient(self.Details,hex("E6EBFF"),C.White,34)
 self.Rarity.BackgroundTransparency=0
 self.Rarity.TextXAlignment=Enum.TextXAlignment.Center
 Theme.corner(self.Rarity,999)
 self.Description.TextScaled=true
 self.Description.TextColor3=Sky.Ink
 self.DescLimit=make("UITextSizeConstraint",{MinTextSize=9,MaxTextSize=20},self.Description)
 self.Bag=Icons.add(panel,"Nav_Inventory",UDim2.new(),UDim2.new())
 self.Price.TextScaled=true
 self.PriceLimit=make("UITextSizeConstraint",{MinTextSize=9,MaxTextSize=23},self.Price)
 self.ActionIcon=badge(self.Action,8,5,34,hex("168542"))
 Theme.Motion.art(self.Action,self.ActionIcon)
 Sky.star(self.Action,.88,.46,.38);Sky.star(self.Action,.927,.6,.17)
 self.Status.TextXAlignment=Enum.TextXAlignment.Center
 self.Status.RichText=true
 self.Status.TextColor3=Sky.Muted
 self.Marks={}
 for name,b in self.Tabs do
  self.Marks[name]=makeTabArt(b,name)
 end
 for _,b in {self.Prev,self.Next,self.RarityName} do Sky.pill(b,"plain") end
 self.Grid.ScrollBarImageColor3=Sky.Edge
 make("UIPadding",{PaddingTop=UDim.new(0,6),PaddingLeft=UDim.new(0,6)},self.Grid)
end
local function styleTabs(self)
 for _,button in self.Filters:GetChildren() do
  if not button:IsA("TextButton") then continue end
  local chosen=button.Name==self.Filter
  Sky.pill(button,chosen and "purple" or "plain")
  if not chosen then
   local color=hex(Sky.Rarities[button.Name] or "8956ED")
   Theme.stroke(button,color,1.65,.05)
   button.BackgroundColor3=C.White:Lerp(color,.09)
   Sky.gradient(button.Gloss,C.White,color:Lerp(C.White,.66))
  end
 end
 self.RarityName.Text=self.Filter=="All" and "All rarities" or self.Filter
 for name,b in self.Tabs do
  local active=name==self.Category
  Sky.pill(b,active and "purple" or "plain")
  for _,piece in self.Marks[name]:GetChildren() do piece.BackgroundColor3=active and C.White or Sky.Muted end
 end
end

local function codeText(parent,name,caption,y,height,color,limit)
 local label=Theme.label(parent,name,caption,rel(.04,y),rel(.92,height),limit,color,true)
 label.TextScaled=true
 label.TextXAlignment=Enum.TextXAlignment.Center
 make("UITextSizeConstraint",{MinTextSize=9,MaxTextSize=limit},label)
 return label
end

local function ticket(parent,name,top,bottom)
 local frame=Theme.frame(parent,name,UDim2.new(),UDim2.new(),C.White,true)
 Theme.stroke(frame,C.White,2,0)
 Sky.gradient(frame,hex(top),hex(bottom),58)
 codeText(frame,"Label","Lucky "..name.." Spins",.1,.24,C.White,26)
 for i=1,12 do
  local dash=make("Frame",{Name="Perforation",BackgroundColor3=C.White,BackgroundTransparency=.55,
   Position=rel(.08+(i-1)*.071,.41),Size=UDim2.new(.04,0,0,2)},frame)
  Theme.corner(dash,2)
 end
 local amount=codeText(frame,"Amount","0",.46,.47,C.White,56)
 return {Card=frame,Amount=amount}
end

local function codePage(self)
 local sky=Theme.frame(self.Panel,"CodeBalances",UDim2.new(),UDim2.new(),C.White,true)
 Sky.preview(sky,false)
 Theme.stroke(sky,C.White,3,0)
 self.CodeSky=sky
 self.StyleTicket=ticket(sky,"Style","AA65FF","5129BF")
 self.AbilityTicket=ticket(sky,"Ability","288CF2","243EAD")
 local pane=Theme.frame(self.Panel,"CodeRedemption",UDim2.new(),UDim2.new(),C.White,true)
 Sky.gradient(pane,C.White,hex("DCE3FF"),65)
 Theme.stroke(pane,C.White,3,0)
 self.CodePane=pane
 sky.Visible=false
 pane.Visible=false
 codeText(pane,"Heading","Redeem a code",.055,.167,Sky.Ink,46)
 codeText(pane,"Hint","Each code works once per account.",.235,.094,Sky.Muted,23)
 local input=make("TextBox",{Name="Code",Text="",PlaceholderText="Enter code",ClearTextOnFocus=false,
  MultiLine=false,FontFace=Theme.Fonts.Body,TextColor3=Sky.Ink,PlaceholderColor3=Sky.Muted,
  BackgroundColor3=C.White,Position=rel(.074,.37),Size=rel(.852,.19)},pane)
 self.CodeInput=input
 local edge=Theme.stroke(input,Sky.Edge,2,0)
 Theme.corner(input,12)
 self.CodeStatus=codeText(pane,"Status","",.84,.12,Sky.Muted,22)
 self.CodeStatus.TextWrapped=true
 local function submit()
  if self.Root.Visible and self.Category==codeTab then
   require(script.Parent.LuckyRewards).submitCode(self.UI,input)
  end
 end
 input.Focused:Connect(function()
  edge.Color=Sky.Purple
  self.CodeStatus.Text=""
 end)
 input.FocusLost:Connect(function(enter)
  edge.Color=Sky.Edge
  if enter then submit() end
 end)
 local redeem=Theme.button(pane,"Redeem","REDEEM",rel(.185,.62),rel(.63,.18),C.Green,submit)
 Sky.pill(redeem,"green")
 redeem.TextScaled=true
 make("UITextSizeConstraint",{MinTextSize=10,MaxTextSize=32},redeem)
 Sky.star(redeem,.115,.5,.47)
 Sky.star(redeem,.885,.5,.47)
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
 self.Root=make("Frame",{Name="CosmeticShop",Size=UDim2.fromScale(1,1),BackgroundColor3=C.Ink,BackgroundTransparency=.46,Visible=false,Active=true,ZIndex=20},ui.Gui.Root)
 self.Panel=Theme.frame(self.Root,"Panel",UDim2.fromScale(.5,.5),UDim2.fromOffset(960,650),C.Panel,true);self.Panel.AnchorPoint=Vector2.new(.5,.5)
 Theme.stroke(self.Panel,C.Ink,1.5,.5)
 self.HeaderIcon=Icons.add(self.Panel,"MapEmblem",UDim2.fromOffset(18,9),UDim2.fromOffset(61,61))
 self.Title=Theme.label(self.Panel,"Title","BALLOON SHOP",UDim2.fromOffset(88,18),UDim2.fromOffset(400,44),32,C.Ink,true)
 self.Balance=Theme.label(self.Panel,"Balance","",UDim2.new(1,-235,0,20),UDim2.fromOffset(150,40),23,C.Ink,true);Icons.add(self.Balance,"Coin",UDim2.fromOffset(-35,3),UDim2.fromOffset(34,34))
 ui.Currency:bind(self.Balance)
 self.Close=Theme.button(self.Panel,"Close","×",UDim2.new(1,-64,0,16),UDim2.fromOffset(44,44),C.Soft,function()ui:close()end)
 self.Hero=make("ViewportFrame",{Name="BalloonPreview",BackgroundColor3=C.Soft,Ambient=Color3.fromRGB(217,216,232),LightColor=Color3.fromRGB(255,250,233),LightDirection=Vector3.new(-.5,-1,-.6)},self.Panel);Theme.corner(self.Hero,24);Theme.stroke(self.Hero,C.White,3,0)
 local camera=make("Camera",{FieldOfView=40,CFrame=CFrame.lookAt(Vector3.new(0,.3,9.3),Vector3.new(0,-.6,0))},self.Hero);self.Hero.CurrentCamera=camera
 self.World=make("WorldModel",{},self.Hero)
 self.ScoreBack=Theme.frame(self.Panel,"ScoreStage",UDim2.new(),UDim2.new(),C.Ink)
 self.ScoreBack.Visible=false
 self.ScoreBack.ZIndex=self.Panel.ZIndex+4
 self.Name=Theme.label(self.Panel,"SelectedName","Classic Balloon",UDim2.new(),UDim2.new(),25,C.Ink,true)
 self.Name.TextScaled=true
 self.NameLimit=make("UITextSizeConstraint",{MinTextSize=10,MaxTextSize=25},self.Name)
 self.Rarity=Theme.label(self.Panel,"Rarity","COMMON",UDim2.new(),UDim2.new(),14,C.Muted,true)
 self.Description=Theme.label(self.Panel,"Description","",UDim2.new(),UDim2.new(),15,C.Muted,false);self.Description.TextWrapped=true;self.Description.TextYAlignment=Enum.TextYAlignment.Top
 self.Price=Theme.label(self.Panel,"Price","",UDim2.new(),UDim2.new(),17,C.Ink,true)
 self.Action=Theme.button(self.Panel,"Purchase","EQUIPPED",UDim2.new(),UDim2.new(),C.Green,function()self:act()end)
 self.Status=Theme.label(self.Panel,"Status","Cosmetics keep the same gameplay.",UDim2.new(),UDim2.new(),12,C.Muted,false);self.Status.TextWrapped=true
 self.Tabs={}
 for i,tab in tabNames do
  self.Tabs[tab]=Theme.button(self.Panel,tab,tab,UDim2.new(),px(105,40),i==1 and C.Blue or C.Soft,function()
   self:category(tab)
  end)
 end
 self.Filters=make("ScrollingFrame",{Name="RarityFilters",BackgroundTransparency=1,CanvasSize=UDim2.fromOffset(556,0),ScrollBarThickness=2,ScrollingDirection=Enum.ScrollingDirection.X},self.Panel)
 for i,name in filters do
  local button=Theme.button(self.Filters,name,name,UDim2.fromOffset((i-1)*79,2),UDim2.fromOffset(73,34),name=="All"and C.Blue or C.Paper,function()self.Filter=name;self:rebuild()end);button.TextSize=12
 end
 -- A stepper avoids a clipped strip of rarity buttons on narrow screens.
 local function filter(delta)
  local index=table.find(filters,self.Filter) or 1
  self.Filter=filters[(index-1+delta)%#filters+1]
  self:rebuild()
 end
 self.Step=make("Frame",{Name="FilterStepper",BackgroundTransparency=1},self.Panel)
 self.Prev=Theme.button(self.Step,"Previous","‹",UDim2.new(),UDim2.fromOffset(40,38),C.Soft,function()filter(-1)end)
 self.Next=Theme.button(self.Step,"Next","›",UDim2.new(1,-40,0,0),UDim2.fromOffset(40,38),C.Soft,function()filter(1)end)
 self.RarityName=Theme.button(self.Step,"Filter","All rarities",UDim2.fromOffset(46,0),UDim2.new(1,-92,0,38),C.Paper,function()filter(1)end)
 self.RarityName.TextSize=14
 self.Grid=make("ScrollingFrame",{Name="Catalog",BackgroundTransparency=1,CanvasSize=UDim2.new(),ScrollBarThickness=4,ScrollBarImageColor3=C.Purple},self.Panel)
 self.Layout=make("UIGridLayout",{CellPadding=UDim2.fromOffset(10,10),CellSize=UDim2.fromOffset(170,180),SortOrder=Enum.SortOrder.LayoutOrder},self.Grid)
 self.Layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
  self.Grid.CanvasSize=UDim2.fromOffset(0,self.Layout.AbsoluteContentSize.Y+16)
  self.RefreshCards=true
 end)
 self.Grid:GetPropertyChangedSignal("CanvasPosition"):Connect(function()self.RefreshCards=true end)
 self.Empty=Theme.label(self.Panel,"Empty","No balloons in this filter yet.",UDim2.new(),UDim2.new(),15,C.Muted,false)
 self.Empty.TextWrapped=true
 self.Empty.TextXAlignment=Enum.TextXAlignment.Center
 self.Empty.Visible=false
 self.Root:GetPropertyChangedSignal("Visible"):Connect(function()
  if not self.Root.Visible then
   self:clearScores();self:streamCards()
   if self.CodeInput and self.CodeInput:IsFocused() then self.CodeInput:ReleaseFocus(false) end
  end
 end)
 self.Root:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()self:resize()end)
 setupSky(self)
 codePage(self)
 self:resize()
 task.spawn(function()
  self.Model=Visual.create(self.World,"Classic")
  if self.Category=="Balloons" then Visual.setSkin(self.Model,self.Selected) end
 end)
 return self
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

local function stageColor(frame,item)
 frame.BackgroundColor3=C.White
 Sky.gradient(frame,hex("121738"),hex("1A2040"):Lerp(item.Color,.34),70)
end

function Shop:rebuild()
 self:clearScores()
 for _,card in self.Cards do card.Button:Destroy()end
 self.Cards={}
 styleTabs(self)
 self.Serial=(self.Serial or 0)+1
 self.Grid.CanvasPosition=Vector2.zero
 local codes=self.Category==codeTab
 self.CodeSky.Visible=codes
 self.CodePane.Visible=codes
 for _,node in {self.Name,self.Rarity,self.Price,self.Grid} do node.Visible=not codes end
 if codes then
  for _,node in {self.Hero,self.HeroBack,self.ScoreBack,self.Action,self.Empty} do node.Visible=false end
  self.CodeStatus.Text=""
  self:refresh()
  self:resize()
  return
 end
 for _,item in self:entries()do
  if self.Category=="Balloons"and self.Filter~="All"and self.Filter~=item.Rarity then continue end
  if self.Category=="Balloons" and self.Mode=="Inventory" and not self:owned(item.Id) then continue end
  if item.Legacy and not self:owned(item.Id)then continue end
  local card=Theme.button(self.Grid,item.Id,"",UDim2.new(),UDim2.new(),C.Paper,function()self:select(item.Id)end);card.LayoutOrder=item.Order
  local world
  Theme.corner(card,19)
  Sky.gradient(card,C.White,hex("E5E7FF"))
  local inner=make("Frame",{Name="Inset",Position=px(2,2),Size=UDim2.new(1,-4,1,-4),BackgroundTransparency=1,ZIndex=1},card)
  Theme.corner(inner,18);Theme.stroke(inner,C.White,3,.07)
  local effectView
  if self.Category==scoreTab then
   local plate=Theme.frame(card,"Artwork",px(7,7),UDim2.new(1,-14,.635,-7),C.Ink)
   Theme.corner(plate,14)
   stageColor(plate,item)
   effectView=Preview.new(plate,item.Order,false)
  else
  local sky=Theme.frame(card,"Scene",px(7,7),UDim2.new(1,-14,.635,-7),C.White)
  Theme.corner(sky,14);Theme.stroke(sky,C.White,1,0);Sky.preview(sky,true)
  local preview=make("ViewportFrame",{Name="Preview",BackgroundTransparency=1,AnchorPoint=Vector2.new(.5,.5),Position=UDim2.new(.5,0,.31,4),Size=UDim2.new(1,-12,.62,0),Ambient=Color3.fromRGB(217,216,232),LightColor=Color3.fromRGB(255,249,230),LightDirection=Vector3.new(-.4,-1,-.6)},card)
  preview.ZIndex=sky.ZIndex+1
  Theme.Motion.art(card,preview,nil,5)
  local camera=make("Camera",{FieldOfView=36,CFrame=CFrame.lookAt(Vector3.new(0,.4,9.5),Vector3.new(0,-.55,0))},preview);preview.CurrentCamera=camera;world=make("WorldModel",{},preview)
  end
  local name=Theme.label(card,"Name",item.Name,UDim2.new(0,7,.65,0),UDim2.new(1,-14,.145,0),16,Sky.Ink,true)
  local info=Theme.label(card,"Ownership","",rel(.09,.805),rel(.82,.147),13,Sky.Muted,true)
  Theme.corner(info,999)
  name.TextXAlignment=Enum.TextXAlignment.Center;info.TextXAlignment=Enum.TextXAlignment.Center
  local indicator=badge(card,0,0,30,hex("5132CD"));indicator.Visible=false;indicator.ZIndex=card.ZIndex+6
  self.Cards[#self.Cards+1]={Button=card,Item=item,Info=info,Indicator=indicator,World=world,Name=name,Preview=effectView}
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
 self.Name.Text=item.Name;self.Rarity.Text=item.Rarity:upper();self.Rarity.BackgroundColor3=hex(Sky.Rarities[item.Rarity] or "6350BA");self.Rarity.TextColor3=C.White;self.Description.Text=item.Description
 self.Hero.Visible=not score
 self.HeroBack.Visible=not score
 self.ScoreBack.Visible=score
 if self.ScoreView then self.ScoreView:destroy();self.ScoreView=nil end
 if score then
  stageColor(self.ScoreBack,item)
  self.ScoreView=Preview.new(self.ScoreBack,item.Order,true)
  self.Status.Text="Plays when your opponent drops your shot."
 else
  if self.Model then Visual.setSkin(self.Model,item.Id) end
  self.Status.Text=self.Mode=="Inventory" and "<i>Your balloons, your style.</i>" or "Pip: Pick a balloon. Make it yours!"
 end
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
 self.Action.Text=equipped==self.Selected and "EQUIPPED" or owned and "EQUIP" or isScore and "BUY EFFECT" or "BUY BALLOON"
 self.ActionIcon.Visible=equipped==self.Selected
 self.Bag.Visible=owned and self.Details.Visible
 Sky.pill(self.Action,owned and "green" or isScore and "purple" or "gold")
 self.Action.Active=equipped~=self.Selected and not self.Empty.Visible
 self.Action.Visible=not self.Empty.Visible
 self.Price.TextScaled=true
 if not self.Price:FindFirstChildOfClass("UITextSizeConstraint") then make("UITextSizeConstraint",{MinTextSize=9,MaxTextSize=16},self.Price) end
 self.Price.Text=owned and "In your collection" or tostring(item and item.Price or 0).." coins"
 for _,c in self.Cards do
  local has=self:owned(c.Item.Id);c.Info.Text=equipped==c.Item.Id and "Equipped"or has and "Owned"or tostring(c.Item.Price).." coins"
  c.Indicator.Visible=equipped==c.Item.Id
  local selected=self.Selected==c.Item.Id
  c.Button.BackgroundColor3=selected and hex("F7F6FF") or C.White
  Theme.stroke(c.Button,selected and Sky.Purple or Sky.Edge,selected and 4 or 1.5,selected and 0 or .22)
  c.Info.BackgroundTransparency=has and 0 or 1
  c.Info.BackgroundColor3=equipped==c.Item.Id and hex("D0CCFF") or hex("DCF4EF")
  c.Info.TextColor3=equipped==c.Item.Id and hex("542FC6") or has and hex("1A6747") or Sky.Muted
  c.Info.Position=has and rel(.19,.805) or rel(.04,.805)
  c.Info.Size=has and rel(.62,.143) or rel(.92,.143)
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
    self.Status.Text="Added to your collection!"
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
 self.Title.Text=self.Mode=="Inventory"and"YOUR COLLECTION"or"PIP’S SHOP";self.Root.Visible=true;self:rebuild();self:select(self.Selected);Theme.Motion.pop(self.Panel,rel(.5,.5))
 self.Status.Text=self.Mode=="Inventory"and"<i>Your balloons, your style.</i>"or"Pip: Pick a balloon. Make it yours!"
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
local function bound(label,size)
 local limit=label:FindFirstChildOfClass("UITextSizeConstraint") or make("UITextSizeConstraint",{MinTextSize=9},label)
 label.TextScaled=true
 limit.MaxTextSize=math.round(size)
end
function Shop:resize()
 self.RefreshCards=true
 local vp=self.Root.AbsoluteSize
 if vp.X<1 or vp.Y<1 then vp=workspace.CurrentCamera.ViewportSize end
 local portrait=vp.X<560 or vp.X<vp.Y*.82
 local compact=vp.Y<550 or vp.X<800
 local w=math.floor(math.min(vp.X*(portrait and .946 or .956),compact and 1180 or 1710))
 local h=math.floor(math.min(vp.Y*(portrait and .924 or compact and .915 or .89),940))
 self.Panel.Size=px(w,h)
 local k=math.clamp(math.min(w/1596,h/827),.56,1.13)
 local head=portrait and 46 or math.max(compact and 44 or 59,99*k)
 if compact and not portrait then head=43 end
 local edge=portrait and 10 or math.round(math.max(12,w*.024))
 local top=portrait and 49 or compact and 42 or math.floor(head*.83)
 local hy=portrait and -9 or -math.min((vp.Y-h)*.39,head*.44)
 local pocket=portrait and math.clamp(w*.337,104,166) or math.max(145,head*2.94)
 local ribbon=math.min(w-pocket-edge-8,math.max(280,head*7.5))
 local icon=math.round(head*1.17)
 local emblem=not portrait or w>385
 local textPad=emblem and icon+head*.30 or 12
 box(self.Ribbon,edge*.7,hy,ribbon,head)
 Icons.place(self.HeaderIcon,px(edge*.7+head*.12,hy-head*.09),px(icon,icon))
 self.HeaderIcon.Visible=emblem
 box(self.Title,edge*.7+textPad,hy+head*.04,ribbon-textPad-head*.3,head*.89)
 self.Title.TextSize=math.round(head*.68)
 self.TitleLimit.MaxTextSize=self.Title.TextSize
 local purseH=math.max(39,head*.82)
 local purseY=hy+(head-purseH)*.86
 local purseX=w-pocket+3
 box(self.BalancePlate,purseX,purseY,pocket,purseH)
 local coin=math.round(purseH*.74)
 box(self.Balance,purseX+coin+10,purseY,pocket-purseH-coin-14,purseH)
 self.Balance:FindFirstChildOfClass("UITextSizeConstraint").MaxTextSize=math.round(purseH*.62)
 Icons.place(self.Coin,px(-coin-4,(purseH-coin)*.5),px(coin,coin))
 local close=math.max(34,purseH-10)
 box(self.Close,w-close-3,purseY+(purseH-close)*.5,close,close)
 self.Close.TextSize=math.round(close*.86)
 local left=math.floor(w*.306)
 local gx=left+edge*2;local gw=w-edge-gx
 self.Status.Visible=self.Category~=codeTab and not compact and not portrait
 self.Details.Visible=self.Status.Visible
 self.Description.Visible=self.Status.Visible
 self.Bag.Visible=self.Status.Visible and self:owned(self.Selected)
 local actionH=math.max(44,73*k)
 local actionY=h-actionH-60*k
 local heroH
 if portrait then
  local summary=math.clamp(h*.218,126,180)
  left=math.floor(w*.36);heroH=summary
  local dx=left+edge+12
  local dw=w-dx-edge
  box(self.Name,dx,top,dw,29)
  box(self.Rarity,dx,top+30,math.min(dw,94),19)
  box(self.Price,dx,top+51,dw,summary-98)
  self.Price.TextWrapped=true
  actionH=42
  box(self.Action,dx,top+summary-actionH,dw,actionH)
  top+=summary+9
  gx=edge;gw=w-edge*2
 elseif compact then
  actionH=40
  heroH=math.max(44,h-top-109)
  box(self.Name,edge,top+heroH+4,left,25)
  box(self.Rarity,edge,top+heroH+31,left*.44,18)
  box(self.Price,edge+left*.46,top+heroH+30,left*.54,20)
  box(self.Action,edge,h-50,left,actionH)
 else
  local detailH=math.max(102,h*.184)
  local priceH=math.max(32,h*.06)
  local priceY=actionY-priceH-8*k
  local detailY=priceY-detailH-32*k
  heroH=detailY-top+5*k
  local inset=left*.068
  box(self.Details,edge,detailY,left,detailH)
  Theme.corner(self.Details,math.round(32*k))
  box(self.Name,edge+inset,detailY+detailH*.087,left-2*inset,detailH*.32)
  box(self.Rarity,edge+inset,detailY+detailH*.45,left*.32,detailH*.215)
  box(self.Description,edge+inset,detailY+detailH*.72,left-inset*1.5,detailH*.26)
  Icons.place(self.Bag,px(edge+7*k,priceY),px(priceH,priceH))
  box(self.Price,edge+priceH+16*k,priceY,left-priceH-16*k,priceH)
  box(self.Action,edge,actionY,left+edge*.65,actionH)
  box(self.Status,edge,actionY+actionH+5*k,left,40*k)
 end
 local start=portrait and 49 or top
 for _,obj in {self.Hero,self.HeroBack,self.ScoreBack} do
  box(obj,edge,start,left,heroH)
  Theme.corner(obj,math.round(math.min(heroH*.16,36*k)))
  Theme.stroke(obj,C.White,math.max(2,5*k),0)
 end
 self.Hero.CurrentCamera.FieldOfView=math.clamp(36*math.max(1,heroH/left*.97),36,74)
 self.NameLimit.MaxTextSize=portrait and 20 or compact and 17 or math.max(21,math.round(39*k))
 self.Rarity.TextSize=portrait and 12 or compact and 10 or math.round(21*k)
 self.DescLimit.MaxTextSize=math.round(22*k)
 self.PriceLimit.MaxTextSize=portrait and 14 or compact and 12 or math.round(27*k)
 self.Action.TextSize=portrait and 14 or compact and 15 or math.round(32*k)
 local stamp=math.floor(actionH*.66)
 Icons.place(self.ActionIcon,px(actionH*.24,(actionH-stamp)*.5),px(stamp,stamp))
 self.Status.TextSize=math.round(21*k)
 local th=portrait and 40 or compact and 36 or math.max(42,math.round(65*k))
 local tabsWidth=math.min(gw,th*11.8)
 local withIcons=tabsWidth>=th*10.1
 local tabX=gx
 local ty=portrait and top or compact and top or top*.88
 for i,name in tabNames do
  local b=self.Tabs[name]
  local width=(tabsWidth-12)*({.33,.41,.26})[i]
  box(b,tabX,ty,width,th)
  b.Text=withIcons and "    "..name or name
  b.TextWrapped=false
  bound(b,th*.42)
  self.Marks[name].Visible=withIcons
  box(self.Marks[name],width*.075,th*.25,th*.49,th*.50)
  tabX+=width+6
 end
 local ball=self.Category=="Balloons"
 local gridTop=ty+th+math.max(8,18*k)
 self.Filters.Visible=ball and gw>=538
 self.Step.Visible=ball and not self.Filters.Visible
 if self.Filters.Visible then
  local fh=math.max(34,math.round(53*k))
  box(self.Filters,gx-3,gridTop-3,gw+6,fh+10)
  self.Filters.CanvasSize=UDim2.new()
  local x=3
  for i,name in filters do
   local button=self.Filters:FindFirstChild(name)
   local width=(gw-6*math.max(7,12*k))*({.126,.151,.176,.13,.128,.155,.134})[i]
   box(button,x,4,width,fh)
   button.TextSize=math.round(math.min(fh*.4,width*.2))
   x+=width+math.max(7,12*k)
  end
  gridTop+=fh+16*k
 elseif self.Step.Visible then
  local aside=gw-tabsWidth>204
  local offset=aside and tabsWidth+12 or 0
  box(self.Step,gx+offset,aside and ty or gridTop,gw-offset,40)
  if not aside then gridTop+=44 end
 end
 local gridHeight=h-gridTop-math.max(9,18*k)
 if self.Category==codeTab then
  local skyW=portrait and gw or left
  local skyH=portrait and heroH or h-start-math.max(9,18*k)
  box(self.CodeSky,edge,start,skyW,skyH)
  for i,t in {self.StyleTicket,self.AbilityTicket} do
   if portrait then
    box(t.Card,skyW*(i==1 and .045 or .52),skyH*.16,skyW*.435,skyH*.68)
   else
    box(t.Card,skyW*.09,skyH*(i==1 and .16 or .53),skyW*.82,skyH*.31)
   end
  end
  local paneW=math.min(gw,850)
  local paneH=math.min(gridHeight,475)
  box(self.CodePane,gx+(gw-paneW)*.5,gridTop+(gridHeight-paneH)*.5,paneW,paneH)
  self.CodeInput.TextSize=math.clamp(math.floor(math.min(paneW*.052,paneH*.1)),14,29)
  return
 end
 box(self.Grid,gx-5,gridTop,gw+10,gridHeight)
 box(self.Empty,gx,gridTop,gw,math.min(55,gridHeight))
 local columns=gw<230 and 1 or gw<(ball and 465 or 400) and 2 or 3
 local gap=math.max(12,math.round(18*k))
 local cw=math.floor((gw-11-(columns-1)*gap)/columns)
 local ch=math.round(math.clamp(math.min(cw*1.07,gridHeight-15),136,300))
 if not ball and columns==3 then ch=math.min(ch,math.max(128,math.floor((gridHeight-gap-19)/2))) end
 self.Layout.CellPadding=px(gap,gap)
 self.Layout.CellSize=px(cw,ch)
 for _,card in self.Cards do
  bound(card.Name,math.clamp(ch*.09,14,24))
  bound(card.Info,math.clamp(ch*.078,12,22))
  local d=math.clamp(math.round(ch*.17),23,42)
  Icons.place(card.Indicator,UDim2.new(1,-d-8,0,8),px(d,d))
 end
end
return Shop
