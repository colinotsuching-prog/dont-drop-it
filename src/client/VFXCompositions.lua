-- Ability choreography. Effect lifetimes come from server time. Only the
-- renderer owns these envelopes, never the actual velocity, reach or cooldown.
local Config=require(game.ReplicatedStorage.DontDrop.VFXConfig)
local P=Config.Palette
local C={}
local up=Vector3.yAxis
local white=Color3.fromHex("FCFBFF")
local ice=Color3.fromHex("96E6FF")
local violet=Color3.fromHex("AC75FF")
local pink=Color3.fromHex("FF69B6")
local red=Color3.fromHex("FF3457")
local gold=Color3.fromHex("FFBE4D")
local mint=Color3.fromHex("84FFCA")
local ink=Color3.fromHex("271942")
local armed={SuperHit=gold,Curveball=ice,BalloonSplit=pink,WallBounce=mint,ChaosHit=red}
local fields={BalloonFreeze=1.2, BlackHole=1.8, GravityFlip=1.4}
local function direction(v)
 return v and v.Magnitude>.001 and v.Unit or -Vector3.zAxis
end
function C.frame(p,d)
 d=direction(d)
 return CFrame.lookAlong(p,d,math.abs(d.Y)>.99 and Vector3.zAxis or up)
end
local function getHand(actor,left)
 if not actor then return end
 return actor:FindFirstChild(left and "LeftHand" or "RightHand") or actor:FindFirstChild(left and "Left Arm" or "Right Arm")
end
function C.burst(R,p,d,color,size,seconds)
 R:emit("BlazeBurst",p,color,1,0,size,seconds,d,{Light=.45,Opacity=.04,Brightness=2.1,Flash=true})
 if size>=4.5 then
  R:emit("Flash",p,white,1,0,.62,.16,d,{Light=.72,Opacity=.05,Flash=true})
 end
 R:emit("Spark",p,color,math.ceil(size*2),13,.21,seconds,d,{Velocity=true,Spread=Vector2.new(42,42)})
end
function C.smoke(R,p,d,color,size,seconds)
 R:emit("InkPlume",p,color,1,2,size,seconds,d,{Light=0,Smoke=true,Rotation=0,Opacity=.33,Drag=1.8})
end
-- Tapered spokes in the plane of impact. Give each spoke a unique length and tilt.
function C.spokes(R,cf,color,length,count,lightning)
 for i=1,count do
  local angle=i*2.4+.34
  local reach=length*(.72+.28*math.sin(11*i))
  local v=cf:VectorToWorldSpace(Vector3.new(math.cos(angle),math.sin(angle),-.28-.4*math.cos(5*i))).Unit
  R:beam(cf.Position+v*.17,cf.Position+v*reach,color:Lerp(white,i%3*.29),lightning and .68 or .22,.22+i%3*.045,.28,lightning and "ArcFork" or "FluxRibbon")
 end
end
function C.dropCharge(fx)
 if fx.ChargeHalo then fx.ChargeHalo.release();fx.ChargeHalo=nil end
 fx.ChargeAt=nil;fx.ChargeStage=nil;fx.ChargeActor=nil
end
-- A new launch clears all ball effects. Arming the next hit is personal,
-- so a teammate hitting the ball must not consume somebody else's visuals.
function C.reset(fx)
 C.dropCharge(fx)
 fx.Flights={};fx.Hands={};fx.Reach={};fx.BallPosition=nil;fx.BallVelocity=nil
end
local function envelope(fx,group,key,duration,interval,locate,step,expire)
 local marker={}
 local slots=fx[group]
 slots[key]=marker
 local function track()
  if fx[group]==slots and slots[key]==marker then return locate() end
  return nil
 end
 local R=fx.Runtime
 local nextAt=0
 local function update(t)
  local p=track()
  if not p then return false end
  local factor=R:factor(p)
  if t>=nextAt and factor>0 and t<.96 then
   nextAt=t+interval*(factor<.6 and 1.65 or 1)/duration
   step(p,t,track)
  end
  return true
 end
 update(0)
 R:job(duration,update,function()
  local p=track()
  if slots[key]==marker then slots[key]=nil end
  if p and expire and R:factor(p)>0 then expire(p) end
 end)
