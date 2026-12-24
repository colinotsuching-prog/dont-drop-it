-- Runs from ReplicatedFirst. No uploaded assets or game modules are required.
-- The balloon is drawn from Path2D contours and gradients, so it needs no mesh permission or download.
--[[ BEGIN PURE: only math below, exercised offline by tests/loading_balloon.py ]]
local Pure={}
Pure.MinimumShow=1.6 -- shortest time the whole screen may last
Pure.FinishTime=.42  -- last puffs once everything is ready
Pure.PopTime=.68     -- pop, shreds and reveal
Pure.Squash=.05      -- the two frames before the skin splits
function Pure.clamp01(x)return math.max(0,math.min(1,x))end
function Pure.lerp(a,b,t)return a+(b-a)*t end
function Pure.smooth(t)t=Pure.clamp01(t);return t*t*(3-2*t)end
-- Exact critically damped follow. It never runs backwards and never passes the target.
function Pure.follow(shown,velocity,target,dt)
 target=math.max(shown,target)
 local w=7
 local gap=shown-target
 local c=velocity+w*gap
 local e=math.exp(-w*dt)
 local value=target+(gap+c*dt)*e
 local speed=(velocity-w*c*dt)*e
 if value>=target then return target,0 end
 if value<=shown then return shown,math.max(0,speed)end
 return value,math.max(0,speed)
end
-- Damped spring towards zero, substepped so slow frames stay stable.
function Pure.spring(x,v,frequency,damping,dt)
 local steps=math.max(1,math.ceil(dt/.008))
 local h=dt/steps
 for _=1,steps do
  v+=(-frequency*frequency*x-2*damping*frequency*v)*h
  x+=v*h
 end
 return x,v
end
-- Seconds from ready until the skin splits.
function Pure.finishDelay(elapsed)
 return math.max(Pure.FinishTime,Pure.MinimumShow-Pure.PopTime-elapsed)
end
function Pure.finish(from,t,duration)
 return from+(1-from)*Pure.smooth(t/duration)
end
function Pure.radius(p)return .27+.73*Pure.clamp01(p)^.72 end
function Pure.bottom(p)return Pure.lerp(1.62,1.17,Pure.smooth(p*1.25))end
-- Balloon outline. Angle 0 is the crown, pi is the neck. One unit is the widest half width.
function Pure.outline(angle,p)
 local taut=Pure.smooth(p*1.25)
 local c=math.cos(angle)
 local s=(1-c)*.5
 local taper=Pure.lerp(.5,.13,taut)
 local x=math.sin(angle)*(1-taper*s*s)/Pure.lerp(.88,.985,taut)
 local y=c>0 and -c*Pure.lerp(.92,1.02,taut)or -c*Pure.bottom(p)
 return x,y
end
function Pure.strain(p)return Pure.clamp01((p-.92)/.08)end
-- Thrown scrap with air drag: position relative to its start.
function Pure.fling(vx,vy,gravity,drag,t)
 local f=(1-math.exp(-drag*t))/drag
 return vx*f,vy*f+gravity/drag*(t-f)
end
-- Radius of the opening, 0 to 1 of the distance to the farthest corner.
function Pure.iris(t)
 local x=Pure.clamp01((t-.09)/(Pure.PopTime-.13))
 return x*x*(2.2-1.2*x)
end
--[[ END PURE ]]
local Players=game:GetService("Players")
local ReplicatedFirst=game:GetService("ReplicatedFirst")
local ReplicatedStorage=game:GetService("ReplicatedStorage")
local RunService=game:GetService("RunService")
local GuiService=game:GetService("GuiService")
local TeleportService=game:GetService("TeleportService")
local player=Players.LocalPlayer
local playerGui=player:WaitForChild("PlayerGui")
for _,name in ipairs({"DontDropLoading","DontDropLoadingSafe"})do
 local old=playerGui:FindFirstChild(name)
 if old then old:Destroy()end
end

local hex=Color3.fromHex
local ink,paper,sun=hex("17233F"),hex("FFFFFF"),hex("FFC531")
local heading=Font.fromName("FredokaOne")
local body=Font.fromName("BuilderSans",Enum.FontWeight.Bold)
local v2,scale2,offset2=Vector2.new,UDim2.fromScale,UDim2.fromOffset
local function make(class,properties,parent)
 local object=Instance.new(class)
 for key,value in pairs(properties)do object[key]=value end
 object.Parent=parent
 return object
end
local function fade(points)
 local keys={}
 for i=1,#points,2 do keys[#keys+1]=NumberSequenceKeypoint.new(points[i],points[i+1])end
 return NumberSequence.new(keys)
end
local function ramp(points)
 local keys={}
 for i=1,#points,2 do keys[#keys+1]=ColorSequenceKeypoint.new(points[i],hex(points[i+1]))end
 return ColorSequence.new(keys)
end
-- A soft round light. Without elliptical gradients the light is skipped, never shown as a box.
local function light(parent,name,color,x,y,w,h,points,z)
 local frame=make("Frame",{Name=name,AnchorPoint=v2(.5,.5),Position=scale2(x,y),Size=scale2(w,h),
  BackgroundColor3=hex(color),BorderSizePixel=0,ZIndex=z or 1},parent)
 local gradient=make("UIGradient",{Transparency=fade(points)},frame)
 if not pcall(function()gradient.Type=Enum.GradientType.Elliptical end)then gradient.Transparency=NumberSequence.new(1)end
 return frame,gradient
