-- Decode the indexed Blender collection locally. No mesh data or Instance
-- references are sent through remotes. All variants share the flight center.
local Assets=game:GetService("AssetService")
local Encoding=game:GetService("EncodingService")
local Loader=require(script.Parent.VisualAssetLoader)
local Shared=game.ReplicatedStorage.DontDrop
local Meshes={}
local options={CollisionFidelity=Enum.CollisionFidelity.Box,RenderFidelity=Enum.RenderFidelity.Precise}
local finishes={
 Vinyl={Enum.Material.SmoothPlastic,.075},
 Metal={Enum.Material.Metal,.28},
 Fabric={Enum.Material.Fabric,0},
 Ice={Enum.Material.Glass,.13},
 Light={Enum.Material.Neon,0},
}
-- Exported Blender parts share one UV palette. No editable content permission
-- or mesh conversion is required to display them in a published server.
local frames=require(script.Parent.BalloonFrames)
local function templates()
 local art=Shared:FindFirstChild("PublishedArt")
 return art and art:FindFirstChild("Balloons")
end
function Meshes.hosted(item)
 local rows=frames[item.Id]
 local folder=rows and templates()
 if not folder or not folder:FindFirstChild(frames.Tether[1].Id) then return false end
 for _,row in ipairs(rows) do if not folder:FindFirstChild(row.Id) then return false end end
 return true
end
function Meshes.hostedBuild(model,item)
 local folder=templates()
 local function place(row)
  local part=folder[row.Id]:Clone()
  part.Name=row.Name
  part.Size=row.Size
  local rotation=CFrame.Angles(0,math.pi,0)
  part.CFrame=CFrame.new(row.Position)*rotation
  part:SetAttribute("OriginalRotation",rotation)
  part.CastShadow=row.Name=="BalloonBody"
  part.Material=finishes[row.Finish][1]
  part.Reflectance=finishes[row.Finish][2]
  part:SetAttribute("OriginalSize",row.Size)
  part:SetAttribute("OriginalPosition",row.Position)
  part:SetAttribute("BlenderTriangles",row.Triangles)
  if row.Name=="BalloonBody" or row.Name=="BalloonString" then part:SetAttribute(row.Name,true) end
  if row.Motion~="" then part:SetAttribute("Signature",row.Motion) end
  part.Parent=model
 end
 for _,row in ipairs(frames[item.Id]) do place(row) end
 place(frames.Tether[1])
 model:SetAttribute("CourtBalloon",item.Id)
end

local function vector(data,offset)
 return Vector3.new(buffer.readi16(data,offset),buffer.readi16(data,offset+2),buffer.readi16(data,offset+4))/8192
end

-- One palette per part. Face colors keep printed seams crisp without a
-- separate draw call for every printed panel, eye, gem or star.
local function unpackSurface(mesh,row)
 local data=Encoding:Base64Decode(buffer.fromstring(row.Data))
 local vertices=table.create(row.Count)
 local normals=table.create(row.Count)
 local colors={}
 for i,hex in ipairs(row.Palette) do
  local id=mesh:AddColor(Color3.fromHex(hex),1)
  colors[i]={id,id,id}
 end
 local minimum,maximum=vector(data,0),vector(data,0)
 for i=0,row.Count-1 do
  local point=vector(data,i*9)
  minimum=minimum:Min(point)
  maximum=maximum:Max(point)
 end
 local center=(minimum+maximum)*.5
 for i=1,row.Count do
  local offset=(i-1)*9
  vertices[i]=mesh:AddVertex(vector(data,offset)-center)
  local n=Vector3.new(buffer.readi8(data,offset+6),buffer.readi8(data,offset+7),buffer.readi8(data,offset+8))
  normals[i]=mesh:AddNormal(n.Magnitude>0 and n.Unit or Vector3.yAxis)
 end
 local first=row.Count*9
 local count=(buffer.len(data)-first)/7
 assert(count>0 and count%1==0,"Malformed balloon index data")
 for i=first,buffer.len(data)-1,7 do
  local a,b,c=buffer.readu16(data,i)+1,buffer.readu16(data,i+2)+1,buffer.readu16(data,i+4)+1
  local tag=buffer.readu8(data,i+6)
  local face=mesh:AddTriangle(vertices[a],vertices[b],vertices[c])
  if tag>=128 then
   local p=mesh:GetPosition(vertices[a])
   local cross=(mesh:GetPosition(vertices[b])-p):Cross(mesh:GetPosition(vertices[c])-p)
   local flat=mesh:AddNormal(cross.Magnitude>0 and cross.Unit or Vector3.yAxis)
   mesh:SetFaceNormals(face,{flat,flat,flat})
  else
   mesh:SetFaceNormals(face,{normals[a],normals[b],normals[c]})
  end
  mesh:SetFaceColors(face,colors[tag%128+1])
  if (i-first+7)%7168==0 then task.wait() end
 end
 local status,content=Assets:CreateDataModelContentAsync(Content.fromObject(mesh))
 assert(status==Enum.CreateContentResult.Success,"Cannot bake balloon surface "..tostring(status))
 return content,center,count
end

function Meshes.build(model,item)
 local collection=Shared:FindFirstChild("CourtBalloons")
 local source=collection and collection:FindFirstChild(item.Id)
 assert(source,"Missing Blender balloon "..item.Id)
 for _,row in ipairs(require(source)) do
  local mesh=assert(Loader.newMesh(),"Mesh memory unavailable")
  local ok,content,center,count=pcall(unpackSurface,mesh,row)
  mesh:Destroy()
  if not ok then error(content,0) end
  local part=Assets:CreateMeshPartAsync(content,options)
  part.Name=row.Name
  part.Anchored=true
  part.Massless=true
  part.CanCollide=false
  part.CanTouch=false
  part.CanQuery=false
  part.CastShadow=row.Name=="BalloonBody"
  part.Color=Color3.new(1,1,1)
  local finish=finishes[row.Finish]
  part.Material=finish[1]
  part.Reflectance=finish[2]
  part.CFrame=CFrame.new(center)
  part:SetAttribute("OriginalSize",part.Size)
  part:SetAttribute("OriginalPosition",center)
  part:SetAttribute("BlenderTriangles",count)
  if row.Name=="BalloonBody" then part:SetAttribute("BalloonBody",true) end
  if row.Motion~="" then part:SetAttribute("Signature",row.Motion) end
  part.Parent=model
 end
 model:SetAttribute("CourtBalloon",item.Id)
end
return Meshes
