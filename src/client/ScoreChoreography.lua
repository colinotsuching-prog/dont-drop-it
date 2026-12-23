-- Shared playback for the Blender object tracks. All keys use seconds from
-- the drop, contact-relative Y-up coordinates, XYZW quaternion and XYZ scale.
local Assets=game:GetService("AssetService")
local Choreography={Duration=2.5,Strike=.4}
local V,C=Vector3.new,CFrame.new
local library={}
local shapes={}
local started=false
local white=Color3.new(1,1,1)

local function sameRows(a,b)
 if #a~=#b then return false end
 for i,row in a do
  local other=b[i]
  if row[1]~=other[1] or row[2]~=other[2] or row[3]~=other[3] then return false end
 end
 return true
end

local function samePaint(a,b)
 if a==b then return true end
 if not a or not b or #a~=#b then return false end
 for i,hex in a do
  if b[i]~=hex then return false end
 end
 return true
end

-- A fan of identical blades needs one template even if their color, scale
-- and actions differ. Compare complete geometry before sharing a template.
local function shapeFor(track)
 if track.Morph then return {V=track.V,F=track.F,C=track.C,Size=track.Size,morph=track.Morph} end
 local bucket=shapes[#track.V]
 if not bucket then bucket={};shapes[#track.V]=bucket end
 for _,shape in bucket do
  if samePaint(shape.C,track.C) and sameRows(shape.V,track.V) and sameRows(shape.F,track.F) then return shape end
 end
 local shape={V=track.V,F=track.F,C=track.C}
 table.insert(bucket,shape)
 return shape
end

local function load(id)
 if library[id] then return library[id] end
 local actions={}
 local source=require(script.Parent[id.."Motion"])
 if library[id] then return library[id] end
 for i,track in source do
  local color=Color3.fromHex(track.Color)
  local dark=track.Material=="Dark" or math.max(color.R,color.G,color.B)<.5
  local keys=table.create(#track.Keys)
  for j,k in track.Keys do
   keys[j]={
    time=k[1],
    pose=C(k[2],k[3],k[4],k[5],k[6],k[7],k[8]),
    size=V(track.Size[1]*k[9],track.Size[2]*k[10],track.Size[3]*k[11]),
    opacity=k[12],
   }
  end
  actions[i]={shape=shapeFor(track),fallback=track.Fallback,color=color,keys=keys,
   material=dark and Enum.Material.SmoothPlastic or Enum.Material.Neon}
 end
 library[id]=actions
 return actions
end

local function paint(mesh,faces,colors)
 local palette={}
 for i,face in faces do
  local hex=colors[i]
  if not palette[hex] then
   local id=mesh:AddColor(Color3.fromHex(hex),1)
   palette[hex]={id,id,id}
  end
  mesh:SetFaceColors(face,palette[hex])
 end
end

-- Store editable surfaces only for objects that change shape. Each animated
-- object has one writer. Frozen inventory cards use immutable snapshots.
local encoding=game:GetService("EncodingService")
local function decode(shape)
 local rest=table.create(#shape.V)
 for i,v in shape.V do rest[i]=V(v[1],v[2],v[3]) end
 local frames={{0,rest}}
 for _,row in shape.morph do
  local data=encoding:Base64Decode(buffer.fromstring(row[3]))
  assert(buffer.len(data)==#rest*3,"Invalid score pose")
  local frame=table.create(#rest)
  for i,p in rest do
   local j=(i-1)*3
   frame[i]=p+V(buffer.readu8(data,j)-128,buffer.readu8(data,j+1)-128,buffer.readu8(data,j+2)-128)*(row[2]/127)
  end
  table.insert(frames,{row[1],frame})
 end
 return function(time)
  local index=2
  while index<#frames and frames[index][1]<time do index+=1 end
  local a,b=frames[index-1],frames[index]
  local t=math.clamp((time-a[1])/(b[1]-a[1]),0,1)
  return a[2],b[2],t*t*(3-2*t)
 end
end

local function makeTemplate(shape,flat)
 local mesh=Assets:CreateEditableMesh()
 if not mesh then return end
 local vertices=table.create(#shape.V)
 for i,p in shape.V do vertices[i]=mesh:AddVertex(V(p[1],p[2],p[3])) end
 local faces=table.create(#shape.F)
 for i,face in shape.F do faces[i]=mesh:AddTriangle(vertices[face[1]],vertices[face[2]],vertices[face[3]]) end
 -- Keep the custom geometry even if face colors are unavailable. Rebuild
 -- once to make sure a partially painted mesh never receives a second tint.
 if not flat and shape.C and #shape.C==#faces then
  if not pcall(paint,mesh,faces,shape.C) then
   mesh:Destroy()
   return makeTemplate(shape,true)
  end
  shape.painted=true
 end
 local content=Content.fromObject(mesh)
 -- Immutable local content allows the editable copy to be released. Older
 -- clients can keep a single shared EditableMesh instead.
 local ok,status,baked=pcall(function()return Assets:CreateDataModelContentAsync(content) end)
 if ok and status==Enum.CreateContentResult.Success then
  content=baked
  mesh:Destroy()
 end
 local template=Assets:CreateMeshPartAsync(content)
 pcall(function()template.DoubleSided=true end)
 return template
end

local makeSurfaces
local surface
function Choreography.preload()
 if started then return end
 started=true
 task.spawn(function()
  for _,id in {"Riptide","Stormforge","GlacierChoir","SolarVerdict"} do
   for _,action in load(id) do
    local shape=action.shape
    if not shape.requested then
     shape.requested=true
     local ok,template=pcall(makeTemplate,shape)
     if ok then shape.template=template end
    end
   end
  end
  local ok,result=pcall(makeSurfaces)
  if ok then surface=result else warn("Score deformation unavailable",result) end
 end)
end

local function animate(keys,scale,heading)
 local index=1
 local last=#keys
 return function(u)
  local time=u*Choreography.Duration
  -- Reset on a preview loop or seeking to the reduced-motion still.
  if time<keys[index].time then index=1 end
  while index<last and keys[index+1].time<=time do index+=1 end
  local first=keys[index]
  local second=keys[index+1]
  local pose,size,alpha=first.pose,first.size,first.opacity
  if time<first.time or time>keys[last].time then
   alpha=0
  elseif second then
   local f=(time-first.time)/(second.time-first.time)
   pose=pose:Lerp(second.pose,f)
   size=size:Lerp(second.size,f)
   alpha+=(second.opacity-alpha)*f
  end
  return heading*(pose.Rotation+pose.Position*scale),size*scale,alpha
 end
end

-- One sheet for the entire court. A moving shot owns the sheet until
-- cleanup. Cards and the inventory never write to it. Invisible triangles
-- collapse to the contact, so changing shots needs no mesh reallocation.
makeSurfaces=function()
 local mesh=Assets:CreateEditableMesh()
 if not mesh then return end
 local bindings={}
 local hidden={}
 for name,actions in library do
  local list={}
  for _,action in actions do
   local shape=action.shape
   if not shape.morph then continue end
   local ids=table.create(#shape.V)
   local palette={}
   local colors={}
   for i,p in shape.V do
    ids[i]=mesh:AddVertex(V(p[1],p[2],p[3]))
    table.insert(hidden,ids[i])
    -- Paired sides of the blade carry a darker root and a hot rim.
    local mix=(i%2==0) and .23 or 0
    local color=action.color:Lerp(white,mix)
    if not palette[mix] then palette[mix]=mesh:AddColor(color,.94) end
    colors[i]=palette[mix]
   end
   for _,f in shape.F do
    local face=mesh:AddTriangle(ids[f[1]],ids[f[2]],ids[f[3]])
    mesh:SetFaceColors(face,{colors[f[1]],colors[f[2]],colors[f[3]]})
   end
   local sample=decode(shape)
   local poseAt=animate(action.keys,1,CFrame.identity)
   local original=V(shape.Size[1],shape.Size[2],shape.Size[3]):Max(V(.00001,.00001,.00001))
   table.insert(list,function(u)
    local pose,size,opacity=poseAt(u)
    local a,b,t=sample(u*Choreography.Duration)
    local factor=size/original
    for k,id in ids do
     local p=opacity>.001 and pose*(a[k]:Lerp(b[k],t)*factor) or Vector3.zero
     mesh:SetPosition(id,p)
    end
   end)
  end
  if #list>0 then bindings[name]=list end
 end
 local template=Assets:CreateMeshPartAsync(Content.fromObject(mesh))
 pcall(function()template.DoubleSided=true end)
 template.Name="DynamicSurface"
 template.CanCollide=false
 template.CanQuery=false
 template.CanTouch=false
 template.CastShadow=false
 template.Anchored=true
 template.Color=Color3.new(.87,.8,.92)
 template.Material=Enum.Material.Neon
 return function(s,id,scale,heading)
  local list=bindings[id]
  if not list or not s.base or s.soft or s.density<.5 then return false end
  for _,v in hidden do mesh:SetPosition(v,Vector3.zero) end
  local part=template:Clone()
  part.Size=template.Size*scale
  part.CFrame=heading+s.point
  part.Transparency=1-.96*s.strength
  part.Parent=s.model
  s:add(0,Choreography.Duration,function(u)
   for _,draw in list do draw(u) end
  end)
  return true
 end
end

function Choreography.play(s,id)
 Choreography.preload()
 -- Leave some room below low ceilings while floor pressure still spans the court.
 local scale=math.min(s.r,s.h*1.12)/5
 local heading=s.heading or CFrame.identity
 local moving=surface and surface(s,id,scale,heading)
 for _,action in load(id) do
  local shape=action.shape
  if moving and shape.morph then continue end
  local color=shape.template and shape.painted and white or action.color
  s:mesh(action.fallback,color,0,Choreography.Duration,
    animate(action.keys,scale,heading),action.material,shape.template)
 end
end

return Choreography
