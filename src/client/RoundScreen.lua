-- The same overlay introduces both teams and reports the server's result.
-- Preparation runs behind the overlay. Give the player the camera back
-- before the serve, even if the round packet arrived late.
local Players=game:GetService("Players")
local Theme=require(script.Parent.UITheme)
local make=Theme.make
local scale,px,hex=UDim2.fromScale,UDim2.fromOffset,Color3.fromHex
local mid=Vector2.new(.5,.5)
local white,ink=hex("FFFFFF"),hex("0A1024")
local display=Font.fromName("Montserrat",Enum.FontWeight.Heavy,Enum.FontStyle.Italic)
local bold=Font.fromName("Montserrat",Enum.FontWeight.ExtraBold)
local colors={
 A={Edge=hex("75D6FF"),Deep=hex("020923"),Center=hex("102FA7"),Accent=hex("276BFF"),Name="BLUE"},
 B={Edge=hex("FFAB94"),Deep=hex("2C020C"),Center=hex("B51224"),Accent=hex("FF3543"),Name="RED"},
}
local View={}
View.__index=View

local function box(parent,name,x,y,w,h,color)
 return make("Frame",{Name=name,AnchorPoint=mid,Position=scale(x,y),Size=scale(w,h),
  BackgroundColor3=color or white,BackgroundTransparency=color and 0 or 1},parent)
end
local function gradient(node,c1,c2,angle)
 return make("UIGradient",{Color=ColorSequence.new(c1,c2),Rotation=angle or 0},node)
end
local function label(parent,name,value,x,y,w,h,color,font)
 return make("TextLabel",{Name=name,Text=value,Position=scale(x,y),Size=scale(w,h),
  AnchorPoint=mid,BackgroundTransparency=1,TextScaled=true,TextColor3=color or white,
  FontFace=font or display,TextWrapped=false},parent)
end
local function circle(node)
 make("UICorner",{CornerRadius=UDim.new(.5,0)},node)
end

-- Players with missing or moderated photos, Studio guests and bots always
-- have a readable face. A ready Roblox headshot covers the fallback.
local function portrait(parent,entry,team)
 local rim=box(parent,"Portrait",.5,.5,1,1,white)
 circle(rim)
 local inside=box(rim,"Backdrop",.5,.5,.93,.93,white)
 circle(inside)
 gradient(inside,team.Edge,team.Accent,72)
 local face=box(inside,"Face",.5,.5,.65,.71,entry.IsBot and hex("DEECFF") or hex("FFCD8C"))
 make("UICorner",{CornerRadius=UDim.new(.32,0)},face)
 for _,pos in {.31,.69} do
  circle(box(face,"Eye",pos,.4,.1,.19,ink))
 end
 circle(box(face,"Smile",.5,.69,.43,.14,ink))
 circle(box(face,"Lip",.5,.635,.5,.13,face.BackgroundColor3))
 if entry.IsBot then
  local visor=box(face,"Visor",.5,.42,.91,.35,ink)
  circle(visor)
  for _,pos in {.31,.69} do circle(box(visor,"LED",pos,.5,.115,.54,team.Edge))end
 end
 if entry.Id>0 and not entry.IsBot then
  local img=make("ImageLabel",{Name="Headshot",BackgroundTransparency=1,Size=scale(1,1),Image="",
   ScaleType=Enum.ScaleType.Fit},inside)
  circle(img)
  task.spawn(function()
   for i=1,3 do
    if not img.Parent then return end
    local ok,url,ready=pcall(Players.GetUserThumbnailAsync,Players,entry.Id,Enum.ThumbnailType.HeadShot,Enum.ThumbnailSize.Size420x420)
    if ok and ready and img.Parent then
     -- The real avatar may have transparent edges, so remove the
     -- fallback as soon as a thumbnail is ready.
     face.Visible=false
     img.Image=url
     pcall(function() game:GetService("ContentProvider"):PreloadAsync({img}) end)
     if img.Parent and not img.IsLoaded then face.Visible=true;img.Visible=false end
     return
    end
    task.wait(.38)
   end
  end)
 end
 return rim
end

