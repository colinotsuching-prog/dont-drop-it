-- All measurements are fractions of playable radius or clear height.
-- Timings are in seconds. Live eliminations reduce scale and intensity.
local Choreography=require(script.Parent.ScoreChoreography)
local blackHole=require(script.Parent.BlackHolePlayback)
local V,C,A=Vector3.new,CFrame.new,CFrame.Angles
local hex,pi,sin,cos=Color3.fromHex,math.pi,math.sin,math.cos
local white=hex("FFFCEB")
local strike=Choreography.Strike
local function sat(u)return math.clamp(u,0,1)end
local function out(u)return 1-(1-sat(u))^3 end
local function pulse(u)return math.min(1,u*10,(1-u)*3)end
local function radial(a,r,y)return V(cos(a)*r,y,sin(a)*r)end
local function repeatAround(s,n,fn)
 local count=s:count(n)
 for i=1,count do fn(i,2*pi*(i-1)/count) end
end
local function impact(s,at,hot,edge,ash)
 local r,h=s.r,s.h
 local rng=s.random
 -- The first pressure front runs backwards, ending under the falling balloon.
 s:stamp("Shock",edge,0,at+.03,function(u)
  return r*(.05+.94*(1-u*u)),u*.7,sin(u*pi)^.55
 end)
 repeatAround(s,8,function(i,a)
  s:ribbon(i%2==0 and edge or hot,.012*(i%3),at,function(u)
   local d=(1-u*u)*r
   return radial(a+u,.53*d,.12+h*.17*(1-u)),radial(a+u+.47,.19*d,.15),.02,r*.038,d*.095,pulse(u)
  end)
 end)
 s:light(edge,0,at,V(0,h*.1,0),r*.6,4)
 s:light(hot,at-.04,.78,V(0,h*.19,0),r*1.02,7)
 s:light(edge,at+.06,1.65,V(0,1.3,0),r*.81,3)
 s:stamp("Scars",ash,at,Choreography.Duration-at,function(u)
  return r*(.26+1.66*out(u*4)),.25,.93*(1-u^3)
 end)
 s:stamp("Scars",hot,at+.018,1.96,function(u)
  return r*(.18+1.69*out(u*3.35)),.25,sat(16*u)*(1-u^1.4)
 end)
 for i=1,2 do
  s:stamp("Shock",i==1 and hot or edge,at+(i-1)*.17,.85+i*.19,function(u)
   return r*(.08+(2.48-.13*i)*(1-(1-u)^2)),(i==2 and -1 or 1)*u*.69,pulse(u)*(1-u*.59)
  end)
 end
 s:mesh("Crown",edge,at,.66,function(u)
  local d=r*(.09+1.18*out(u))
  local y=h*.21*sin(pi*u^.6)
  return C(0,.1+y*.46,0)*A(0,u*.53,0),V(d,y,d),.82*(1-u)
 end)
 s:sheet("Energy",hot,at,.59,V(0,h*.082,0),r*.58,.46,nil,85)
 -- Long and short splinters race the first ring. The trailing end catches
 -- the tip, transforming the streak into fine fragments at the perimeter.
 if s.density>.5 then
  repeatAround(s,14,function(i,a)
   local ray=radial(a+rng:NextNumber(-.12,.12),r*rng:NextNumber(.67,1.17),h*rng:NextNumber(.01,.14))
   s:ribbon(i%3==0 and edge or hot,at+.022*(i%5),.47+.12*(i%4),function(u)
    return ray*(.032+u*.968),ray*out(u),r*(.013+.036*(i%4)/3)*(1-u),.015,0,pulse(u)
   end)
  end)
 end
 s:dust(edge,at,1.44,58,r*1.65,-h*.79)
 s:dust(hot,at+.28,1.67,42,r*.87,-h*.35)
 -- Solid chips lift, tumble, strike the floor and make a smaller second hop.
 repeatAround(s,10,function(i,a)
  local scale=r*rng:NextNumber(.014,.046)
  local reach=r*rng:NextNumber(.36,.93)
  local altitude=h*rng:NextNumber(.095,.44)
  local delay=at+rng:NextNumber(0,.14)
  local duration=rng:NextNumber(.87,1.57)
  local chip=s:mesh("Rock",i%4==0 and hot or ash,delay,duration,function(u)
   local v=u<.7 and u/.7 or (u-.7)/.3
   local y=4*v*(1-v)*altitude*(u<.7 and 1 or .12)
   local d=scale*sat((1-u)*4)
   return C(radial(a,reach*(.07+.93*u),y+d*.4))*A(a+u*6,u*9,a-u*5),V(d,d*.71,d*1.32),pulse(u)
  end,i%4~=0 and Enum.Material.Slate or nil)
  if chip and s.base and not s.soft and s.density>.6 and i%3==0 then
   -- The chip itself drives the trail through both bounces.
   local a,b=Instance.new("Attachment"),Instance.new("Attachment")
   a.Position=V(-scale*.32,0,0)
   b.Position=V(scale*.32,0,0)
   a.Parent=chip
   b.Parent=chip
   local trail=Instance.new("Trail")
   trail.Enabled=false
   trail.Attachment0=a
   trail.Attachment1=b
   trail.Lifetime=.19
   trail.FaceCamera=true
   trail.LightEmission=.8
   trail.Color=ColorSequence.new(hot,edge)
   trail.WidthScale=NumberSequence.new(1,0)
   trail.Transparency=NumberSequence.new(1-.68*s.strength,1)
   trail.Parent=chip
   s:add(delay,duration,function(u)trail.Enabled=u>.025 and u<.87 end)
  end
 end)
 repeatAround(s,5,function(i,a)
  s:sheet("Smoke",i%2==0 and edge or ash,at+.06*i,1.55,radial(a,r*.3,h*.058),
   r*.43,.34,radial(a,r*.43,h*.09),i%2==0 and 30 or -27)
 end)
