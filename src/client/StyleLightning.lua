-- Neon strokes also render inside the Styles viewport. Keep each bolt's parts
-- for the lifetime of the effect and bend the same strands around the live rig.
local make=require(script.Parent.UITheme).make
local v=Vector3.new
local white,blue=Color3.fromHex("ECFCFF"),Color3.fromHex("1285FF")
local function stroke(parent,color)
 return make("Part",{Name="VoltArc",Anchored=true,CanCollide=false,CanQuery=false,CanTouch=false,
  Material=Enum.Material.Neon,Color=color,CastShadow=false,Transparency=1},parent)
end

local function segment(link,a,b,width,alpha)
 local delta=b-a
 local length=delta.Magnitude
 if length<.001 then
  link.Core.Transparency=1
  link.Edge.Transparency=1
  return
 end
 local frame=CFrame.lookAt((a+b)*.5,b)
 -- Narrow white filament inside a translucent blue corona. Overlap the
 -- joints just enough to keep the corners connected as the strand flexes.
 local glow=width*2.85
 link.Edge.Size=v(glow,glow,length+glow*.54)
 link.Core.Size=v(width,width,length+width*.81)
 link.Edge.CFrame=frame
 link.Core.CFrame=frame
 link.Edge.Transparency=1-.54*alpha
 link.Core.Transparency=1-alpha
end

local function strand(parent,preview,seed,count)
 -- Use fewer bends in matches, where several players may be charging.
 if not preview then count-=2 end
 local links={}
 for i=1,count+2 do
  links[i]={Core=stroke(parent,white),Edge=stroke(parent,blue)}
 end
 local fork=math.floor(count*.5)
 return function(t,root,power,start,via,finish,tip)
  local phase=seed*3.73
  local clock=t*(3.6+seed*.13)
  local bend=via-(start+finish)*.5
  local size=(preview and .038 or .03)+.028*power
  local intensity=(.60+.40*power)*(.88+.12*math.cos(t*6.3+phase))
  local from=start
  for i=1,count do
   local u=i/count
   local p=start:Lerp(finish,u)+bend*(4*u*(1-u))
   -- Continuous noise changes each kink independently. The endpoints stay
   -- attached to moving joints even when the animation clock is held still.
   if i<count then
    local j=phase+i*1.63
    local kink=v(math.noise(j,clock),math.noise(clock,j+4.1),.5*math.noise(j+13,clock))
    p+=root:VectorToWorldSpace(kink)*(.27+.19*power)
   end
   local pulse=.5+.5*math.sin(t*7-u*5+phase)
   local width=size*(.66+.34*pulse)
   segment(links[i],from,p,width,intensity)
   if i==fork then
    local flicker=.49+.42*math.sin(phase+t*4.8)
    local split=root:VectorToWorldSpace(tip)*(.68+.38*power)
    local elbow=p+split*.52+root:VectorToWorldSpace(v(.14*math.cos(phase+clock),.17,-.075))
    segment(links[count+1],p,elbow,width*.68,intensity*flicker)
    segment(links[count+2],elbow,p+split,width*.4,intensity*flicker)
   end
   from=p
  end
 end
end

-- Coordinates are relative to a limb's half extents. A single R6 arm or leg
-- spans both anchors, while R15 lower limbs rotate independently.
local function anchor(rig,id,classic,offset,half)
 local part=rig and (rig:FindFirstChild(id) or rig:FindFirstChild(classic))
 return function(root,x,y,z)
  if part and part.Parent then return part.CFrame*(v(x,y,z)*part.Size*.5) end
  return root*(offset+v(x,y,z)*half)
 end
end

return function(parent,preview,rig)
 local chest=anchor(rig,"UpperTorso","Torso",Vector3.zero,v(1,1,.5))
 local waist=anchor(rig,"LowerTorso","Torso",Vector3.zero,v(1,1,.5))
 local cross=strand(parent,preview,1,9)
 local belt=strand(parent,preview,2,8)
 local sides={}
 for i,sign in {-1,1} do
  local side=sign<0 and "Left" or "Right"
  local upper=anchor(rig,side.."UpperArm",side.." Arm",v(1.5*sign,0,0),v(.5,1,.5))
  local lower=anchor(rig,side.."LowerArm",side.." Arm",v(1.5*sign,0,0),v(.5,1,.5))
  local thigh=anchor(rig,side.."UpperLeg",side.." Leg",v(.5*sign,-2,0),v(.5,1,.5))
  local shin=anchor(rig,side.."LowerLeg",side.." Leg",v(.5*sign,-2,0),v(.5,1,.5))
  local sleeve=strand(parent,preview,2*i+1,9)
  local leg=strand(parent,preview,2*i+2,7)
  sides[i]=function(t,root,q)
   local curl=math.sin(t*2.55+sign*1.8)
   sleeve(t,root,q,
    upper(root,-.68*sign,1.07,-.81),
    upper(root,sign*(1.05+.42*curl),-.25,-1.25),
    lower(root,sign*(.25-.77*curl),-.8,-1.07),
    v(sign*.59,.28,-.06))
   leg(t,root,q,
    thigh(root,-.46*sign,.88,-1.12),
    thigh(root,sign*(1.04-.33*curl),-.37,-1.27),
    shin(root,sign*(1.18+.31*curl),-.54,-.34),
    v(-sign*.49,-.41,-.13))
  end
 end
 local start
 return function(root,time,charge)
  -- Work in local seconds so noise remains smooth at server timestamps.
  start=start or time
  local t=time-start
  local q=math.clamp(charge,0,1)
  local rise=math.sin(t*2.1)
  cross(t,root,q,
   chest(root,.96,.8,-1.13),
   chest(root,.03,.31+rise*.19,-1.42),
   waist(root,-1.05,-.38,-1.13),
   v(.54,.37,-.15))
  belt(t,root,q,
   waist(root,-1.32,-.43,-.4),
   waist(root,.23,-.78+rise*.21,-1.49),
   waist(root,1.34,.07,-.56),
   v(-.26,-.55,-.16))
  for _,draw in sides do draw(t,root,q) end
 end
end
