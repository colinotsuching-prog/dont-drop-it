-- Compact ellipsoid model for clients without editable geometry. All pieces
-- use the same center, animation attributes and cosmetic tags as the mesh.
local Native={}
local v=Vector3.new
local cream=Color3.fromRGB(255,249,227)
local function piece(model,name,frame,size,color,attribute)
 local p=Instance.new("Part")
 p.Name=name;p.Anchored=true;p.Massless=true;p.CanCollide=false;p.CanTouch=false;p.CanQuery=false
 p.CastShadow=name=="BalloonBody";p.Material=Enum.Material.SmoothPlastic
 p.Color=color;p.Size=size;p.CFrame=frame
 p:SetAttribute(attribute,true)
 p:SetAttribute("OriginalPosition",frame.Position)
 p:SetAttribute("OriginalRotation",frame.Rotation)
 p:SetAttribute("OriginalSize",size)
 local mesh=Instance.new("SpecialMesh");mesh.MeshType=Enum.MeshType.Sphere;mesh.Parent=p
 p.Parent=model
 return p
end

-- Oval appliqués face the actual surface normal of the 3 x 3.76 shell.
local function surface(yaw,elevation,roll)
 local r=math.cos(elevation)
 local outward=v(math.sin(yaw)*r,math.sin(elevation),math.cos(yaw)*r)
 local center=outward*v(1.5,1.88,1.5)
 local normal=(outward/v(1.5,1.88,1.5)).Unit
 return CFrame.lookAt(center,center+normal)*CFrame.Angles(0,0,roll or 0)
end

function Native.build(model)
 model:SetAttribute("NativeBalloon",true)
 piece(model,"BalloonBody",CFrame.identity,v(3,3.76,3),cream,"BalloonBody")
 for _,row in ipairs({{-1.89,.32,.3},{-2.11,.27,.36},{-2.26,.49,.16}})do
  local knot=piece(model,"BalloonKnot",CFrame.new(0,row[1],0),v(row[2],row[3],row[2]),cream,"BalloonBody")
  knot:SetAttribute("BalloonKnot",true)
 end
 for _,side in ipairs({0,math.pi})do
  local shine=piece(model,"BalloonGlint",surface(side-.62,.70,-.2),v(.33,.69,.105),cream,"BalloonGlint")
  shine.Transparency=.10
  piece(model,"BalloonGlint",surface(side-.68,.4),v(.16,.16,.09),cream,"BalloonGlint")
 end
 local start=v(0,-2.29,0)
 for i=1,6 do
  local finish=v(.145*math.sin(i*1.03),-2.29-.405*i,0)
  local frame=CFrame.lookAt((start+finish)*.5,finish)
  piece(model,"BalloonString",frame,v(.052,.052,(finish-start).Magnitude+.055),cream,"BalloonString")
  start=finish
 end
end

