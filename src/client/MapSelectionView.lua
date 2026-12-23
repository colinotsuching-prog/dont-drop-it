local Theme=require(script.Parent.UITheme)
local Sky=require(script.Parent.SkyTheme)
local Motion=Theme.Motion
local UIS=game:GetService("UserInputService")
local RunService=game:GetService("RunService")
local GuiService=game:GetService("GuiService")
local View={}
local make=Theme.make
local Colors=Theme.Colors
local Loader=require(script.Parent.VisualAssetLoader)
local lavender=Color3.fromHex("E6E3FF")
local accents={Classroom=Colors.Gold,["Living Room"]=Color3.fromRGB(228,178,195),Supermarket=Color3.fromRGB(144,201,175),Gym=Color3.fromRGB(151,189,217)}
local function label(parent,name,text,size,color)
 local obj=Theme.label(parent,name,text,UDim2.new(),UDim2.new(),size,color or Sky.Ink,true)
 obj.TextXAlignment=Enum.TextXAlignment.Center;return obj
end

function View:init(ui)
 self.UI=ui;self.Cards={};self.SelectionId=nil
 self.Root=make("Frame",{Name="MapSelection",Size=UDim2.fromScale(1,1),BackgroundTransparency=1,Visible=false,Active=true,ZIndex=14},ui.Gui.Root)
 -- Fill the side and top insets while keeping the vote targets in the safe area.
 Sky.backdrop(self.Root)
 self.Layout=make("Frame",{Name="Layout",AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),Size=UDim2.fromOffset(1120,800),BackgroundTransparency=1},self.Root)
 self.Layout.ZIndex=15
 self.Scale=make("UIScale",{Scale=1},self.Layout)
 self.Heading=label(self.Layout,"Title","VOTE FOR A MAP",48,Colors.White)
 Theme.Lettering.outline(self.Heading,.127).Color=Sky.Ink
 self.Balloons=make("ImageLabel",{Name="Emblem",AnchorPoint=Vector2.new(.5,.5),BackgroundTransparency=1,ScaleType=Enum.ScaleType.Fit},self.Layout)
 Loader.apply(self.Balloons,"ImageContent","MapEmblem",function(label,name)
  require(script.Parent.StickerFallback).show(label,name)
 end)
 self.Mode=label(self.Layout,"ModeStatus","Multiplayer",24,Colors.White)
 self.Mode.BackgroundTransparency=.05
 Theme.corner(self.Mode,90)
 Theme.stroke(self.Mode,Sky.White,2,.25)
 self.Timer=label(self.Layout,"Countdown","",20,Sky.Ink)
 self.Timer.BackgroundColor3=Colors.Gold;self.Timer.BackgroundTransparency=0;Theme.corner(self.Timer,90);Theme.stroke(self.Timer,Sky.White,2,0)
 for i=1,3 do
  local card=make("TextButton",{Name="Choice"..i,Text="",AutoButtonColor=false,BackgroundColor3=Sky.White,AnchorPoint=Vector2.new(.5,.5)},self.Layout)
  card.SelectionImageObject=make("ImageLabel",{Name="FocusOverlay",Size=UDim2.fromScale(1,1),BackgroundTransparency=1,Image=""},card)
  Theme.corner(card,36)
  local border=Theme.stroke(card,Sky.White,3,0)
  Motion.button(card)
  Theme.shadow(card,7).BackgroundColor3=Sky.Purple
  make("UIGradient",{Color=ColorSequence.new(Sky.White,lavender),Rotation=90},card)
  local window=make("Frame",{Name="PreviewWindow",BackgroundTransparency=1,ClipsDescendants=true},card);Theme.corner(window,16)
  local preview=make("ViewportFrame",{Name="Preview",Size=UDim2.fromScale(1.08,1.08),Position=UDim2.fromScale(-.04,-.04),BackgroundColor3=Colors.Sky,Ambient=Color3.fromRGB(189,197,214),LightColor=Color3.fromRGB(255,249,236),LightDirection=Vector3.new(-.4,-1,-.25),Active=false},window);Theme.corner(preview,16)
  local camera=make("Camera",{FieldOfView=62},preview);preview.CurrentCamera=camera
  local still=make("ImageLabel",{Name="BlenderRender",Size=UDim2.fromScale(1,1),BackgroundTransparency=1,ScaleType=Enum.ScaleType.Crop,ZIndex=22,Active=false},window)
  Theme.corner(still,22)
  local function showReadyImage()
   -- Keep a live viewport underneath until the image is painted, then stop
   -- drawing it. This also keeps the 3D fallback out of the rounded corners.
   preview.Visible=not (still.Visible and still.IsLoaded and still:GetAttribute("DDMissingImage")==false)
  end
  still:GetAttributeChangedSignal("DDMissingImage"):Connect(showReadyImage)
  still:GetPropertyChangedSignal("IsLoaded"):Connect(showReadyImage)
  still:GetPropertyChangedSignal("Visible"):Connect(showReadyImage)
  local dim=make("Frame",{Name="UnselectedTint",Size=UDim2.fromScale(1,1),BackgroundColor3=Sky.Ink,BackgroundTransparency=1,Active=false,ZIndex=23},window);Theme.corner(dim,22)
  local index=label(card,"Index",tostring(i),17)
  index.ZIndex=26;index.BackgroundTransparency=0;Theme.corner(index,70);Theme.stroke(index,Sky.White,3,0)
  local name=label(card,"MapName","",29);name.TextWrapped=false
  local chosen=label(card,"Chosen","Your vote",14,Sky.White)
  chosen.ZIndex=26;chosen.BackgroundColor3=Sky.Purple;chosen.BackgroundTransparency=0
  Theme.corner(chosen,90);Theme.stroke(chosen,Sky.White,2,0);chosen.Visible=false
  local barsHolder=make("Frame",{Name="VoteBars",BackgroundTransparency=1},card);local bars={}
  for n=1,16 do bars[n]=make("Frame",{Size=UDim2.new(1/16,-3,1,0),Position=UDim2.fromScale((n-1)/16,0),BackgroundColor3=Colors.Soft},barsHolder);Theme.corner(bars[n],5)end
  local count=label(card,"Count","0 votes",17,Sky.Muted)
  local play=Theme.button(card,"Vote","Vote",UDim2.new(),UDim2.fromOffset(128,44),Sky.Purple)
  Theme.Lettering.outline(play)
  -- A controller focuses the whole card. Mouse and touch can use either target.
  play.Selectable=false
  local cover=make("Frame",{Name="PreviewLoading",Size=UDim2.fromScale(1,1),BackgroundColor3=lavender},preview)
  local waiting=label(cover,"Preparing","Preparing preview…",16);waiting.Position=UDim2.fromScale(.08,.2);waiting.Size=UDim2.fromScale(.84,.62);waiting.TextWrapped=true
  local reveal=make("Frame",{Name="Reveal",Size=UDim2.fromScale(1,1),BackgroundColor3=Sky.White,BorderSizePixel=0,ZIndex=24,Active=false},window)
  local item={Still=still,Reveal=reveal,Button=card,Play=play,Window=window,Preview=preview,Camera=camera,Index=index,Name=name,Count=count,Chosen=chosen,Border=border,Loading=cover,LoadingLabel=waiting,Dim=dim,Bars=bars,BarsHolder=barsHolder}
  self.Cards[i]=item
  local function hover(value)item.Hovered=value;self:styleCard(item)end
  card.MouseEnter:Connect(function()hover(true)end);card.MouseLeave:Connect(function()hover(false)end)
  card.SelectionGained:Connect(function()hover(true)end);card.SelectionLost:Connect(function()hover(false)end)
  local function choose()
   local state=ui.State
   if not self.Root.Visible or not item.Map or state.Phase~="Voting" or state.SelectedMap or state.SelectionId~=self.SelectionId or workspace:GetServerTimeNow()>=state.EndsAt then return end
   -- Both controls may see the same touch when the nested button is pressed.
   local stamp=os.clock()
   if item.LastActivation and stamp-item.LastActivation<.14 then return end
   item.LastActivation=stamp
   ui.Remote:FireServer("Vote",{Map=item.Map,SelectionId=state.SelectionId,MatchId=state.MatchId})
  end
  card.Activated:Connect(choose)
  play.Activated:Connect(choose)
 end
 self.Progress=label(self.Layout,"VoteProgress","",21,Sky.White)
 Theme.Lettering.outline(self.Progress,.09).Color=Sky.Ink
 self.Cache=require(script.Parent.MapPreviewCache).new(self.Root,function()
  self:update(ui.State)
 end)
 local shared=game.ReplicatedStorage.DontDrop
 local function bindStatus(folder)
  if self.StatusFolder==folder then return end
  if self.StatusChanged then self.StatusChanged:Disconnect();self.StatusChanged=nil end
  self.StatusFolder=folder
  if folder then
   self.StatusChanged=folder.AttributeChanged:Connect(function(attribute)
    if attribute:match("Status$")or attribute:match("Error$")then self:update(ui.State)end
   end)
  end
  self:update(ui.State)
 end
 self.StatusAdded=shared.ChildAdded:Connect(function(folder)if folder.Name=="MapPreviews"then bindStatus(folder)end end)
 self.StatusRemoved=shared.ChildRemoved:Connect(function(folder)if folder==self.StatusFolder then bindStatus(nil)end end)
 bindStatus(shared:FindFirstChild("MapPreviews"))
 self:update(ui.State)
 self.ResizeConnection=self.Root:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()self:resize(self.Root.AbsoluteSize)end)
 self.Root.Destroying:Once(function()
  for _,connection in ipairs({self.StatusAdded,self.StatusRemoved,self.ResizeConnection})do connection:Disconnect()end
  if self.StatusChanged then self.StatusChanged:Disconnect()end
 end)
 return self