end
local function path(parent,name,color,thickness,z,points,rotation)
 local item=make("Path2D",{Name=name,Color3=hex(color),Thickness=thickness,ZIndex=z},parent)
 local gradient=points and make("UIGradient",{Transparency=fade(points),Rotation=rotation or 0},item)
 return item,gradient
end
-- Smooth curve through points given as {x,y,...}.
local point=Path2DControlPoint.new
local function curve(item,xy,closed,convert)
 local n=#xy//2
 local list=table.create(n)
 for i=1,n do
  local a,b=i-1,i+1
  if closed then a=a<1 and n or a;b=b>n and 1 or b else a,b=math.max(1,a),math.min(n,b)end
  local span=b-a==1 and 3 or 6
  local tx,ty=(xy[b*2-1]-xy[a*2-1])/span,(xy[b*2]-xy[a*2])/span
  if convert==scale2 then
   list[i]=point(scale2(.5+xy[i*2-1]*.5,.5+xy[i*2]*.5),scale2(-tx*.5,-ty*.5),scale2(tx*.5,ty*.5))
  else
   list[i]=point(offset2(xy[i*2-1],xy[i*2]),offset2(-tx,-ty),offset2(tx,ty))
  end
 end
 item:SetControlPoints(list)
end

local gui=make("ScreenGui",{Name="DontDropLoading",ResetOnSpawn=false,DisplayOrder=1000,
 ScreenInsets=Enum.ScreenInsets.None,ClipToDeviceSafeArea=false,ZIndexBehavior=Enum.ZIndexBehavior.Sibling},playerGui)
-- Empty twin that only reports where notches and the top bar are.
local safeGui=make("ScreenGui",{Name="DontDropLoadingSafe",ResetOnSpawn=false,DisplayOrder=999,
 ScreenInsets=Enum.ScreenInsets.CoreUISafeInsets},playerGui)
local canvas=make("Frame",{Name="LoadingCanvas",Size=scale2(1,1),BackgroundTransparency=1,Active=true},gui)

-- Dusk court. Everything here is soft, so the group may be downsampled without harm.
local backdrop=make("CanvasGroup",{Name="Dusk",Size=scale2(1.06,1.06),Position=scale2(-.03,-.03),
 BackgroundColor3=paper,BorderSizePixel=0,ZIndex=1},canvas)
