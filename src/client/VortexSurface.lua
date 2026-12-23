-- Ruled surfaces following the Blender splines. The three caches let the 
-- inventory card, looping hero and court use different phases concurrently.
local asset=game:GetService("AssetService")
local motion=require(script.Parent.BlackHoleMotion)
local V=Vector3.new
local Surface={}
local busy=false
local cache={}
local steps=24
local lanes={-.86,-.41,.095,.28,.44}
local function points(frame)
 local path={}
 for i=1,21,3 do path[#path+1]=V(frame[i],frame[i+1],frame[i+2]) end
 return path
end

-- Sample the cubic spans offline once per quality tier. The player only
-- interpolates the two bracketing poses as the local clock advances.
local function poses(n)
 local result={}
 for sample=1,#motion.Frames do
  local row=table.create((n+1)*#lanes*#motion.Ribbons)
  for index,band in motion.Ribbons do
   local frame=band.Frames[sample]
   local p=points(frame)
   for i=0,n do
    local v=i*6/n
    local k=math.min(5,math.floor(v))+1
    local u=v+1-k
    local a,b=p[k],p[k+1]
    local m=(b-p[math.max(1,k-1)])*(k==1 and 1 or .5)
    local d=(p[math.min(k+2,7)]-a)*(k==6 and 1 or .5)
    local center=a+(b-a)*(u*u*(3-2*u))+(m*(1-u)-d*u)*(u*(1-u))
    local tangent=(b-a)*(6*u*(1-u))+m*(1-u)*(1-3*u)+d*(u*(3*u-2))
    local phase=index*2+sample*.33+v*1.72
    local right=V(-tangent.Z,.45*tangent.Magnitude*math.cos(phase),tangent.X)
    local size=.88*frame[22]*math.max(.0001,math.sin(i/n*math.pi))^.63
    right=right*(size*(1+.21*math.sin(phase*1.54))/math.max(.001,right.Magnitude))
    for _,x in lanes do table.insert(row,center+right*x) end
   end
  end
  result[sample]=row
  if sample%6==0 then task.wait() end
 end
 return result
end

local function create(rows)
 local mesh=asset:CreateEditableMesh()
 if not mesh then return end
 local ids=table.create(#rows[24])
 local paint={}
 local function face(a,b,c)
  local id=mesh:AddTriangle(ids[a],ids[b],ids[c])
  mesh:SetFaceColors(id,{paint[a],paint[b],paint[c]})
 end
 local w=#lanes
 for index,band in motion.Ribbons do
  local shade=Color3.fromHex(band.Color)
  for i=0,steps do
   local spark=math.sin(i*.8+index)^4
   local colors={
    {Color3.fromHex("30016B"),.08},
    {Color3.fromHex("45057C"),.62},
    {shade,.92},
    {shade:Lerp(Color3.fromHex("FFE4FF"),.18+.72*spark),.99},
    {Color3.fromHex("B216C8"),.28},
   }
   for j,pair in colors do
    local k=#ids+1
    ids[k]=mesh:AddVertex(rows[24][k])
    paint[k]=mesh:AddColor(pair[1],pair[2])
    if i>0 and j>1 then
     face(k-w-1,k-w,k)
     face(k-w-1,k,k-1)
    end
   end
  end
 end
 local template=asset:CreateMeshPartAsync(Content.fromObject(mesh))
 pcall(function()template.DoubleSided=true end)
 template.Anchored=true
 template.CanCollide=false
 template.CanQuery=false
 template.CanTouch=false
 template.CastShadow=false
 template.Name="Accretion"
 template.Material=Enum.Material.Neon
 template.Color=Color3.new(.89,.78,.92)
 return {mesh=mesh,part=template,ids=ids,rows=rows}
end

function Surface.preload()
 if busy then return end
 busy=true
 task.spawn(function()
  local rows=poses(steps)
  for _,key in {"arena","card","hero"} do
   local ok,data=pcall(create,rows)
   if not ok or not data then return end
   cache[key]=data
  end
 end)
end

function Surface.attach(scene,scale)
 local data=cache[scene.base and "arena" or scene.hero and "hero" or "card"]
 if not data or scene.soft or (scene.base and scene.density<.5) then return nil end
 local part=data.part:Clone()
 part.Transparency=1
 part.Size=part.Size*scale
 part.CFrame=CFrame.new(scene.point)
 part.Parent=scene.model
 return function(i,t,energy)
  part.Transparency=1-math.clamp(energy*scene.strength*.89,0,1)
  if energy<.005 then return end
  local a,b=data.rows[i],data.rows[i+1]
  for k,id in data.ids do
   data.mesh:SetPosition(id,a[k]:Lerp(b[k],t))
  end
 end
end

return Surface