end
function View:modeStatus()
 local state=self.UI.State
 local size=state.PadMode or 0
 local total=0
 for _,votes in pairs(state.Votes or {}) do total+=votes end
 local team=state.Team=="A" and "Blue" or "Red"
 self.Mode.Text=state.FFA and "FREE FOR ALL" or size>0 and (size.."v"..size.."   •   Team "..team) or state.BotsEnabled and "Bot Practice" or "Solo Practice"
 self.Mode.BackgroundColor3=size==0 and Sky.Purple or state.Team=="B" and Color3.fromHex("B33B66") or Color3.fromHex("355AC4")
 self.Progress.Text=state.SelectedMap and ("Next up   •   "..state.SelectedMap) or ("%d / %d votes in"):format(total,state.Voters or 0)
 self.Heading.Text=state.SelectedMap and "MAP SELECTED" or "VOTE FOR A MAP"
end

function View:styleCard(card)
 local winner=self.UI.State.SelectedMap
 local selected=card.Map~=nil and (winner or self.Selected)==card.Map
 local accent=accents[card.Map]or Colors.Blue
 card.Index.BackgroundColor3=accent;card.Chosen.Visible=selected
 card.Chosen.Text=winner and "Selected" or "Your vote"
 card.Play.Text=winner and (selected and "Winner" or "Closed") or selected and "Voted" or "Vote"
 local style=selected and "green" or winner and "plain" or "purple"
 if card.VoteStyle~=style then
  card.VoteStyle=style
  Sky.pill(card.Play,style)
 end
 card.Border.Thickness=selected and 5 or card.Hovered and 4 or 3
 card.Border.Color=selected and Sky.Purple or card.Hovered and Color3.fromHex("AB9AFF") or Sky.White
 card.Count.TextColor3=selected and Sky.Ink or Sky.Muted
 local alpha=(winner or self.Selected) and not selected and not card.Hovered and .86 or 1
 if card.LastAlpha~=alpha then
  card.LastAlpha=alpha
  Motion.tween(card.Dim,{BackgroundTransparency=alpha},.2,Enum.EasingStyle.Quad,"choice")
 end
