-- The map vote. Three equal pictures, one Vote button each, one shared clock.
local Theme=require(script.Parent.UITheme)
local Kit=require(script.Parent.UIKit)
local Motion=Theme.Motion
local UIS=game:GetService("UserInputService")
local RunService=game:GetService("RunService")
local GuiService=game:GetService("GuiService")
local View={}
local make=Theme.make
local C=Kit.Colors
local px,rel=UDim2.fromOffset,UDim2.fromScale
local center=Vector2.new(.5,.5)
local edge=Kit.Line.Card
local Loader=require(script.Parent.VisualAssetLoader)
-- Loading color behind each arena, taken from its own walls.
local accents={Classroom=C.Sun,["Living Room"]=Color3.fromRGB(228,178,195),Supermarket=Color3.fromRGB(144,201,175),Gym=Color3.fromRGB(151,189,217)}

local function mapCard(self,i,choose)
 local card=Kit.card(self.Sheet.Root,"Choice"..i,{AnchorPoint=center},true)
 local window=Kit.box(card,"PreviewWindow",{Position=px(edge,edge),BackgroundColor3=C.Track,ClipsDescendants=true})
 local preview=make("ViewportFrame",{Name="Preview",Size=rel(1.08,1.08),Position=rel(-.04,-.04),BackgroundColor3=C.Sky,
  Ambient=Color3.fromRGB(189,197,214),LightColor=Color3.fromRGB(255,249,236),LightDirection=Vector3.new(-.4,-1,-.25),Active=false},window)
 local camera=make("Camera",{FieldOfView=62},preview)
 preview.CurrentCamera=camera
 local still=make("ImageLabel",{Name="BlenderRender",Size=rel(1,1),BackgroundTransparency=1,ScaleType=Enum.ScaleType.Crop,ZIndex=22,Active=false},window)
 local function showReadyImage()
  -- Keep a live viewport underneath until the image is painted, then stop
  -- drawing it. This also keeps the 3D fallback out of the rounded corners.
  preview.Visible=not (still.Visible and still.IsLoaded and still:GetAttribute("DDMissingImage")==false)
 end
 still:GetAttributeChangedSignal("DDMissingImage"):Connect(showReadyImage)
 still:GetPropertyChangedSignal("IsLoaded"):Connect(showReadyImage)
 still:GetPropertyChangedSignal("Visible"):Connect(showReadyImage)
 local dim=Kit.box(window,"UnselectedTint",{Size=rel(1,1),BackgroundColor3=C.Ink,BackgroundTransparency=1,Active=false,ZIndex=23})
 local reveal=Kit.box(window,"Reveal",{Size=rel(1,1),ZIndex=24,Active=false})
 local rule=Kit.box(card,"Rule",{BackgroundColor3=C.Ink})
 local name=Kit.text(card,"MapName","","Heading",{TextSize=24,TextTruncate=Enum.TextTruncate.AtEnd})
 local chosen=Kit.pill(card,"Chosen","Your vote",C.Go,{Size=px(88,24),AnchorPoint=Vector2.new(1,0),Visible=false,ZIndex=26})
 local count=Kit.text(card,"Count","0 votes","Strong")
 -- One block per voter, so a glance shows how close the vote is.
 local barsHolder=Kit.box(card,"VoteBars",{BackgroundColor3=C.Track})
 Theme.corner(barsHolder,6)
 Kit.outline(barsHolder,2)
 local bars={}
 for n=1,16 do bars[n]=Kit.box(barsHolder,"Voter",{BackgroundColor3=C.Go,Visible=false}) end
 local play=Kit.button(card,"Vote","Vote","primary")
 Kit.say(play,"Vote")
 -- A controller focuses the whole card. Mouse and touch can use either target.
 play.Selectable=false
 local cover=Kit.box(preview,"PreviewLoading",{Size=rel(1,1),BackgroundColor3=C.Mist})
 local waiting=Kit.text(cover,"Preparing","Preparing preview…","Strong",{Position=rel(.08,.2),Size=rel(.84,.62),TextWrapped=true,
  TextXAlignment=Enum.TextXAlignment.Center})
 local item={Still=still,Reveal=reveal,Button=card,Play=play,Window=window,Preview=preview,Camera=camera,Name=name,Count=count,
  Chosen=chosen,Rule=rule,Loading=cover,LoadingLabel=waiting,Dim=dim,Bars=bars,BarsHolder=barsHolder}
 local function hover(value)item.Hovered=value;self:styleCard(item)end
 card.MouseEnter:Connect(function()hover(true)end);card.MouseLeave:Connect(function()hover(false)end)
 card.SelectionGained:Connect(function()hover(true)end);card.SelectionLost:Connect(function()hover(false)end)
 card.Activated:Connect(function()choose(item)end)
 play.Activated:Connect(function()choose(item)end)
 return item
end

