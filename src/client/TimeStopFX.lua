-- A shared, procedural brass clock for the match HUD and the unlock animation.
-- All marks, including the hands, rotate about the same normalized pivot.
local Run=game:GetService("RunService")
local Audio=require(script.Parent.AudioController)
local Clock={}
local rgb,rel=Color3.fromHex,UDim2.fromScale
local white,ink,gold=rgb("FFFFFF"),rgb("1A0E1A"),rgb("FFC055")
local middle=Vector2.new(.5,.5)
local function element(parent,class,name,x,y,w,h,layer)
 local p=Instance.new(class)
 p.Name=name
 p.BorderSizePixel=0
 p.BackgroundTransparency=1
 p.AnchorPoint=middle
 p.Position=rel(x,y)
 p.Size=rel(w,h)
 p.ZIndex=layer or 1
 p.Parent=parent
 return p
end
local function rect(parent,name,x,y,w,h,color,z)
 local o=element(parent,"Frame",name,x,y,w,h,z)
 o.BackgroundColor3=color
 o.BackgroundTransparency=0
 return o
end
local function wash(parent,angle,colors)
 local seq={}
 for i,c in ipairs(colors) do
  table.insert(seq,ColorSequenceKeypoint.new((i-1)/(#colors-1),rgb(c)))
 end
 local g=Instance.new("UIGradient")
 g.Rotation=angle
 g.Color=ColorSequence.new(seq)
 g.Parent=parent
 return g
end
local brass={"98501B","FFCF59","FFF6BD","AC5813","FFF4A8","D68B25","693714"}
local paper={"AF6527","F8CD7D","FFF8DB","FFE5AD","BF762A"}
local roman={"XII","I","II","III","IV","V","VI","VII","VIII","IX","X","XI"}
local function circle(parent,name,size,color,z)
 local p=rect(parent,name,.5,.5,size,size,color,z)
 local corner=Instance.new("UICorner")
 corner.CornerRadius=UDim.new(.5,0)
 corner.Parent=p
 return p
end
local function label(parent,name,value,x,y,w,h,c,z)
 local l=element(parent,"TextLabel",name,x,y,w,h,z)
 l.Text=value
 l.TextColor3=c
 l.TextScaled=true
 l.FontFace=Font.fromName("Montserrat",Enum.FontWeight.ExtraBold)
 return l
end
local function polar(i,n,r)
 local a=i*2*math.pi/n
 return .5+math.sin(a)*r,.5-math.cos(a)*r
end
local function diamond(parent,x,y,s,layer)
 local d=rect(parent,"Finial",x,y,s,s,white,layer)
 d.Rotation=45
 wash(d,10,brass)
 local face=rect(d,"Inset",.5,.5,.67,.67,white,2)
 wash(face,127,{"71350D","BD751C","FFEAA2","FFFDEF"})
 return d
end
local function hand(dial,length,width,layer)
 local pivot=element(dial,"Frame","Pivot",.5,.5,1,1,layer)
 local h=rect(pivot,"Hand",.5,.5-length*.41,width,length*1.18,ink,1)
 rect(h,"Inlay",.5,.5,.24,.88,gold,2)
 rect(pivot,"Point",.5,.5-length,width*1.44,width*1.44,ink,2).Rotation=45
 rect(pivot,"Counterweight",.5,.5+length*.16,width*1.7,width*1.7,ink,2).Rotation=45
 return pivot
end
local function dial(parent)
 local stage=element(parent,"Frame","AstralClock",.5,.5,1,1,6)
 local shadow=circle(stage,"Shadow",1.05,ink,1)
 shadow.Position=rel(.5,.526)
 shadow.BackgroundTransparency=.45
 local bevel=circle(stage,"Bezel",1,white,2)
 local gleam=wash(bevel,43,brass)
 circle(stage,"Channel",.942,ink,3)
 wash(circle(stage,"InnerBezel",.914,white,4),-25,brass)
 circle(stage,"Lip",.868,ink,5)
 wash(circle(stage,"Enamel",.844,white,6),63,paper)
 circle(stage,"Filigree",.54,rgb("C88C40"),7)
 wash(circle(stage,"Medallion",.525,white,8),63,{"FFECC6","FFF8DF","F2C979"})
 for i=0,59 do
  local hour=i%5==0
  local x,y=polar(i,60,hour and .389 or .396)
  local mark=rect(stage,"Tick",x,y,hour and .010 or .004,hour and .041 or .019,ink,9)
  mark.Rotation=i*6
  if hour then
   local a,b=polar(i,60,.322)
   local l=label(stage,"Roman",roman[i/5+1],a,b,.157,.092,ink,10)
   l.Font=Enum.Font.Garamond
   l.TextStrokeColor3=ink
   l.TextStrokeTransparency=.68
  end
 end
 for i=0,7 do
  local x,y=polar(i,8,.123)
  local ray=rect(stage,"Compass",x,y,.018,i%2==0 and .224 or .145,rgb("D29431"),9)
  ray.Rotation=i*45
  local a,b=polar(i,8,.494)
  diamond(stage,a,b,i%2==0 and .102 or .043,12)
 end
 local hour=hand(stage,.216,.031,13)
 local minute=hand(stage,.326,.018,14)
 local seconds=element(stage,"Frame","Second",.5,.5,1,1,15)
 rect(seconds,"Needle",.5,.339,.007,.474,rgb("A8480A"),1)
 circle(stage,"Hub",.098,ink,16)
 wash(circle(stage,"Rivet",.071,white,17),45,brass)
 return {Root=stage,Hour=hour,Minute=minute,Second=seconds,Gleam=gleam}
end
local function pose(clock,turn,second)
 clock.Hour.Rotation=-58+turn*.135
 clock.Minute.Rotation=54+turn
 clock.Second.Rotation=second
 clock.Gleam.Rotation=43+turn*.15
end
local function smooth(x)
 x=math.clamp(x,0,1)
 return x*x*(3-2*x)
end
local function hoop(parent,thickness,z)
 local ring=circle(parent,"Ripple",1,gold,z)
 ring.BackgroundTransparency=1
 local stroke=Instance.new("UIStroke")
 stroke.Thickness=thickness
 stroke.Color=white
 stroke.Parent=ring
 wash(stroke,40,brass)
 return ring,stroke
end

function Clock.reveal(parent,done,settings)
 local soft=settings.ReducedMotion
 local stage=element(parent,"CanvasGroup","TimeStopReveal",.5,.5,1,1,70)
 stage.Active=true
 local backdrop=rect(stage,"Dusk",.5,.5,1,1,white,1)
 wash(backdrop,51,{"070718","252044","56305A","1B1432","090719"})
 backdrop.BackgroundTransparency=.06
 local clock=dial(stage)
 local orbit=element(stage,"Frame","Orrery",.5,.49,1,1,3)
 local arcs,sparks={},{}
 for i=1,4 do
  local r,s=hoop(orbit,i==2 and 3 or 1,1)
  arcs[i]={r,s}
 end
 for i=1,(settings.LowEffects and 18 or 46) do
  local s=i%5==0 and .024 or .009
  local spark=rect(orbit,"Mote",.5,.5,s,s,i%3==0 and gold or rgb("FFF4AA"),2)
  sparks[i]=spark
 end
 local heading=label(stage,"Heading","M Y T H I C",.5,.097,.7,.056,white,9)
 wash(heading,9,{"DCA134","FFF6BA","FFB634"})
 local tick=0
 local start=os.clock()
 local connection
 local function cancel()
  if connection then connection:Disconnect();connection=nil end
  stage:Destroy()
 end
 connection=Run.RenderStepped:Connect(function()
  if not stage.Parent or not parent:IsDescendantOf(game) then cancel();return end
  local t=os.clock()-start
  if t>=2.1 then cancel();done();return end
  local span=math.min(parent.AbsoluteSize.X,parent.AbsoluteSize.Y)
  local grow=smooth(t/.47)
  local impact=smooth((t-1.16)/.13)
  local release=smooth((t-1.64)/.46)
  local travel=math.min(1,t/1.16)
  local scale=soft and .58 or .32+.238*grow+.084*impact+.67*release^3
  local size=math.max(1,span*scale)
  clock.Root.Size=UDim2.fromOffset(size,size)
  clock.Root.Position=rel(.5,.516)
  orbit.Position=clock.Root.Position
  orbit.Size=clock.Root.Size
  orbit.Rotation=soft and 0 or travel*63+release*13
  local turn=soft and 0 or (travel^1.8-1)*870
  pose(clock,turn,turn*1.72+6*math.floor(release*4))
  for i,row in arcs do
   local s=1.03+i*.16+(soft and 0 or (impact+release)*.105*i)
   row[1].Size=rel(s,s)
   row[2].Transparency=math.clamp(.25+.12*i-.22*impact,0,1)
  end
  for i,mote in sparks do
   local radius=.63+(i*71%53)/57
   if not soft then radius+=.32*(1-travel)+release*.56 end
   local x,y=polar(i*13,#sparks,radius)
   mote.Position=rel(x,y)
   mote.Rotation=45
   mote.BackgroundTransparency=.24+.23*math.cos(i+travel*6)
  end
  local beat=math.floor(travel^1.45*7)+1
  if tick~=beat then
   tick=beat
   if beat==8 then
    Audio:play("HitBass",nil,.82,.65)
    Audio:play("Perfect",nil,.4,.78)
   else Audio:play("Click",nil,.24,1.2+.12*beat) end
  end
  stage.GroupTransparency=math.max(1-smooth(t/.18),smooth((t-1.87)/.23))
 end)
 return cancel
end

-- The stop belongs to one client view. Never stop the physics clock for
-- other arenas. Preserve individual emitter rates, including half-speed FX.
local Player=game:GetService("Players").LocalPlayer
local function hold(state,obj)
 if obj:IsA("ParticleEmitter") then
  if state.Particles[obj]==nil then state.Particles[obj]=obj.TimeScale end
  obj.TimeScale=0
 elseif obj:IsA("Beam") then
  if state.Beams[obj]==nil then state.Beams[obj]=obj.TextureSpeed end
  obj.TextureSpeed=0
 end
end
local function suspend(state,folder)
 for _,obj in folder:GetDescendants() do hold(state,obj) end
 table.insert(state.Links,folder.DescendantAdded:Connect(function(obj)
  hold(state,obj)
 end))
end
local function suspendActor(state,model)
 if not model or not model.Parent then return end
 suspend(state,model)
 state.Frozen[model]=true
 local animator=model:FindFirstChildWhichIsA("Animator",true)
 if not animator then return end
 local function pause(track)
  if state.Tracks[track]==nil then state.Tracks[track]=track.Speed end
  track:AdjustSpeed(0)
 end
 for _,track in animator:GetPlayingAnimationTracks() do pause(track) end
 table.insert(state.Links,animator.AnimationPlayed:Connect(pause))
end
local function release(state)
 if state.Released then return end
 state.Released=true
 state.Owner.Runtime.Suspended=false
 if state.Owner.Stasis==state then state.Owner.Stasis=nil end
 for _,link in state.Links do link:Disconnect() end
 for emitter,speed in state.Particles do if emitter.Parent then emitter.TimeScale=speed end end
 for beam,speed in state.Beams do if beam.Parent then beam.TextureSpeed=speed end end
 for track,speed in state.Tracks do
  if track.IsPlaying and track.Speed==0 then track:AdjustSpeed(speed) end
 end
end
local function destroy(state)
 release(state)
 if state.Frame then state.Frame:Disconnect() end
 state.Screen:Destroy()
 state.World:Destroy()
 state.Grade:Destroy()
 state.Blur:Destroy()
 if state.Owner.TimeView==state then state.Owner.TimeView=nil end
end
function Clock.clear(fx)
 if fx.TimeView then destroy(fx.TimeView) end
end
local function marked(parent,model)
 if not model then return end
 local h=Instance.new("Highlight")
 h.Adornee=model
 h.DepthMode=Enum.HighlightDepthMode.Occluded
 h.OutlineColor=rgb("FFDB71")
 h.FillColor=rgb("E08A21")
 h.OutlineTransparency=.12
 h.FillTransparency=.65
 h.Parent=parent
end
local function part(parent,name,cf,size,color)
 local p=Instance.new("Part")
 p.Name=name
 p.Anchored=true
 p.CanCollide=false
 p.CanTouch=false
 p.CanQuery=false
 p.CastShadow=false
 p.Material=Enum.Material.Neon
 p.Size=size
 p.CFrame=cf
 p.Color=color
 p.Parent=parent
 return p
end
local function front(state,position)
 -- A thin glass front refracts the arena. Short brass strokes mark
 -- its intersection with the court and stay visible on mobile graphics.
 local world=state.World
 if not state.Soft then
  local lens=part(world,"Refraction",CFrame.new(position),Vector3.one,white)
  lens.Shape=Enum.PartType.Ball
  lens.Material=Enum.Material.Glass
  lens.Transparency=.91
  state.Lens=lens
 end
 local count=state.Lite and 24 or 48
 for i=1,count do
  local cf=CFrame.new(position-Vector3.yAxis*2.86)*CFrame.Angles(0,i*math.pi*2/count,0)
  local p=part(world,"Ripple",cf,Vector3.one,i%4==0 and white or gold)
  p.Transparency=1
  state.Ring[i]={Part=p,Frame=cf}
 end
 local lamp=part(world,"Highlight",CFrame.new(state.Target),Vector3.one,gold)
 lamp.Transparency=1
 local light=Instance.new("PointLight")
 light.Range=14
 light.Color=gold
 light.Parent=lamp
 state.Light=light
 local rng=Random.new(170)
 for i=1,state.Lite and 14 or 45 do
  local size=rng:NextNumber(.024,.098)
  local p=part(world,"Suspended",CFrame.new(state.Target)*CFrame.Angles(0,rng:NextNumber(0,6.28),.72)
   *CFrame.new(rng:NextNumber(-4,5),rng:NextNumber(-3,4),rng:NextNumber(2,11)),Vector3.new(size,2.1*size,size),gold)
  p.Transparency=.16
 end
end
local function wave(state,t)
 local a=math.clamp(t/.56,0,1)
 if a==1 and state.FinishedWave then return end
 state.FinishedWave=a==1
 local radius=2+(.35*a+.65*a*a)*42
 if state.Lens then
  state.Lens.Size=Vector3.one*radius*2
  state.Lens.Transparency=.898+.102*a
 end
 for i,row in state.Ring do
  local r=radius*(i%4==0 and .93 or 1)
  row.Part.CFrame=row.Frame*CFrame.new(0,i%4==0 and .5 or .18,-r)
  row.Part.Size=Vector3.new(6.18*r/#state.Ring,i%4==0 and .32 or .12,.13)
  row.Part.Transparency=.18+.82*a
 end
end
local function resume(state,now)
 if state.Released then return end
 release(state)
 state.ReturnAt=now
 state.FinishedWave=false
 state.Caption.Text="TIME RESUMES"
 if state.Screen.Parent then
  Audio:play("Click",nil,.82,.69)
  Audio:play("Perfect",nil,.41,1.52)
 end
end
function Clock.event(fx,data)
 local state=fx.Stasis
 if not state or data.Until~=state.Until then return end
 if data.Kind=="TimeResume" then
  resume(state,workspace:GetServerTimeNow())
 end
end
local function draw(state)
 if not state.Screen.Parent then destroy(state);return end
 local now=workspace:GetServerTimeNow()
 local t=math.max(0,now-state.Started)
 if now>=state.Until then resume(state,now) end
 local back=state.ReturnAt and (now-state.ReturnAt) or 0
 if back>=.42 then destroy(state);return end
 local fade=smooth(back/.405)
 local wind=smooth(t/.29)
 local pulse=state.Soft and 0 or math.sin(math.min(1,t/.38)*math.pi)^2
 local amount=(.4+.6*wind)*(1-fade)
 state.Grade.TintColor=white:Lerp(rgb("BFABD9"),amount)
 state.Grade.Saturation=-.64*amount
 state.Grade.Brightness=-.117*amount
 state.Grade.Contrast=.145*amount
 state.Blur.Size=state.Soft and 0 or 9*pulse+5*math.sin(math.min(1,back/.35)*math.pi)^2
 state.Light.Brightness=amount*2.5+pulse*2
 wave(state,state.ReturnAt and back*.56/.42 or t)
 local size=state.Screen.AbsoluteSize
 local span=math.min(size.X,size.Y)
 -- The ground front can pass behind a close camera. Continue its edge
 -- across the screen as the second hand stops and starts again.
 local elapsed=state.ReturnAt and back/.42 or t/.66
 for i,ripple in state.Ripples do
  local a=math.clamp((elapsed-(i-1)*.09)*1.18,0,1)
  local ring,stroke=ripple[1],ripple[2]
  ring.Visible=a>0 and a<1
  if ring.Visible then
   local d=span*(.19+2.65*a^1.4)
   ring.Size=UDim2.fromOffset(d,d)
   stroke.Transparency=.22+.78*a
   stroke.UIGradient.Rotation=35*i+115*a
  end
 end
 local compact=state.Soft and 1 or smooth((t-.32)/.38)
 local diameter=(span*.286*(1-compact)+math.clamp(span*.132,54,124)*compact)
 local x,y=.5+compact*.26,.36-compact*.108
 state.Dial.Root.Size=UDim2.fromOffset(diameter,diameter)
 state.Dial.Root.Position=rel(x,y)
 pose(state.Dial,state.Soft and 0 or (wind-1)*285,wind*180+math.floor(back*12)*6)
 state.Caption.Position=UDim2.new(x,0,y,diameter*.72+3)
 state.Caption.Size=UDim2.fromOffset(math.clamp(span*.25,104,195),math.clamp(span*.04,14,27))
 state.Panel.GroupTransparency=math.max(fade,1-smooth(t/.08))
 local progress=math.clamp((state.Until-now)/(state.Until-state.Started),0,1)
 state.Bar.Size=rel(progress,1)
end

function Clock.start(fx,data)
 Clock.clear(fx)
 local now=workspace:GetServerTimeNow()
 if not data.Until or data.Until<=now then return end
 local screen=Instance.new("ScreenGui")
 screen.Name="Chronostasis"
 screen.ResetOnSpawn=false
 screen.DisplayOrder=32
 screen.ZIndexBehavior=Enum.ZIndexBehavior.Sibling
 screen.Parent=Player.PlayerGui
 local panel=element(screen,"CanvasGroup","Clock",.5,.5,1,1,2)
 local state={Owner=fx,Started=data.Started or now,Until=data.Until,Target=data.Target,Caster=data.UserId,
  Particles={},Beams={},Tracks={},Links={},Frozen={},Ring={},Ripples={},Screen=screen,Panel=panel,
  Soft=fx.Settings.ReducedMotion or fx.Settings.ReducedFlashes,Lite=fx.Settings.LowEffects,
  Dial=dial(panel),World=Instance.new("Folder"),Grade=Instance.new("ColorCorrectionEffect"),Blur=Instance.new("BlurEffect")}
 fx.TimeView=state
 fx.Stasis=state
 fx.Runtime.Suspended=true
 state.World.Name="StoppedTime"
 state.World.Parent=workspace
 state.Grade.Parent=workspace.CurrentCamera
 state.Blur.Size=0
 state.Blur.Parent=workspace.CurrentCamera
 local edge=rect(panel,"Twilight",.5,.5,1,1,rgb("180D29"),1)
 local shade=Instance.new("UIGradient")
 local point=NumberSequenceKeypoint.new
 shade.Transparency=NumberSequence.new({point(0,.49),point(.24,1),point(.76,1),point(1,.49)})
 shade.Parent=edge
 if not state.Soft then
  for i=1,3 do
   local ring,stroke=hoop(panel,i==2 and 3 or 1.3,2)
   ring.Position=rel(.5,.36)
   state.Ripples[i]={ring,stroke}
  end
 end
 local caption=label(panel,"Status","TIME STOP",.5,.6,.3,.04,rgb("FFE594"),9)
 caption.TextStrokeColor3=ink
 caption.TextStrokeTransparency=.07
 caption.BackgroundColor3=rgb("17112D")
 caption.BackgroundTransparency=.12
 local track=rect(caption,"Remaining",.5,1.12,.995,.105,ink,2)
 state.Bar=rect(track,"Fill",0,.5,1,1,white,3)
 state.Bar.AnchorPoint=Vector2.new(0,.5)
 wash(state.Bar,0,brass)
 state.Caption=caption
 suspend(state,fx.Folder)
 for _,model in data.Characters or {} do suspendActor(state,model) end
 marked(state.World,data.PreviewBalloon or fx.BalloonTemplate)
 front(state,data.Position)
 Audio:play("HitBass",nil,.72,.59)
 Audio:play("Click",nil,.68,1.45)
 draw(state)
 state.Frame=Run.RenderStepped:Connect(function()
  local ok,err=pcall(draw,state)
  if not ok then destroy(state);warn("Clock stopped",err) end
 end)
end
return Clock
