-- The same overlay introduces both teams and reports the server's result.
-- Preparation runs behind the overlay. Give the player the camera back
-- before the serve, even if the round packet arrived late.
local Players=game:GetService("Players")
local Theme=require(script.Parent.UITheme)
local Kit=require(script.Parent.UIKit)
local make=Theme.make
local scale,px,hex=UDim2.fromScale,UDim2.fromOffset,Color3.fromHex
local mid=Vector2.new(.5,.5)
local C=Kit.Colors
local center=Enum.TextXAlignment.Center
local colors={
 A={Face=C.TeamBlue,Light=C.TeamBlue:Lerp(C.Paper,.35),Name="BLUE"},
 B={Face=C.TeamRed,Light=C.TeamRed:Lerp(C.Paper,.35),Name="RED"},
}
local View={}
View.__index=View

local function box(parent,name,x,y,w,h,color)
 return make("Frame",{Name=name,AnchorPoint=mid,Position=scale(x,y),Size=scale(w,h),
  BackgroundColor3=color or C.Paper,BackgroundTransparency=color and 0 or 1},parent)
end
local function label(parent,name,value,voice,size,x,y,w,h)
 return Kit.text(parent,name,value,voice,{TextSize=size,AnchorPoint=mid,Position=scale(x,y),Size=scale(w,h),
  TextXAlignment=center,TextTruncate=Enum.TextTruncate.AtEnd})
end
-- Names come from players, so a pill may shrink its words, but never below 14.
local function shrink(node,size)
 node.TextScaled=true
 local limit=node:FindFirstChildOfClass("UITextSizeConstraint") or make("UITextSizeConstraint",{MinTextSize=14},node)
 limit.MaxTextSize=size
end
local function circle(node)
 make("UICorner",{CornerRadius=UDim.new(.5,0)},node)
end
local function plate(parent,name,color,x,y)
 local node=box(parent,name,x,y,0,0,color)
 Kit.corner(node)
 Kit.outline(node)
 return node
end

-- Players with missing or moderated photos, Studio guests and bots always
-- have a readable face. A ready Roblox headshot covers the fallback.
local function portrait(parent,entry,team)
 local rim=box(parent,"Portrait",.5,.5,1,1,C.Paper)
 circle(rim)
 Kit.outline(rim)
 local inside=box(rim,"Backdrop",.5,.5,.86,.86,team.Light)
 circle(inside)
 local face=box(inside,"Face",.5,.5,.65,.71,entry.IsBot and C.Mist or hex("FFCD8C"))
 make("UICorner",{CornerRadius=UDim.new(.32,0)},face)
 for _,pos in {.31,.69} do
  circle(box(face,"Eye",pos,.4,.1,.19,C.Ink))
 end
 circle(box(face,"Smile",.5,.69,.43,.14,C.Ink))
 circle(box(face,"Lip",.5,.635,.5,.13,face.BackgroundColor3))
 if entry.IsBot then
  local visor=box(face,"Visor",.5,.42,.91,.35,C.Ink)
  circle(visor)
  for _,pos in {.31,.69} do circle(box(visor,"LED",pos,.5,.115,.54,C.Sun))end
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

local function teamPanel(parent,key,balloons)
 local team=colors[key]
 local left=key=="A"
 local panel=box(parent,team.Name,left and .25 or .75,.5,.5,1,team.Face)
 Kit.pattern(panel,{Balloons=false,ZIndex=1})
 -- Faint balloons drift behind the score. They stay clear of the divider.
 local random=Random.new(left and 33 or 56)
 for i=1,12 do
  local size=random:NextNumber(.02,.075)
  local x,y=random:NextNumber(.07,.93),random:NextNumber(.08,.92)
  local tile=box(panel,"Tile",x,y,size,size,C.Paper)
  tile.ZIndex=1
  tile.BackgroundTransparency=random:NextNumber(.78,.9)
  make("UIAspectRatioConstraint",{AspectRatio=.84},tile)
  circle(tile)
  local thread=box(tile,"String",.5,1.2,0,.4,C.Paper)
  thread.Size=UDim2.new(0,2,.4,0)
  thread.BackgroundTransparency=tile.BackgroundTransparency
  table.insert(balloons,{Node=tile,X=x,Y=y,Phase=2*math.pi*x,Speed=1.2-7*size})
 end
 local score=label(panel,"Score","0","Display",96,.5,.5,.34,.35)
 score.TextTruncate=Enum.TextTruncate.None
 make("UIScale",{Name="DisplayScale"},score)
 local tag,side=Kit.pill(panel,"TeamTag",team.Name,C.Paper,{AnchorPoint=mid})
 side.Name="Team"
 local roster=box(panel,"Roster",.5,.5,.53,.47)
 return {Root=panel,Score=score,Side=side,Tag=tag,Roster=roster,Faces={},Names={}}
