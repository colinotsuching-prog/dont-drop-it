local AssetService=game:GetService("AssetService")
local Loader=require(script.Parent.VisualAssetLoader)
local Native=require(script.Parent.NativeBalloon)
local Catalog=require(game.ReplicatedStorage.DontDrop.CosmeticCatalog)
local Meshes=require(script.Parent.CourtBalloonMeshes)
local Signature=require(script.Parent.BalloonSignature)
local Motion=require(script.Parent.UIMotion)
local Visual={Meshes={}}
local CREAM=Color3.fromRGB(255,248,236)
local function makePart(data,model,pattern,selectTriangle)
 local mesh=assert(Loader.newMesh(),"Balloon mesh unavailable")
 local vertices,normals={},{}
 local center=Vector3.new(table.unpack(data.Center))
 local function vertex(index)
  if vertices[index] then return vertices[index],normals[index] end
  local o=(index-1)*6;local a=data.Vertices
  local p=Vector3.new(a[o+1],a[o+2],a[o+3]);local n=Vector3.new(a[o+4],a[o+5],a[o+6])
  vertices[index]=mesh:AddVertex(p+(pattern and n*.018 or Vector3.zero));normals[index]=mesh:AddNormal(n)
  return vertices[index],normals[index]
 end
 local triangles=0
 for i=1,#data.Faces,3 do
  local a,b,c=data.Faces[i],data.Faces[i+1],data.Faces[i+2]
  local use=true
  if selectTriangle then
   local function point(index) local o=(index-1)*6;return Vector3.new(data.Vertices[o+1],data.Vertices[o+2],data.Vertices[o+3])+center end
   use=selectTriangle((point(a)+point(b)+point(c))/3)
  end
  if use then
   local va,na=vertex(a);local vb,nb=vertex(b);local vc,nc=vertex(c)
   local face=mesh:AddTriangle(va,vb,vc);mesh:SetFaceNormals(face,{na,nb,nc});triangles+=1
  end
 end
 if triangles==0 then mesh:Destroy();return end
 -- Selected patches have different bounds from the body. Recenter each mesh so
 -- its world position and later squash/stretch keep the pattern on the surface.
 local offset=mesh:GetCenter()
 if offset.Magnitude>.00001 then
  for _,id in pairs(vertices) do mesh:SetPosition(id,mesh:GetPosition(id)-offset) end
  center+=offset
 end
 local status,content=AssetService:CreateDataModelContentAsync(Content.fromObject(mesh));mesh:Destroy();assert(status==Enum.CreateContentResult.Success,"Balloon mesh conversion failed")
 local p=AssetService:CreateMeshPartAsync(content);p.Name=pattern or data.Name
 p.CFrame=CFrame.new(center);p.Color=Color3.new(table.unpack(data.Color));p.Anchored=true;p.CanCollide=false;p.CanTouch=false;p.CanQuery=false;p.Massless=true
 p.Material=Enum.Material.SmoothPlastic;p.CastShadow=not pattern
 local name=data.Name:lower()
 if pattern then p:SetAttribute("BalloonPattern",true);p:SetAttribute("PatternSkin",pattern);p.Transparency=1;p.Color=pattern=="CandyStripe" and CREAM or Color3.fromRGB(121,230,178)
 elseif data.Material=="red" then
  p.Reflectance=.12;p:SetAttribute("BalloonBody",true)
  if name:find("knot") then p:SetAttribute("BalloonKnot",true) end
 elseif data.Material=="cream" or name:find("string") then p:SetAttribute("BalloonString",true);p.Color=CREAM
 elseif data.Material=="white" or name:find("glint") then p:SetAttribute("BalloonGlint",true);p.Color=CREAM;p.Transparency=.17 end
 p:SetAttribute("OriginalPosition",center);p:SetAttribute("OriginalSize",p.Size)
 p.Parent=model
 return p
end
local function stripe(point)
 if point.Y < -1.7 then return false end
 local angle=math.atan2(point.Z,point.X)
 local wrapped=(angle*3.5+point.Y*.85)%(math.pi*2)
 return wrapped<1.45
end
local stars={{-.2,.45},{1.1,-.2},{2.3,.8},{-1.5,-.55},{-2.6,.2},{.75,1.1}}
local function star(point)
 if point.Y < -1.5 or point.Y > 1.65 then return false end
 local angle=math.atan2(point.Z,point.X)
 for _,center in ipairs(stars) do
  local x=(angle-center[1]+math.pi)%(2*math.pi)-math.pi
  x*=1.5
  local y=point.Y-center[2]
  local theta=math.atan2(y,x)
  local edge=.17+.13*(.5+.5*math.cos(theta*5))
  if x*x+y*y<edge*edge then return true end
 end
 return false