end

-- Only secondary details are procedural. The silhouettes, object transforms
-- and appearance/disappearance all come from the evaluated Blender actions.
local function solar(s)
 local r,h=s.r,s.h
 local sun,orange=hex("FFDF65"),hex("FF7017")
 impact(s,strike,sun,orange,hex("501C23"))
 for i,tint in {orange,sun,white} do
  local width=r*({.13,.068,.028})[i]
  s:ribbon(tint,strike,.42+i*.11,function(u)
   local k=out(u*20)*(1-u)^1.4
   return V(0,.04,0),V(0,h*.93,0),width*k,width*k*.68,0,pulse(u)*.54
  end)
 end
 repeatAround(s,7,function(i,a)
  local burn=radial(a,r*(.44+.15*sin(i*7)),h*.09)
  s:sheet("Fire",i%3==0 and sun or orange,strike+.08+.036*(i%4),1.14,burn,h*.29,.68,V(0,h*.23,0),13*sin(i))
 end)
end

local function glacier(s)
 local r,h=s.r,s.h
 local blue,ice=hex("309CFF"),hex("9CFFFF")
 impact(s,strike,ice,blue,hex("10397A"))
 repeatAround(s,12,function(i,a)
  local reach=r*(.53+.22*sin(i))
  s:mesh("Crystal",i%2==0 and white or ice,strike+.19+i%3*.23,1.17,function(u)
   local d=h*.097*(1-u*.56)
   return C(radial(a,reach*(.59+u),h*(.24+.38*sin(pi*u))*(1-u*.82)))*A(a+6*u,a,4*u),V(d*.24,d,d*.26),pulse(u)
  end)
 end)
 s:sheet("Smoke",ice,.48,1.84,V(0,h*.12,0),r*.84,.29,V(0,h*.095,0),-22)
 s:light(blue,.52,1.7,V(0,h*.4,0),r*.73,3)
end

local function tide(s)
 local r,h=s.r,s.h
 local foam,sea,blue=hex("BBFFF5"),hex("12DDE6"),hex("163FB4")
 impact(s,strike,foam,sea,blue)
 for i=1,2 do
  s:stamp("Spiral",i==1 and blue or foam,.16*i,2.14,function(u)
   return r*(2.36-i*.23)*out(u*2.9),u*6.8+i*.48,pulse(u)*(1-u*.61)
  end)
 end
 repeatAround(s,7,function(i,a)
  s:mesh("Scythe",i%2==0 and sea or foam,strike+i*.028,1.81,function(u)
   local d=r*(.1+.75*out(2*u))
   local y=h*(.04+.14*(i%4)*.25*sin(pi*u))
   return A(0,a-7*u,0)*C(0,y,d)*A(.27,0,.13),V(d*.93,d*.042,d*.26),pulse(u)*.75
  end)
 end)
 s:dust(foam,.88,1.38,38,r*1.06,-h*.51)
end

local function storm(s)
 local r,h=s.r,s.h
 local gold,violet,ink=hex("FFB327"),hex("AC44FF"),hex("130F35")
 impact(s,strike,gold,violet,ink)
 repeatAround(s,5,function(i,a)
  local tint=i%2==0 and gold or violet
  local angle=a+pi/5
  local prev=V(0,h*.09,0)
  for j=1,5 do
   local p=radial(angle+.15*(j%2),r*(j*.093+(j%2)*.08),h*(.09+j*.14))
   local from=prev
   s:ribbon(tint,strike+.013*j,.61+i*.051,function(u)
    local thickness=r*(.021+.018*(.5+.5*sin(29*u+a)))*(1-u)
    return from,p,thickness,thickness*.87,0,pulse(u)
   end)
   prev=p
  end
 end)
 for i,color in {gold,violet} do
  s:stamp("Scars",color,.68+.1*i,1.35,function(u)
   return r*(.36+1.31*out(u*2)),i*1.28,pulse(u)*.78
  end)
 end
end

local accents={SolarVerdict=solar,GlacierChoir=glacier,Riptide=tide,Stormforge=storm}
local sequences={}
for _,effect in require(game.ReplicatedStorage.DontDrop.CosmeticCatalog).Scores do
 local id=effect.Id
 local build=blackHole
 if id~="Eventide" then
  local detail=assert(accents[id],id)
  build=function(s)
   Choreography.play(s,id)
   detail(s)
  end
 end
 sequences[effect.Order]={
  Name=effect.Name,Build=build,Duration=Choreography.Duration,
  Strike=id=="Eventide" and .3 or strike,Collapse=id=="Eventide" and 2.1 or nil,
 }
end
return sequences