end
function View:show()
 self.OpenedAt=os.clock();self:resize(self.Root.AbsoluteSize)
 -- Opaque meshes may be cached before the GPU paints the first visible
 -- viewport frame. Let all three cards draw beneath a short paper dissolve.
 self.RevealId=(self.RevealId or 0)+1
 local serial=self.RevealId
 for _,card in ipairs(self.Cards)do
  if card.RevealTween then card.RevealTween:Cancel()end
  card.Reveal.BackgroundTransparency=1
 end
 if self:isReady() then
  for _,card in ipairs(self.Cards)do card.Reveal.BackgroundTransparency=0 end
  task.defer(function()
   for _=1,3 do RunService.RenderStepped:Wait()end
   if self.RevealId~=serial or not self.Root.Parent then return end
   for i,card in ipairs(self.Cards)do
    card.RevealTween=Motion.tween(card.Reveal,{BackgroundTransparency=1},.14+i*.035,Enum.EasingStyle.Quad,"reveal")
   end
  end)
 end
 for i,card in ipairs(self.Cards)do
  local position=card.BasePosition
  if not Motion.Reduced()then card.Button.Position=position+UDim2.fromOffset(0,14+(i-1)*5);Motion.tween(card.Button,{Position=position},.32+i*.04,Enum.EasingStyle.Quart,"entrance")end
 end
 if UIS:GetLastInputType()==Enum.UserInputType.Gamepad1 then GuiService.SelectedObject=self.Cards[1].Button end