end
-- Each catalog id owns one immutable local prototype. Shared string geometry
-- and legacy prints remain available to players who already own retired skins.
local patterns={
 CandyStripe={Test=stripe,Color=CREAM},
 StarParty={Test=star,Color=Color3.fromRGB(121,230,178)},
 Pearl={Test=stripe,Color=Color3.fromRGB(236,192,232)},
}
local function tint(model,item)
 for _,p in model:GetChildren() do
  if p:GetAttribute("BalloonPattern")then
   local id=p:GetAttribute("PatternSkin")
   local entry=patterns[id]
   if entry then p.Transparency=id=="Pearl" and .38 or 0;p.Color=entry.Color end
  elseif p:GetAttribute("BalloonBody")then
   p.Color=item.Color
   p.Material=item.Pattern=="Metal" and Enum.Material.Metal or item.Pattern=="Basketball" and Enum.Material.Fabric or Enum.Material.SmoothPlastic
   p.Reflectance=item.Pattern=="Metal" and .28 or item.Pattern=="Pearl" and .19 or .1
   if p:GetAttribute("BalloonKnot")and item.Id=="Watermelon"then p.Color=Color3.fromRGB(244,128,151) end
  end
 end
end
local nativeCache={}
local function native(item)
 if nativeCache[item.Id] then return nativeCache[item.Id] end
 local model=Instance.new("Model")
 model.Name="Balloon"
 Native.build(model)
 Native.decorate(model,item.Pattern)
 tint(model,item)
 model.WorldPivot=CFrame.identity
 model:SetAttribute("Skin",item.Id)
 nativeCache[item.Id]=model
 return model
end

local stringPart
local function build(model,item)
 if Meshes.hosted(item) then
  Meshes.hostedBuild(model,item)
 elseif item.Legacy then
  local pattern=patterns[item.Pattern]
  for _,row in require(game.ReplicatedStorage.DontDrop.BalloonGeometry) do
   makePart(row,model)
   if pattern and row.Name=="BalloonBody" then makePart(row,model,item.Pattern,pattern.Test) end
  end
  tint(model,item)
 else
  Meshes.build(model,item)
  if not stringPart then
   for _,row in require(game.ReplicatedStorage.DontDrop.BalloonGeometry) do
    if row.Name=="BalloonString" then
     stringPart=makePart(row,nil)
     stringPart.CFrame+=Vector3.new(0,.085,0)
     stringPart:SetAttribute("OriginalPosition",stringPart.Position)
     break
    end
   end
  end
  stringPart:Clone().Parent=model
 end
 model.Name="Balloon"
 model.WorldPivot=CFrame.identity
 model:SetAttribute("Skin",item.Id)
end

-- A single decoder amortizes the shop's thumbnail fan-out. User selections
-- and gameplay requests jump ahead of background thumbnails in the queue.
local queue,pending={},{}
local working=false
local function assemble()
 while #queue>0 do
  local item=table.remove(queue,1)
  local signal=pending[item.Id]
  local model
  if Meshes.hosted(item) or not Loader.nativeMeshes() then
   model=Instance.new("Model")
   local ok,reason=pcall(build,model,item)
   if not ok then
    model:Destroy()
    model=nil
    if not Loader.nativeMeshes() then warn("Native balloon fallback for "..item.Id..": "..tostring(reason)) end
   end
  end
  Visual.Meshes[item.Id]=model or native(item)
  pending[item.Id]=nil
  signal:Fire()
  task.defer(function()signal:Destroy()end)
  if #queue>0 then task.wait() end
 end
 working=false