local function teamPanel(parent,key,tiles)
 local team=colors[key]
 local left=key=="A"
 local panel=box(parent,team.Name,left and .25 or .75,.5,.5,1,white)
 gradient(panel,team.Deep,team.Center,left and 0 or 180)
 local sheen=box(panel,"Shade",.5,.5,1,1,ink)
 make("UIGradient",{Rotation=85,Transparency=NumberSequence.new({
  NumberSequenceKeypoint.new(0,.48), NumberSequenceKeypoint.new(.5,1),NumberSequenceKeypoint.new(1,.4)
 })},sheen)
 local edge=box(panel,"Light",left and .967 or .033,.5,.066,1,team.Accent)
 make("UIGradient",{Rotation=left and 0 or 180,Transparency=NumberSequence.new({
  NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(.82,.73),NumberSequenceKeypoint.new(1,.06)
 })},edge)
 local random=Random.new(left and 33 or 56)
 for i=1,22 do
  local size=random:NextNumber(.006,.048)
  -- Leave room for the square and its path on both sides of the divider.
  local x,y=random:NextNumber(.045,.955),random:NextNumber(.05,.95)
  local tile=box(panel,"Tile",x,y,size,size,team.Accent)
  make("UIAspectRatioConstraint",{AspectRatio=1},tile)
  make("UICorner",{CornerRadius=UDim.new(.12,0)},tile)
  tile.BackgroundTransparency=random:NextNumber(.48,.94)
  table.insert(tiles,{Node=tile,X=x,Y=y,Phase=2*math.pi*x,Speed=1.2-11*size})
 end
 local score=label(panel,"Score","0",.5,.5,.34,.35)
 score.TextScaled=false;score.TextSize=96
 make("UIScale",{Name="DisplayScale"},score)
 local side=label(panel,"Team",team.Name,.5,.5,.34,.033,team.Edge,bold)
 local roster=box(panel,"Roster",.5,.5,.53,.47)
 return {Root=panel,Score=score,Side=side,Roster=roster,Faces={},Names={}}
end

function View.new(gui)
 local layer=make("ScreenGui",{Name="DontDropRounds",ResetOnSpawn=false,ScreenInsets=Enum.ScreenInsets.None,
  DisplayOrder=gui.DisplayOrder+5,ZIndexBehavior=Enum.ZIndexBehavior.Sibling,Enabled=false},gui.Parent)
 local self=setmetatable({Layer=layer,History={},Tweens={},Tiles={}},View)
 local panel=box(layer,"Scoreboard",.5,.5,1,1,ink)
 panel.Active=true
 self.Panel=panel
 self.A=teamPanel(panel,"A",self.Tiles)
 self.B=teamPanel(panel,"B",self.Tiles)
 local divider=box(panel,"Divide",.5,.5,0,1,white)
 divider.Size=UDim2.new(0,3,1,0)
 self.Mode=label(panel,"Mode","BEST OF 3",.5,.066,.5,.031,white,bold)
 local modeBg=box(panel,"ModePlate",.5,.068,.32,.063,ink)
 circle(modeBg)
 self.Mode.Parent=modeBg
 self.Mode.Position=scale(.5,.5);self.Mode.Size=scale(.87,.55)
 local band=box(panel,"Band",.5,.205,1,.16,white)
 self.Band=band
 self.Title=label(band,"Title","",.5,.5,.89,.67,ink)
 local notice=box(panel,"Notice",.5,.344,.58,.08,ink)
 circle(notice)
 self.Notice=notice
 self.Message=label(notice,"Text","",.5,.5,.88,.55)
 self.HistoryBar=box(panel,"Rounds",.5,.909,.55,.072)
 panel:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
  if layer.Enabled then self:layout()end
 end)
 return self
end

local function setRoster(view,key,members)
 local group=view[key]
 local rows=group.Roster
 rows:ClearAllChildren()
 group.Faces={};group.Names={}
 local side=colors[key]
 for i,entry in ipairs(members)do
  local rim=portrait(rows,entry,side)
  rim.Name="Player"..i
  local name=label(rows,"Name"..i,entry.Name,.5,.5,1,.13,white,bold)
  group.Faces[i]=rim;group.Names[i]=name
 end
end