local iris=make("UIGradient",{Enabled=false,Scale=.001,Transparency=fade({0,1,.93,1,1,0})},backdrop)
local irisRound=pcall(function()iris.Type=Enum.GradientType.Radial end)
local HORIZON=.735
local sky=make("Frame",{Name="Sky",Size=scale2(1,HORIZON),BackgroundColor3=paper,BorderSizePixel=0},backdrop)
make("UIGradient",{Rotation=90,Color=ramp({0,"0B1230",.4,"221E4E",.68,"6B2F58",.86,"C9553F",.95,"F08F48",1,"6E3546"})},sky)
sky.ClipsDescendants=true
local floor=make("Frame",{Name="Court",Position=scale2(0,HORIZON),Size=scale2(1,1-HORIZON),BackgroundColor3=paper,BorderSizePixel=0},backdrop)
make("UIGradient",{Rotation=90,Color=ramp({0,"2A3A4A",.1,"1C6670",.45,"0F4F5B",1,"071B2E"})},floor)
local sunset=light(sky,"Floodlight","FF9A4A",.5,.85,1.1,1.3,{0,.42,.35,.68,.7,.92,1,1},2)
local bokeh={}
do
 local random=Random.new(41)
 local tints={"FFB45E","FFD08A","FF8A5C","FF6F7D","8FB8FF","5FD6C8"}
 for i=1,13 do
  local disc=light(backdrop,"Bokeh",tints[(i*5)%#tints+1],.5,.5,.1,.1,{0,.35,.84,.28,.93,.12,1,1},3)
  make("UIAspectRatioConstraint",{DominantAxis=Enum.DominantAxis.Height,AspectType=Enum.AspectType.ScaleWithParentSize},disc)
  local far=random:NextNumber()
  bokeh[i]={Frame=disc,X=(i-.5)/13+random:NextNumber(-.03,.03),Y=.66-.42*far*far,Size=random:NextNumber(.035,.105),
   Speed=random:NextNumber(.12,.3),Phase=random:NextNumber(0,6.28),Dim=random:NextNumber(.5,.8)}
  disc.BackgroundTransparency=bokeh[i].Dim;disc.Size=scale2(bokeh[i].Size,bokeh[i].Size)
 end
end
local pool=light(backdrop,"LightPool","8FE6D2",.5,.9,.8,.26,{0,.68,.5,.87,1,1},4)
local arc=path(backdrop,"CourtArc","F4E9DA",4,5,{0,1,.3,.4,.7,.4,1,1})
local lane={}
for i=1,3 do lane[i]=path(backdrop,"CourtLine","F4E9DA",3,5,i==1 and{0,1,.3,.55,.7,.55,1,1}or{0,.62,1,.5},i==1 and 0 or 90)end
local shadow=light(backdrop,"ContactShadow","040B18",.5,.93,.3,.05,{0,.2,.45,.42,1,1},6)
light(backdrop,"Vignette","050A1C",.5,.5,1.45,1.45,{0,1,.55,1,1,.25},7)

-- Balloon. Nested outlines shade the skin from a dark rim to a glowing core.
local stage=make("Frame",{Name="Stage",Size=scale2(1,1),BackgroundTransparency=1,ZIndex=2},canvas)
local cord=path(stage,"String","FFF4EA",2,1)
local cordShade=path(stage,"StringShade","B98A86",1,2)
local holder=make("Frame",{Name="Balloon",AnchorPoint=v2(.5,.5),BackgroundTransparency=1,ZIndex=3},stage)
local RINGS,POINTS=24,22
-- Contours crowd towards the rim, where the shade changes fastest.
local function contour(i)local t=(i-.5)/RINGS;return 1-(.55*t+.45*t^2.6)end
local rings={}
for i=1,RINGS do rings[i]=path(holder,"Skin","E5203A",1,i);rings[i].Closed=true end
local neck=path(holder,"Neck","B8112B",1,26)
local lip=path(holder,"Lip","D91D38",1,28);lip.Closed=true
make("UIGradient",{Color=ramp({0,"8C4A56",.35,"FFFFFF",1,"7A3A48"})},neck)
make("UIGradient",{Color=ramp({0,"FFFFFF",.45,"D8A0A8",1,"6E2E3C"}),Rotation=90},lip)
local wrap=path(holder,"Wrap","7F0A1D",1,29)
local pleats={}
for i=1,3 do pleats[i]=path(holder,"Pleat","7A0820",1,27,{0,1,1,.35},90)end
local glow=light(holder,"Glow","FF5A3C",.5,.72,.78,.62,{0,.12,.4,.45,.75,.85,1,1},30)
local haze=light(holder,"SkyReflection","FFC4DA",.47,.17,.62,.4,{0,.18,.45,.45,.8,.86,1,1},31)
local panes={}
for i=1,4 do panes[i]=path(holder,"WindowReflection","FFF3EA",1,34,{0,.16,1,i%2==1 and .42 or .66},75)end
local side,sideFade=path(holder,"WarmReflection","FFB27C",1,34,{0,1,.12,1,.4,.38,.6,.5,.86,1,1,1},90)
local cool=path(holder,"CoolReflection","C9A2FF",1,34,{0,1,.12,1,.4,.5,.65,.62,.86,1,1,1},90)
local edge=path(holder,"Rim","FFB3B9",1,35,{0,.25,.4,.72,.7,1,1,1},65);edge.Closed=true
local spark=light(holder,"Highlight","FFFFFF",.3,.3,.16,.09,{0,0,.35,.12,.7,.7,1,1},36)

-- Points on a unit sphere facing the viewer, bent to the balloon's outline.
local function meridian(longitude,from,to,count)
 local list={}
 for i=0,count do
  local a=math.rad(from+(to-from)*i/count)
  list[#list+1]=math.sin(math.rad(longitude))*math.sin(a);list[#list+1]=a
 end
 return list
end
local sideCurve,coolCurve=meridian(60,48,128,5),meridian(-74,40,122,5)
local paneCurves={meridian(-45,44,59,3),meridian(-45,62,82,3),meridian(-21,44,59,3),meridian(-21,62,82,3)}
local function bend(list,p)
 local out=table.create(#list)
 for i=1,#list,2 do
  local x,y=Pure.outline(list[i+1],p)
  out[i]=list[i]/math.sin(list[i+1])*x;out[i+1]=y
 end
 return out
end
local shapedAt=-1
local limpRim,limpCore=hex("5E0718"),hex("C2182F")
local tautRim,tautMid,tautCore=hex("8E0A20"),hex("DE1832"),hex("EE2C3E")
local function shape(p)
 if math.abs(p-shapedAt)<.003 and not(p>=1 and shapedAt<1)then return end
 shapedAt=p
 local xy=table.create(POINTS*2)
 for i=0,POINTS-1 do
  local a=i/POINTS*2*math.pi
  local x,y=Pure.outline(a<=math.pi and a or 2*math.pi-a,p)
  xy[i*2+1]=a<=math.pi and x or -x;xy[i*2+2]=y
 end
 local cx,cy=-.03,.16
 for i,ring in ipairs(rings)do
  local k=contour(i)
  local points=table.create(#xy)
  for j=1,#xy,2 do points[j]=cx+(xy[j]-cx)*k;points[j+1]=cy+(xy[j+1]-cy)*k end
  curve(ring,points,true,scale2)
  local t=1-k
  local taut=t<.42 and tautRim:Lerp(tautMid,Pure.smooth(t/.42)^.7)or tautMid:Lerp(tautCore,(t-.42)/.58)
  ring.Color3=limpRim:Lerp(limpCore,t^.6):Lerp(taut,Pure.smooth(p*1.15))
 end
 curve(edge,xy,true,scale2)
 local b=Pure.bottom(p)
 curve(neck,{0,b-.04,0,b+.09},false,scale2)
 curve(lip,{-.085,b+.12,0,b+.095,.085,b+.12,0,b+.15},true,scale2)
 curve(wrap,{-.045,b+.05,0,b+.065,.045,b+.05},false,scale2)
 for i,pleat in ipairs(pleats)do
  local x=(i-2)
  curve(pleat,{x*.13,b-.27+math.abs(x)*.03,x*.06,b-.14,x*.02,b-.02},false,scale2)
 end
 for i,pane in ipairs(panes)do curve(pane,bend(paneCurves[i],p),false,scale2)end
 curve(side,bend(sideCurve,p),false,scale2);curve(cool,bend(coolCurve,p),false,scale2)
 local shine=Pure.smooth(p*1.3)
 glow.BackgroundTransparency=.75-.62*shine
 haze.BackgroundTransparency=.55-.4*shine
end

-- Pop pieces are made now and stay hidden until the skin splits.
local flash=light(stage,"PopFlash","FFE2B8",0,0,0,0,{0,.15,.3,.45,.7,.85,1,1},40);flash.Visible=false
local shock=make("Frame",{Name="Shockwave",AnchorPoint=v2(.5,.5),BackgroundTransparency=1,Visible=false,ZIndex=41},stage)
make("UICorner",{CornerRadius=UDim.new(.5,0)},shock)
local shockLine=make("UIStroke",{Color=hex("FFE9D2"),Thickness=6},shock)

-- Words.
local words=make("Frame",{Name="Words",Size=scale2(1,1),BackgroundTransparency=1,ZIndex=5},canvas)
local outlines={}
local function label(name,text,font,color,outline)
 local item=make("TextLabel",{Name=name,Text=text,BackgroundTransparency=1,TextColor3=color,FontFace=font,TextSize=18,
  TextWrapped=true,TextXAlignment=Enum.TextXAlignment.Left,TextYAlignment=Enum.TextYAlignment.Center},words)
 if outline then
  outlines[#outlines+1]=make("UIStroke",{Name="LetterOutline",Color=ink,Thickness=outline,
   StrokeSizingMode=Enum.StrokeSizingMode.ScaledSize,LineJoinMode=Enum.LineJoinMode.Round},item)
 end
 return item
end
local title=label("Title","DON'T DROP IT!",heading,paper,.106)
local stageText=label("LoadingStage","Connecting to the game",body,paper,.08)
local notice=label("LoadingNotice","",body,hex("EAF2FB"),.08)
local percentage=label("ProgressPercent","0%",heading,paper,.106)
local titleScale=make("UIScale",{},title)
notice.RichText=true
local retryBox=make("Frame",{Name="RetryBox",BackgroundColor3=hex("2FA863"),BorderSizePixel=0,Visible=false},words)
make("UICorner",{CornerRadius=UDim.new(0,12)},retryBox)
make("UIStroke",{Color=ink,Thickness=3},retryBox)
local retry=make("TextButton",{Name="Retry",Size=UDim2.new(1,0,1,-4),Text="Rejoin game",FontFace=heading,TextSize=20,TextColor3=paper,
 BackgroundColor3=hex("4FE08A"),BorderSizePixel=0,AutoButtonColor=true},retryBox)
make("UICorner",{CornerRadius=UDim.new(0,12)},retry)
make("UIStroke",{Color=ink,Thickness=.12,StrokeSizingMode=Enum.StrokeSizingMode.ScaledSize},retry)
local studioHint=label("StudioRetryHint","Restart this playtest to retry.",body,sun,.08)
studioHint.Visible=false

local W,H,R,CX,CY,LOW=1280,720,200,640,300,660
local function layout()
 local size=canvas.AbsoluteSize
 if size.X<=0 or size.Y<=0 then return end
 W,H=size.X,size.Y
 local left,top,right,bottom=0,0,0,0
 if safeGui.AbsoluteSize.X>0 then
  local delta=safeGui.AbsolutePosition-gui.AbsolutePosition
  left,top=math.max(0,delta.X),math.max(0,delta.Y)
  -- Some clients report the inset size but not its side; share it evenly.
  if left==0 then left=math.max(0,W-safeGui.AbsoluteSize.X)*.5 end
  if top==0 then top=math.max(0,H-safeGui.AbsoluteSize.Y)*.5 end
  right,bottom=math.max(0,W-left-safeGui.AbsoluteSize.X),math.max(0,H-top-safeGui.AbsoluteSize.Y)
 end
 local wide=W>H*1.12
 local align=wide and Enum.TextXAlignment.Left or Enum.TextXAlignment.Center
 title.TextXAlignment=align;stageText.TextXAlignment=align;notice.TextXAlignment=align;studioHint.TextXAlignment=align
 local x,y,width,big
 if wide then
  R=math.min(H*.315,W*.21);CX,CY=W*.69,H*.385;LOW=H*.93
  x=math.max(left+16,W*.075);width=math.max(180,CX-R*1.18-x)
  big=math.floor(math.min(width/4.35,H*.17))
  title.Text="DON'T\nDROP IT!"
 else
  R=math.min(W*.36,H*.2);CX,CY=W*.5,H*.445;LOW=H*.8
  x=left+24;width=W-right-24-x
  big=math.floor(math.min(width/6.6,H*.09))
  title.Text="DON'T DROP IT!"
 end
 local text=math.floor(math.clamp(H*.031,16,34))
 local small=math.max(14,math.floor(text*.82))
 local lines=wide and 2 or 1
 -- TextSize stops at 100, so large screens scale the label instead.
 titleScale.Scale=math.max(1,big/100)
 title.TextSize=math.min(100,big);stageText.TextSize=text;notice.TextSize=small;studioHint.TextSize=small
 local titleH=math.ceil(big*(lines==2 and 2.1 or 1.25))
 y=wide and math.max(top+8,H*.47-(titleH+text*5)*.5)or math.max(top+16,H*.075)
 title.Position=offset2(x,y);title.Size=offset2(width/titleScale.Scale,titleH/titleScale.Scale)
 y=wide and y+titleH+math.max(8,H*.02)or math.min(H*.83,H-bottom-(text*1.4+small*2.6+72))
 if not wide then LOW=math.min(LOW,y-10)end
 stageText.Position=offset2(x,y);stageText.Size=offset2(width,text*1.4)
 y+=text*1.4+6
 notice.Position=offset2(x,y);notice.Size=offset2(width,small*2.6);notice.TextYAlignment=Enum.TextYAlignment.Top
 y+=small*2.6+6
 studioHint.Position=offset2(x,y);studioHint.Size=offset2(width,small*1.4)
 retryBox.Position=offset2(wide and x or W*.5-100,y);retryBox.Size=offset2(200,52)
 local mark=math.floor(math.clamp(R*.17,18,56))
 percentage.TextSize=mark;percentage.Size=offset2(mark*3.2,mark*1.3)
 percentage.Position=offset2(CX+R*.13,(CY+R*1.36+LOW)*.5-mark*.65)
 percentage.TextXAlignment=Enum.TextXAlignment.Left
 -- The group is 6% larger than the screen; convert screen places into it.
 local function u(px,py)return (px/W+.03)/1.06,(py/H+.03)/1.06 end
 local bx,low=u(CX,LOW)
 local rx=R/W/1.06
 sunset.Position=scale2(bx,.82);sunset.Size=scale2(math.max(1.05,R*5.4/W),1.3)
 pool.Position=scale2(bx,low);pool.Size=scale2(rx*5.2,.3)
 shadow.Position=scale2(bx,low)
 -- Free throw circle seen from court height.
 local list={}
 for i=0,12 do
  local a=math.pi*(.985-.97*i/12)
  list[#list+1]=CX+W*.03+math.cos(a)*R*2.25;list[#list+1]=LOW+H*.05-math.sin(a)*math.min(H*.13,LOW-H*.745)
 end
 curve(arc,list,false);arc.Thickness=math.max(2,H*.007)
 -- Baseline and lane run away to the horizon, so the floor reads as a court.
 local far=H*.785
 curve(lane[1],{-W*.02,far,CX,far,W*1.08,far},false);lane[1].Thickness=math.max(1,H*.004)
 for i=2,3 do
  local s=i==2 and -1 or 1
  curve(lane[i],{CX+W*.03+s*R*.8,far,CX+W*.03+s*R*2.1,H*1.06},false);lane[i].Thickness=math.max(1.5,H*.005)
 end
end

local reduced=false
pcall(function()reduced=GuiService.ReducedMotionEnabled==true end)
local view={Inflation=0,Speed=0,Target=0,Wobble=0,WobbleSpeed=0,Tilt=0,TiltSpeed=0,Clock=0}
function view.puff(amount)
 if reduced then return end
 view.WobbleSpeed+=1.1+2.4*math.min(.6,amount)
 view.TiltSpeed+=(view.Clock%2<1 and 1 or -1)*(12+30*math.min(.6,amount))
end
-- Draws the balloon for the current state. squash is 0 to 1 just before the split.
local popX,popY,popR=0,0,0
function view.draw(squash)
 local p,clock=view.Inflation,view.Clock
 local still=reduced and 0 or 1
 shape(p)
 local breath=math.sin(clock*2.3)*.007*still
 local w=view.Wobble
 local r=R*Pure.radius(p)
 local strain=Pure.strain(p)*still
 local shakeX=(math.sin(clock*147)+math.sin(clock*211))*.006*r*strain
 local shakeY=math.sin(clock*173)*.007*r*strain
 local x=CX+math.sin(clock*.9)*R*.025*still+shakeX
 local y=CY+(1-p)*R*.42+math.sin(clock*1.35)*R*.022*still+shakeY
 local sx,sy=(1+breath+w+.08*squash),(1+breath-w*.9-.1*squash)
 local tilt=(math.sin(clock*.75)*2.2+(1-p)*(1-p)*13)*still+view.Tilt+math.sin(clock*160)*.5*strain
 popX,popY,popR=x,y+.1*r,r
 holder.Position=offset2(x,y);holder.Size=offset2(2*r*sx,2*r*sy);holder.Rotation=tilt
 for i,ring in ipairs(rings)do ring.Thickness=math.min(100,r*(contour(i-.5)-contour(i+.5))*1.2*(i==1 and 1 or 1.35)+1)end
 neck.Thickness=r*.095;lip.Thickness=r*.06;wrap.Thickness=math.max(1,r*.022)
 for _,pleat in ipairs(pleats)do pleat.Thickness=math.max(1,r*.018)end
 for i,item in ipairs(panes)do item.Thickness=r*(i<3 and .19 or .26)*(i%2==1 and .9 or 1)end
 side.Thickness=r*.085;cool.Thickness=r*.05;edge.Thickness=math.max(1,r*.012)
 sideFade.Offset=v2(0,-view.Tilt*.012-w*.8)
 -- The small lamp glint slides against the tilt, as a fixed light would.
 local slide=-tilt*.006
 spark.Position=scale2(.685+slide+w*.2,.215-slide*.4);spark.Rotation=32
 -- String from the knot down to the court.
 local a=math.rad(tilt)
 local kx=x-math.sin(a)*(Pure.bottom(p)+.12)*r*sy
 local ky=y+math.cos(a)*(Pure.bottom(p)+.12)*r*sy
 local list={}
 for i=0,6 do
  local t=i/6
  local swing=(math.sin(clock*1.7-t*2.6)*.05+math.sin(clock*.8-t*1.3)*.04)*t*R*still-view.Tilt*.006*R*math.sin(t*math.pi)
  list[#list+1]=Pure.lerp(kx,CX+R*.05*math.sin(t*4.2),t^.7)+swing;list[#list+1]=Pure.lerp(ky,LOW-R*.03,t)
 end
 curve(cord,list,false);cord.Thickness=math.max(1.5,R*.013)
 for i=1,#list,2 do list[i]+=cord.Thickness*.4 end
 curve(cordShade,list,false);cordShade.Thickness=math.max(.75,R*.004)
 shadow.Size=scale2(r*2.1/W,r*.3/H)
 shadow.BackgroundTransparency=.45-.3*p
 percentage.Text=tostring(math.floor(p*100+.0001)).."%"
end
function view.step(dt)
 view.Clock+=dt
 view.Wobble,view.WobbleSpeed=Pure.spring(view.Wobble,view.WobbleSpeed,17,.2,dt)
 view.Tilt,view.TiltSpeed=Pure.spring(view.Tilt,view.TiltSpeed,5.5,.16,dt)
 for _,disc in ipairs(bokeh)do
  local t=(reduced and 0 or view.Clock)*disc.Speed+disc.Phase
  disc.Frame.Position=scale2(disc.X+math.sin(t)*.012,disc.Y+math.cos(t*.7)*.014)
 end
end
local scraps
function view.split()
 canvas.Active=false
 percentage.Visible=false
 for _,item in ipairs(holder:GetChildren())do if table.find(rings,item)==nil then
  if item:IsA("Path2D")or item:IsA("GuiObject")then item.Visible=false end
 end end
 flash.Visible=true;shock.Visible=true
 scraps={}
 -- The reflections and pleats become wet streaks on the largest scraps.
 local sheen={edge,side,cool,panes[1],panes[2],panes[3],panes[4],pleats[1],pleats[2],pleats[3]}
 for _,streak in ipairs(sheen)do streak.Closed=false;streak.Color3=hex("FFC9CC");streak.Parent=stage end
 local random=Random.new(7)
 for i,ring in ipairs(rings)do
  local a=(i*7+random:NextNumber(-.4,.4))/RINGS*2*math.pi
  local speed=popR*random:NextNumber(5,11)
  ring.Parent=stage;ring.ZIndex=42+i
  ring.Color3=(i%3==0 and hex("FF5A62")or i%3==1 and hex("D8142F")or hex("A30C24"))
  scraps[i]={X=math.cos(a)*popR*.75,Y=math.sin(a)*popR*.8,VX=math.cos(a)*speed,VY=math.sin(a)*speed-popR*1.6,
   Sheen=sheen[i],Length=popR*(sheen[i]and random:NextNumber(.24,.42)or random:NextNumber(.1,.22)),
   Width=popR*(sheen[i]and random:NextNumber(.08,.13)or random:NextNumber(.04,.075)),Turn=a+random:NextNumber(-.8,.8),
   Spin=random:NextNumber(-11,11),Flip=random:NextNumber(5,13),Bend=random:NextNumber(-.5,.5)}
 end
end
function view.pop(t)
 for i,scrap in ipairs(scraps)do
  local dx,dy=Pure.fling(scrap.VX,scrap.VY,popR*17,4.6,t)
  local a=scrap.Turn+scrap.Spin*t
  local c,s=math.cos(a),math.sin(a)
  local shrink=1-Pure.smooth((t-.42)/.24)
  -- Latex snaps short as it flies, then tumbles edge on.
  local long=scrap.Length*(1-.35*Pure.smooth(t/.15))*shrink
  local wide=scrap.Width*(.35+.65*math.abs(math.cos(scrap.Flip*t)))*shrink
  local function place(u,v)return popX+scrap.X+dx+u*c-v*s,popY+scrap.Y+dy+u*s+v*c end
  local ax,ay=place(-long,scrap.Bend*long)
  local bx,by=place(-long*.1,-wide*.46-scrap.Bend*long*.6)
  local ex,ey=place(long,scrap.Bend*long*.6)
  local fx,fy=place(long*.05,wide*.36-scrap.Bend*long*.6)
  curve(rings[i],{ax,ay,bx,by,ex,ey,fx,fy},true)
  rings[i].Thickness=wide+1;rings[i].Visible=shrink>.02
  local streak=scrap.Sheen
  if streak then
   local px,py=place(-long*.75,scrap.Bend*long*.55-wide*.35)
   local qx,qy=place(-long*.1,-wide*.5-scrap.Bend*long*.6)
   local rx,ry=place(long*.55,scrap.Bend*long*.1-wide*.4)
   curve(streak,{px,py,qx,qy,rx,ry},false)
   streak.ZIndex=43+i;streak.Thickness=wide*.24;streak.Visible=shrink>.02
  end
 end
 local pulse=Pure.clamp01(t/.16)
 flash.Position=offset2(popX,popY)
 flash.Size=offset2(popR*(2.6+1.8*pulse),popR*(2.6+1.8*pulse))
 flash.BackgroundTransparency=.3+.7*Pure.smooth(pulse)
 local wave=1-(1-Pure.clamp01(t/.42))^3
 shock.Position=offset2(popX,popY)
 shock.Size=offset2(popR*(1.7+3.4*wave),popR*(1.7+3.4*wave))
 shockLine.Thickness=math.max(.5,popR*.075*(1-wave));shockLine.Transparency=.25+.75*wave
 local kick=math.exp(-9*t)*math.min(14,H*.02)
 canvas.Position=offset2(math.sin(t*61)*kick*.6,-math.cos(t*52)*kick)
 -- The cut string drops and is gone before the opening is wide.
 local fall=.5*popR*22*t*t
 stage.String.Visible=t<.3;stage.StringShade.Visible=t<.3
 if t<.3 then
  local list={}
  for i=0,5 do
   local u=i/5
   list[#list+1]=CX+math.sin(u*5+t*16)*popR*(.05+t*.5);list[#list+1]=popY+popR*1.2+fall+(LOW-popY-popR*1.2)*u
  end
  curve(cord,list,false);cord.Thickness=math.max(.5,R*.013*(1-t/.3));cordShade.Visible=false
 end
 local gone=Pure.smooth((t-.04)/.24)
 for _,item in ipairs({title,stageText,notice})do item.TextTransparency=gone end
 for _,line in ipairs(outlines)do line.Transparency=gone end
 if irisRound then
  iris.Enabled=Pure.iris(t)>.004
  local gw,gh=W*1.06,H*1.06
  local far=0
  for _,corner in ipairs({v2(0,0),v2(W,0),v2(0,H),v2(W,H)})do far=math.max(far,(corner-v2(popX,popY)).Magnitude)end
  iris.Offset=v2((popX+W*.03)/gw-.5,(popY+H*.03)/gh-.5)
  iris.Scale=math.max(.001,Pure.iris(t)*far*1.12/((gw+gh)*.25))
 else
  backdrop.GroupTransparency=Pure.smooth((t-.09)/.5)
 end
end
layout()
view.step(0);view.draw(0)
--[[ DRIVER ]]
local layoutConnections={canvas:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout),
 safeGui:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout),safeGui:GetPropertyChangedSignal("AbsolutePosition"):Connect(layout)}
-- Only remove Roblox's loading screen after our independent GUI exists.
ReplicatedFirst:RemoveDefaultLoadingScreen()

local started=os.clock();local leaving=false;local retrying=false;local retryError=false
local lastProgress=0
local isStudio=RunService:IsStudio()
-- Every line is a rule from the game, not flavour.
local tips={"Hold to charge a hit, then let go to send it.","Your hit goes where your camera is aiming.",
 "The balloon turns slightly red when it is your turn.","Vault desks and rails from any side with a clear path.",
 "Team matches are best of three.","In Free for all, the last player standing wins.",
 "Everyone in a match votes on the map.","Dash to reach a balloon that is dropping fast."}
local firstTip=math.random(#tips)
local renderConnection
renderConnection=RunService.RenderStepped:Connect(function(dt)
 dt=math.min(dt,.1)
 if not leaving then view.Inflation,view.Speed=Pure.follow(view.Inflation,view.Speed,view.Target,dt)end
 view.step(dt)
 if not leaving then view.draw(0)end
end)
local teleportConnection,retryConnection
local function disconnect()
 for _,connection in ipairs(layoutConnections)do connection:Disconnect()end
 renderConnection:Disconnect()
 if teleportConnection then teleportConnection:Disconnect()end
 if retryConnection then retryConnection:Disconnect()end
end
local function retryFailed()
 retrying=false;retryError=true;retry.Active=true;retry.Text="Try again"
end
teleportConnection=TeleportService.TeleportInitFailed:Connect(function(who)
 if who==player and retrying then retryFailed()end
end)
retryConnection=retry.Activated:Connect(function()
 if leaving or retrying or isStudio then return end
 if game.PlaceId<=0 then retryFailed();return end
 retrying=true;retryError=false;retry.Active=false;retry.Text="Rejoining..."
 local ok=pcall(function()TeleportService:Teleport(game.PlaceId,player)end)
 if not ok then retryFailed()end
end)
local function message(value)
 return type(value)=="string"and value~=""and value or nil
end
local function leave()
 leaving=true;stageText.Text="Ready to play";retryBox.Visible=false;studioHint.Visible=false
 local from,duration=view.Inflation,Pure.finishDelay(os.clock()-started)
 local begun=os.clock()
 view.puff(.4)
 while gui.Parent do
  local t=os.clock()-begun
  if t>=duration then break end
  view.Inflation=Pure.finish(from,t,duration-Pure.Squash)
  view.draw(reduced and 0 or Pure.clamp01((t-duration+Pure.Squash)/Pure.Squash))
  RunService.RenderStepped:Wait()
 end
 if not gui.Parent then return end
 begun=os.clock()
 if reduced then
  -- Fold everything into the group so it fades as one picture.
  canvas.Active=false
  backdrop.Size=scale2(1,1);backdrop.Position=scale2(0,0)
  stage.ZIndex=20;words.ZIndex=21;stage.Parent=backdrop;words.Parent=backdrop
  while gui.Parent and os.clock()-begun<.3 do
   backdrop.GroupTransparency=Pure.smooth((os.clock()-begun)/.3)
   RunService.RenderStepped:Wait()
  end
  return
 end
 view.split()
 while gui.Parent and os.clock()-begun<Pure.PopTime do
  view.pop(os.clock()-begun)
  RunService.RenderStepped:Wait()
 end
end
while gui.Parent and not leaving do
 local shared=ReplicatedStorage:FindFirstChild("DontDrop")
 local serverReady=shared and shared:GetAttribute("DDServerReady")==true
 local clientReady=player:GetAttribute("DDClientReady")==true
 local balloonReady=player:GetAttribute("DDBalloonReady")==true
 local profileReady=player:GetAttribute("DDProfileLoaded")==true
 local character=player.Character
 local avatarReady=player:GetAttribute("DDAvatarReady")==true and character~=nil and character:GetAttribute("DDStandardAvatar")==true and character:FindFirstChild("HumanoidRootPart")~=nil
 local serverError=shared and message(shared:GetAttribute("DDServerError"))
 local clientError=message(player:GetAttribute("DDClientLoadError"))
 local profileError=message(player:GetAttribute("DDProfileError"))
 local avatarError=message(player:GetAttribute("DDAvatarError"))
 local errorText=serverError or clientError or profileError or avatarError
 local worldProgress=shared and shared:GetAttribute("DDServerProgress")or 0
 if type(worldProgress)~="number"or worldProgress~=worldProgress then worldProgress=0 end
 worldProgress=serverReady and 1 or math.clamp(worldProgress,0,1)
 local artProgress=player:GetAttribute("DDArtProgress")
 if type(artProgress)~="number"or artProgress~=artProgress then artProgress=0 end
 artProgress=balloonReady and 1 or math.clamp(artProgress,0,1)
 local progress=.3*worldProgress+(clientReady and .1 or 0)+.45*artProgress+(profileReady and .1 or 0)+(avatarReady and .05 or 0)
 local readyCount=(serverReady and 1 or 0)+(clientReady and 1 or 0)+(balloonReady and 1 or 0)+(profileReady and 1 or 0)+(avatarReady and 1 or 0)
 gui:SetAttribute("LoadProgress",progress);gui:SetAttribute("StagesReady",readyCount);gui:SetAttribute("LoadError",errorText)
 if progress>lastProgress then
  view.puff(progress-lastProgress)
  lastProgress=progress
 end
 -- The skin only reaches full size in leave(), when it is about to burst.
 view.Target=math.min(.99,math.max(view.Target,progress))
 local elapsed=os.clock()-started
 local slow=elapsed>=60
 local offerRetry=errorText~=nil or slow
 retryBox.Visible=offerRetry and not isStudio and game.PlaceId>0
 studioHint.Visible=offerRetry and isStudio
 if errorText then
  stageText.Text=profileError and "Saved progress is unavailable"or avatarError and "Your avatar couldn't finish loading"or serverError and "The server couldn't finish starting"or "The game couldn't finish starting"
  notice.Text=retryError and "Couldn't reconnect. Please try again."or "Rejoin the game to try again."
 else
  if not shared then stageText.Text="Connecting to the game"
  elseif not serverReady then stageText.Text=message(shared:GetAttribute("DDServerStage"))or "Preparing the lobby"
  elseif not clientReady then stageText.Text="Starting game controls"
  elseif not balloonReady then stageText.Text="Painting the court"
  elseif not profileReady then stageText.Text="Loading your saved progress"
  elseif not avatarReady then stageText.Text="Preparing your avatar"
  else stageText.Text="Ready to play"end
  notice.Text=retryError and "Couldn't reconnect. Please try again."or slow and "This is taking longer than usual. You can keep waiting or retry."
   or '<font color="#FFC531">TIP</font>  '..tips[(firstTip+math.floor(elapsed/4.5))%#tips+1]
 end
 if readyCount==5 and not errorText then leave();break end
 task.wait(.1)
end
disconnect()
gui:Destroy();safeGui:Destroy()