end

function View.new(gui)
 local layer=make("ScreenGui",{Name="DontDropRounds",ResetOnSpawn=false,ScreenInsets=Enum.ScreenInsets.None,
  DisplayOrder=gui.DisplayOrder+5,ZIndexBehavior=Enum.ZIndexBehavior.Sibling,Enabled=false},gui.Parent)
 local self=setmetatable({Layer=layer,History={},Tweens={},Tiles={}},View)
 local panel=box(layer,"Scoreboard",.5,.5,1,1,C.Ink)
 panel.Active=true
 self.Panel=panel
 self.A=teamPanel(panel,"A",self.Tiles)
 self.B=teamPanel(panel,"B",self.Tiles)
 local divider=box(panel,"Divide",.5,.5,0,1,C.Ink)
 divider.Size=UDim2.new(0,6,1,0)
 self.Versus=plate(panel,"Versus",C.Sun,.5,.6)
 Theme.corner(self.Versus).CornerRadius=UDim.new(.5,0)
 self.VersusText=label(self.Versus,"Text","VS","Button",20,.5,.5,1,1)
 local modeBg=plate(panel,"ModePlate",C.Paper,.5,.07)
 self.Mode=label(modeBg,"Mode","BEST OF 3","Number",16,.5,.5,.92,1)
 local band=box(panel,"Band",.5,.2,1,.16,C.Sun)
 self.Band=band
 Kit.pattern(band)
 for _,y in {0,1} do
  local line=box(band,"Line",.5,y,1,0,C.Ink)
  line.Size=UDim2.new(1,0,0,Kit.Line.Panel)
  line.ZIndex=5
 end
 self.Title=label(band,"Title","","Display",40,.5,.5,.89,1)
 self.Title.ZIndex=6
 local notice=plate(panel,"Notice",C.Paper,.5,.344)
 self.Notice=notice
 self.Message=label(notice,"Text","","Number",18,.5,.5,.92,.62)
 self.HistoryBar=box(panel,"Rounds",.5,.909,.55,.072)
 panel:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
  if not layer.Enabled then return end
  -- Settle first, or an entrance would finish at the old size's position.
  for _,tween in self.Tweens do tween:Cancel() end
  table.clear(self.Tweens)
  self:layout()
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
  local name=label(rows,"Name"..i,entry.Name,"Button",18,.5,.5,1,.13)
  group.Faces[i]=rim;group.Names[i]=name
 end
end