end
function View:previewIssue(name)
 if not name then return end
 local key=name:gsub(" ","")
 local entry=self.Cache and self.Cache.Entries[key]
 if entry and entry.Ready then return end
 local status=self.StatusFolder and self.StatusFolder:GetAttribute(key.."Status")
 if status=="Failed"then return "Preview unavailable",true end
 if status=="Retrying"or (status=="Building"and self.StatusFolder:GetAttribute(key.."Error"))or (entry and entry.Error)then
  return "Retrying preview…",false
 end
end
function View:isReady()
 if #(self.UI.State.MapChoices or {})~=3 then return false end
 for i,card in ipairs(self.Cards)do
  if card.Map~=self.UI.State.MapChoices[i] or not card.Source or not card.Source.Parent or not card.World or card.World.Parent~=card.Preview or card.Loading.Visible then return false end
 end
 return true
end
function View:mount(card)
 local entry=self.Cache and self.Cache:get(card.Map)
 if not entry then return end
 if card.World and card.World~=entry.World then card.World.Parent=self.Cache.Parking end
 local model=entry.Source
 card.World=entry.World;if card.World.Parent~=card.Preview then card.World.Parent=card.Preview end;card.Source=model
 card.BaseCamera=model:GetAttribute("CameraCFrame") or CFrame.lookAt(Vector3.new(-42,14,30),Vector3.new(0,6,-10))
 card.Camera.CFrame=card.BaseCamera
 card.Camera.FieldOfView=model:GetAttribute("FieldOfView") or 62
 card.Preview.Ambient=(model:GetAttribute("Ambient")or Color3.fromRGB(174,182,201)):Lerp(Color3.fromRGB(206,214,230),.52)
 card.Preview.LightColor=model:GetAttribute("LightColor") or card.Preview.LightColor
 card.Preview.LightDirection=model:GetAttribute("LightDirection") or card.Preview.LightDirection
 card.Loading.Visible=false
