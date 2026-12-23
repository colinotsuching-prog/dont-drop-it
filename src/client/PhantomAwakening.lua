-- Briar of Night. The same Blender take supplies the world-space skin
-- transforms, moving sockets and eye line for all four shots.
local V,C,A=Vector3.new,CFrame.new,CFrame.Angles
local sin,cos,pi=math.sin,math.cos,math.pi
local mint,sea,blue=Color3.fromHex("94FFDD"),Color3.fromHex("07EE92"),Color3.fromHex("7FD9FF")
local ids=require(game.ReplicatedStorage.DontDrop.CineAssets)
local function ease(a,b,t)
 local k=math.clamp((t-a)/(b-a),0,1)
 return k*k*(3-2*k)
end
local function keyframes(set)
 local keys={}
 for name,channel in set.tracks do
  local track={}
  for i,k in channel do track[i]=C(table.unpack(k)) end
  keys[name]=track
 end
 local bones={}
 return function(t)
  local frame=t*set.fps
  for name,track in keys do
   local i=math.min(#track-1,math.floor(frame)+1)
   bones[name]=track[i]:Lerp(track[i+1],frame-i+1)
  end
  return bones
 end
end
local function makeSky(s)
 local sky=s:part("Midnight",s.origin,Vector3.one,Color3.new(),1)
 local backdrop=Instance.new("BillboardGui")
 backdrop.Name="Squall";backdrop.LightInfluence=0
 backdrop.Parent=sky
 local image=Instance.new("ImageLabel")
 image.Size=UDim2.fromScale(1,1);image.BackgroundTransparency=1
 image.Image="rbxassetid://"..ids.Sky;image.Parent=backdrop
 return function(camera,t)
  local angle=math.tan(math.rad(camera.FieldOfView*.5))
  local aspect=camera.ViewportSize.X/math.max(1,camera.ViewportSize.Y)
  local extent=angle*235*math.max(1,aspect*9/16)
  sky.Position=camera.CFrame*V((t>=2 and -.49 or 0)*extent+.25*t,-extent*.042,-105)
  backdrop.Size=UDim2.fromScale(extent*16/9,extent)
  if t>=2 then backdrop.Size=UDim2.fromScale(extent*2.9,extent*1.22) end
 end
end
local function mist(part,color,size,opacity,life)
 local e=Instance.new("ParticleEmitter")
 e.Name="Sea mist";e.Texture="rbxasset://textures/particles/smoke_main.dds"
 e.Color=ColorSequence.new(color);e.LightEmission=.32;e.LightInfluence=0
 e.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,1-opacity),
  NumberSequenceKeypoint.new(.56,1-opacity*.8),NumberSequenceKeypoint.new(1,1)})
 e.Size=NumberSequence.new(size*.78,size*1.34)
 e.Lifetime=NumberRange.new(life*.72,life);e.Rate=3
 e.Rotation=NumberRange.new(-180,180);e.RotSpeed=NumberRange.new(-22,22)
 e.Speed=NumberRange.new(.5,3);e.SpreadAngle=Vector2.new(85,85)
 e.Parent=part
 e:Emit(3)
 return e
end
-- Independent wake filaments taper away from the moving smoke heads.
local function stream(part,color,width)
 local a,b=Instance.new("Attachment"),Instance.new("Attachment")
 a.Position=V(0,-width,0);b.Position=V(0,width,0)
 a.Parent=part;b.Parent=part
 local trail=Instance.new("Trail")
 trail.Color=ColorSequence.new(color,sea)
 trail.Attachment0=a;trail.Attachment1=b;trail.FaceCamera=true
 trail.Lifetime=.46;trail.MinLength=.025;trail.MaxLength=10
 trail.WidthScale=NumberSequence.new(1,0)
 trail.Transparency=NumberSequence.new(.29,1)
 trail.LightInfluence=0;trail.LightEmission=1;trail.Parent=part
 return trail
end

