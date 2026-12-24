-- Local lobby notifications and the seasonal sprint. The server supplies
-- checkpoint positions, elapsed time and all earned progression.
local Players=game:GetService("Players")
local Run=game:GetService("RunService")
local shared=game.ReplicatedStorage.DontDrop
local Progress=require(shared.Progression)
local Styles=require(shared.StyleConfig)
local Catalog=require(shared.CosmeticCatalog)
local Theme=require(script.Parent.UITheme)
local Kit=require(script.Parent.UIKit)
local make,px,rel=Theme.make,UDim2.fromOffset,UDim2.fromScale
local C=Kit.Colors
local me=Players.LocalPlayer
local ice,gold,mint=C.Sky,C.Sun,C.Go
local checkpoints=5
local center=Vector2.new(.5,.5)
local Feed={}
Feed.__index=Feed
-- A six-armed flake. With an ink edge it reads on any colour.
local function flake(parent,position,size,tint,edge)
 local f=make("Frame",{Name="Crystal",AnchorPoint=center,Position=position,Size=px(size,size),BackgroundTransparency=1},parent)
 for pass=edge and 1 or 2,2 do
  local grow=pass==1 and edge*2 or 0
  local color=pass==1 and C.Ink or tint
  for i=1,6 do
   local ray=make("Frame",{Name="Ray",Size=rel(1,1),Position=rel(.5,.5),AnchorPoint=center,Rotation=i*60,BackgroundTransparency=1,ZIndex=pass},f)
   make("Frame",{Name="Arm",AnchorPoint=center,Position=rel(.5,.28),Size=UDim2.new(.09,grow,.46,grow),BackgroundColor3=color},ray)
   for _,s in {-1,1} do
    make("Frame",{Name="Tip",Position=rel(.5+s*.078,.22),AnchorPoint=center,Size=UDim2.new(.075,grow,.234,grow),Rotation=s*47,BackgroundColor3=color},ray)
   end
  end
 end
 return f
end
local function resetClock()
 local left=86400-math.floor(workspace:GetServerTimeNow())%86400
 return string.format("Resets in %02d:%02d:%02d",math.floor(left/3600),math.floor(left/60)%60,left%60)
end
local function timer(t)
 return string.format("%d:%04.1f",math.floor(t/60),math.floor(t%60*10)/10)
end

function Feed:resize(size)
 local small=size.Y<515 or size.X<600
 local card=self.UI.Career
 local factor=card.DailyScale.Scale
 local anchor=card.DailyAnchor
 local y=anchor.Position.Y.Scale*size.Y+anchor.Position.Y.Offset
 local bottom=y+anchor.Size.Y.Offset*factor*.5
 self.Event.Position=px(anchor.Position.X.Offset,bottom+(small and 7 or 12))
 self.Event.Size=px(244,small and 48 or 62)
 self.EventScale.Scale=factor
 self.Title.Position=px(54,small and 1 or 6)
 self.Sub.Position=px(54,small and 24 or 31)
 -- Stay between the lock on the left and the coins on the right.
 local w=math.min(464,math.max(192,size.X-(small and 340 or 490)))
 self.Banner.Size=px(w,small and 40 or 48)
 self.Banner.Position=UDim2.new(.5,0,0,small and 5 or 14)
 self.Message.TextSize=w<440 and 14 or 16
end

function Feed:push(tag,message,color,live)
 if live and (self.UI.State.InMatch or self.UI.CourtActive) then return end
 local queue=self.Messages
 if #queue>=5 and live then return end
 table.insert(queue,{Tag=tag,Text=message,Color=color or mint,Live=live,At=os.clock()})
end
function Feed:announce(data)
 local mode=data.Mode or "Match"
 self:push(data.Finish and "FINAL" or "LIVE",mode.."  ·  "..(data.Finish or data.Map or "First serve"),data.Finish and gold or ice,true)