end
function View:update(state)
 self.SelectionId=state.SelectionId;self.Selected=state.MyVote
 local choices=state.MapChoices or {}
 -- Park all changed cards first, so swapping their order cannot steal a scene
 -- that was just mounted into another card in this same update.
 for i,card in ipairs(self.Cards)do
  local entry=self.Cache and self.Cache:get(choices[i])
  if card.Map~=choices[i] or (card.Source and (not entry or card.Source~=entry.Source)) then
   if card.World and card.World.Parent then card.World.Parent=self.Cache.Parking end
   card.World=nil;card.Source=nil;card.Loading.Visible=true
   if card.Map~=choices[i] then card.Still.Visible=false end
  end
 end
 for i,card in ipairs(self.Cards) do
  local name=choices[i]
  if card.Map~=name then
   card.Map=name
   -- Start the still immediately. A slow 3D template never blocks the vote.
   local key=self.Cache.stillKey(name)
   if key then
    card.Still.Image="";card.Still.Visible=true
    Loader.apply(card.Still,"ImageContent",key)
   end
  end
  card.LoadingLabel.Text=self:previewIssue(name)or "Preparing preview…"
  card.Button.Visible=name~=nil;card.Name.Text=name and name:upper() or ""
  local votes=name and state.Votes and state.Votes[name] or 0;card.Count.Text=tostring(votes)..(votes==1 and " vote"or" votes")
  local capacity=math.clamp(state.Voters or 1,1,#card.Bars)
  for n,bar in ipairs(card.Bars)do
   bar.Visible=n<=capacity
   if bar.Visible then
    bar.Size=UDim2.new(1/capacity,-3,1,0);bar.Position=UDim2.fromScale((n-1)/capacity,0)
    bar.BackgroundColor3=n<=votes and Sky.Purple or Sky.Ink;bar.BackgroundTransparency=n<=votes and 0 or .86
   end
  end
  self:styleCard(card)
  self:mount(card)
 end
 self:modeStatus()
 self.Root:SetAttribute("PreviewsReady",self:isReady())
 for _,card in ipairs(self.Cards)do
  local canVote=state.Phase=="Voting" and not state.SelectedMap and card.Map~=nil
  card.Play.Active=canVote;card.Button.Active=canVote
 end
 self:tick()
end
function View:tick()
 if not self.Root.Visible then return end
 local state=self.UI.State
 local seconds=math.max(0,math.ceil((state.EndsAt or 0)-workspace:GetServerTimeNow()))
 self.Timer.Visible=not state.SelectedMap
 self.Timer.Text=seconds.."s"
 local t=os.clock()-(self.OpenedAt or os.clock())
 self.Balloons.Rotation=Motion.Reduced()and 0 or 3*math.sin(t*1.7)
 for i,card in ipairs(self.Cards)do
  -- Pan the overscanned preview without invalidating three heavy 3D scenes
  -- every frame. Continuous camera changes can leave opaque-mesh previews blank.
  if not card.Preview.Visible then continue end
  card.Preview.Position=Motion.Reduced()and UDim2.fromScale(-.04,-.04)or UDim2.fromScale(-.04+math.sin(t*.18+i)*.012,-.04+math.sin(t*.14+i)*.006)
 end
end
function View:resize(size)
 if size.X<128 or size.Y<160 then return end
 local portrait=size.Y>size.X*1.06
 local compact=not portrait and (size.Y<560 or size.X<920)
 self.Compact=portrait or compact
 -- A single design scale keeps card lettering and image proportions intact on TV.
 local width=portrait and 420 or compact and 912 or 1536
 local height=portrait and 745 or compact and 475 or 866
 self.Scale.Scale=math.min(size.X/(width*1.08),size.Y/(height*1.023),portrait and 1.85 or 1.6)
 self.Layout.Size=UDim2.fromOffset(width,height)
 local function px(desktop,phone,narrow)
  return portrait and narrow or compact and phone or desktop
 end
 local function rect(gui,x,y,w,h,text)
  gui.Position=UDim2.fromOffset(x,y);gui.Size=UDim2.fromOffset(w,h)
  if text then gui.TextSize=text end
 end
 local top=px(151,80,95)
 local gap=px(26,15,15)
 local cw=portrait and width or (width-gap*2)/3
 local ch=px(592,330,183)
 local badge=px(108,62,53)
 local title=px(66,38,32)
 rect(self.Heading,0,0,width,px(86,46,49),title)
 rect(self.Balloons,width*.5-px(346,205,174),px(56,32,26),badge,badge)
 local modeWidth=px(413,262,265)
 rect(self.Mode,(width-modeWidth)*.5,px(86,47,52),modeWidth,px(42,25,29),px(30,18,19))
 rect(self.Timer,width*.5+px(290,174,145),px(18,9,8),px(79,55,52),px(50,29,31),px(29,18,18))
 for i,card in ipairs(self.Cards)do
  local x=portrait and 0 or (i-1)*(cw+gap)
  local y=top+(portrait and (i-1)*(ch+gap) or 0)
  card.BasePosition=UDim2.fromOffset(x+cw/2,y+ch/2)
  card.Button.Position=card.BasePosition;card.Button.Size=UDim2.fromOffset(cw,ch)
  local pad=px(12,8,8)
  local pictureWidth=portrait and 180 or cw-2*pad
  local pictureHeight=portrait and ch-2*pad or ch-px(166,102,0)
  rect(card.Window,pad,pad,pictureWidth,pictureHeight)
  local radius=px(23,14,14)
  Theme.corner(card.Button,px(35,22,21));Theme.corner(card.Window,radius);Theme.corner(card.Still,radius);Theme.corner(card.Dim,radius)
  local edge=px(23,14,14)
  local bubble=px(62,37,32)
  rect(card.Index,edge,edge,bubble,bubble,px(36,23,19))
  local badgeWidth=px(142,95,89)
  rect(card.Chosen,pad+pictureWidth-badgeWidth-9,edge,badgeWidth,bubble*.88,px(22,15,14))
  local left=portrait and 190 or 0
  local w=cw-left
  local base=portrait and 11 or pad+pictureHeight
  local nameHeight=px(61,40,47)
  rect(card.Name,left+2,base,w-4,nameHeight,px(38,23,21))
  local bh=px(65,39,46)
  local bw=px(211,118,182)
  local bx=portrait and left+(w-bw)/2 or cw-bw-px(24,15,0)
  local by=portrait and 118 or base+nameHeight+px(5,3,0)
  rect(card.Play,bx,by,bw,bh,px(38,23,26))
  local vw=portrait and 170 or bx-px(59,34,0)
  local vx=portrait and left+(w-vw)/2 or px(30,17,0)
  local vy=portrait and 55 or by
  local countHeight=px(41,25,29)
  rect(card.Count,vx,vy,vw,countHeight,px(29,18,20))
  rect(card.BarsHolder,vx,vy+countHeight+3,vw,px(12,8,8))
 end
 local y=height-px(95,50,54)
 rect(self.Progress,0,y,width,px(68,42,46),px(32,21,20))
end
return View