end
-- One ring closes around the hand. Its colour is the hit it will make: sky,
-- sun, red, then grape for an overcharge. Each step ticks, a full charge pops.
local stages={P.Sky,P.Sun,P.Red,P.Red,P.Grape,P.Grape}
local function stageOf(power)
 if power>1 then return power>=2 and 6 or 5 end
 if power==1 then return 4 end
 return power>Config.Power.Strong and 3 or power>Config.Power.Medium and 2 or 1
end
function C.charge(fx,actor,power,active)
 local hand=active and getHand(actor)
 if not hand then
  if fx.ChargeAt then C.dropCharge(fx) end
  return
 end
 local R,p=fx.Runtime,hand.Position
 local now=os.clock()
 local first=not fx.ChargeAt
 fx.ChargeAt=fx.ChargeAt or now
 fx.ChargeActor=actor
 local stage=stageOf(power)
 local color=stages[stage]
 local frame=R.facing(p)
 if stage~=fx.ChargeStage then
  local function track()return hand.Parent and hand.Position or nil end
  local full=stage==4 or stage==6
  if first then R:ring(frame,color,P.Ink,1.3,.2,.1,{From=1.7,Track=track,Minor=true})
  else R:ring(frame,color,P.Ink,full and 2.1 or 1.6,full and .3 or .2,full and .24 or .14,{Track=track,Minor=not full}) end
  if full then R:spikes(frame,P.Sun,P.Ink,6,1.25,2.5,.38,.26,{Flash=true,Track=track}) end
  fx.ChargeStage=stage
 end
 -- Low quality can be full for a moment. Try again on a later frame.
 if not fx.ChargeHalo then fx.ChargeHalo=R:halo(p) end
 if not fx.ChargeHalo then return end
 local u=math.clamp(stage>4 and power-1 or power,0,1)
 local throb=u>=1 and not R.Settings().ReducedMotion and .07*math.sin(now*16) or 0
 fx.ChargeHalo.draw(frame,color,P.Ink,1.3-.55*u+throb,(stage>4 and .13 or .07)+.13*u)
end
local function arm(fx,k,actor,data,duration)
 local R=fx.Runtime
 local color=armed[k] or mint
 local reach=k=="LongArms"
 local hand=getHand(actor)
 local function locate()
  if not hand then return data.Position end
  return hand.Parent and hand.Position or nil
 end
 envelope(fx,reach and "Reach" or "Hands",data.UserId or 0,duration,.36,locate,function(p,t,track)
  local d=direction(data.Direction)
  local cf=C.frame(p,d)
  if t==0 then
   C.burst(R,p,d,color,2.3,.24)
   R:ring(R.facing(p),color,P.Ink,1.7,.3,.2,{From=1.5,Track=track})
  end
  if reach then
   for _,left in {true,false} do
    local wrist=getHand(actor,left)
    local elbow=actor and actor:FindFirstChild(left and "LeftLowerArm" or "RightLowerArm")
    local at=wrist and wrist.Position or p
    local along=elbow and direction(at-elbow.Position) or -up
    R:orbit(at,mint,.6,.32,{Axis=along,Height=-.45,Turns=.88,EndRadius=.27,Width=.19,Track=function()return wrist and wrist.Parent and wrist.Position end})
    if elbow then R:beam(elbow.Position,at,white,.18,.22,.12,"FluxRibbon") end
   end
  elseif k=="SuperHit" then
   R:orbit(p,gold,1.18,.37,{Axis=d,EndRadius=.16,Turns=1.18,Width=.38,Track=track,Texture="FluxRibbon"})
   R:emit("FireFlipbook",p,gold,1,.4,1.6,.39,up,{Track=track,Opacity=.34})
  elseif k=="Curveball" then
   R:mesh("GaleCut",cf* CFrame.Angles(0,0,-.7),ice,.47,.34,-1.6,nil,{Track=track})
  elseif k=="WallBounce" then
   local tip=p+d*.9
   for _,s in {-1,1} do R:beam(tip,p+cf.RightVector*.8*s,mint,.26,.33,.12,"FluxRibbon") end
  elseif k=="ChaosHit" then
   C.spokes(R,cf*CFrame.Angles(0,0,t*18),red,1.65,3,true)
   R:discharge(p,p+cf.RightVector*math.cos(t*26)+up*.92,red,.045)
   C.smoke(R,p,-d,ink,1.6,.42)
  elseif k=="BalloonSplit" then
   for _,s in {-1,1} do R:orbit(p,pink,.35,.41,{Axis=d,Phase=s*math.pi*.5,Turns=.55,EndRadius=.83,Width=.2,Track=track}) end
  else
   R:emit("VortexCurl",p,violet,1,0,2.1,.45,d,{Track=track,Opacity=.42})
   R:emit("Wisp",p,ice,2,4,.62,.39,-d,{Smoke=true,Opacity=.59})
  end
 end,function(p)R:emit("Spark",p,color,3,2,.16,.32,-up,{Drag=1}) end)