end
function Feed:profile(old,new)
 if not (old and old.ProfileLoaded and new.ProfileLoaded) then return end
 local function check(quests,key)
  for _,t in quests do
   if ((old[key] or {})[t.Id] or 0)<t.Goal and ((new[key] or {})[t.Id] or 0)>=t.Goal then
    self:push("COMPLETE",t.Name.."   ·   +"..t.Coins.." coins to claim",mint)
   end
  end
 end
 check(Progress.Tasks,"Daily")
 check(Styles.Quests,"HardQuests")
 if (new.Level or 1)>(old.Level or 1) then self:push("LEVEL UP","Level "..new.Level.." rewards ready",gold)end
 for key,lookup in {Cosmetics=Catalog.ById,ScoreEffects=Catalog.ScoreById} do
  for id,owned in new[key] or {} do
   if owned and not (old[key] or {})[id] and lookup[id] then
    self:push("UNLOCKED",lookup[id].Name,gold)
   end
  end
 end
end
function Feed:step(dt)
 local now=os.clock()
 local ui=self.UI
 if now>=self.NextClock then
  self.NextClock=now+.25
  local t=resetClock()
  if t~=self.Reset.Text then self.Reset.Text=t end
  local label=ui.Panel=="Quests" and ui.Content:FindFirstChild("Schedule",true)
  if label and label.Text~=t then label.Text=t end
 end
 local idle=ui.Career.Root.Visible
 if self.Target then
  local time=math.max(0,workspace:GetServerTimeNow()-self.Start)
  self.Sub.Text=timer(time).."   ·   "..self.Place
  local camera=workspace.CurrentCamera
  local screen=camera.ViewportSize
  local v=camera:WorldToViewportPoint(self.Marker.Parent.Position)
  local inView=v.Z>0 and v.X>54 and v.X<screen.X-54 and v.Y>69 and v.Y<screen.Y-65
  self.Marker.Enabled=idle and inView
  self.Arrow.Visible=idle and not inView
  if self.Arrow.Visible then
   local localTarget=camera.CFrame:PointToObjectSpace(self.Marker.Parent.Position)
   local angle=math.atan2(localTarget.Z,localTarget.X)
   self.Arrow.Position=rel(.5+.221*math.cos(angle),.414+.17*math.sin(angle))
   self.Arrow.Rotation=math.deg(angle)
  end
  if idle and not Theme.Motion.Reduced() then
   self.Ice.Rotation=now*24%360
   self.Marker.StudsOffsetWorldSpace=Vector3.new(0,1+.29*math.sin(now*3),0)
  end
  if ui.Panel=="Winter Cup" and self.PanelStatus then
   self.PanelStatus.Text=self.Title.Text.."   ·   "..self.Sub.Text
   self:paintSteps()
  end
 end
 if not idle then
  if self.Banner.Visible then self.Banner.Visible=false end
  return
 end
 if now<self.Until then return end
 if self.Banner.Visible then self.Banner.Visible=false end
 while #self.Messages>0 do
  local item=table.remove(self.Messages,1)
  if item.Live and now-item.At>12 then continue end
  self.Tag.Text=item.Tag;self.TagPill.BackgroundColor3=item.Color;self.Message.Text=item.Text
  self.Banner.Visible=true;self.Until=now+3.6
  self.Zoom.Scale=Theme.Motion.Reduced() and 1 or .88
  Theme.Motion.tween(self.Zoom,{Scale=1},.22,Enum.EasingStyle.Back)
  return
 end
end
-- Five flakes: green once collected, yellow for the next one.
function Feed:paintSteps()
 if self.Painted==(self.Target or 0) then return end
 self.Painted=self.Target or 0
 for i,step in self.Steps do
  step.BackgroundColor3=self.Target and (i<self.Target and mint or i==self.Target and gold) or C.Paper
 end
