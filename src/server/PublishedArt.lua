-- Linked packages remain untouched in ServerStorage. Only their verified,
-- noninteractive mesh parts enter the world. Import pivots are not gameplay data.
local Shared=game.ReplicatedStorage.DontDrop
local Art=require(script.Parent.ArcadeArt)
local bounds=require(script.Parent.PublishedBounds)
local palette=require(Shared.VisualAssets).Textures.BalloonPalette
local Published={}
-- Studio's FBX conversion negates both horizontal axes within every mesh.
local fromFBX=CFrame.Angles(0,math.pi,0)
local function source(key)
 local folder=game.ServerStorage:FindFirstChild("DontDropSources")
 return folder and folder:FindFirstChild("DDI"..key)
end
local function populate(key,target,origin)
 local package=assert(source(key),"Missing package "..key)
 for name,row in pairs(bounds[key]) do
  local mesh=package:FindFirstChild(name,true)
  assert(mesh and mesh:IsA("MeshPart") and mesh.MeshId~="",key.." missing "..name)
  local size=Vector3.new(row[5],row[6],row[7])
  -- The balloon exporter wrote centimetres, the environment exporter studs.
  local raw=mesh.MeshSize/(key=="Balloons" and 100 or 1)
  assert((raw-size).Magnitude<.01,key.." bounds mismatch for "..name)
  local part=mesh:Clone()
  part:ClearAllChildren()
  part.Name=row[1]
  part.Anchored=true
  part.CanCollide=false
  part.CanTouch=false
  part.CanQuery=false
  part.Massless=true
  part.PivotOffset=CFrame.identity
  part.Size=size
  part.CFrame=CFrame.new(Vector3.new(row[2],row[3],row[4])+origin)*fromFBX
  part.Color=Color3.fromHex(row[8])
  part.Material=Enum.Material.SmoothPlastic
  part.TextureID=key=="Balloons" and palette or ""
  part.Transparency=0
  part.Reflectance=0
  part:SetAttribute("BlenderTriangles",row[10])
  local surface=row[9]
  part.CastShadow=surface==0 or surface==4
  if type(surface)=="string" then Art.paint(part,"Classroom",surface)
  elseif surface==2 then part.Transparency=.77;part.Reflectance=.07
  elseif surface==3 then part.Material=Enum.Material.Neon
  elseif surface==4 then part.Reflectance=.042 end
  part.Parent=target
 end
end
local function build(key,origin)
 if not source(key) then return nil end
 local model=Instance.new("Model")
 model.Name=key=="Balloons" and key or "Blender"..key
 local ok,err=pcall(function()
  if key=="Classroom" then
   for _,name in {"ClassroomWest","ClassroomCentral","ClassroomEast","ClassroomWalls"} do
    populate(name,model,origin)
   end
   local trim=Instance.new("Model")
   trim.Name="BlenderClassroom"
   trim.Parent=model
   populate(key,trim,origin)
   Art.paintClassroomTrim(trim)
  else
   populate(key,model,origin)
  end
 end)
 if not ok then
  model:Destroy()
  warn("Missing imported art, using local scene",key,err)
  return nil
 end
 model:SetAttribute("HostedArt",true)
 return model
end
function Published.room(key)
 local name=key=="Classroom" and key or "Final"..key
 local parts=build(name,Vector3.zero)
 if not parts then return end
 local room=parts
 if key~="Classroom" then
  room=Instance.new("Model")
  parts.Parent=room
 end
 room.Name=key
 room:SetAttribute("ArcadeArt",true)
 room:SetAttribute("BlenderTrim",true)
 room:SetAttribute("HostedArt",true)
 room:SetAttribute("ReferenceScene",key)
 return room
end
function Published.club(origin)
 return build("Club",origin)
end
function Published.balloons()
 local model=build("Balloons",Vector3.zero)
 if not model then return end
 local folder=Instance.new("Folder")
 folder.Name="PublishedArt"
 model.Parent=folder
 folder.Parent=Shared
end
return Published