end
function C.release(fx,data,p,d)
 local k,R=data.Ability,fx.Runtime
 fx.Flights={}
 fx.Hands[data.UserId or 0]=nil
 local cf=C.frame(p,d)
 if k=="BalloonSplit" then
  for _,side in {-1,1} do
   R:beam(p,p+d*2+cf.RightVector*side*3.5,pink,.36,.36,side*1.1,"FluxRibbon")
  end
 elseif k=="Curveball" or k=="ChaosHit" then
  local lifetime=k=="Curveball" and 2.4 or 2.2
  local function locate()return fx.BallPosition end
  envelope(fx,"Flights",k,lifetime,.19,locate,function(at,t,track)
   local v=direction(fx.BallVelocity or d)
   local basis=C.frame(at,v)
   if k=="Curveball" then
    R:mesh("GaleCut",basis*CFrame.Angles(0,0,-.6),ice,.33,.68,-1.5,-v*1.9,{Track=track,Alpha=.65})
    R:beam(at-basis.RightVector*1.3,at-v*2.5-basis.RightVector*2.1,ice,.3,.23,1,"FluxRibbon")
   else
    local side=math.sin(t*18)>0 and 1 or -1
    R:beam(at-v*.6,at-v*3+basis.RightVector*side*2,side>0 and violet or red,.9,.26,.35,"ArcFork")
    C.smoke(R,at-v*1.6,-v,ink,1.9,.34)
   end
  end)
 elseif k=="WallBounce" then
  R:mesh("GaleCut",cf,mint,.5,.64,.9,d*1.5)
  envelope(fx,"Flights",k,14,.19,function()return fx.BallPosition end,function(at,_,track)
   local v=direction(fx.BallVelocity or d)
   R:mesh("GaleCut",C.frame(at,v),mint,.26,.59,.18,-v*2,{Track=track,Alpha=.51})
  end)
 end
