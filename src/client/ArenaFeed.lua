-- Local lobby notifications and the seasonal sprint. The server supplies
-- checkpoint positions, elapsed time and all earned progression.
local Players=game:GetService("Players")
local Run=game:GetService("RunService")
local shared=game.ReplicatedStorage.DontDrop
local Progress=require(shared.Progression)
local Styles=require(shared.StyleConfig)
local Catalog=require(shared.CosmeticCatalog)
local Theme=require(script.Parent.UITheme)
local Sky=require(script.Parent.SkyTheme)
local make,px,rel,hex=Theme.make,UDim2.fromOffset,UDim2.fromScale,Color3.fromHex
local me=Players.LocalPlayer
local ice,gold,navy,mint,white=hex("8EEFFF"),hex("FFD472"),hex("0B1A35"),hex("66F5BE"),hex("F5FBFF")
local center=Vector2.new(.5,.5)
local Feed={}
Feed.__index=Feed
local function text(parent,key,value,pos,size,pt,color,alignment)
 local t=Theme.label(parent,key,value,pos,size,pt,color,true)
 t.TextXAlignment=alignment or Enum.TextXAlignment.Center
 t.TextScaled=true;make("UITextSizeConstraint",{MinTextSize=8,MaxTextSize=pt},t)
 return t
end
local function flake(parent,position,size,tint)
 local f=make("Frame",{Name="Crystal",AnchorPoint=center,Position=position,Size=px(size,size),BackgroundTransparency=1},parent)
 for i=1,6 do
  local ray=make("Frame",{Size=rel(1,1),Position=rel(.5,.5),AnchorPoint=center,Rotation=i*60,BackgroundTransparency=1},f)
  make("Frame",{Position=rel(.46,.046),Size=rel(.08,.46),BackgroundColor3=tint},ray)
  for _,s in {-1,1} do
   make("Frame",{Position=rel(.5+s*.078,.22),AnchorPoint=center,Size=rel(.066,.234),Rotation=s*47,BackgroundColor3=tint},ray)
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
 local room=size.X-(small and 244 or 490)
 local w=math.min(464,math.max(192,room))
 self.Banner.Size=px(w,small and 36 or 44)
 self.Banner.Position=UDim2.new(.5,0,0,small and 5 or 14)
end

function Feed:push(tag,message,color,live)
 if live and (self.UI.State.InMatch or self.UI.CourtActive) then return end
 local queue=self.Messages
 if #queue>=5 and live then return end
 table.insert(queue,{Tag=tag,Text=message,Color=color or mint,Live=live,At=os.clock()})
end
function Feed:announce(data)
 local mode=data.Mode or "Match"
 self:push(data.Finish and "FINAL" or "LIVE",mode.."   /   "..(data.Finish or data.Map or "First serve"),data.Finish and gold or ice,true)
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
   self.PanelStatus.Text=self.Title.Text.."   /   "..self.Sub.Text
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
  self.Tag.Text=item.Tag;self.Tag.BackgroundColor3=item.Color;self.Message.Text=item.Text
  self.Banner.Visible=true;self.Until=now+3.6
  self.Zoom.Scale=Theme.Motion.Reduced() and 1 or .88
  Theme.Motion.tween(self.Zoom,{Scale=1},.22,Enum.EasingStyle.Back)
  return
 end
end
function Feed:render()
 local ui=self.UI
 local content=ui.Content
 local best=me:GetAttribute("DDWinterBest")
 local hero=make("Frame",{Name="Race",Position=px(5,4),Size=UDim2.new(1,-14,.43,-3),BackgroundColor3=white},content)
 Sky.gradient(hero,hex("16638A"),navy,25);Theme.corner(hero,10)
 local bg=make("Frame",{Size=rel(1,1),BackgroundTransparency=1,ClipsDescendants=true},hero)
 local rand=Random.new(641)
 for i=1,37 do
  local size=rand:NextInteger(2,5)
  local spark=make("Frame",{AnchorPoint=center,Position=rel(rand:NextNumber(.02,.98),rand:NextNumber(.04,.86)),Size=px(size,size),Rotation=45,BackgroundColor3=ice,BackgroundTransparency=rand:NextNumber(.18,.85)},bg)
 end
 for k=0,2 do
  for i=0,6 do
   local y=rand:NextNumber(.88,.99)+k*.06
   local f=make("Frame",{BackgroundColor3=({hex("257E98"),hex("75D7E6"),hex("CFF3FF")})[k+1],Position=rel(i/6,y),Size=rel(.34,.48),AnchorPoint=Vector2.new(.5,0)},bg)
   Theme.corner(f).CornerRadius=UDim.new(.5,0)
  end
 end
 local emblem=make("Frame",{AnchorPoint=center,BackgroundTransparency=1,Size=rel(.21,.74),Position=rel(.155,.457)},hero)
 make("UIAspectRatioConstraint",{AspectRatio=1},emblem)
 local crystal=flake(emblem,rel(.5,.5),68,ice)
 crystal.Size=rel(1,1);crystal.Rotation=15
 text(hero,"Series","WINTER CUP",rel(.31,.1),rel(.63,.18),18,gold,Enum.TextXAlignment.Left)
 text(hero,"TitleLine","Snowflake sprint",rel(.31,.29),rel(.66,.32),33,white,Enum.TextXAlignment.Left)
 self.PanelStatus=text(hero,"Progress",best and "Best this visit   "..timer(best) or "5 checkpoints   /   5 min limit",rel(.31,.63),rel(.64,.18),17,mint,Enum.TextXAlignment.Left)
 text(content,"Instructions","Run through all five snowflakes in order to earn a gold snowflake beside your name for this visit.",rel(.023,.46),rel(.943,.24),19,navy).TextWrapped=true
 local action=Theme.button(content,"RaceAction",self.Target and "End run" or best and "Race again" or "Start sprint",UDim2.new(0,8,.722,0),UDim2.new(1,-24,.278,-7),white,function()
  local action=self.Target and "Stop" or "Start"
  ui:close()
  self.Remote:FireServer(action)
 end)
 Sky.pill(action,self.Target and "plain" or "green")
 content.CanvasSize=UDim2.new()
 if game:GetService("UserInputService").PreferredInput==Enum.PreferredInput.Gamepad then
  game:GetService("GuiService").SelectedObject=action
 end