function View:layout()
 local size=self.Panel.AbsoluteSize
 local w,h=size.X,size.Y
 if w<1 or h<1 then return end
 local vertical=w<h*1.07
 local width=math.min(w*.82,math.max(256,h*.82))
 self.Notice.Size=px(width,math.clamp(math.floor(h*.084),30,76))
 self.Mode.Parent.Size=px(math.min(w*.58,math.max(175,h*.4)),math.clamp(h*.059,22,56))
 self.Band.Size=scale(1,vertical and .134 or .16)
 self.HistoryBar.Size=px(math.min(w*.92,math.max(330,h*.76)),math.clamp(h*.06,25,54))
 for _,key in {"A","B"} do
  local side=self[key]
  local left=key=="A"
  local count=#side.Faces
  local one=count==1
  local x=vertical and .5 or (left and .77 or .23)
  side.Score.Position=scale(x,vertical and .475 or .605)
  local height=vertical and .15 or .335
  local zoom=math.min(height*h/98,w*(vertical and .57 or .35)/185)
  side.Zoom=zoom
  side.Score.DisplayScale.Scale=zoom
  side.Score.Size=scale((vertical and .57 or .35)/zoom,height/zoom)
  side.Side.Position=scale(x,vertical and .554 or .779)
  side.Side.Size=scale(vertical and .82 or .35,vertical and .025 or .037)
  local roster=side.Roster
  roster.Position=scale(vertical and .5 or (left and .336 or .664),vertical and .722 or .619)
  local rw=math.floor(w*(vertical and .43 or .245))
  local rh=math.floor(h*(vertical and .27 or .415))
  roster.Size=px(rw,rh)
  if one then
   local d=math.floor(math.min(rw*.83,rh*.76))
   local face,name=side.Faces[1],side.Names[1]
   face.Position=scale(.5,.39);face.Size=px(d,d)
   name.Position=scale(.5,.894);name.Size=scale(1,.162)
  elseif count>1 then
   local step=math.min(rh/count,rh*.39)
   local d=math.floor(math.min(step*.83,rw*.285))
   for i,face in ipairs(side.Faces)do
    local y=math.floor(rh*.5+(i-(count+1)*.5)*step)
    face.Position=px(left and d*.5 or rw-d*.5,y);face.Size=px(d,d)
    local name=side.Names[i]
    name.TextXAlignment=left and Enum.TextXAlignment.Left or Enum.TextXAlignment.Right
    name.Position=px(math.floor(rw*.5+(left and 1 or -1)*(d+6)*.5),y)
    name.Size=px(rw-d-6,math.floor(math.min(step*.54,h*.049)))
   end
  end
 end
end

local function sideName(side,group)
 return #group==1 and group[1].Name or ("Team "..(side=="A" and "Blue" or "Red"))
end

function View:history(last,solo)
 self.HistoryBar:ClearAllChildren()
 if last and not last.Draw then
  self.History[last.Number]=last
 end
 for i=1,3 do
  local result=self.History[i]
  local side=result and result.WinnerSide
  local color=side and colors[side].Accent or ink
  local chip=box(self.HistoryBar,"Round"..i,(i-.5)/3,.5,.314,1,color)
  circle(chip)
  local caption="R"..i.."   —"
  if result then
   caption="R"..i.."   "..(solo and ((result.Entries[1] and result.Entries[1].Hits or 0).." HITS")
    or side and colors[side].Name or result.WinnerName)
  else
   chip.BackgroundTransparency=.18
  end
  label(chip,"Result",caption,.5,.5,.83,.51,result and white or hex("C1CBDA"),bold)
 end
end

function View:enter(node,at,from,duration,style)
 if Theme.Motion.Reduced() then node.Position=at;return end
 node.Position=from
 table.insert(self.Tweens,Theme.Motion.tween(node,{Position=at},duration,style))
end

function View:headline(title,message)
 self.Title.Text=title
 self.Message.Text=message
 local finish=scale(.5,.5)
 self:enter(self.Title,finish,scale(.5,.68),.27,Enum.EasingStyle.Back)
 self:enter(self.Notice,scale(.5,.344),scale(.5,.368),.32,Enum.EasingStyle.Cubic)
end

-- Smaller squares drift a little faster. Use the scoreboard clock so the
-- motion continues through title changes without starting any extra loops.
function View:drift(stamp)
 if Theme.Motion.Reduced() then return end
 for _,tile in self.Tiles do
  local angle=stamp*tile.Speed+tile.Phase
  tile.Node.Position=scale(tile.X+.016*math.sin(angle),tile.Y+.022*math.cos(angle))
 end
end

function View:hide()
 self.Layer.Enabled=false
 for _,tween in self.Tweens do tween:Cancel() end
 table.clear(self.Tweens)
 self.Pulse=nil
 self.NextTitle=nil
 self.Until=nil
end

