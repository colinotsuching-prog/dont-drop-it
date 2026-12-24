-- The hosted model groups faces by material. Only rebuild the five batches
-- that contain stair geometry, using their matching Blender part data.
local Loft={}
local V,C=Vector3.new,CFrame.new
local replaced={ffbc5e=true,faeddd=true,fff7ed=true,ebdad2=true,["333745"]=true}
local radius=4.45
local launchRadius=4.095
-- All positions are in the unscaled room. The east pad fits in the lane
-- between the dining chairs and sofa.
local routes={
 {name="Loft bounce pad",center=V(-27,0,-6)},
 {name="Loft bounce pad east",center=V(18.07,0,-3.4)},
}
local openingHalfWidth=5
local west,east=routes[1].center.X,routes[2].center.X
-- Both the rendered rail and its collision use the same three spans.
local spans={
 {west+openingHalfWidth,east-openingHalfWidth,"Rear gallery rail safety"},
 {-34.7,west-openingHalfWidth,"West gallery rail safety"},
 {east+openingHalfWidth,34.7,"East gallery rail safety"},
}
Loft.PadCount=#routes

local function retained(row)
 local name=row[1]
 return not (name:lower():find("stair") or name=="Ivory stringer" or name=="Newel" or name=="Rail")
end

local function balcony(model)
 local function piece(name,x,y,size)
  local p=Instance.new("Part")
  p.Name=name;p.Size=size;p.CFrame=C(x,y,-16.4)
  p.Anchored=true;p.CanCollide=false;p.CanTouch=false;p.CanQuery=false
  p.Material=Enum.Material.SmoothPlastic;p.Color=Color3.fromHex("333745")
  p.Parent=model
 end
 for _,span in spans do
  local a,b=span[1],span[2]
  local steps=math.max(1,math.round((b-a-.6)/7))
  for i=0,steps do
   piece("Newel",a+.3+(b-a-.6)*i/steps,18.08,V(.6,4,.57))
  end
  for _,y in {17.22,18.76,20} do
   piece("Rail",(a+b)/2,y,V(b-a,y==20 and .68 or .24,y==20 and .69 or .29))
  end
 end
end

local function launcher(model,center)
 local trim=Instance.new("Model")
 trim.Name="Loft launcher"
 trim.Parent=model
 local function piece(name,cf,size,hex,material)
  local p=Instance.new("Part")
  p.Name=name
  p.Anchored=true
  p.CanCollide=false;p.CanTouch=false;p.CanQuery=false;p.CastShadow=false
  p.Size=size;p.CFrame=C(center)*cf
  p.Color=Color3.fromHex(hex);p.Material=material or Enum.Material.SmoothPlastic
  p.Parent=trim
  return p
 end
 local function disc(name,y,d,h,color,material)
  piece(name,C(0,y,0)*CFrame.Angles(0,0,math.pi/2),V(h,d,d),color,material).Shape=Enum.PartType.Cylinder
 end
 local glow=Enum.Material.Neon
 disc("Bumper",.155,radius*2,.31,"242943")
 disc("Gold rim",.314,8.55,.08,"FCB147")
 disc("Pulse",.36,launchRadius*2,.08,"73F5FF",glow)
 disc("Air cushion",.41,7.55,.1,"335794")
 disc("Launch surface",.47,6.82,.06,"172953")
 for i=0,11 do
  piece("Rim inset",CFrame.Angles(0,i*math.pi/6,0)*C(0,.43,3.93),V(.22,.08,.42),"29334F")
 end
 for j=-1,1 do
  for _,side in {-1,1} do
   piece("Up chevron",C(.86*side,.51,j*1.29)*CFrame.Angles(0,-side*.51,0),V(2.16,.065,.45),j==-1 and "FFF5B9" or "83F8FF",glow)
  end
 end
end

-- The launch pads are gameplay markers, so a kit room gets the same ones.
function Loft.launchers(model)
 for _,route in routes do launcher(model,route.center) end
 model:SetAttribute("LoftLauncherCount",Loft.PadCount)
end

function Loft.decorate(model,hosted)
 if hosted then
  for _,part in model:GetDescendants() do
   if part:IsA("MeshPart") and replaced[part.Color:ToHex():lower()] then part:Destroy() end
  end
 end
 require(script.Parent.PortableRooms)("LivingRoom",model,function(row)
  return (not hosted or replaced[row[2]]) and retained(row)
 end)
 balcony(model)
 Loft.launchers(model)
 model:SetAttribute("ArcadeArt",true)
end

function Loft.addCollision(collision,origin)
 local rail=collision["Rear gallery rail safety"]
 for i,span in spans do
  local p=i==1 and rail or rail:Clone()
  p.Name=span[3]
  p.Size=V(span[2]-span[1],4,.66)
  p.CFrame=C(origin+V((span[1]+span[2])/2,18.08,-16.4))
  p:SetAttribute("Rail",true)
  p.Parent=collision
 end
 for _,route in routes do
  local p=Instance.new("Part")
  p.Name=route.name;p.Transparency=1;p.Anchored=true;p.CanTouch=false
  p.Shape=Enum.PartType.Cylinder
  p.Size=V(.5,radius*2,radius*2)
  p.CFrame=C(route.center+origin+V(0,.25,0))*CFrame.Angles(0,0,math.pi/2)
  p:SetAttribute("LoftPad",true)
  p.Parent=collision
 end
end

-- Check the current match's pads only. The launch and landing are derived
-- from the scaled geometry so the same route works in FFA and team arenas.
function Loft.launch(round,player,entry,root,hum,stamp)
 local collision=round.World.Collision
 if not collision or root.Anchored or hum.Health<=0 or stamp<(entry.LaunchUntil or 0) then return end
 local feet=hum.HipHeight+root.Size.Y*.5
 for _,route in routes do
  local pad=collision:FindFirstChild(route.name)
  if not pad then continue end
  local offset=root.Position-pad.Position
  -- The glowing ring is the trigger. The dark bumper keeps avatars clear of nearby chairs.
  local activeRadius=pad.Size.Y*.5*(launchRadius/radius)
  if math.abs(offset.Y-feet-pad.Size.X*.5)>1.1 or offset.X^2+offset.Z^2>activeRadius^2 then continue end
  local deck=collision:FindFirstChild("Floor mezzanine rear")
  if not deck then return end
  local scale=collision:GetAttribute("RoomScale") or 1
  local finish=V(pad.Position.X,deck.Position.Y+deck.Size.Y*.5+feet+.05,deck.Position.Z+scale*3)
  return {Kind="Bounce",Obstacle=pad,Direction=-Vector3.zAxis,Start=root.Position,Finish=finish,StandingRoot=feet,
   Apex=10*scale,Duration=.79*math.sqrt(scale),LandingOnTop=true}
 end
end
return Loft
