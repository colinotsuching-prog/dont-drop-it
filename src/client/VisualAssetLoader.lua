-- Session-scoped, client-only texture/mesh content. Never affects collision or hit validation.
local Service=game:GetService("AssetService")
local Shared=game.ReplicatedStorage.DontDrop
local Assets=require(Shared.VisualAssets)
local Loader={Textures={},Meshes={},Pending={},Failures={}}
local Provider=game:GetService("ContentProvider")
local applications=setmetatable({},{__mode="k"})
-- The published experience can disable editable content independently of
-- Studio. Stop trying the blocked factory once, without disabling uploaded IDs.
local meshBlocked,imageBlocked=false,false
local failedDownload={}
function Loader.nativeMeshes()
 return meshBlocked or Shared:GetAttribute("DDNativeMeshes")==true or Shared:GetAttribute("DDNativeVisuals")==true
end
function Loader.nativeRibbons()
 return imageBlocked or Loader.nativeMeshes() or Loader.Failures.Streak~=nil
end
function Loader.newMesh()
 if Loader.nativeMeshes() then return nil end
 local ok,mesh=pcall(function()return Service:CreateEditableMesh()end)
 if not ok then
  meshBlocked=true
  warn("Using native balloon and ribbons: "..tostring(mesh))
  return nil
 end
 return mesh
end
function Loader.publishedTexture(name)
 local id=Assets.Textures[name]or Assets.Icons[name]
 return type(id)=="string"and id~=""and id or nil
end
function Loader.texture(name)
 if Loader.Textures[name]then return Loader.Textures[name]end
 local id=Loader.publishedTexture(name)
 local function blocked()
  return imageBlocked or Shared:GetAttribute("DDNativeVisuals")==true or Loader.Failures[name]
 end
 if failedDownload[name] and os.clock()<failedDownload[name] then id=nil end
 if not id and blocked() then return nil end
 if Loader.Pending[name]then Loader.Pending[name].Event:Wait();return Loader.Textures[name]end
 local signal=Instance.new("BindableEvent");Loader.Pending[name]=signal
 local editable
 local ok,result=xpcall(function()
  -- Fetch each hosted image once across recycled shop cards and the HUD.
  -- A broken or pending upload still gets the same local fallback as before.
  if id then
   local loaded=false
   local probe=Instance.new("ImageLabel")
   probe.Image=id
   local fetched=pcall(function()
    Provider:PreloadAsync({probe},function(_,status)
     if status==Enum.AssetFetchStatus.Success then loaded=true end
    end)
   end)
   loaded=loaded or probe.IsLoaded
   probe:Destroy()
   if fetched and loaded then return Content.fromUri(id) end
   failedDownload[name]=os.clock()+15
   warn("Artwork unavailable, using local copy",name)
  end
  if blocked() then return nil end
  local source=Shared.VisualTextureData:FindFirstChild(name)
  for _,folderName in {"ImpactTextures","CosmeticTextures","TrailArt","CoinArt"} do
   if source then break end
   local folder=Shared:FindFirstChild(folderName)
   source=folder and folder:FindFirstChild(name)
  end
  assert(source,"Missing custom texture "..name)
  local d=require(source);local pixels=d.RGBA or buffer.create(d.Width*d.Height*4);local offset=0
  if not d.RGBA then
  for i=1,#d.RLE,12 do
   local count=tonumber(d.RLE:sub(i,i+3),16);local r=tonumber(d.RLE:sub(i+4,i+5),16);local g=tonumber(d.RLE:sub(i+6,i+7),16);local b=tonumber(d.RLE:sub(i+8,i+9),16);local a=tonumber(d.RLE:sub(i+10,i+11),16)
   local rgba=r+g*256+b*65536+a*16777216
   for _=1,count do buffer.writeu32(pixels,offset,rgba);offset+=4 end
   if i%12000==1 then task.wait()end
  end
  else offset=buffer.len(pixels) end
  assert(offset==d.Width*d.Height*4,"Texture payload size mismatch")
  if imageBlocked then return nil end
  local made,value=pcall(function()return Service:CreateEditableImage({Size=Vector2.new(d.Width,d.Height)})end)
  if not made then
   imageBlocked=true
   warn("Using native icons and particles: "..tostring(value))
   return nil
  end
  editable=assert(value,"Texture memory unavailable")
  editable:WritePixelsBuffer(Vector2.zero,editable.Size,pixels)
  local status,content=Service:CreateDataModelContentAsync(Content.fromObject(editable))
  assert(status==Enum.CreateContentResult.Success,"Texture conversion: "..tostring(status));return content
 end,debug.traceback)
 if editable then editable:Destroy()end
 if ok then Loader.Textures[name]=result else Loader.Failures[name]=tostring(result);warn("Custom visual texture: "..tostring(result))end
 Loader.Pending[name]=nil;signal:Fire();task.defer(function()signal:Destroy()end)
 return Loader.Textures[name]