function View:update(state)
 if self.Match~=state.MatchId then
  self:hide()
  self.Match=state.MatchId
  self.History={}
  self.Key=nil
 end
 if state.FFA then self:hide();return end
 local final=state.Phase=="Results"
 if not final and state.Phase~="Preparation" then self:hide();return end
 local last=state.LastRound
 local key=state.Phase.."/"..tostring(state.RoundId)
 if self.Key==key or not state.MatchId then return end
 local now=workspace:GetServerTimeNow()
 local remaining=state.EndsAt or now
 local timeout=final and math.min(now+2.8,remaining-1) or remaining-1.35
 if timeout<=now then self:hide();return end
 local rows=last and last.Entries or state.Entries
 if not rows or #rows==0 then return end
 self.Key=key
 self:hide()
 local teams=(state.PadMode or 0)>0
 local solo=state.Practice
 local a,b={},{}
 local scoreA,scoreB=state.ScoreA or 0,state.ScoreB or 0
 local best=0
 for _,row in ipairs(rows)do
  if row.Side=="A" or (not teams and not row.IsBot) then
   table.insert(a,row)
   if not teams then scoreA=solo and row.Hits or row.Wins end
  else
   table.insert(b,row)
   if not teams then scoreB=math.max(scoreB,row.Wins or 0)end
  end
  best=math.max(best,row.Wins or 0)
 end
 setRoster(self,"A",a)
 setRoster(self,"B",b)
 self.A.Score.Text=tostring(scoreA or 0)
 self.B.Score.Text=tostring(solo and state.RoundNumber or scoreB)
 self.A.Side.Text=teams and "BLUE" or solo and "HITS" or "YOU"
 self.B.Side.Text=teams and "RED" or solo and "ROUND" or "TOP BOT"
 if solo then
  local pane=self.B.Roster
  local emblem=make("ImageLabel",{Name="Balloons",AnchorPoint=mid,Position=scale(.5,.39),Size=scale(.8,.72),
   BackgroundTransparency=1,ScaleType=Enum.ScaleType.Fit},pane)
  require(script.Parent.VisualAssetLoader).apply(emblem,"ImageContent","MapEmblem")
  label(pane,"Practice","Solo practice",.5,.89,1,.16,white,bold)
 end
 self.Mode.Text=teams and (state.PadMode.."V"..state.PadMode.."    /    BEST OF 3") or (solo and "SOLO PRACTICE" or "BOT PRACTICE")
 self:history(last,solo)
 self:drift(now)
 self.Layer.Enabled=true
 self:layout()
 self.Until=timeout
 local nextTitle="ROUND "..state.RoundNumber
 local nextInfo=solo and "GET READY" or "FIRST TO TWO WINS"
 if last and last.Draw then
  nextInfo="TIED ROUND   /   REPLAY"
 elseif teams and scoreA+scoreB>0 then
  nextInfo=scoreA==scoreB and "DECIDING ROUND" or ("MATCH POINT   /   "..(scoreA>scoreB and "BLUE" or "RED"))
 elseif state.Training and best==1 then nextInfo="MATCH POINT" end

 if final and state.Forfeit then
  local winning=state.MatchWinnerSide
  local name=winning and sideName(winning,winning=="A" and a or b)
  self:headline("MATCH COMPLETE",name and (name.." wins by forfeit") or "MATCH ENDED")
 elseif last then
  local message
  if solo then
   message="PRACTICE   /   "..(scoreA or 0).." HITS"
  elseif last.Draw then
   message="ROUND TIED"
  elseif final and (teams or best>=2) then
   message=last.WinnerName.." wins the match!"
  else
   message=last.WinnerName.." wins the round!"
  end
  self:headline("ROUND "..last.Number.." COMPLETE",message)
  -- The score cinematic uses 2.5s of the five-second round break.
  if not final and timeout-now>.97 then
   self.NextTitle={At=now+math.min(2,(timeout-now)*.57),Title=nextTitle,Info=nextInfo}
  end
 else
  self:headline(nextTitle,nextInfo)
 end
 for _,team in {self.A,self.B} do
  local pos=scale(team==self.A and .25 or .75,.5)
  self:enter(team.Root,pos,pos+scale(team==self.A and -.055 or .055,0),.26,Enum.EasingStyle.Cubic)
 end
 self:enter(self.HistoryBar,scale(.5,.909),scale(.5,.945),.34,Enum.EasingStyle.Back)
 if last and last.WinnerSide and not state.Forfeit and not Theme.Motion.Reduced() then
  self.Pulse={Side=self[last.WinnerSide],Start=now+.14}
 end
end

function View:tick(stamp)
 if not self.Until then return end
 if stamp>=self.Until then self:hide();return end
 self:drift(stamp)
 -- A single beat as the panels settle. Use the latest layout scale even
 -- if the player turns their phone while the score is moving.
 local pulse=self.Pulse
 if pulse and stamp>=pulse.Start and pulse.Side.Zoom then
  local t=Theme.Motion.Reduced() and 1 or math.min(1,(stamp-pulse.Start)/.42)
  pulse.Side.Score.DisplayScale.Scale=pulse.Side.Zoom*(1+.14*math.sin(math.pi*t)^2)
  if t>=1 then self.Pulse=nil end
 end
 local nextTitle=self.NextTitle
 if nextTitle and stamp>=nextTitle.At then
  self.NextTitle=nil
  self:headline(nextTitle.Title,nextTitle.Info)
 end
end
return View
