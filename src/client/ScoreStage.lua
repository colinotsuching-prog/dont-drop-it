-- Studio-only court. All artwork is local to the lab and outside the live maps.
local Stage={}
Stage.__index=Stage
Stage.Angles={"Sideline","Orbit","Overhead","Low"}
local V,C,rot=Vector3.new,CFrame.new,CFrame.Angles
local hex=Color3.fromHex
local navy,blue,chalk=hex("162955"),hex("2458AE"),hex("FFF8DB")
local pad,panel,ice=hex("223963"),hex("3B5790"),hex("C8E8FF")
local neon=Enum.Material.Neon

function Stage.new(parent,point)
 local model=Instance.new("Model")
 model.Name="Score court"
 local function part(name,size,cf,color,material)
  local p=Instance.new("Part")
  p.Name=name
  p.Anchored=true
  p.CanCollide=false
  p.CanTouch=false
  p.CanQuery=false
  p.CastShadow=false
  p.Size=size
  p.CFrame=cf+point
  p.Color=color
  p.Material=material or Enum.Material.SmoothPlastic
  p.Parent=model
  return p
 end
 local function line(a,b,w,color)
  part("Paint",V(w,.02,(b-a).Magnitude+.022),CFrame.lookAt((a+b)*.5,b),color or chalk)
 end
 local function arc(x,r,start,sweep,count,y)
  local first
  for i=0,count do
   local a=start+sweep*i/count
   local nextPoint=V(x+r*math.cos(a),y,r*math.sin(a))
   if first then line(first,nextPoint,.21) end
   first=nextPoint
  end
 end

 -- The top of the maple floor is the effect origin. Keep the paint below
 -- the contact marks, with a single queryable plane for ground sampling.
 part("Apron",V(178,.48,156),C(0,-.27,0),navy)
 part("Inlay",V(116,.06,82),C(0,-.042,0),blue)
 local deck=part("Maple",V(108,.4,74),C(0,-.2,0),hex("AC724D"),Enum.Material.WoodPlanks)
 deck.CanQuery=true
 deck.Reflectance=.045
 local y=.004
 line(V(0,y,-37),V(0,y,37),.26)
 arc(0,9,0,2*math.pi,52,y)
 for _,s in {-1,1} do
  line(V(-54,y,37*s),V(54,y,37*s),.33)
  line(V(54*s,y,-37),V(54*s,y,37),.33)
  part("Key",V(18,.02,16),C(45*s,-.007,0),blue)
  for _,z in {-8,8} do line(V(36*s,y,z),V(54*s,y,z),.21) end
  line(V(36*s,y,-8),V(36*s,y,8),.21)
  arc(36*s,6,0,2*math.pi,36,y)
  arc(48*s,22,s==1 and math.pi/2 or -math.pi/2,math.pi,40,y)
  for _,z in {-22,22} do line(V(48*s,y,z),V(54*s,y,z),.21) end
  -- A restrained backstop at each end gives the energy column a size cue.
  local post=C(48*s,0,0)*rot(0,s*math.pi/2,0)
  part("Support",V(1,10,1),post*C(0,5,10),pad)
  part("Arm",V(.7,.6,10),post*C(0,10,5),panel)
  part("Backboard",V(8,5,.3),post*C(0,10.5,0),chalk)
  part("Target",V(3.2,2.2,.14),post*C(0,10.1,-.22),navy)
  part("Target",V(2.8,1.8,.1),post*C(0,10.1,-.33),chalk)
  for i=1,12 do
   part("Rim",V(1.34,.18,.56),post*C(0,9,-1.45)*rot(0,i*math.pi/6,0)*C(0,0,1),hex("FE6F35"))
  end
 end

 -- Repeat the same wall treatment on all sides so an orbit has no open seam.
 for i=0,3 do
  local endWall=i%2==1
  local width=endWall and 156 or 178
  local wall=rot(0,i*math.pi/2,0)*C(0,0,endWall and -89 or -78)
  part("Wall",V(width,87,1),wall*C(0,42,0),navy)
  part("Wall pad",V(width,10,1),wall*C(0,5,1),pad)
  part("Trim",V(width,.22,.3),wall*C(0,10,1.6),ice,neon)
  part("Trim",V(width,.14,.3),wall*C(0,1,1.6),blue,neon)
  for j=-4,4 do
   local pos=wall*C(j*width/9,0,0)
   part("Rib",V(1,49,1),pos*C(width/18,25,1.3),pad)
   part("Clerestory",V(width/9-2,10,.6),pos*C(0,23,1),panel)
   part("Mullion",V(.46,10,.4),pos*C(0,23,1.5),navy)
   part("Light strip",V(width/9-4,.32,.8),pos*C(0,31,1.6),ice,neon)
   if j%2==0 then
    part("Light strip",V(.23,5,.5),pos*C(width/18,14,2),hex("77B5FF"),neon)
   end
  end
  for _,s in {-1,1} do
   for row=1,4 do
    local position=wall*C(36*s,row*1.8,18-row*3.3)
    part("Bleacher",V(48,1.8,3.5),position,blue)
    part("Bleacher lip",V(48,.28,3.55),position*C(0,.92,0),panel)
   end
  end
 end
 part("Ceiling",V(180,.6,160),C(0,84,0),navy)
 model.Parent=parent
 return setmetatable({Model=model,Point=point},Stage)
end

-- Offset the view along camera-right by half the space taken by the
-- control panel. Clean captures always place the impact in the center.
function Stage:frame(camera,angle,t,left,bottom)
 local yaw,pitch,range,lift,fov=0,23,65,14.6,58
 if angle==2 then
  yaw,pitch,range,lift,fov=.56+t*.47,18,66,15,59
 elseif angle==3 then
  pitch,range,lift,fov=69,78,4,60
 elseif angle==4 then
  yaw,pitch,range,lift,fov=-.39,-6,62,16,56
 end
 local size=camera.ViewportSize
 local half=math.max(math.tan(math.rad(fov*.5)),.80*size.Y/math.max(1,size.X-left))
 camera.FieldOfView=math.min(115,2*math.deg(math.atan(half)))
 local target=self.Point+V(0,lift,0)
 local basis=C(target)*rot(0,yaw,0)*rot(-math.rad(pitch),0,0)
 local offset=math.min(24,range*half*left/math.max(1,size.Y))
 camera.CFrame=basis*C(-offset,-range*half*(bottom or 0)/math.max(1,size.Y),range)
 camera.Focus=C(target)
end

return Stage