function View:init(ui)
 self.UI=ui;self.Cards={};self.SelectionId=nil
 self.Root=make("Frame",{Name="MapSelection",Size=rel(1,1),BackgroundTransparency=1,Visible=false,Active=true,ZIndex=14},ui.Gui.Root)
 Kit.backdrop(self.Root)
 local sheet=Kit.panel(self.Root,"Layout",{Title="VOTE FOR A MAP",Color=C.Sky,
  Art=function(header)
   self.Balloons=Kit.balloon(header,"Emblem",44,{Line=3})
   return self.Balloons
  end})
 self.Sheet=sheet
 self.Layout=sheet.Root
 self.Heading=sheet.Title
 self.ModePill,self.Mode=Kit.pill(self.Layout,"ModeStatus","Multiplayer",C.Grape,{Size=px(176,32)})
 Theme.corner(self.ModePill,16)
 Kit.voice(self.Mode,"Button",16)
 self.TimerPill,self.Timer=Kit.pill(self.Layout,"Countdown","",C.Sun)
 Kit.corner(self.TimerPill)
 Kit.outline(self.TimerPill)
 Kit.voice(self.Timer,"Number",24)
 self.Progress=Kit.text(self.Layout,"VoteProgress","","Number",{TextXAlignment=Enum.TextXAlignment.Right})
 local function choose(item)
  local state=ui.State
  if not self.Root.Visible or not item.Map or state.Phase~="Voting" or state.SelectedMap or state.SelectionId~=self.SelectionId or workspace:GetServerTimeNow()>=state.EndsAt then return end
  -- Both controls may see the same touch when the nested button is pressed.
  local stamp=os.clock()
  if item.LastActivation and stamp-item.LastActivation<.14 then return end
  item.LastActivation=stamp
  ui.Remote:FireServer("Vote",{Map=item.Map,SelectionId=state.SelectionId,MatchId=state.MatchId})
 end
 for i=1,3 do self.Cards[i]=mapCard(self,i,choose) end
 for i=1,3 do
  local b=self.Cards[i].Button
  local back,ahead=self.Cards[i-1],self.Cards[i+1]
  b.NextSelectionLeft=back and back.Button or b
  b.NextSelectionRight=ahead and ahead.Button or b
  b.NextSelectionUp=back and back.Button or b
  b.NextSelectionDown=ahead and ahead.Button or b
 end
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
 self.Mode.Text=state.FFA and "FREE FOR ALL" or size>0 and (size.."v"..size.."  •  Team "..team) or state.BotsEnabled and "Bot Practice" or "Solo Practice"
 self.ModePill.BackgroundColor3=(state.FFA or size==0) and C.Grape or state.Team=="B" and C.TeamRed or C.TeamBlue
 self.Progress.Text=state.SelectedMap and "Next up: "..state.SelectedMap or ("%d / %d votes in"):format(total,state.Voters or 0)
 self.Heading.Text=state.SelectedMap and "MAP SELECTED" or "VOTE FOR A MAP"
end

function View:styleCard(card)
 local state=self.UI.State
 local winner=state.SelectedMap
 local selected=card.Map~=nil and (winner or self.Selected)==card.Map
 local canVote=state.Phase=="Voting" and not winner and card.Map~=nil
 card.Chosen.Visible=selected
 card.Chosen.Label.Text=winner and "Selected" or "Your vote"
 card.Window.BackgroundColor3=accents[card.Map] or C.Track
 card.Button.BackgroundColor3=selected and C.Go:Lerp(C.Paper,.55) or C.Paper
 local caption=winner and (selected and "Winner" or "Closed") or selected and "Voted" or "Vote"
 local style=winner and selected and "sun" or (selected or not self.Selected) and "primary" or "secondary"
 local look=caption..style
 if card.Look~=look then
  card.Look=look
  Kit.say(card.Play,caption)
  Kit.setStyle(card.Play,style)
  Kit.setEnabled(card.Play,caption~="Closed")
 end
 card.Play.Selectable=false
 card.Play.Active=canVote
 card.Button.Active=canVote
 card.Count.TextColor3=selected and C.Ink or C.Muted
 local alpha=(winner or self.Selected) and not selected and not card.Hovered and .7 or 1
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
    bar.Size=UDim2.new(1/capacity,n<capacity and -2 or 0,1,0);bar.Position=rel((n-1)/capacity,0)
    bar.BackgroundColor3=n<=votes and C.Go or C.Track
   end
  end
  self:styleCard(card)
  self:mount(card)
 end
 self:modeStatus()
 self.Root:SetAttribute("PreviewsReady",self:isReady())
 self:tick()