end
local function field(fx,data,duration)
 local R,k=fx.Runtime,data.Kind
 local function locate()
  if k=="BlackHole" then return data.Target end
  return fx.BallPosition or data.Target
 end
 envelope(fx,"Flights",k,duration,.29,locate,function(p,t,track)
  if k=="BalloonFreeze" then
   if t==0 then
    R:emit("IceBranches",p,ice,1,0,6.5,duration,up,{Track=track,Rotation=0,Opacity=.08})
    R:emit("Frost",p,white,10,8,.38,.45,up,{Spread=Vector2.new(165,165)})
   end
   R:emit("SmokeFlipbook",p-up*1.25,ice,2,2.4,2.3,.46,-up,{Smoke=true,Opacity=.5})
   R:orbit(p,ice,1.82,.35,{Track=track,Turns=.52,EndRadius=1.9,Phase=t*6,Width=.23})
  elseif k=="GravityFlip" then
   R:orbit(p,violet,2.12,.4,{Track=track,Height=-2.3,Width=.4,Turns=1.1,Phase=t*7,EndRadius=.5,Texture="FluxRibbon"})
   R:emit("VortexCurl",p-up,violet,1,0,4,.4,up,{Track=function()local b=track();return b and b-up end,Opacity=.38})
   R:emit("Spark",p-up*1.3,pink,5,9,.2,.45,up,{Velocity=true,Drag=1})
  elseif k=="BlackHole" then
   if t==0 then R:light(p,violet) end
   C.smoke(R,p,-up,ink,4.2,.51)
   R:wave("VortexFold",C.frame(p,data.Direction),violet,.45,1.25,true)
   R:emit("VortexCurl",p,pink,1,0,4.1,.42,up,{Opacity=.12})
   local delta=(fx.BallPosition or data.Position)-p
   if delta.Magnitude>2 then
    local axis=delta.Unit
    R:orbit(p+axis*math.min(delta.Magnitude,5),violet,1.25,.35,{Axis=axis,Turns=.68,Height=math.min(delta.Magnitude,5),Width=.4,EndRadius=.08,Texture="FluxRibbon"})
   end
  end
 end,function(p)
  if k=="BalloonFreeze" then
   R:emit("Frost",p,ice,8,4,.3,.55,-up,{Acceleration=-up*8,Spread=Vector2.new(130,130)})
   R:emit("Wisp",p,white,3,3,1.6,.49,up,{Opacity=.62,Smoke=true})
  elseif k=="BlackHole" then C.burst(R,p,up,violet,2.8,.25)
  else R:emit("Spark",p,pink,5,5,.22,.3,up) end
 end)
end
function C.activate(fx,data,actor)
 local R,k,p=fx.Runtime,data.Kind,data.Position
 local duration=data.Until and math.clamp(data.Until-workspace:GetServerTimeNow(),.06,6)
 if fields[k] then field(fx,data,duration or fields[k])
 elseif armed[k] or k=="LongArms" then arm(fx,k,actor,data,duration or 5)
 elseif k=="QuickDash" then fx:dash(data);return
 elseif k=="DoubleJump" then
  R:orbit(p-up*2,ice,1.45,.48,{Turns=.7,Height=-3,EndRadius=.5,Texture="FluxRibbon"})
  fx:landing(p,.3,actor)
 elseif k=="Teleport" or k=="PortalLink" then
  local a,b=data.Origin or p,k=="Teleport" and p or data.Target
  local axis=direction(b-a)
  local color=k=="Teleport" and violet or ice
  if k=="Teleport" then R:afterimages(actor,axis,violet,a) end
  R:wave("VortexFold",C.frame(a,axis),color,.37,1.45,true)
  R:wave("VortexFold",C.frame(b,-axis),pink,.48,1.32)
  R:emit("VortexCurl",a,color,1,0,5,.36,axis,{Opacity=.1})
  C.smoke(R,a,-axis,ink,4,.42)
  C.burst(R,b,axis,color,4.7,.3)
  for _,side in {-1,1} do
   local offset=C.frame(a,axis).RightVector*side*1.4
   R:beam(a+offset,b-offset,color,.34,.29,1.5*side,"FluxRibbon")
  end
 elseif k=="Portal" then
  -- PortalLink already handles both mouths. The caster gets a small recoil.
  R:orbit(p,ice,1.6,.42,{Height=-1.7,Width=.33,Turns=1.2,EndRadius=.28})
 elseif k=="Overcharge" then
  local hand=getHand(actor)
  local at=hand and hand.Position or p
  local function track()return not hand and at or hand.Parent and hand.Position or nil end
  R:ring(R.facing(at),P.Grape,P.Ink,1.9,.36,.26,{From=1.6,Track=track})
  R:spikes(R.facing(at),P.Sun,P.Ink,6,1.2,2.6,.4,.32,{Track=track})
 else return end
 if k~="PortalLink" then fx:sound(k,p,.42,({BalloonFreeze=1.88,GravityFlip=.74,BlackHole=.63,Teleport=1.44,ChaosHit=.86,SuperHit=1.23})[k] or 1.12) end
end
return C