end
function Loader.apply(object,property,name,onMissing)
 local state=applications[object]or {};applications[object]=state
 local request={};state[property]=request
 if property=="ImageContent" then
  if object:GetAttribute("DDImageName")~=name then object.Image="" end
  object:SetAttribute("DDMissingImage",nil)
  object:SetAttribute("DDImageName",name)
 end
 task.spawn(function()
  local content=Loader.texture(name)
  if not object.Parent or state[property]~=request then return end
  if content then object[property]=content end
  if property=="ImageContent" then
   if not content then object.Image="" end
   object:SetAttribute("DDMissingImage",not content)
  end
  if not content and onMissing then onMissing(object,name)end
 end)
end
local function impactData()
 return require(Shared.ImpactMeshes)
end
local function build(name)
 local map
 local p;local uploaded=Assets.Meshes[name]
 if type(uploaded)=="string"and uploaded~=""then p=Service:CreateMeshPartAsync(Content.fromUri(uploaded))else
 if Loader.nativeRibbons() then return end
 local d=require(Shared.VFXMeshData)[name] or impactData()[name];if not d then return end
 map=d.Texture
 local mesh=Loader.newMesh();if not mesh then return end
 local vertices,normals,uvs={},{},{}
 for i=1,#d.Vertices,6 do
  local a=d.Vertices;local index=(i-1)/6+1
  vertices[index]=mesh:AddVertex(Vector3.new(a[i],a[i+1],a[i+2]));normals[index]=mesh:AddNormal(Vector3.new(a[i+3],a[i+4],a[i+5]));uvs[index]=mesh:AddUV(Vector2.new(d.UV[(index-1)*2+1],d.UV[(index-1)*2+2]))
 end
 for i=1,#d.Faces,3 do
  local a,b,c=d.Faces[i],d.Faces[i+1],d.Faces[i+2];local f=mesh:AddTriangle(vertices[a],vertices[b],vertices[c]);mesh:SetFaceNormals(f,{normals[a],normals[b],normals[c]});mesh:SetFaceUVs(f,{uvs[a],uvs[b],uvs[c]})
 end
 local status,content=Service:CreateDataModelContentAsync(Content.fromObject(mesh));mesh:Destroy();if status~=Enum.CreateContentResult.Success then return end
 p=Service:CreateMeshPartAsync(content)end;p.Name=name;p.Anchored=true;p.CanCollide=false;p.CanTouch=false;p.CanQuery=false;p.CastShadow=false;p.DoubleSided=true;p.Material=Enum.Material.Neon
 local texture=Loader.texture(map or (name=="PressureWave"and"Wind"or"Streak"))
 if texture then p.TextureContent=texture else p:Destroy();return end
 p:SetAttribute("BaseSize",p.Size);Loader.Meshes[name]=p;return p:Clone()
end
-- Avoid duplicate editable meshes when several strokes first appear in one frame.
local building={}
function Loader.mesh(name)
 if Loader.Meshes[name] then return Loader.Meshes[name]:Clone() end
 if building[name] then
  building[name].Event:Wait()
  return Loader.Meshes[name] and Loader.Meshes[name]:Clone()
 end
 local done=Instance.new("BindableEvent")
 building[name]=done
 local ok,part=pcall(build,name)
 building[name]=nil;done:Fire();task.defer(function() done:Destroy() end)
 if ok then return part end
 warn("VFX mesh unavailable",name,part)
end
function Loader.preload()
 for _,name in ipairs({"Flash","Spark","Star","Streak","Wind","FluxRibbon","BlazeBurst","InkPlume","ArcFork","RiftBloom","IceBranches","VortexCurl","Lightning","Frost","Confetti","Wisp","SmokeFlipbook","ShockwaveFlipbook","AuraFlipbook","FireFlipbook","VortexFlipbook","FrostBloomFlipbook","ImpactFlipbook"})do Loader.texture(name)end
 if Loader.nativeRibbons()and not next(Assets.Meshes)then return end
 for _,library in {impactData(),require(Shared.VFXMeshData)} do
  for name in pairs(library)do local preview=Loader.mesh(name);if preview then preview:Destroy()end end
 end
end
return Loader