end
function View:tick()
 if not self.Root.Visible then return end
 local state=self.UI.State
 local seconds=math.max(0,math.ceil((state.EndsAt or 0)-workspace:GetServerTimeNow()))
 self.TimerPill.Visible=not state.SelectedMap
 local hurry=seconds<=5
 if self.Seconds~=seconds then
  self.Seconds=seconds
  self.Timer.Text=seconds.."s"
  if self.Hurry~=hurry then
   self.Hurry=hurry
   self.TimerPill.BackgroundColor3=hurry and C.Red or C.Sun
   Kit.voice(self.Timer,hurry and "Button" or "Number",24)
  end
 end
 local t=os.clock()-(self.OpenedAt or os.clock())
 self.Balloons.Rotation=Motion.Reduced()and 0 or 3*math.sin(t*1.7)
 for i,card in ipairs(self.Cards)do
  -- Pan the overscanned preview without invalidating three heavy 3D scenes
  -- every frame. Continuous camera changes can leave opaque-mesh previews blank.
  if not card.Preview.Visible then continue end
  card.Preview.Position=Motion.Reduced()and UDim2.fromScale(-.04,-.04)or UDim2.fromScale(-.04+math.sin(t*.18+i)*.012,-.04+math.sin(t*.14+i)*.006)
 end
end
-- Three pictures side by side, or stacked in portrait. Type keeps its size;
-- only the pictures give way on small screens.
function View:resize(size)
 size=size/(self.Root:GetAttribute("UIKitZoom") or 1)
 if size.X<128 or size.Y<160 then return end
 local view=Kit.screen(size)
 local portrait,compact=view.Portrait,view.Compact
 self.Compact=portrait or compact
 local margin=compact and 8 or 24
 local gap=view.Gap
 local w=math.floor(math.min(view.W-margin*2,portrait and 560 or 1120))
 local h=math.floor(math.min(view.H-margin*2,portrait and 960 or compact and 440 or 600))
 self.Layout.Position=rel(.5,.5)
 Kit.scale(self.Layout,view.Scale)
 local x,y,bw,bh=self.Sheet:layout(w,h,compact)
 local band,tall=self.Sheet.Band,self.Sheet.CloseSize
 Kit.place(self.TimerPill,w-4-view.Pad-72,4+(band-tall)*.5,72,tall)
 local foot=compact and 28 or 32
 local pill=compact and 160 or 192
 Kit.place(self.ModePill,x,y+bh-foot,pill,foot)
 self.Progress.TextSize=compact and 16 or 18
 self.Progress.Position,self.Progress.Size=px(x+pill+gap,y+bh-foot),px(bw-pill-gap,foot)
 local columns=portrait and 1 or 3
 local rows=3/columns
 local cw=math.floor((bw-gap*(columns-1))/columns)
 local ch=math.floor((bh-foot-gap*rows)/rows)
 -- A short wide card puts the picture on the left instead of on top.
 local side=portrait and ch<200
 local pad=compact and 8 or 12
 local bh2=compact and 44 or 48
 for i,card in ipairs(self.Cards) do
  local cx,cy=x+(portrait and 0 or (i-1)*(cw+gap)),y+(portrait and (i-1)*(ch+gap) or 0)
  Kit.place(card.Button,cx,cy,cw,ch)
  card.BasePosition=card.Button.Position
  local copy=pad+28+(compact and 4 or 8)+bh2+pad
  local pw=side and math.floor(cw*.44) or cw-edge*2
  local ph=side and ch-edge*2 or ch-copy-edge*2
  card.Window.Size=px(pw,ph)
  for _,part in {card.Window,card.Still,card.Dim,card.Reveal} do Kit.cap(part,side and "Left" or "Top") end
  card.Rule.Position=side and px(edge+pw,edge) or px(edge,edge+ph)
  card.Rule.Size=side and px(edge,ch-edge*2) or px(cw-edge*2,edge)
  card.Chosen.Position=px(edge+pw-8,edge+8)
  local left=side and pw+edge*2+pad or pad+edge
  local inner=cw-left-pad-edge
  local top=side and math.max(edge+pad,math.floor((ch-(28+20+4+12+12+bh2))*.5)) or edge*2+ph+pad
  card.Name.TextSize=compact and 20 or 24
  card.Name.Position,card.Name.Size=px(left,top),px(inner,28)
  if side then
   card.Count.Position,card.Count.Size=px(left,top+28),px(inner,20)
   card.BarsHolder.Position,card.BarsHolder.Size=px(left,top+52),px(inner,12)
   Kit.place(card.Play,left,top+76,inner,bh2)
  else
   local button=compact and 92 or 128
   local row=top+28+(compact and 4 or 8)
   card.Count.TextSize=compact and 14 or 16
   card.Count.Position,card.Count.Size=px(left,row+math.floor((bh2-36)*.5)),px(inner-button-pad,20)
   card.BarsHolder.Position,card.BarsHolder.Size=px(left,row+math.floor((bh2-36)*.5)+24),px(inner-button-pad,12)
   Kit.place(card.Play,left+inner-button,row,button,bh2)
  end
 end
end
return View
