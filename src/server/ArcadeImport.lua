-- Static, pre-baked surfaces from art/arcade. Only visible geometry comes from
-- Blender. Collision, signs and player interaction remain independent.
local Assets=game:GetService("AssetService")
local Import={}
local options={CollisionFidelity=Enum.CollisionFidelity.Box,RenderFidelity=Enum.RenderFidelity.Precise}
local function read(data,i,mesh,key)
 local color=Color3.fromRGB(buffer.readu8(data,i),buffer.readu8(data,i+1),buffer.readu8(data,i+2))
 local surface=buffer.readu8(data,i+3)
 local n,t=buffer.readu16(data,i+4),buffer.readu16(data,i+6)
 local scale=buffer.readu16(data,i+8)
 local center=Vector3.new(buffer.readf32(data,i+10),buffer.readf32(data,i+14),buffer.readf32(data,i+18))
 i+=22
 local vertices,normals=table.create(n),table.create(n)
 for j=1,n do
  vertices[j]=mesh:AddVertex(Vector3.new(buffer.readi16(data,i),buffer.readi16(data,i+2),buffer.readi16(data,i+4))/scale)
  local normal=Vector3.new(buffer.readi8(data,i+6),buffer.readi8(data,i+7),buffer.readi8(data,i+8))
  normals[j]=mesh:AddNormal(normal.Magnitude>0 and normal.Unit or Vector3.yAxis)
  i+=9
 end
 for j=1,t do
  local a,b,c=1+buffer.readu16(data,i),1+buffer.readu16(data,i+2),1+buffer.readu16(data,i+4)
  local face=mesh:AddTriangle(vertices[a],vertices[b],vertices[c])
  mesh:SetFaceNormals(face,{normals[a],normals[b],normals[c]})
  i+=6
 end
 local status,content=Assets:CreateDataModelContentAsync(Content.fromObject(mesh))
 assert(status==Enum.CreateContentResult.Success,"Surface conversion failed "..tostring(status))
 local part=Assets:CreateMeshPartAsync(content,options)
 part.Name=key.." • "..color:ToHex()
 part.Color=color
 part.Material=Enum.Material.SmoothPlastic
 part.Anchored=true
 part.CastShadow=surface==0 or surface==4
 if surface==2 then part.Transparency=.77;part.Reflectance=.07
 elseif surface==3 then part.Material=Enum.Material.Neon
 elseif surface==4 then part.Reflectance=.042 end
 part.CanCollide=false
 part.CanTouch=false
 part.CanQuery=false
 part.CFrame=CFrame.new(center)
 part:SetAttribute("BlenderTriangles",t)
 return i,part
end
function Import.build(key,origin)
 local data=require(script.Parent.ArcadeMeshes[key])
 local model=Instance.new("Model")
 model.Name="Blender"..key
 local cursor,mesh=0,nil
 local ok,err=xpcall(function()
  while cursor<buffer.len(data) do
   mesh=Assets:CreateEditableMesh()
   assert(mesh,"Mesh memory unavailable")
   local nextCursor,part=read(data,cursor,mesh,key)
   mesh:Destroy()
   mesh=nil
   cursor=nextCursor
   part.CFrame+=origin or Vector3.zero
   part.Parent=model
  end
 end,debug.traceback)
 if not ok then
  if mesh then mesh:Destroy()end
  model:Destroy()
  error(err,0)
 end
 return model
end
return Import