-- Top to bottom: mode, title band, message, the two teams, round results.
-- The heights are fixed so type keeps its size; the teams get what is left.
function View:layout()
 local size=self.Panel.AbsoluteSize
 local w,h=size.X,size.Y
 if w<1 or h<1 then return end
 local view=Kit.screen(size)
 local s,small,gap=view.Scale,view.Compact,view.Gap*view.Scale
 local vertical=w<h*1.07
 local modeH,bandH,noticeH,chipH=(small and 28 or 36)*s,(small and 56 or 80)*s,(small and 36 or 48)*s,(small and 36 or 44)*s
 local y=(small and 12 or 16)*s
 local function row(node,width,height)
  node.Size=px(width,height)
  local at=UDim2.new(.5,0,0,math.floor(y+height*.5))
  node.Position=at
  y+=height+gap
  return at
 end
 row(self.Mode.Parent,math.min(w-140,(small and 232 or 300)*s),modeH)
 self.Mode.TextSize=(small and 14 or 16)*s
 row(self.Band,0,bandH)
 self.Band.Size=UDim2.new(1,0,0,bandH)
 self.Title.Position=scale(.5,.5)
 self.Title.TextSize=(small and 32 or 48)*s
 self.NoticeAt=row(self.Notice,math.min(w-32,(small and 380 or 520)*s),noticeH)
 shrink(self.Message,math.floor((small and 18 or 22)*s))
 local top=y
 local bottom=h-(small and 16 or 24)*s-chipH
 self.HistoryBar.Size=px(math.min(w-32,(small and 400 or 560)*s),chipH)
 self.HistoryAt=UDim2.new(.5,0,0,math.floor(bottom+chipH*.5))
 self.HistoryBar.Position=self.HistoryAt
 for _,chip in self.HistoryBar:GetChildren() do shrink(chip.Result,math.floor((small and 14 or 18)*s)) end
 local room=math.max(1,bottom-gap-top)
 local tagH=(small and 28 or 32)*s
 local disc=(small and 44 or 64)*s
 self.Versus.Size=px(disc,disc)
 self.VersusText.TextSize=(small and 18 or 28)*s
 for _,key in {"A","B"} do
  local side=self[key]
  local left=key=="A"
  side.Root.Position=scale(left and .25 or .75,.5)
  local count=#side.Faces
  -- Score beside the divider, players on the outer side. Portrait stacks them.
  local x=vertical and .5 or (left and .76 or .24)
  local high=(vertical and room*.42 or room)-tagH-gap*.5
  high=math.max(24,math.min(high,240*s))
  local wide=vertical and .7 or .34
  local block=vertical and top or top+(room-high-tagH-gap*.5)*.5
  local zoom=math.min(high/100,w*.5*wide/112)
  side.Zoom=zoom
  side.Score.DisplayScale.Scale=zoom
  side.Score.Size=px(w*.5*wide/zoom,high/zoom)
  side.Score.Position=UDim2.new(x,0,0,math.floor(block+high*.5))
  side.Tag.Size=px((small and 88 or 128)*s,tagH)
  side.Tag.Position=UDim2.new(x,0,0,math.floor(block+high+gap*.5+tagH*.5))
  side.Side.TextSize=(small and 16 or 20)*s
  if left then self.Versus.Position=UDim2.new(.5,0,0,math.floor(block+high*.5)) end
  local roster=side.Roster
  local rw=math.floor(w*(vertical and .43 or .24))
  local rh=math.floor(vertical and room*.54 or room)
  roster.Size=px(rw,rh)
  roster.Position=UDim2.new(vertical and .5 or (left and .33 or .67),0,0,math.floor(vertical and h-(h-bottom)-gap-rh*.5 or top+rh*.5))
  local nameH=(small and 20 or 28)*s
  local nameSize=(small and 16 or 20)*s
  if count==1 then
   local d=math.floor(math.min(rw*.83,rh-nameH-gap,200*s))
   local face,name=side.Faces[1],side.Names[1]
   local from=(rh-d-gap*.5-nameH)*.5
   face.Position=UDim2.new(.5,0,0,from+d*.5);face.Size=px(d,d)
   name.Position=UDim2.new(.5,0,0,from+d+gap*.5+nameH*.5);name.Size=px(rw,nameH)
   name.TextXAlignment=center
   name.TextSize=nameSize
  elseif count>1 then
   local step=math.min(rh/count,72*s)
   local d=math.floor(math.min(step-4,rw*.285))
   for i,face in ipairs(side.Faces)do
    local at=math.floor(rh*.5+(i-(count+1)*.5)*step)
    face.Position=px(left and d*.5 or rw-d*.5,at);face.Size=px(d,d)
    local name=side.Names[i]
    name.TextXAlignment=left and Enum.TextXAlignment.Left or Enum.TextXAlignment.Right
    name.Position=px(math.floor(rw*.5+(left and 1 or -1)*(d+8)*.5),at)
    name.Size=px(rw-d-8,math.floor(math.min(step,nameH)))
    name.TextSize=nameSize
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
  local chip=plate(self.HistoryBar,"Round"..i,side and colors[side].Face or result and C.Sun or C.Mist,(i-.5)/3,.5)
  chip.Size=scale(.314,1)
  local caption="R"..i
  if result then
   caption="R"..i.."   "..(solo and ((result.Entries[1] and result.Entries[1].Hits or 0).." HITS")
    or side and colors[side].Name or result.WinnerName)
  end
  local text=label(chip,"Result",caption,result and "Button" or "Number",16,.5,.5,.88,.62)
  if not result then text.TextColor3=C.Muted end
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
 self:enter(self.Notice,self.NoticeAt,self.NoticeAt+px(0,16),.32,Enum.EasingStyle.Cubic)
end

-- Smaller balloons drift a little faster. Use the scoreboard clock so the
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
  label(pane,"Practice","Solo practice","Button",18,.5,.89,1,.16)
 end
 self.Versus.Visible=not solo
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
 self:enter(self.HistoryBar,self.HistoryAt,self.HistoryAt+px(0,24),.34,Enum.EasingStyle.Back)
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