end

function Feed.new(ui)
 local self=setmetatable({UI=ui,NextClock=0,Until=0,Messages={}},Feed)
 local career=ui.Career
 self.Reset=text(career.Daily,"Reset",resetClock(),px(14,187),px(216,21),15,ice,Enum.TextXAlignment.Left)
 local event=make("Frame",{Name="Seasonal",Size=px(244,62),BackgroundTransparency=1},career.Root)
 self.Event=event;self.EventScale=make("UIScale",{},event)
 local open=Theme.button(event,"WinterCup","",px(0,0),rel(1,1),white,function()ui:open("Winter Cup")end)
 Theme.corner(open,9);Theme.stroke(open,ice,1.5,.02);Sky.gradient(open,hex("106088"),hex("0D2141"),15)
 flake(open,rel(.113,.5),35,white)
 self.Title=text(open,"Race","Winter Cup",px(54,6),px(162,23),20,white,Enum.TextXAlignment.Left)
 self.Sub=text(open,"Subtitle","Snowflake sprint",px(54,31),px(162,20),15,ice,Enum.TextXAlignment.Left)
 text(open,"Open","›",rel(.884,0),rel(.1,.94),28,gold)
 local banner=make("Frame",{Name="ArenaNews",BackgroundColor3=navy,AnchorPoint=Vector2.new(.5,0),ZIndex=8,Visible=false},career.Root)
 self.Banner=banner;self.Zoom=make("UIScale",{},banner)
 Theme.corner(banner,8);Theme.stroke(banner,ice,1.3,.2)
 self.Tag=text(banner,"Category","",rel(.014,.135),rel(.243,.73),15,navy)
 self.Tag.BackgroundTransparency=0;Theme.corner(self.Tag,4)
 self.Message=text(banner,"Message","",rel(.27,.09),rel(.714,.82),18,white)
 local point=make("Part",{Name="WinterCheckpoint",Size=Vector3.one,Anchored=true,CanCollide=false,CanQuery=false,CanTouch=false,CastShadow=false,Transparency=1},workspace)
 local marker=make("BillboardGui",{Name="Beacon",Adornee=point,Size=px(96,83),Enabled=false,LightInfluence=0,AlwaysOnTop=false},point)
 self.Marker=marker
 local arrow=make("Frame",{Name="Bearing",Size=px(38,38),AnchorPoint=center,BackgroundColor3=navy,Visible=false},career.Root)
 Theme.corner(arrow,19);Theme.stroke(arrow,ice,2,0)
 for _,s in {-1,1} do
  local arm=make("Frame",{Name="Arrow",Position=px(20,19+s*5),Size=px(15,5),Rotation=-40*s,AnchorPoint=center,BackgroundColor3=ice},arrow)
  Theme.corner(arm,2)
 end
 self.Arrow=arrow
 local disc=make("Frame",{Name="Token",AnchorPoint=center,Position=rel(.5,.375),Size=px(54,54),BackgroundColor3=navy,BackgroundTransparency=.13},marker)
 Theme.corner(disc,28);Theme.stroke(disc,ice,2,.08)
 self.Ice=flake(disc,rel(.5,.5),43,ice)
 local hint=text(marker,"Destination","",rel(.01,.743),rel(.98,.25),15,white)
 Theme.Lettering.outline(hint,.125)
 -- Ground marker remains legible as the camera crosses above a token.
 local footprint=make("Part",{Name="Pickup",Size=Vector3.new(6.4,.04,6.4),Anchored=true,CanCollide=false,CanQuery=false,CanTouch=false,CastShadow=false,Transparency=1},point)
 local art=make("SurfaceGui",{Face=Enum.NormalId.Top,Enabled=false,LightInfluence=0,CanvasSize=Vector2.new(256,256),SizingMode=Enum.SurfaceGuiSizingMode.FixedSize},footprint)
 local ring=make("Frame",{BackgroundColor3=ice,BackgroundTransparency=.75,Position=rel(.04,.04),Size=rel(.92,.92)},art)
 Theme.corner(ring,125);Theme.stroke(ring,ice,8,0)
 flake(ring,rel(.5,.5),143,white)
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