return function(s)
 local o=s.origin
 local function point(name,x,y,z)
  return s:part(name,o+V(x,y,z),V(.05,.05,.05),sea,1)
 end
 local sky=makeSky(s)
 local water=require(script.Parent.PhantomSea)(s)
 local ship,captain=s.geometry.ship,s.geometry.captain
 local sample=keyframes(captain)
 local hull,body={},{}
 local eyes
 for _,row in ship.parts do
  local part=s:mesh(row)
  if row.neon then part.Color=part.Color:Lerp(Color3.fromHex("03644B"),.52) end
  table.insert(hull,{part,C(table.unpack(row.center))*s:axes(part)})
 end
 for _,row in captain.parts do
  local part=s:mesh(row)
  if row.name=="Eyes" then eyes=part end
  table.insert(body,{part,row.bone,C(table.unpack(row.center))*s:axes(part),row.alpha})
 end
 local lanterns={}
 for i,l in ship.lanterns do
  local bulb=point("Lantern",0,0,0)
  table.insert(hull,{bulb,C(table.unpack(l))})
  lanterns[i]=s:light(bulb,sea,2.6,10)
 end
 local fog={}
 for i=-5,5 do
  local p=point("Wake",5*i,-10,6+sin(i*17)*2)
  local haze=mist(p,Color3.fromHex(i%2==0 and "0C8765" or "27BB87"),12,.22,2.5)
  table.insert(fog,{p,haze,i})
 end
 for _,side in {-1,1} do
  s:light(point("Hull wash",side*14,-5,11),sea,2.75,20)
  local p=point("Mist",side*4,.16,0)
  mist(p,Color3.fromHex("1F946F"),5,.19,3)
  s:light(p,sea,1.3,5.2)
 end
 s:light(point("Moonlit edge",-6,11,-2),blue,1.9,15)
 s:light(point("Moonlit rail",14,19,12),blue,2.1,36)
 s:light(point("Portside",-18,12,10),blue,1.65,32)
 s:light(point("Key",3,8,4),mint,.42,12)
 local gate=point("Undertow",0,.22,0)
 local vortex=s:particles(gate,"Vortex",sea,5,1.25,0)
 vortex.RotSpeed=NumberRange.new(70,110);vortex.Rotation=NumberRange.new(0,180)
 vortex.Transparency=NumberSequence.new(.3,1)
 local deckLight=s:light(gate,sea,0,6)
 local glow=s:light(point("Gaze",0,6.3,1.8),mint,0,4)
 local core=point("Unseal",0,5,-1.25)
 local impact=s:particles(core,"Shockwave",mint,14,.86,0)
 local surge=s:particles(core,"Flames",mint,2,.74,0)
 surge.Speed=NumberRange.new(12,26);surge.SpreadAngle=Vector2.new(180,180)
 local orbit={}
 for i=1,(s.low and 3 or 5) do
  local p=point("Wisp",0,0,0)
  local smoke=mist(p,sea,1.46,.21,.86)
  local fire=s:particles(p,"Flames",mint,1.3,.6,0)
  fire.Transparency=NumberSequence.new(.51,1)
  smoke.Enabled=false;smoke:Clear()
  table.insert(orbit,{p,smoke,fire,stream(p,i%2==0 and mint or sea,.065)})
 end
 local dust=point("Spirit lights",0,3,0)
 dust.Size=V(18,11,9)
 local embers=Instance.new("ParticleEmitter")
 embers.Name="Glowworms";embers.Texture="rbxasset://textures/particles/sparkles_main.dds"
 embers.LightEmission=1;embers.LightInfluence=0;embers.Color=ColorSequence.new(mint,sea)
 embers.Size=NumberSequence.new(.2,.04);embers.Transparency=NumberSequence.new(.15,1)
 embers.Rate=s.low and 10 or 26;embers.Lifetime=NumberRange.new(1,3)
 embers.Speed=NumberRange.new(.6,2.9);embers.SpreadAngle=Vector2.new(30,30)
 embers.Parent=dust
 local rings={}
 for i=1,3 do
  local ring=s:mesh(s.geometry.volt.parts[1])
  ring.Name="Spectral shock";ring.Color=i==2 and sea or mint
  rings[i]=ring
 end
 local flashed=false
 local camera=s.camera
 local lighting=game:GetService("Lighting")
 local deckShot=false
 return function(t)
  if deckShot~=(t>=2) then
   deckShot=t>=2
   lighting.ExposureCompensation=deckShot and -.51 or 0
   for _,lamp in lanterns do lamp.Range=deckShot and 6 or 10 end
  end
  local k=ease(0,2,t)
  local a=ease(2,3.85,t)
  local b=ease(6,6.48,t)
  local burst=ease(7.7,8.3,t)*(1-ease(8.35,9.8,t))
  local base=C(o)
  if t<2 then
   base*=C(-4*(1-k),-6.1*(1-k),-3*(1-k))*A(.035*sin(2*t),.048*(1-k),-.074*(1-k))
  end
  water(t)
  for _,part in hull do part[1].CFrame=base*part[2] end
  for _,f in fog do
   local i=f[3]
   f[1].Position=o+V(i*5+sin(t+i),-10.1+sin(t*2+i)-1.6*(1-k),7+2*cos(2*i+t))
   f[2].Enabled=t<2
  end
  for i,l in lanterns do l.Brightness=2.15+.25*sin(i*4+t*7) end
  local bones=sample(t)
  local show=ease(2.12,2.78,t)
  for _,part in body do
   local p=part[1]
   p.CFrame=base*bones[part[2]]*part[3]
   p.Transparency=1-show*part[4]
  end
  eyes.Color=sea:Lerp(Color3.new(1,1,1),.3*b+.68*burst)
  local face=base*bones.Head*V(0,6.5,.8)
  glow.Parent.Position=face+V(0,.08,.55)
  glow.Brightness=.05*burst*show
  vortex.Enabled=t>1.86 and t<5.7;vortex.Rate=7-4*a
  deckLight.Brightness=ease(1.7,2.65,t)*(2.25+4*(1-a)+burst*4)
  for i,item in orbit do
   local angle=i*2*pi/#orbit+t*(s.calm and 1.4 or 4)+.55*sin(t+i)
   local radius=1.1+1.6*a+.48*sin(2*angle)+burst*2
   local y=.34+a*(2.6+2*sin(i*4+t*1.92))+b*2.4
   local back=b*math.max(0,cos(angle))*radius*1.38
   item[1].Position=o+V(sin(angle)*radius,y,cos(angle)*radius-back)
   local on=t>=2 and t<8.53
   item[2].Enabled=on;item[3].Enabled=on;item[3].Rate=6-3*b
   item[4].Enabled=on and not s.calm
  end
  if t>=8.3 and not flashed then
   flashed=true;impact:Emit(1);surge:Emit(s.low and 7 or 18)
  end
  for i,p in rings do
   local u=math.clamp((t-8.3-(i-1)*.145)/.9,0,1)
   local radius=1.3+14*(1-(1-u)^2)
   p.Size=V(2*radius,.21+u*.75,2*radius)
   p.CFrame=C(o+V(0,i==2 and .24 or 5.7,-.5))*A(i==2 and 0 or 1.42,-u*2,i*.3)
   p.Transparency=(u==0 or u==1) and 1 or .21+.79*u
  end
  local from,aim,fov
  if t<2 then
   from=V(42-8*k,-7+3*k,68-8*k)
   aim=V(-1+1.3*k,4.9,0);fov=45-1.5*k
  elseif t<4 then
   from=V(-2.6+1.8*a,1.18+1.7*a,5.35+1.95*a)
   aim=V(0,1.42+2.88*a,0);fov=68+2*a
  elseif t<6 then
   local u=ease(4,6,t)
   from=V(-3.5+6.1*u,4.38+.82*u,6.95-.4*u)
   aim=V(0,5.7+.22*u,0);fov=51-6*u
  else
   local push=ease(6,8.1,t)
   local recoil=ease(8.3,8.55,t)
   aim=V(0,6.36,.69):Lerp(face-o-V(0,.07,0),.71*b)
   from=V(1.9*(1-b),5.69+.72*b,6.55-1.26*push+1.53*recoil)
   fov=41-4*push+4*recoil
   if not s.calm and t>=8.3 then
    local shake=.15*math.exp(-6*(t-8.3))
    from+=V(sin(t*87),cos(t*126),0)*shake
   end
  end
  local aspect=camera.ViewportSize.X/math.max(1,camera.ViewportSize.Y)
  local framing=math.clamp((t<2 and 1.33 or .86)/aspect,1,t<2 and 1.85 or 1.45)
  -- Keep the camera on the deck, inside the rails on narrow screens.
  fov=math.deg(2*math.atan(math.tan(math.rad(fov*.5))*framing))
  camera.FieldOfView=fov
  camera.CFrame=CFrame.lookAt(o+from,o+aim)
  camera.Focus=C(o+aim)
  s.dof.FocusDistance=(from-aim).Magnitude
  s.dof.InFocusRadius=t<2 and 44 or t<6 and 5 or 2.1
  s.dof.FarIntensity=t<2 and .08 or t<6 and .24 or .46
  if not s.soft then s.bloom.Intensity=.35+burst*.35 end
  sky(camera,t)
 end
end
