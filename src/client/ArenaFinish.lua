-- The art stays in the Blender rotunda's original coordinate system. Only
-- the outside boundary converts to the lobby scale. Never add queryable
-- surfaces here. The original collision, pads and shop anchors stay authoritative.
local Players=game:GetService("Players")
local Run=game:GetService("RunService")
local Motion=require(script.Parent.UIMotion)
local Sculpt=require(script.Parent.ArenaSculptures)
local Balloon=require(script.Parent.BalloonVisual)
local Arena={}
local V,CF,A,hex=Vector3.new,CFrame.new,CFrame.Angles,Color3.fromHex
local pi,sin,cos=math.pi,math.sin,math.cos
local Metal,Light,Wood=Enum.Material.Metal,Enum.Material.Neon,Enum.Material.Wood
local navy,slate,steel="142845","304865","8CA4BB"
local ice,gold,mint,red,orchid="62DFFF","FFB747","55EABC","ED3656","AD83FF"
local function group(parent,name,kind)
 local m=Instance.new(kind or "Folder");m.Name=name;m.Parent=parent;return m
end
local function span(a,b)
 return CFrame.lookAt((a+b)*.5,b)*A(0,pi*.5,0),(b-a).Magnitude
end
local function panel(p,face,w,h)
 local ui=group(p,"Print","SurfaceGui")
 ui.Face=face;ui.SizingMode=Enum.SurfaceGuiSizingMode.FixedSize;ui.CanvasSize=Vector2.new(w,h)
 ui.LightInfluence=.08;ui.MaxDistance=132;ui.Brightness=1.15;ui.ZIndexBehavior=Enum.ZIndexBehavior.Sibling
 return ui
end
local function ink(parent,x,y,w,h,color,rotation)
 local f=Instance.new("Frame")
 f.BorderSizePixel=0;f.Size=UDim2.fromScale(w,h);f.Position=UDim2.fromScale(x,y);f.AnchorPoint=Vector2.new(.5,.5)
 f.BackgroundColor3=hex(color);f.Rotation=rotation or 0;f.Parent=parent;return f
end
local function word(parent,title,x,y,w,h,color)
 local t=Instance.new("TextLabel")
 t.Name="Lettering";t.AnchorPoint=Vector2.new(.5,.5);t.Size=UDim2.fromScale(w,h);t.Position=UDim2.fromScale(x,y)
 t.BackgroundTransparency=1;t.Text=title;t.TextColor3=hex(color);t.TextScaled=true
 t.FontFace=Font.new("rbxasset://fonts/families/GothamSSm.json",Enum.FontWeight.Heavy,Enum.FontStyle.Italic)
 t.Parent=parent;return t
end

