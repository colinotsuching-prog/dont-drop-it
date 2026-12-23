-- Play the Blender bake in contact space. No asset IDs or editable-mesh budget
-- are needed for these curves. Keep every node and segment for the entire shot.
local Surface=require(script.Parent.VortexSurface)
local motion=require(script.Parent.BlackHoleMotion)
local duration=(#motion.Frames-1)/motion.Rate
local V=Vector3.new
local violet=Color3.fromHex("A033FF")
local hot=Color3.fromHex("FFCAFF")
local taper={0,.32,.78,1,.73,.29,0}

local function sample(u)
 local phase=math.clamp(u,0,1)*(#motion.Frames-1)
 local i=math.min(#motion.Frames-1,math.floor(phase)+1)
 return i,phase-(i-1)
end

local function channel(frames,i,t,column)
 local a,b=frames[i][column],frames[i+1][column]
 return a+(b-a)*t
end

local function part(s,name,color)
 local p=Instance.new("Part")
 p.Name=name
 p.Material=Enum.Material.Neon
 p.Color=color
 p.Anchored=true
 p.CanCollide=false
 p.CanQuery=false
 p.CanTouch=false
 p.CastShadow=false
 p.Transparency=1
 p.Parent=s.model
 return p
end

-- ViewportFrames omit Beams. Render the same centerlines as short strokes
-- there, splitting each span at its Hermite midpoint on the larger preview.
local function stroke(p,a,b,width,opacity)
 local delta=b-a
 local length=delta.Magnitude
 if length<.001 or width<.001 then p.Transparency=1;return end
 local up=math.abs(delta.Y)>.95*length and Vector3.xAxis or Vector3.yAxis
 p.Size=V(width,width*.6,length+.18*width)
 p.CFrame=CFrame.lookAt((a+b)*.5,b,up)
 p.Transparency=1-opacity
end

local function ribbon(s,bake,scale,surface)
 local color=Color3.fromHex(bake.Color)
 local positions,tangents,anchors,segments,veils={},{},{},{},{}
 local viewport=not s.base
 for i=1,7 do
  if not viewport then anchors[i]=s:socket() end
  if i==1 then continue end
  local a=color:Lerp(hot,.55*taper[i-1]^3)
  local b=color:Lerp(hot,.55*taper[i]^3)
  if viewport then
   segments[i]=part(s,"Filament",a:Lerp(b,.5))
   if s.hero then segments[i+6]=part(s,"Filament",b) end
  else
   local beam=Instance.new("Beam")
   beam.Name="Filament"
   beam.Enabled=false
   beam.Attachment0=anchors[i-1]
   beam.Attachment1=anchors[i]
   beam.LightEmission=surface and .75 or .26
   beam.LightInfluence=0
   beam.Brightness=surface and 1.88 or 1.09
   beam.FaceCamera=true
   beam.Segments=s.density<.5 and 3 or 6
   beam.Color=ColorSequence.new(a,b)
   beam.Parent=s.base
   segments[i]=beam
   if not surface and s.density>.75 and not s.soft then
    local veil=beam:Clone()
    veil.Name="Intake veil"
    veil.Color=ColorSequence.new(violet,color)
    veil.Brightness=.77
    veil.Parent=s.base
    veils[i]=veil
   end
  end
 end
 local visible=false
 local frames=bake.Frames
 return function(key,t,energy)
  local opacity=math.clamp(bake.Alpha*energy*s.strength,0,1)
  local width=scale*channel(frames,key,t,22)*(surface and .107 or .68)
  if width<.001 or opacity<.002 then
   if visible then
    for _,segment in segments do
     if viewport then segment.Transparency=1 else segment.Enabled=false end
    end
    for _,veil in veils do veil.Enabled=false end
    visible=false
   end
   return
  end
  for i=1,7 do
   local j=i*3-2
   positions[i]=V(channel(frames,key,t,j),channel(frames,key,t,j+1),channel(frames,key,t,j+2))*scale
  end
  -- Shared tangents give C1 joins across all six cubic spans. The beam's
  -- second control is measured backwards along the *positive* endpoint axis.
  for i=1,7 do
   local t0=(positions[math.min(7,i+1)]-positions[math.max(1,i-1)])*((i==1 or i==7) and 1 or .5)
   tangents[i]=t0
   if not viewport then
    anchors[i].Position=positions[i]
    if t0.Magnitude>.0001 then anchors[i].Axis=t0.Unit end
   end
  end
  local transparency=not viewport and NumberSequence.new(1-opacity)
  local veilAlpha=veils[2] and NumberSequence.new(1-.26*opacity)
  for i=2,7 do
   local segment=segments[i]
   local w0,w1=width*taper[i-1],width*taper[i]
   if viewport then
    local a,b=positions[i-1],positions[i]
    if s.hero then
     local m=(a+b)*.5+(tangents[i-1]-tangents[i])*.125
     stroke(segment,a,m,.75*w0+.25*w1,opacity)
     stroke(segments[i+6],m,b,.25*w0+.75*w1,opacity)
    else
     stroke(segment,a,b,.5*(w0+w1),opacity)
    end
   else
    segment.CurveSize0=tangents[i-1].Magnitude/3
    segment.CurveSize1=tangents[i].Magnitude/3
    segment.Width0=w0
    segment.Width1=w1
    segment.Transparency=transparency
    if not visible then segment.Enabled=true end
    local veil=veils[i]
    if veil then
     veil.CurveSize0=segment.CurveSize0
     veil.CurveSize1=segment.CurveSize1
     veil.Width0=2.15*w0
     veil.Width1=2.15*w1
     veil.Transparency=veilAlpha
     if not visible then veil.Enabled=true end
    end
   end
  end
  visible=true
 end
end

-- Follow the moving paths from the outside tip to the horizon. The last
-- third of each fleck's life traverses the greater part of the path.
local function intake(s,scale)
 local rng=s.random
 for n=1,s:count(38) do
  local frames=motion.Ribbons[1+(5*n)%#motion.Ribbons].Frames
  local start=rng:NextNumber(.28,1.62)
  local life=math.min(2.09-start,rng:NextNumber(.34,.82))
  local lift=rng:NextNumber(-.44,.82)
  local width=scale*rng:NextNumber(.034,.084)
  local edge=rng:NextNumber(1.02,1.32)
  s:mesh("Fang",n%3==0 and violet or hot,start,life,function(u)
   local key,t=sample((start+life*u)/duration)
   local v=6*u^2.35
   local i=math.min(5,math.floor(v))
   local function point(j)
    return V(channel(frames,key,t,j),channel(frames,key,t,j+1),channel(frames,key,t,j+2))
   end
   local a,b=point(1+i*3),point(4+i*3)
   local p=a:Lerp(b,v-i)
   local pos=V(p.X*(1+(edge-1)*(1-u)),p.Y+lift*(1-u),p.Z*(1+(edge-1)*(1-u)))*scale
   local dir=b-a
   local cf=dir.Magnitude>.001 and CFrame.lookAt(pos,pos+dir)*CFrame.Angles(-math.pi/2,0,0) or CFrame.new(pos)
   return cf,V(width,width*(1+7*u*u),width),math.min(1,u*7,(1-u)*8)
  end)
 end
end

-- Brief chains of arcs bridge the intake and the core. Use only the
-- surface's texture-free beams, including on clients without mesh support.
local function discharges(s,scale)
 if not s.base or s.soft then return end
 local rng=s.random
 for i=1,s:count(10) do
  local angle=i*2.3999
  local at=.42+i*.135
  local prev
  for j=0,5 do
   local target=angle+.17*j+rng:NextNumber(-.09,.09)
   local r=(3.85-.46*j)*scale
   local offset=V(math.cos(target)*r,scale*rng:NextNumber(.5,1.85),math.sin(target)*r)
   local anchor=s:socket(offset)
   if prev then
    local beam=Instance.new("Beam")
    beam.Name="Fork"
    beam.Attachment0=prev
    beam.Attachment1=anchor
    beam.Enabled=false
    beam.Color=ColorSequence.new(hot,violet)
    beam.LightEmission=.68
    beam.LightInfluence=0
    beam.Brightness=2
    beam.FaceCamera=true
    beam.Segments=1
    beam.Parent=s.base
    s:add(at+j*.009,.104,function(u)
     beam.Enabled=u<1
     beam.Width0=.038*scale*(1-u)*s.strength
     beam.Width1=beam.Width0*.7
    end)
   end
   prev=anchor
  end
 end
end

local function build(s)
 local scale=s.r/4.7
 local core=part(s,"Event horizon",Color3.new(0,0,0))
 core.Shape=Enum.PartType.Ball
 local curves={}
 local surface=Surface.attach(s,scale)
 local count=surface and (s.base and 9 or 0) or s:count(#motion.Ribbons)
 for i=0,count-1 do
  -- Distribute reduced-quality samples across all layers of the bake.
  local source=motion.Ribbons[1+(5*i)%#motion.Ribbons]
  table.insert(curves,ribbon(s,source,scale,surface))
 end
 intake(s,scale)
 discharges(s,scale)
 if s.base then
  for i,tint in {Color3.fromHex("4D0796"),Color3.fromHex("EC26B6")} do
   s:stamp("Spiral",tint,.1,2.03,function(u)
    local extent=math.min(1,(u*3.6)^1.8,(1-u)*5)
    return math.max(.01,(2.43-i*.24)*s.r*extent),-u*(3+i)-4*u^4,.47*extent
   end)
  end
  -- Single horizontal glint bridges the pinched silhouette and the last ripple.
  local a,b=s:socket(),s:socket()
  local beam=Instance.new("Beam")
  beam.Name="Collapse glint"
  beam.Color=ColorSequence.new(hot)
  beam.FaceCamera=true
  beam.LightEmission=.86
  beam.LightInfluence=0
  beam.Brightness=s.soft and 1 or 3
  beam.Width0=0
  beam.Width1=0
  beam.Attachment0=a
  beam.Attachment1=b
  beam.Parent=s.base
  s:add(2.044,.235,function(u)
   local center=Vector3.yAxis*scale*1.17
   local span=workspace.CurrentCamera.CFrame.RightVector*s.r*.69*math.sin(u^.55*math.pi)
   a.Position=center-span
   b.Position=center+span
   beam.Width0=.083*scale*math.sin(math.pi*u^.45)*s.strength
   beam.Width1=beam.Width0
   beam.Enabled=u<1
  end)
 end
 local spill
 if s.base then
  spill=Instance.new("PointLight")
  spill.Color=violet
  spill.Range=math.min(60,s.r*.78)
  spill.Brightness=0
  spill.Parent=s:socket(V(0,.3*scale,0))
 end
 for _,column in {4,6} do
  s:stamp("Shock",column==4 and violet or hot,0,duration,function(u)
   local key,t=sample(u)
   local radius=channel(motion.Frames,key,t,column)
   return math.max(.01,2*radius*scale),0,channel(motion.Frames,key,t,column+1)
  end)
 end
 local flash=part(s,"Collapse",hot)
 flash.Shape=Enum.PartType.Ball
 s:add(0,duration,function(u)
  local key,t=sample(u)
  local y=channel(motion.Frames,key,t,1)*scale
  local diameter=2*channel(motion.Frames,key,t,2)*scale
  local energy=channel(motion.Frames,key,t,3)
  local burst=channel(motion.Frames,key,t,7)*math.clamp(1-(u*duration-2.1)/.15,0,1)
  if u>=1 then diameter,energy,burst=0,0,0 end
  core.Size=Vector3.one*math.max(.01,diameter)
  core.Position=s.point+V(0,y,0)
  core.Transparency=diameter>.01 and 1-s.strength or 1
  flash.Position=core.Position
  flash.Size=Vector3.one*math.max(.01,burst*scale*.72)
  flash.Transparency=1-math.clamp(burst*s.strength*(s.soft and .22 or 1),0,1)
  if spill then spill.Brightness=(energy*1.65+burst*3)*s.strength*(s.soft and .35 or 1) end
  if surface then surface(key,t,energy) end
  for _,update in curves do update(key,t,energy) end
 end)
end

return build
