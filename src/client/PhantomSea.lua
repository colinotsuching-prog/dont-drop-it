-- The wide shot looks along the ship's starboard quarter. Lay out the
-- swells in camera space, spending most vertices on the foreground.
local assets=game:GetService("AssetService")
local V,C=Vector3.new,CFrame.new
local across,toward=V(.8660254,0,-.5),V(.5,0,.8660254)
local up=Vector3.yAxis
local sin,cos=math.sin,math.cos
local function swell(x,z,t)
 local phase=.39*(z+x*.18+t*4.8+1.23*sin(.22*x+t*.7))
 local y=sin(phase)
 return .87*y+.18*(2*y*y-1)+.45*sin(.31*x-.19*z+1.6*t)+.21*sin(.63*z+.16*x-2.7*t)
end

return function(s)
 local sea=Instance.new("Folder")
 sea.Name="Phantom • tide";sea.Parent=s.model
 local level=s.origin-up*14
 local function part(name,size,hex,material)
  local p=s:part(name,level,size,Color3.fromHex(hex),0,material)
  p.Parent=sea
  p.CFrame=C(level)
  return p
 end
 local water=part("Deep water",V(450,.5,450),"06152D",Enum.Material.SmoothPlastic)
 water.CFrame=C(level-up*.43)
 water.Reflectance=.045
 local rng=Random.new(731)
 local low=s.low or s.calm
 local stride=low and 25 or 43
 local rows=low and 19 or 32
 local grid,mesh,surface={},nil,nil
 local finished=false
 local function dispose()
  finished=true
  if mesh then mesh:Destroy();mesh=nil end
 end
 sea.Destroying:Once(dispose)

 -- This is a live mesh, kept until the camera cuts to the deck. No
 -- permission, allocation or async conversion call runs in the frame loop.
 task.defer(function()
  if finished or not sea.Parent then return end
  local candidate,view
  local ok=pcall(function()
   candidate=assets:CreateEditableMesh()
   if not candidate then return end
   local function tri(a,b,c)
    local f=candidate:AddTriangle(a.id,b.id,c.id)
    candidate:SetFaceColors(f,{a.color,b.color,c.color})
   end
   for j=0,rows-1 do
    local depth=(rows-1-j)/(rows-1)
    local z=66-140*depth^1.65
    for i=0,stride-1 do
     local x=(2*i/(stride-1)-1)*(20+1.12*(66-z))
     local p=across*x+toward*z
     local reflection=math.exp(-((x+.07*z)/15)^2)*math.clamp(1-math.abs(z-10)/60,0,1)
     local moon=math.exp(-((x+28)/11)^2)
     local tint=Color3.fromRGB(8+6*moon,28+51*reflection+27*moon,53+35*reflection+38*moon)
     local id=candidate:AddVertex(p+up*swell(x,z,0))
     local n=#grid+1
     grid[n]={id=id,x=x,z=z,p=p,color=candidate:AddColor(tint,1)}
     if i>0 and j>0 then
      tri(grid[n-stride-1],grid[n-1],grid[n])
      tri(grid[n-stride-1],grid[n],grid[n-stride])
     end
    end
   end
   local center=candidate:GetCenter()
   for _,node in grid do
    node.p-=center
    candidate:SetPosition(node.id,node.p+up*swell(node.x,node.z,0))
   end
   view=assets:CreateMeshPartAsync(Content.fromObject(candidate),{CollisionFidelity=Enum.CollisionFidelity.Box})
   if finished or not sea.Parent then return end
   view.Name="Cross seas";view.Anchored=true
   view.CanCollide=false;view.CanQuery=false;view.CanTouch=false;view.CastShadow=false
   view.Color=Color3.new(1,1,1);view.Material=Enum.Material.SmoothPlastic;view.Reflectance=.035
   view.CFrame=C(level+center);view.Parent=sea
   water.CFrame=C(level-up*2.2)
   mesh,surface=candidate,view
  end)
  if not ok or not surface then
   if view then view:Destroy() end
   if candidate then candidate:Destroy() end
   table.clear(grid)
  end
 end)

 -- Broken bands of green hull light and thin blue moonlit crests. A
 -- broader dark ribbon underneath keeps the chop visible without a mesh.
 local anchor=part("Foam",V(.1,.1,.1),"000000")
 anchor.Transparency=1
 local bands,drift={},{}
 local function ribbon(a,b,width,hex,emission)
  local beam=Instance.new("Beam")
  beam.Attachment0=a;beam.Attachment1=b;beam.FaceCamera=true
  beam.Width0=width;beam.Width1=width*.5
  beam.Color=ColorSequence.new(Color3.fromHex(hex))
  beam.LightEmission=emission;beam.LightInfluence=0;beam.Segments=10
  beam.Transparency=NumberSequence.new({
   NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(.24,.3),
   NumberSequenceKeypoint.new(.6,.06),NumberSequenceKeypoint.new(1,1)})
  beam.Parent=anchor
  return beam
 end
 for i=1,low and 23 or 48 do
  local a,b=Instance.new("Attachment"),Instance.new("Attachment")
  a.Parent=anchor;b.Parent=anchor
  local x=rng:NextNumber(-1,1)*(i%3==0 and 10 or 46)
  local green=math.abs(x)<15
  local len=rng:NextNumber(2.1,9.7)
  local crest=ribbon(a,b,rng:NextNumber(.06,.23),green and "56FFBF" or "7FDCFF",.84)
  local dark=ribbon(a,b,1.55,green and "0B665D" or "153F61",.12)
  crest.CurveSize0=len*.27;crest.CurveSize1=len*.35
  dark.CurveSize0=len*.27;dark.CurveSize1=len*.35
  table.insert(bands,{x=x,j=i%4,width=len,a=a,b=b,crest=crest,dark=dark})
 end
 for i=1,low and 4 or 9 do
  local length=rng:NextNumber(1.45,4)
  local plank=part("Flotsam",V(length,.24,.48),i%2==0 and "553F39" or "322F3B",Enum.Material.Wood)
  table.insert(drift,{p=plank,x=rng:NextNumber(-30,30),z=rng:NextNumber(8,39),yaw=rng:NextNumber(-1.2,1.2)})
 end
 local last=-1
 return function(t)
  if finished then return end
  if t>=2 then sea:Destroy();dispose();return end
  if t>=last and t-last<(low and 1/24 or 1/40) then return end
  last=t
  t*=s.calm and .23 or 1
  if mesh then
   for _,node in grid do
    mesh:SetPosition(node.id,node.p+up*swell(node.x,node.z,t))
   end
  end
  local function crestPoint(x,j)
   local z=(math.pi*.5+2*math.pi*j)/.39-x*.18-4.8*t-1.23*sin(.22*x+t*.7)
   return across*x+toward*z+up*(swell(x,z,t)*(mesh and 1 or .55)+.05)
  end
  local function place(att,u,j)
   local a=crestPoint(u,j)
   local dx=(crestPoint(u+.3,j)-a).Unit
   att.CFrame=CFrame.fromMatrix(a,dx,dx:Cross(up):Cross(dx).Unit)
  end
  for i,band in bands do
   local x=band.x+.6*sin(i+1.3*t)
   place(band.a,x-band.width*.5,band.j);place(band.b,x+band.width*.5,band.j)
   band.crest.Brightness=.45+.66*(1+sin(i*7.3+3.8*t))
   band.dark.Enabled=mesh==nil
  end
  for _,item in drift do
   local x,z=item.x+t*.57,item.z-t*1.22
   local y=swell(x,z,t)*(mesh and 1 or .22)
   local slope=(swell(x+.5,z,t)-swell(x-.5,z,t))*.7
   item.p.CFrame=C(level+across*x+toward*z+up*(y+.13))
    *CFrame.Angles(0,item.yaw+.08*t,0)*CFrame.Angles(.15*sin(t*3+z),0,slope)
  end
 end
end