function Arena.mount(lobby,ui)
 if lobby:FindFirstChild("ArenaFinish") then return end
 local root=group(lobby,"ArenaFinish")
 local origin=lobby:GetPivot().Position
 local unit=lobby:GetAttribute("LobbyScale") or 1.15
 local function world(cf)return cf.Rotation+cf.Position*unit+origin end
 local function block(parent,name,cf,x,y,z,col,material,shadow)
  local p=Instance.new("Part")
  p.Name=name;p.Anchored=true;p.CanCollide=false;p.CanQuery=false;p.CanTouch=false;p.CastShadow=shadow==true
  p.Size=V(x,y,z)*unit;p.CFrame=world(cf);p.Material=material or Enum.Material.SmoothPlastic
  p.Color=hex(col);p.Parent=parent
  return p
 end
 local function sculpt(parent,kind,cf,h)
  return Sculpt.place(parent,kind,world(cf),h*unit)
 end
 local function oval(parent,name,cf,x,y,z,color,material)
  local p=block(parent,name,cf,x,y,z,color,material)
  p.Shape=Enum.PartType.Ball;return p
 end
 local function lamp(p,color,brightness,radius)
  local l=group(p,"Grazing light","PointLight")
  l.Color=hex(color);l.Brightness=brightness;l.Range=radius*unit;l.Shadows=false
 end
 local court=group(root,"01 • Lacquered maple")
 local shell=group(root,"02 • Grandstand")
 local signs=group(root,"03 • Entrance marquees")
 local winter=group(root,"04 • Winter Cup")
 local motion=group(root,"05 • Displays")
 local anim,glints,lamps={}, {}, {}
 local rand=Random.new(1919)
 -- Break up the old orange surface with staggered maple runs. The long
 -- axis follows the grain. Edge boards stay inside the curved stone inlay.
 local colors={"D19965","D39B68","D8A674","D6A16D","CF965E","CC925F","D29D6A","D89F68"}
 local function board(x0,x1,z,depth)
  local p=block(court,"Maple",CF((x0+x1)/2,.035,z),x1-x0-.015,.028,depth-.012,colors[rand:NextInteger(1,#colors)],Wood)
  p.Reflectance=.057
 end
 for i=-29,29 do
  local z=i*1.07
  local half=math.min(30,math.sqrt(32*32-(math.abs(z)+.535)^2))
  if z< -22 then half=math.max(half,21.55) end
  local x=-half
  local length=rand:NextNumber(5,17)
  while x<half do
   local right=x+length
   if right>=half-4 then right=half end
   board(x,right,z,1.07)
   x=right;length=rand:NextNumber(13,23)
  end
 end
 for i=1,60 do
  local z=-31.565-i*1.6+.8
  local seam=rand:NextNumber(-8,8)
  board(-21.55,seam,z,1.6);board(seam,21.55,z,1.6)
 end
 local function line(cf,w,d,tint,alt)
  return block(court,"Enamel",cf,w,alt and .033 or .025,d,tint or "FFF6D9")
 end
 for _,side in {-1,1} do
  line(CF(20.6*side,.062,-3),.22,40)
  line(CF(21.17*side,.062,-3),.78,40,navy)
  line(CF(21.65*side,.062,-3),.16,40,side<0 and ice or red)
  line(CF(15.02*side,.062,-5),10.94,.21)
  line(CF(5.6*side,.062,-79),.19,96)
  line(CF(6.05*side,.062,-79),.62,96,navy)
  for _,z in {-47,-74,-103} do
   for j=-1,1 do line(CF(5.97*side,.078,z+j*.78)*A(0,.4*side,0),.65,.28,side<0 and ice or red)end
  end
  for i=1,6 do line(CF(side*8,.062,17-1.28*i),.17,.65)end
 end
 for _,z in {-23,17} do
  line(CF(0,.062,z),41.4,.21)
  line(CF(0,.062,z+(z<0 and -.5 or .5)),43.28,.68,navy)
 end
 -- Stencil concentric arcs into a single surface, leaving the live FFA
 -- medallion and its countdown entirely in front of the paint.
 local disk=block(court,"Centre court",CF(0,.076,-5),29,.02,29,navy)
 disk.Transparency=1
 local paint=panel(disk,Enum.NormalId.Top,1536,1536)
 paint.LightInfluence=.6
 for i,r in {9.95,10.4,12.4} do
  local circle=ink(paint,.5,.5,2*r/29,2*r/29,navy)
  circle.BackgroundTransparency=1
  group(circle,"Arc","UICorner").CornerRadius=UDim.new(.5,0)
  local rim=group(circle,"Inlay","UIStroke")
  rim.Thickness=({22,8,10})[i];rim.Color=hex(i==1 and navy or "FFF6DE")
 end
 for i=0,47 do
  local a=pi*i/24
  ink(paint,.5+sin(a)*.392,.5+cos(a)*.392,i%6==0 and .014 or .006,i%6==0 and .044 or .018,i%6==0 and navy or "FFF6DE",-7.5*i)
 end
 for _,s in {-1,1}do
  for i=0,1 do
   line(CF(s*1.22,.07,10.4+i*1.6)*A(0,-s*.42,0),2.88,.51,navy)
  end
 end
 -- Upper gallery with frosted glass sky boxes, timber ribs, steel frames.
 local function window(cf,w,h)
  block(shell,"Transom",cf,w+.45,h+.55,.24,navy,Metal)
  local sky=block(shell,"Winter light",cf*CF(0,0,-.14),w,h,.09,"91BCDA",Light)
  local face=panel(sky,Enum.NormalId.Front,610,310)
  face.Brightness=.84
  local pane=ink(face,.5,.5,1,1,"FFFFFF")
  local g=group(pane,"Sky","UIGradient")
  g.Rotation=90;g.Color=ColorSequence.new(hex("538AC6"),hex("CEF4FF"))
  for i=0,11 do
   local h0=rand:NextNumber(.04,.38)
   ink(pane,(i+.5)/12,1-h0*.5,.089,h0,"799FC0")
  end
  for _,s in {-1,1}do
   ink(pane,.51+s*.046,.5,s<0 and .085 or .018,1.1,"E0F4FF",16).BackgroundTransparency=.8
  end
  block(shell,"Mullion",cf*CF(0,0,-.24),.17,h,.19,slate,Metal)
  block(shell,"Sill",cf*CF(0,-h*.5,0),w+.42,.25,.95,steel,Metal)
 end
 local east=CF(32,0,0)*A(0,pi/2,0)
 for _,x in {-8,0,8}do window(east*CF(x,14.73,0),7.14,6.84)end
 for _,s in {-1,1} do
  local cf=east*CF(12*s,0,-.44)
  block(shell,"Fluted upright",cf*CF(0,10,0),1,20,1,slate,Metal,true)
  block(shell,"Chamfer",cf*CF(0,11,-.52),.23,15,.11,steel,Metal)
  for _,x in {-11.45,-7.7,7.7,11.45} do
   block(shell,"Acoustic fins",east*CF(x+s*.42,7.28,0),.55,6.78,.35,"99502D",Wood)
  end
  local side=CF(-33.6,0,s*13.55)*A(0,-pi/2,0)
  window(side*CF(0,15.5,0),9.93,5.35)
  for i=-4,4 do block(shell,"Wall rib",side*CF(i*1.2,8,.13),.49,8.08,.32,"B98051",Wood)end
  for _,z in {-38,-62,-88,-117}do
   local pier=CF(s*21.33,0,z)*A(0,s*pi/2,0)
   block(shell,"Stanchion",pier*CF(0,11,0),1.02,22,.78,slate,Metal,true)
   block(shell,"Lane light",pier*CF(0,10,-.43),.14,17,.08,s<0 and ice or "FF6365",Light)
   block(shell,"Knee brace",pier*CF(0,21,-2.2)*A(-.77,0,0),.89,6.7,.76,steel,Metal,true)
  end
 end
 -- Beam grid with edge lighting high above the players.
 for _,z in {-20,-10,10,20}do
  local w=math.sqrt(34^2-z^2)*2
  block(shell,"Steel canopy",CF(0,19.88,z),w,.75,.75,slate,Metal)
  for _,s in {-1,1}do
   block(shell,"Baffle trim",CF(s*w*.31,19.47,z),w*.31,.09,.31,"CCECFF",Light)
  end
 end

 local function arch(name,cf,w,h,color,crest)
  local body=block(signs,name,cf,w,h,.64,navy,Metal,true)
  block(signs,"Raised lip",cf*CF(0,0,-.31),w-.2,h-.2,.21,color,Light)
  local face=block(signs,"Screen",cf*CF(0,0,-.45),w-.38,h-.36,.12,"101D3D")
  local art=panel(face,Enum.NormalId.Front,1200,math.floor(1200*(h-.36)/(w-.38)))
  local inked=ink(art,.5,.5,1,1,"FFFFFF")
  local base=group(inked,"Backlit","UIGradient")
  base.Color=ColorSequence.new(hex("0B1931"):Lerp(hex(color),.24),hex("091428"));base.Rotation=70
  for _,s in {-1,1} do
   for i=0,4 do
    local edge=ink(inked,.5+s*(.49-i*.021),.49,.012,.9,color,21)
    edge.BackgroundTransparency=.57+i*.077
   end
   block(signs,"End plate",cf*CF(s*(w*.5+.02),0,0),.32,h+.26,.88,steel,Metal)
  end
  local band=ink(inked,.5,.962,.88,.045,color)
  local gradient=group(band,"Chase","UIGradient")
  gradient.Color=ColorSequence.new({ColorSequenceKeypoint.new(0,hex(color)),ColorSequenceKeypoint.new(.5,Color3.new(1,1,1)),ColorSequenceKeypoint.new(1,hex(color))})
  gradient.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,.9),NumberSequenceKeypoint.new(.5,0),NumberSequenceKeypoint.new(1,.9)})
  table.insert(glints,gradient)
  if crest then sculpt(signs,"Emblem",cf*CF(w*.347,-h*.406,-.54),h*.843)end
  local x=crest and .606 or .5
  word(inked,name,x,.533,crest and .553 or .716,.72,"09132B")
  word(inked,name,x,.49,crest and .553 or .716,.72,"FFFCF0")
  lamp(body,color,.52,h*1.95)
 end
 local front=CF(0,0,-26.77)*A(0,pi,0)
 arch("MATCHES",front*CF(0,16.73,0),24,4.66,ice,true)
 for _,s in {-1,1} do
  local tint=s>0 and ice or "FF586C"
  block(shell,"Wing",front*CF(s*16.64,16.44,.58),9.12,3.28,.63,navy,Metal,true)
  block(shell,"Tower",front*CF(s*20.7,9.93,.3),2.04,19.86,1.48,slate,Metal,true)
  block(shell,"Tower face",front*CF(s*20.7,8.22,-.54),1.62,16.44,.28,navy,Metal)
  block(shell,"Key light",front*CF(s*19.8,7.64,-.55),.21,14.86,.21,tint,Light)
  block(shell,"Base plate",front*CF(s*20.7,1.94,-.33),2.36,3.88,1.81,navy,Metal)
  block(shell,"Trim",front*CF(s*20.7,3.85,-.33),2.41,.16,1.86,tint,Light)
  block(shell,"Flying buttress",front*CF(s*18.19,13.17,.38)*A(0,0,-s*pi*.25),1.05,6.2,.93,slate,Metal)
  for i=0,2 do
   for _,dir in {-1,1}do
    block(shell,"Arrow",front*CF(s*(13.33+1.61*i),16.44+dir*.6,.16)*A(0,0,-dir*s*.58),.49,1.52,.2,tint,Light)
   end
  end
  local wreath=sculpt(winter,"Wreath",front*CF(s*20.7,10,-.69),3.74)
  table.insert(anim,{wreath,wreath:GetPivot(),"Wreath"})
 end
 local function entry(name,x,z,ang,w,y,c)
  local cf=CF(x,0,z)*A(0,math.rad(ang),0)
  arch(name,cf*CF(0,y,-.21),w,3.58,c)
  for _,s in {-1,1}do
   local post=cf*CF(s*(w/2-.24),0,.04)
   local h=y-1.6
   block(shell,"Jamb",post*CF(0,h/2,0),.82,h,.85,navy,Metal,true)
   block(shell,"Portal strip",post*CF(0,h*.59,-.5),.16,h*.72,.18,c,Light)
   for i=0,2 do block(shell,"Entry marks",post*CF(0,.66+i*.53,-.46)*A(0,0,.35*s),.72,.19,.1,c)end
  end
  return cf
 end
 entry("TRAINING",-32.55,0,-90,16.27,14.51,mint)
 local lab=entry("ABILITY LAB",26.19,-19.74,127,17.05,11.62,orchid)
 entry("BALLOONS",26.46,19.21,54,14.14,10.5,"FF875E")
 arch("DON’T DROP IT!",east*CF(0,7.25,-.74),17.8,3.98,gold,true)
 local function strand(frame,width,fall,count)
  local last
  for i=0,count do
   local u=i/count
   local pos=frame*V(width*(u-.5),-fall*4*u*(1-u),0)
   if last then
    local spanCf,length=span(last,pos)
    block(winter,"Bough",spanCf,length+.12,.25,.27,"184942")
   end
   local bulb=oval(winter,"Fairy light",CF(pos-V(0,.3,0)),.31,.43,.31,({"FFCE65","FFF1A8","FF6682","83FFE6"})[1+i%4],Light)
   table.insert(lamps,{bulb,bulb.Color,i})
   last=pos
  end
 end
 for _,s in {-1,1} do
  strand(front*CF(s*10,19.89,-.98),19.6,.66,15)
  local x,z=s*17.85,-23.7
  local h=s<0 and 12.64 or 9.65
  local bank=CF(x,0,z)
  for i=-1,1 do
   oval(winter,"Snowdrift",bank*CF(i*2.09,.03,i%2*1.02),5.16,1.35-i*.34,4.16,"D7ECFF",Enum.Material.Snow)
  end
  sculpt(winter,"Tree",bank*A(0,2.32*s,0),h)
  sculpt(winter,"Gifts",bank*CF(-s*1.26,.22,2.42)*A(0,pi+.29*s,0),2.32)
  lamp(oval(winter,"Pin light",bank*CF(0,1.04,2.62),.28,.28,.28,"FFCF6D",Light),"FFC163",1.18,7.25)
  local endzone=CF(0,0,-126.24)*A(0,pi,0)
  sculpt(winter,"Wreath",endzone*CF(10.6*s,7,-.24),5.48)
 end
 strand(east*CF(0,19.38,-.74),23,1.6,19)
 strand(lab*CF(0,16.86,-.54),15,1.54,12)
 -- Side banners are hung clear of both opening doors and storefronts.
 for _,b in {{1,10.13,red,"01"},{-1,10.13,mint,"02"}} do
  local s=b[1]
  local cf=CF(31.55*s,0,-b[2])*A(0,pi*s*.5,0)
  local p=block(shell,"Championship pennant",cf*CF(0,12,-.17),3.73,11.18,.14,b[3],Enum.Material.Fabric)
  local flag=panel(p,Enum.NormalId.Front,310,916)
  ink(flag,.5,.86,1,.19,navy)
  ink(flag,.5,.73,1,.032,"FFF3DE")
  word(flag,b[4],.5,.47,.92,.32,"FFFFFF")
  for i=0,2 do ink(flag,.5,.1+i*.054,.72,.026,"FFF5D3",-9)end
 end
 local function interactive(p,title,action,kind)
  local prompt=group(p,"Browse","ProximityPrompt")
  prompt.RequiresLineOfSight=false;prompt.MaxActivationDistance=8.5
  prompt.ActionText=action;prompt.ObjectText=title;prompt.GamepadKeyCode=Enum.KeyCode.ButtonX
  prompt:SetAttribute("DontDropPanel",kind)
 end
 local plinth=CF(24.66,0,10.53)
 for i,row in {{1.03,4.6,navy},{1.22,4.52,ice},{1.39,4.53,slate},{1.54,3.93,"C7EDFF"}} do
  local a=block(motion,"Display base",plinth*CF(0,row[1]*.5+(i==1 and 0 or (row[1]-.16)/2),0)*A(0,0,pi/2),i==1 and row[1] or .16,row[2],row[2],row[3],i%2==0 and Light or Metal)
  a.Shape=Enum.PartType.Cylinder
  if i==4 then interactive(a,"Frozen balloon","View in shop","WinterShop");lamp(a,ice,.8,6)end
 end
 local function float(skin,cf,sz,kind)
  task.defer(function()
   local model=Balloon.create(nil,skin)
   if not root.Parent then model:Destroy();return end
   model.Name=skin;model.WorldPivot=CFrame.identity
   model:ScaleTo(sz*unit);model:PivotTo(world(cf))
   model.Parent=motion
   table.insert(anim,{model,world(cf),kind})
  end)
 end
 float("Frozen",plinth*CF(0,5.76,0),.97,"Turntable")
 for i,spec in {{"Classic",-27.9,14.1,-12.97},{"Bubblegum",-29.55,12.74,-11.77},{"LemonPop",-27.34,11.64,-10.54},{"OceanBlue",27.85,15.22,-15.22},{"Classic",26.38,16.57,-16.82},{"LemonPop",28.65,16.72,-13.53},{"Classic",-24.42,11.6,18.54},{"OceanBlue",-22.39,10.4,20.5}} do
  float(spec[1],CF(spec[2],spec[3],spec[4])*A(0,i*.6,0),.68+(i%3)*.085,"Balloon")
 end
 local socket=block(motion,"Flurry",CF(0,18.84,-23.3),36,.1,9,ice)
 socket.Transparency=1
 local flakes=group(socket,"Ice dust","ParticleEmitter")
 flakes.Enabled=false;flakes.Texture="rbxasset://textures/particles/sparkles_main.dds";flakes.Color=ColorSequence.new(hex("C4F9FF"),hex("FFFFFA"))
 flakes.EmissionDirection=Enum.NormalId.Bottom;flakes.LightEmission=.56;flakes.LightInfluence=0
 flakes.Rate=7;flakes.Speed=NumberRange.new(2.2,3.2);flakes.Acceleration=V(1.14,-.28,.24);flakes.Lifetime=NumberRange.new(3,5)
 flakes.RotSpeed=NumberRange.new(-65,50);flakes.Size=NumberSequence.new(.28)
 flakes.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(.15,.14),NumberSequenceKeypoint.new(.74,.22),NumberSequenceKeypoint.new(1,1)})
 local elapsed,time,step=0,0,0
 local connection
 connection=Run.Heartbeat:Connect(function(dt)
  if not root:IsDescendantOf(workspace)then connection:Disconnect();return end
  elapsed+=dt
  local settings=ui.Profile.Settings or {}
  local low=settings.VFXQuality=="Low" or settings.LowEffects
  if elapsed<(low and .083 or .04) then return end
  local char=Players.LocalPlayer.Character
  local hrp=char and char:FindFirstChild("HumanoidRootPart")
  local active=hrp and (hrp.Position-origin).Magnitude<106 and not Motion.Reduced() and not ui.State.InMatch
  flakes.Enabled=active==true and not low
  time+=active and math.min(.12,elapsed) or 0
  elapsed=0
  if not active then return end
  for i,row in anim do
   local model,cf,style=table.unpack(row)
   local t=time*1.25+2.6*i
   if style=="Wreath" then
    model:PivotTo(cf*A(0,0,.064*sin(t)))
   elseif style=="Turntable" then
    model:PivotTo(cf*CF(0,.17*sin(t),0)*A(0,time*.73,0))
   else
    model:PivotTo(cf*CF(.26*cos(t*.52),.43*sin(t),.17*sin(t*.73))*A(0,.18*cos(t),sin(t*.65)*.18))
   end
  end
  for i,g in glints do g.Offset=Vector2.new((time*.42+.54*i)%2-1,0)end
  step+=1
  if not low and not settings.ReducedFlashes and step%4==0 then
   for _,row in lamps do row[1].Color=row[2]:Lerp(hex("FFFADE"),.28+.27*sin(time*2.5+row[3]))end
  end
 end)
end
return Arena
