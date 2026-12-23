-- Cosmetic accents only. The equipped trail is always respected. High tiers add
-- one small secondary stroke to its path and a brief flourish on verified hits.
local Signature={}
local y=Vector3.yAxis
local white=Color3.new(1,1,1)
local entries={
 Galaxy={"Orbit","D2A7FF","TrailGalaxy","Star"},
 Lava={"Embers","FF9B4E","TrailFire","FireFlipbook"},
 Frozen={"Snow","ACEAFF","TrailFrost","Frost"},
 Cyber={"Circuit","5FF5F4","TrailLightning","Spark"},
 BlackHole={"Inward","BC8CFF","TrailVoid","VortexFlipbook"},
 Celestial={"Crescent","FFE2A3","TrailAir","Star"},
 Golden={"Gems","FFDD74","TrailGolden","Star"},
 Dragon={"Twin","86F3BD","TrailCrimson","Spark"},
 RealityGlitch={"Shift","79F9FA","TrailRainbow","Spark"},
 Eclipse={"Corona","FFB562","TrailFire","FireFlipbook"},
 LivingStorm={"Storm","B8C2FF","TrailLightning","Lightning"},
}
for _,entry in pairs(entries)do entry[2]=Color3.fromHex(entry[2]) end
local function basis(d)
 local right=d:Cross(math.abs(d.Y)>.97 and Vector3.zAxis or y).Unit
 return right,right:Cross(d)
end
function Signature.hit(model,r,p,d,skin)
 local entry=entries[skin or model and model:GetAttribute("Skin") or ""]
 if not entry or not r or r:factor(p)<.4 then return end
 local options=r.Settings()
 if options.ReducedMotion then return end
 local mode,color=entry[1],entry[2]
 d=d and d.Magnitude>.01 and d.Unit or y
 local right,up=basis(d)
 if mode=="Orbit" or mode=="Inward" or mode=="Corona" or mode=="Crescent" then
  local inward=mode=="Inward"
  r:orbit(p,color,inward and 1.8 or .53,.3,{
   EndRadius=inward and .23 or 1.93,Axis=d,Height=.56,
   Turns=mode=="Crescent" and .52 or mode=="Corona" and 1 or 1.32,
   Texture=mode=="Orbit" and "Wisp" or "Wind",Width=inward and .37 or .26,
  })
  if inward then
   r:emit("VortexCurl",p,color,1,0,1.38,.32,d,{Light=.26,Opacity=.44,Spin=true,Fallback="Wisp"})
  elseif mode=="Corona" then
   r:emit("FireFlipbook",p,color,2,3,.93,.32,up,{Opacity=.52})
  else
   r:emit("Star",p,color,4,11,.14,.38,d,{Spin=true,Spread=Vector2.new(80,80)})
  end
 elseif mode=="Storm" or mode=="Circuit" then
  if options.ReducedFlashes then return end
  for _,side in {-1,1} do
   local bend=right*side
   local tip=p+bend*1.3+up*(side*.41)-d*.45
   if mode=="Storm" then r:discharge(p,tip,color,.065)
   else
    local elbow=p+bend*.52-d*.45
    r:beam(p,elbow,color,.056,.16,0,"FluxRibbon")
    r:beam(elbow,tip,color,.046,.18,0,"FluxRibbon")
   end
  end
 elseif mode=="Twin" or mode=="Shift" then
  for _,side in {-1,1} do
   local tint=side==1 and color or (mode=="Twin" and Color3.fromHex("FFD078") or Color3.fromHex("FF72B1"))
   local start=p+right*.29*side
   r:beam(start,start+right*side*1.15+d*1.18,tint,.15,.23,mode=="Twin" and .87*side or 0,"FluxRibbon")
  end
 elseif mode=="Snow" then
  r:emit("Frost",p,color,5,10,.26,.45,up,{Spin=true,Spread=Vector2.new(105,90),Acceleration=-y*7})
 elseif mode=="Embers" then
  r:emit("FireFlipbook",p,color,2,3,1,.31,y,{Opacity=.43})
  r:emit("Spark",p,color,5,8,.08,.32,y,{Spread=Vector2.new(77,66),Velocity=true,Acceleration=y*5})
 elseif mode=="Gems" then
  for _,side in {-1,0,1} do
   r:emit("Star",p+right*.4*side,color,1,8,.19,.43,up+right*side,{Spin=true,Acceleration=-y*8})
  end
 end
end

function Signature.wake(skin,r,p,d,side,up,t,flip)
 local entry=entries[skin]
 if not entry or r.Settings().ReducedMotion then return end
 local mode,color,texture,fallback=table.unpack(entry)
 local start=p-d*1.76
 local radial=side*math.sin(t*9)+up*math.cos(t*9)
 local dir=radial
 local offset=radial*.4
 local life,size=.36,.5
 if mode=="Inward" then offset=radial*.77;dir=-radial
 elseif mode=="Snow" then dir=-y;offset=side*.41*flip;life=.46
 elseif mode=="Embers" then dir=y;offset=side*.19*flip
 elseif mode=="Gems" then dir=up+side*flip;size=.49
 elseif mode=="Crescent" then offset=up*.44;dir=side*flip
 elseif mode=="Corona" then offset=radial*.63;dir=y;size=.66
 elseif mode=="Storm" or mode=="Circuit" then
  if r.Settings().ReducedFlashes then return end
  r:beam(start,start+side*.48*flip-d*1.24,color,.048,.15,mode=="Storm" and .41 or 0,"Lightning")
  return
 elseif mode=="Shift" or mode=="Twin" then
  if flip<0 then color=mode=="Shift" and Color3.fromHex("FE79C8") or Color3.fromHex("FFE795") end
  local a=start+(mode=="Shift" and side*.5 or radial*.38)*flip
  r:beam(a,a-d*.95,color,.085,.19,mode=="Shift" and 0 or .3*flip,"FluxRibbon")
  return
 end
 r:emit(texture,start+offset,white,1,2,size,life,dir,{Fallback=fallback,Opacity=.29,Spin=true,Light=.4,Drag=1})
end

-- Return a local transform about the shared flight origin, never about a
-- decorative mesh's bounding box. Avoid a global brightness or camera change.
function Signature.motion(p,kind,t)
 if kind=="Orbit" or kind=="Vortex" then
  return CFrame.Angles(0,t*(kind=="Orbit" and .87 or -1.45),0)
 elseif kind=="Shift" then
  return CFrame.new(.124*math.sin(t*18)*math.sin(t*2.2)^8,.023*math.sin(t*7),0)
 elseif kind=="Halo" then
  return CFrame.Angles(0,.06*math.sin(t*2.1),.036*math.cos(t*2.3))
 elseif kind=="Pulse" then
  p.Transparency=.14+.13*math.cos(t*3.1)
 elseif kind=="Gleam" then
  p.Transparency=.28-.27*math.cos(t*2.3)^8
 elseif kind=="Flash" then
  p.Transparency=.39-.35*math.cos(t*2.2)^10
 end
 return CFrame.identity
end
return Signature