function Native.decorate(model,pattern)
 for _,p in model:GetChildren()do
  if p:GetAttribute("BalloonPattern")then p:Destroy()end
 end
 local base=({Smiley="433A46",Stars="FFD894",Cloud="FFF8F0",Watermelon="26764D",Lava="FF964A"})[pattern]
 local function paint(frame,size,hex,signature)
  local p=piece(model,pattern,frame,size,(hex or base) and Color3.fromHex(hex or base) or cream,"BalloonPattern")
  p:SetAttribute("PatternSkin",pattern)
  if signature then p:SetAttribute("Signature",signature) end
  return p
 end
 if pattern=="Smiley"then
  for _,side in ipairs({0,math.pi})do
   for _,sign in ipairs({-1,1})do paint(surface(side+sign*.32,.12),v(.17,.32,.09))end
   for i=-3,3 do paint(surface(side+i*.117,-.28+i*i*.016,i*.29),v(.255,.107,.074))end
  end
 elseif pattern=="Stars"or pattern=="StarParty"then
  for i=0,9 do
   local frame=surface(i*math.pi/5,.51*math.sin(i*2.5+.3),i*.89)
   local length=i%2==0 and .45 or .28
   paint(frame,v(.085,length,.085));paint(frame,v(length*.83,.085,.084))
  end
  if pattern=="Stars" then
   for _,side in {-1,1} do paint(CFrame.new(side*1.7,.2,0),v(.3,.3,.3),"FFE294","Orbit") end
  end
 elseif pattern=="Cloud"then
  for i=0,4 do
   local yaw=i*math.pi*.4;local elevation=.38*math.sin(i*2.6)
   for j=-1,1 do paint(surface(yaw+j*.20,elevation-(j~=0 and .06 or 0)),v(.48,j==0 and .51 or .32,.15))end
  end
 elseif pattern=="Watermelon"or pattern=="CandyStripe"or pattern=="Pearl"then
  -- Four very thin ellipsoids slice the surface into eight curved meridians.
  local tilt=pattern=="Watermelon"and 0 or .35
  for i=0,3 do
   paint(CFrame.Angles(0,0,tilt)*CFrame.Angles(0,i*math.pi/4,0),v(.92,3.81,3.05))
  end
 elseif pattern=="Lava"then
  for i=0,4 do
   local yaw=i*math.pi*.4
   for j=-2,2 do
    local flip=j%2==0 and 1 or -1
    paint(surface(yaw,j*.32,flip*.46),v(.16,.84,.15),nil,"Pulse")
   end
  end
 elseif pattern=="Pastel"then
  for i=0,5 do
   local axis=CFrame.Angles(0,0,.24)*CFrame.Angles(0,i*math.pi/6,0)
   paint(axis,v(.91,3.83,3.06),({"F8B5C7","FFDFAD","D6C0EF","B5E2F6","A0CCE3","F6AFCC"})[i+1])
  end
 elseif pattern=="PolkaDot"then
  for j=-1,1 do
   for i=0,6 do paint(surface((i+j*.5)*math.pi*2/7,j*.55),v(.35,.35,.105),({"FFF5E2","FFE27D","A8ECE3"})[(i+j)%3+1]) end
  end
 elseif pattern=="Basketball"then
  for i=0,1 do paint(CFrame.Angles(0,i*math.pi/2,0),v(.21,3.8,3.04),"33293B") end
  paint(CFrame.identity,v(3.05,.2,3.05),"33293B")
  for _,sign in {-1,1} do paint(CFrame.new(.88*sign,0,0),v(.13,3.16,2.49),"33293B") end
 elseif pattern=="Racing"then
  for j=-1,1 do
   for i=0,9 do
    local f=surface(i*math.pi/5,j*.28)
    local square=paint(f,v(.955,.54,.205),(j+i)%2==0 and "FFF5E2" or "202235")
    square:FindFirstChildOfClass("SpecialMesh").MeshType=Enum.MeshType.Brick
   end
  end
 elseif pattern=="Crystal" or pattern=="Frozen" then
  for j=0,7 do
   local f=surface(j*math.pi/4,.43*math.sin(j*2))
   local gem=paint(f*CFrame.Angles(0,0,math.pi/4),v(.50,.50,.16),pattern=="Crystal" and (j%2==0 and "77CEEA" or "D7AFF9") or "A8EDFF",pattern=="Frozen" and "Gleam" or nil)
   gem:FindFirstChildOfClass("SpecialMesh").MeshType=Enum.MeshType.Brick
   gem.Material=Enum.Material.Glass
   if pattern=="Frozen" then paint(surface(j*math.pi/4,-.89)*CFrame.Angles(.55,0,0),v(.24,1.16,.24),"DEF6FF") end
  end
 elseif pattern=="Cyber" or pattern=="RealityGlitch" then
  for j=1,16 do
   local f=surface(j*math.pi/4+.12*j,.57*math.sin(j*2.31),pattern=="Cyber" and .4*math.sin(j) or 0)
   local line=paint(f,v(.63,.083,.124),j%3==0 and "F77EBD" or "79ECE5",pattern=="Cyber" and "Pulse" or "Shift")
   line:FindFirstChildOfClass("SpecialMesh").MeshType=Enum.MeshType.Brick
   line.Material=Enum.Material.Neon
  end
 elseif pattern=="BlackHole" or pattern=="Eclipse" or pattern=="Celestial" then
  local void=pattern=="BlackHole"
  local eclipse=pattern=="Eclipse"
  local frame=void and CFrame.Angles(.07,0,.28) or eclipse and CFrame.Angles(math.pi/2,0,0) or CFrame.new(0,1.79,0)*CFrame.Angles(0,0,.13)
  local radius=void and 1.95 or eclipse and 1.23 or 1.01
  for j=1,18 do
   local a=j*math.pi/9
   local offset=eclipse and (j%2==0 and -.94 or .94) or 0
   paint(frame*CFrame.Angles(0,a,0)*CFrame.new(0,offset,radius),v(radius*.57,.108,.112),void and "E7AEFF" or "FFD578",void and "Vortex" or "Halo")
  end
  if eclipse then
   for j=0,1 do paint(surface(j*math.pi,.1),v(2.48,2.65,.62),"231D3C") end
  elseif not void then
   for j=0,1 do
    paint(surface(j*math.pi,0),v(1.15,1.23,.27),"FFDF91")
    paint(surface(j*math.pi+.17,.07),v(1.07,1.15,.39),"405B9E")
   end
  end
 elseif pattern=="Crown"then
  paint(CFrame.new(0,1.53,0),v(2.42,.63,2.42),"EE9E27")
  for i=0,7 do
   local f=CFrame.Angles(0,i*math.pi/4,0)*CFrame.new(0,1.81,1)
   paint(f,v(.61,.85,.33),"FFCF54")
   paint(f*CFrame.new(0,0,.185),v(.235,.28,.16),"CA4861","Gleam")
  end
 elseif pattern=="Dragon"then
  for _,side in {0,math.pi} do
   for _,s in {-1,1} do
    local f=surface(side+.32*s,.16,-s*.21)
    paint(f,v(.53,.39,.29),"FFCA6F")
    paint(f*CFrame.new(0,0,-.15),v(.083,.28,.07),"172B32")
    paint(CFrame.Angles(0,side,0)*CFrame.new(.85*s,1.60,.42)*CFrame.Angles(0,0,-s*.44),v(.33,1.38,.38),"FFEEA1")
    for j=0,1 do paint(surface(side+s*.145,-.33-j*.22,.51*s),v(.5,.079,.083),"FDDD96","Pulse") end
   end
  end
 elseif pattern=="LivingStorm"then
  for i=0,8 do
   local a=i*math.pi*2/9
   paint(surface(a,.64),v(.86,.59,.58),i%2==0 and "AB98D4" or "60559C")
   for j=0,1 do paint(surface(a-.14*j,.147-j*.32,(j==0 and -.44 or .41)),v(.084,.75,.088),"A4EAFF","Flash") end
  end
 end
end
return Native