end
local function template(item,priority)
 if Loader.nativeMeshes() and not Meshes.hosted(item) then return native(item) end
 if Visual.Meshes[item.Id] then return Visual.Meshes[item.Id] end
 local signal=pending[item.Id]
 if not signal then
  signal=Instance.new("BindableEvent")
  pending[item.Id]=signal
  table.insert(queue,priority and 1 or #queue+1,item)
  if not working then working=true;task.defer(assemble) end
 elseif priority then
  local index=table.find(queue,item)
  if index then table.remove(queue,index);table.insert(queue,1,item) end
 end
 signal.Event:Wait()
 return Visual.Meshes[item.Id]
end
function Visual.template(skin)
 return template(Catalog.resolve(skin) or Catalog.ById.Classic,true)
end
function Visual.create(parent,skin)
 local item=Catalog.resolve(skin) or Catalog.ById.Classic
 local model=template(item,parent~=nil):Clone()
 model.Parent=parent
 return model
end

-- Share one highlight with the through-wall cue so the turn tint can't
-- compete with a second outline or permanently recolor a player's skin.
local turnRed=Color3.fromRGB(255,60,70)
local ivory=Color3.fromRGB(255,248,236)
function Visual.createOutline(model,parent)
 local h=Instance.new("Highlight")
 h.Name=parent and "OccludedBalloon" or "SplitTurnOutline"
 h.Adornee=model;h.DepthMode=Enum.HighlightDepthMode.AlwaysOnTop
 h.Enabled=false;h.FillColor=turnRed;h.FillTransparency=1
 h.OutlineColor=ivory;h.OutlineTransparency=.35
 h.Parent=parent or model
 return h
end
function Visual.updateOutline(h,myTurn,blocked,fade)
 local strength=myTurn and 1-(fade or 0) or 0
 h.FillTransparency=1-.12*strength
 h.OutlineColor=myTurn and turnRed or ivory
 h.OutlineTransparency=myTurn and 1-.73*strength or .35
 h.Enabled=myTurn or blocked
end

-- Rendering may never yield for a skin change. A fast native rendition covers
-- cold loads. Replacing only the visual children preserves outlines, bindings
-- and the model identity while the same multiplayer flight continues.
local poses=setmetatable({},{__mode="k"})
local function replace(model,source)
 local old=model:GetChildren()
 for _,part in source:GetChildren() do part:Clone().Parent=model end
 for _,part in old do if part:GetAttribute("OriginalSize") then part:Destroy() end end
 for _,name in {"NativeBalloon","CourtBalloon","Skin"} do model:SetAttribute(name,source:GetAttribute(name)) end
 model:SetAttribute("SkinRevision",(model:GetAttribute("SkinRevision") or 0)+1)
 local pose=poses[model]
 if pose then Visual.animate(model,pose.Frame,pose.Scale,pose.Time,pose.Velocity,pose.Static) end
end
function Visual.setSkin(model,skin)
 local item=Catalog.resolve(skin) or Catalog.ById.Classic
 if model:GetAttribute("Skin")==item.Id then return end
 if Loader.nativeMeshes() and not Meshes.hosted(item) then replace(model,native(item));return end
 local cached=Visual.Meshes[item.Id]
 if cached then replace(model,cached);return end
 replace(model,native(item))
 local version=model:GetAttribute("SkinRevision")
 task.defer(function()
  local source=template(item,true)
  if model.Parent and model:GetAttribute("SkinRevision")==version then replace(model,source) end
 end)
end
Visual.impact=Signature.hit
function Visual.animate(model,cf,scale,time,velocity,static)
 local pose=poses[model] or {}
 poses[model]=pose
 pose.Frame,pose.Scale,pose.Time,pose.Velocity,pose.Static=cf,scale,time,velocity,static
 if static or Motion.Reduced() then time=0 end
 local pearl=model:GetAttribute("Skin")=="Iridescent"
 for _,p in model:GetChildren()do if p:IsA("BasePart")then
  local original=p:GetAttribute("OriginalPosition")
  if not original or p.Transparency>=1 then continue end
  local localFrame=CFrame.new(original*scale)
  if velocity and p:GetAttribute("BalloonString")then
   local tie=Vector3.new(0,(model:GetAttribute("CourtBalloon") and -2.22 or -2.31)*scale.Y,0)
   localFrame=CFrame.new(tie)*CFrame.Angles(math.clamp(velocity.Z*.004,-.13,.13),0,math.sin(time*3.2)*.07+math.clamp(-velocity.X*.006,-.22,.22))*CFrame.new(original*scale-tie)
  end
  local rotation=p:GetAttribute("OriginalRotation")
  local signature=p:GetAttribute("Signature")
  local effect=signature and Signature.motion(p,signature,time) or CFrame.identity
  p.CFrame=cf*effect*localFrame*(rotation or CFrame.identity)
  -- Native string segments point lengthwise along local Z.
  p.Size=p:GetAttribute("OriginalSize")*(rotation and not p:IsA("MeshPart") and p:GetAttribute("BalloonString")and Vector3.new(scale.X,scale.Z,scale.Y)or scale)
  if pearl and p:GetAttribute("BalloonBody")then p.Color=Color3.fromHSV((time*.035+original.Y*.04)%1,.22,.96)end
 end end
end
-- Only the display model deforms. Keep its center on the sampled flight,
-- and scale the knot, tail and all pattern patches in the same local frame.
function Visual.flight(model,pos,velocity,time,impactAt,power,direction,reduced)
 if reduced then
  Visual.animate(model,CFrame.new(pos),Vector3.one,time,nil,true)
  return
 end
 local t=math.max(0,time-(impactAt or -100))
 local kick=t<.72 and math.exp(-7.6*t)*math.cos(23*t)*(.085+.132*math.min(power or 0,1.32)) or 0
 local lean=velocity*math.min(.004,.21/math.max(1,velocity.Magnitude))
 local axis=direction or Vector3.yAxis
 local travel=math.min(.032,velocity.Magnitude*.00075)
 local shape=1+travel+math.sin(time*3.4)*.012-kick
 local width=1/math.sqrt(shape)
 local pitch=math.sin(time*2.9)*.043+lean.Z+axis.Z*kick*.7
 local roll=math.cos(time*2.1)*.031-lean.X-axis.X*kick*.7
 local cf=CFrame.new(pos)*CFrame.Angles(pitch,0,roll)*CFrame.Angles(0,time*.12+.085*math.sin(time*1.67),0)
 Visual.animate(model,cf,Vector3.new(width,shape,width),time,cf:VectorToObjectSpace(velocity))
end
return Visual