end
function Feed:render()
 local ui=self.UI
 local content=ui.Content
 local best=me:GetAttribute("DDWinterBest")
 local compact=ui.Compact
 local go,copy,gap=compact and 56 or 72,44,compact and 8 or 12
 local hero=Kit.card(content,"Race",{Position=px(4,4),Size=UDim2.new(1,-8,1,-8-go-copy-gap*2),BackgroundColor3=C.Sky})
 local art=Kit.clear(hero,"Scene",{Position=px(3,3),Size=UDim2.new(1,-6,1,-6),ClipsDescendants=true})
 Kit.cap(art,"All")
 Kit.pattern(art,{Balloons=false})
 local block=Kit.clear(hero,"Copy",{AnchorPoint=Vector2.new(0,.5),Position=rel(0,.5),Size=UDim2.new(1,0,0,106)})
 local crystal=flake(block,UDim2.new(0,72,.5,0),88,C.Paper,2)
 crystal.Rotation=15
 Kit.text(block,"TitleLine","SNOWFLAKE SPRINT","Title",{Position=px(136,0),Size=UDim2.new(1,-148,0,34)})
 self.PanelStatus=Kit.text(block,"Progress",best and "Best this visit   "..timer(best) or "5 checkpoints   ·   5 min limit","Strong",
  {Position=px(136,36),Size=UDim2.new(1,-148,0,22),TextTruncate=Enum.TextTruncate.AtEnd})
 local track=Kit.clear(block,"Steps",{Position=px(136,68),Size=px(264,36)})
 local rail=Kit.box(track,"Rail",{AnchorPoint=center,Position=rel(.5,.5),Size=UDim2.new(1,-24,0,4),BackgroundColor3=C.Ink,ZIndex=1})
 Theme.corner(rail,2)
 self.Steps,self.Painted={},nil
 for i=1,checkpoints do
  local step=Kit.box(track,"Step"..i,{Position=px((i-1)*57,0),Size=px(36,36),ZIndex=2})
  Theme.corner(step,18)
  Kit.outline(step)
  flake(step,rel(.5,.5),22,C.Ink)
  self.Steps[i]=step
 end
 self:paintSteps()
 Kit.text(content,"Instructions","Run through all five snowflakes in order to earn a gold snowflake beside your name for this visit.","Body",
  {AnchorPoint=Vector2.new(0,1),Position=UDim2.new(0,8,1,-4-go-gap),Size=UDim2.new(1,-16,0,copy),TextWrapped=true,
  TextXAlignment=Enum.TextXAlignment.Center})
 local action=Kit.button(content,"RaceAction",self.Target and "END RUN" or best and "RACE AGAIN" or "START SPRINT",
  self.Target and "danger" or "primary",{TextSize=compact and 24 or 28},function()
  local action=self.Target and "Stop" or "Start"
  ui:close()
  self.Remote:FireServer(action)
 end)
 action.AnchorPoint=center
 action.Position,action.Size=UDim2.new(.5,0,1,-4-go*.5),UDim2.new(1,-8,0,go)
 content.CanvasSize=UDim2.new()
 if game:GetService("UserInputService").PreferredInput==Enum.PreferredInput.Gamepad then
  game:GetService("GuiService").SelectedObject=action
 end
end

