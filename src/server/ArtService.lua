-- Use Blender geometry when available, with native playsets on restricted servers.
-- Opaque content is cached for this session; source geometry rebuilds it on each server.
local AssetService=game:GetService("AssetService")
local Storage=game:GetService("ServerStorage")
local Art={}
local Style=require(script.Parent.ArcadeArt)
local Import=require(script.Parent.ArcadeImport)
local buildNative=require(script.Parent.PlaysetRooms)
local shared=game:GetService("ReplicatedStorage").DontDrop
local function needsNative()
 -- Mesh allocation can fail on a server whose clients can still display full-resolution art.
 if shared:GetAttribute("DDNativeMeshes") or shared:GetAttribute("DDNativeVisuals") then return true end
 local ok,probe=pcall(function() return AssetService:CreateEditableMesh() end)
 if ok and probe then
  probe:Destroy()
  return false
 end
 shared:SetAttribute("DDNativeMeshes",true)
 return true
end
local building={}
local function build(name,state)
 local key=name:gsub(" ","");local parent=Storage:FindFirstChild("DontDropArt")
 if not parent then parent=Instance.new("Folder");parent.Name="DontDropArt";parent.Parent=Storage end
 local cached=parent:FindFirstChild(key)
 if cached and key=="LivingRoom" and cached:GetAttribute("LoftLauncherCount")~=require(script.Parent.Loft).PadCount then
  cached:Destroy();cached=nil
 end
 if cached then
  local first=cached:FindFirstChildWhichIsA("MeshPart",true)
  if cached:GetAttribute("ArcadeArt") and (cached:GetAttribute("NativeRoom") or (first and first.MeshContent.SourceType~=Enum.ContentSourceType.None)) then return cached end
  cached:Destroy()
 end
 local kit=require(script.Parent.RoomKit).build(key)
 if kit then kit.Parent=parent;return kit end
 local imported=require(script.Parent.PublishedArt).room(key)
 if key=="LivingRoom" then
  local room=imported or Instance.new("Model")
  room.Name=key
  require(script.Parent.Loft).decorate(room,imported~=nil)
  room.Parent=parent
  return room
 end
 if imported then
  imported.Parent=parent
  return imported
 end
 local source=script.Parent.MeshData:FindFirstChild(key);if not source then return end
 local model=Instance.new("Model");model.Name=key;state.Model=model
 if needsNative() then
  buildNative(name,model)
  if key=="Classroom" then Style.decorate(model,key) else model:SetAttribute("ArcadeArt",true) end
  model.Parent=parent
  return model
 end
 state.Detailed=true
 local stream=script.Parent.ArcadeMeshes:FindFirstChild("Final"..key)
 if stream then
  local surfaces=Import.build(stream.Name)
  surfaces.Parent=model
  model:SetAttribute("ArcadeArt",true)
  model:SetAttribute("BlenderTrim",true)
  model:SetAttribute("ReferenceScene",key)
  model.Parent=parent
  return model
 end
 local geometry=table.clone(require(source))
 local detailFolder=script.Parent:FindFirstChild("WallDetailData")
 local details=detailFolder and detailFolder:FindFirstChild(key)
 if details then for _,data in ipairs(require(details))do table.insert(geometry,data)end end
 for index,data in ipairs(geometry) do
  local mesh=AssetService:CreateEditableMesh()
  assert(mesh,"Map mesh creation unavailable. Check the published experience's Allow Mesh / Image APIs setting and memory budget.")
  state.Mesh=mesh
  local vertices,normals={},{}
  for i=1,#data.Vertices,6 do
   local a=data.Vertices
   table.insert(vertices,mesh:AddVertex(Vector3.new(a[i],a[i+1],a[i+2])))
   table.insert(normals,mesh:AddNormal(Vector3.new(a[i+3],a[i+4],a[i+5])))
   if i>1 and i%6000==1 then task.wait() end
  end
  for i=1,#data.Faces,3 do
   local a,b,c=data.Faces[i],data.Faces[i+1],data.Faces[i+2]
   local face=mesh:AddTriangle(vertices[a],vertices[b],vertices[c]);mesh:SetFaceNormals(face,{normals[a],normals[b],normals[c]})
   if i>1 and i%3000==1 then task.wait() end
  end
  local status,content=AssetService:CreateDataModelContentAsync(Content.fromObject(mesh))
  assert(status==Enum.CreateContentResult.Success,"Local mesh content failed: "..tostring(status))
  local part=AssetService:CreateMeshPartAsync(content,{CollisionFidelity=Enum.CollisionFidelity.Box,RenderFidelity=Enum.RenderFidelity.Automatic})
  mesh:Destroy();state.Mesh=nil;part.Name=data.Name;part.CFrame=CFrame.new(Vector3.new(table.unpack(data.Center)));part.Color=Color3.new(table.unpack(data.Color));part.Anchored=true;part.CanCollide=false;part.CanTouch=false;part.CanQuery=false
  Style.paint(part,key,data.Material)
  part.Parent=model
  if index%8==0 then task.wait() end
 end
 local relief=Import.build(key)
 if key=="Classroom" then Style.paintClassroomTrim(relief) end
 relief.Parent=model
 model:SetAttribute("ArcadeArt",true)
 model:SetAttribute("BlenderTrim",true)
 model.Parent=parent;return model
end
-- Preview preparation and arena loading can request the same map while mesh
-- creation yields. All callers share one completed model (or the same failure).
function Art.ensure(name)
 local key=name:gsub(" ","")
 local pending=building[key]
 if pending then
  while not pending.Done do pending.Signal.Event:Wait() end
  if pending.Error then error(pending.Error,0) end
  return pending.Result
 end
 local state={Signal=Instance.new("BindableEvent")};building[key]=state
 local ok,result=xpcall(function() return build(name,state) end,debug.traceback)
 -- A successful allocation does not guarantee content conversion or enough
 -- memory for a whole arena. Release the incomplete model before falling back.
 if not ok and state.Detailed and state.Model then
  if state.Mesh then state.Mesh:Destroy();state.Mesh=nil end
  state.Model:Destroy();state.Model=nil
  warn("Using native arena for "..name..": "..tostring(result))
  shared:SetAttribute("DDNativeMeshes",true)
  ok,result=xpcall(function() return build(name,state) end,debug.traceback)
 end
 if ok then state.Result=result else
  state.Error=result
  if state.Mesh then state.Mesh:Destroy() end
  if state.Model then state.Model:Destroy() end
 end
 state.Done=true;building[key]=nil;state.Signal:Fire()
 task.defer(function() state.Signal:Destroy() end)
 if not ok then error(result,0) end
 return result
end
return Art