function Feed.new(ui)
 local self=setmetatable({UI=ui,NextClock=0,Until=0,Messages={}},Feed)
 local career=ui.Career
 self.Reset=Kit.text(career.Daily,"Reset",resetClock(),"Small")
 local event=make("Frame",{Name="Seasonal",Size=px(244,62),BackgroundTransparency=1},career.Root)
 self.Event=event;self.EventScale=make("UIScale",{},event)
 -- ArcadeNavigation places this card with the rest of the lobby column.
 local open=Kit.card(event,"WinterCup",{Size=rel(1,1)},true)
 open.Activated:Connect(function()ui:open("Winter Cup")end)
 flake(open,rel(.113,.5),35,ice)
 self.Title=Kit.text(open,"Race","Winter Cup","Heading")
 self.Sub=Kit.text(open,"Subtitle","Snowflake sprint","Small")
 local banner=Kit.card(career.Root,"ArenaNews",{AnchorPoint=Vector2.new(.5,0),ZIndex=8,Visible=false})
 self.Banner=banner;self.Zoom=make("UIScale",{},banner)
 local tag,tagText=Kit.pill(banner,"Category","",gold,{AnchorPoint=Vector2.new(0,.5),Position=UDim2.new(0,8,.5,0),Size=px(96,26)})
 Theme.corner(tag,13)
 self.TagPill,self.Tag=tag,tagText
 self.Message=Kit.text(banner,"Message","","Number",{TextSize=16,TextXAlignment=Enum.TextXAlignment.Center,
  TextTruncate=Enum.TextTruncate.AtEnd,Position=px(112,0),Size=UDim2.new(1,-124,1,0)})
 local point=make("Part",{Name="WinterCheckpoint",Size=Vector3.one,Anchored=true,CanCollide=false,CanQuery=false,CanTouch=false,CastShadow=false,Transparency=1},workspace)
 local marker=make("BillboardGui",{Name="Beacon",Adornee=point,Size=px(152,88),Enabled=false,LightInfluence=0,AlwaysOnTop=false},point)
 self.Marker=marker
 local arrow=Kit.box(career.Root,"Bearing",{Size=px(48,48),AnchorPoint=center,BackgroundColor3=ice,Visible=false})
 Theme.corner(arrow,24)
 Kit.outline(arrow)
 Kit.mark(arrow,"Chevron",26)
 self.Arrow=arrow
 local disc=Kit.box(marker,"Token",{AnchorPoint=center,Position=rel(.5,.36),Size=px(56,56),BackgroundColor3=ice})
 Theme.corner(disc,28)
 Kit.outline(disc)
 self.Ice=flake(disc,rel(.5,.5),40,C.Paper,1)
 local hint=Kit.text(marker,"Destination","","Heading",{TextSize=16,TextXAlignment=Enum.TextXAlignment.Center,
  Position=px(0,64),Size=UDim2.new(1,0,0,22)})
 -- Ground marker remains legible as the camera crosses above a token.
 local footprint=make("Part",{Name="Pickup",Size=Vector3.new(6.4,.04,6.4),Anchored=true,CanCollide=false,CanQuery=false,CanTouch=false,CastShadow=false,Transparency=1},point)
 local art=make("SurfaceGui",{Face=Enum.NormalId.Top,Enabled=false,LightInfluence=0,CanvasSize=Vector2.new(256,256),SizingMode=Enum.SurfaceGuiSizingMode.FixedSize},footprint)
 local ring=make("Frame",{BackgroundColor3=ice,BackgroundTransparency=.5,Position=rel(.04,.04),Size=rel(.92,.92)},art)
 Theme.corner(ring,118);Kit.outline(ring,8)
 flake(ring,rel(.5,.5),143,C.Paper,4)
 local function standby()
  self.Target=nil;art.Enabled=false;marker.Enabled=false;arrow.Visible=false;self.Title.Text="Winter Cup"
  local best=me:GetAttribute("DDWinterBest")
  self.Sub.Text=best and "Best   "..timer(best) or "Snowflake sprint"
 end
 standby()
 me:GetAttributeChangedSignal("DDWinterBest"):Connect(function()if not self.Target then standby()end end)
 self.Remote=shared:WaitForChild("WinterCircuit")
 self.Remote.OnClientEvent:Connect(function(kind,index,total,start,pos,place)
  if kind=="Target" then
   self.Target=index;self.Start=start;self.Place=place;point.Position=pos
   footprint.Position=Vector3.new(pos.X,.17,pos.Z);art.Enabled=true
   hint.Text=place;self.Title.Text="Snowflake "..index.." / "..total
  else
   standby()
   if ui.Panel=="Winter Cup" then ui:close() end
   if kind=="Finish" then
    self:push("FINISH",timer(index).."   ·   "..(total and (index<total and "New best!" or "Sprint complete") or "Gold snowflake earned"),gold)
   elseif index and not ui.State.InMatch then self:push("SPRINT",index,ice,true)end
  end
 end)
 local elapsed=0
 local tick=Run.Heartbeat:Connect(function(dt)
  elapsed+=dt
  if elapsed>=.05 then self:step(elapsed);elapsed=0 end
 end)
 ui.Gui.Destroying:Once(function()tick:Disconnect();point:Destroy()end)
 return self
end
return Feed
