-- Emergency local fallback when a Studio copy lacks both uploaded templates
-- and mesh creation. The export uses the same reference scenes and units.
local codec=game:GetService("EncodingService")
local Http=game:GetService("HttpService")
return function(key,model,include)
 local data=script:FindFirstChild(key)
 if not data then return false end
 local encoded=codec:Base64Decode(buffer.fromstring(require(data)))
 local objects=Http:JSONDecode(buffer.tostring(codec:DecompressBuffer(encoded,Enum.CompressionAlgorithm.Zstd)))
 for i,row in ipairs(objects) do
  if include and not include(row) then continue end
  local p=Instance.new("Part")
  local name,color,surface,shape=table.unpack(row,1,4)
  p.Name=name
  p.Anchored=true
  p.CanCollide=false;p.CanTouch=false;p.CanQuery=false
  p.Color=Color3.fromHex(color)
  p.Material=Enum.Material.SmoothPlastic
  p.CastShadow=surface==0 or surface==4
  if surface==2 then p.Transparency=.77;p.Reflectance=.07
  elseif surface==3 then p.Material=Enum.Material.Neon
  elseif surface==4 then p.Reflectance=.042 end
  local cf=CFrame.new(row[5],row[6],row[7])
  if row[11] then cf*=CFrame.new(0,0,0,table.unpack(row,11,19)) end
  if shape=="fruit" then
   local mesh=Instance.new("SpecialMesh")
   mesh.MeshType=Enum.MeshType.Sphere;mesh.Parent=p
  elseif shape=="rod" then p.Shape=Enum.PartType.Cylinder
  elseif shape=="text" then
   p.Transparency=1
   local gui=Instance.new("SurfaceGui")
   gui.Face=Enum.NormalId.Back
   gui.SizingMode=Enum.SurfaceGuiSizingMode.PixelsPerStud
   gui.PixelsPerStud=64;gui.Parent=p
   local label=Instance.new("TextLabel")
   label.BackgroundTransparency=1;label.Size=UDim2.fromScale(1,1)
   label.TextScaled=true;label.Font=Enum.Font.GothamBold
   label.Text=name;label.TextColor3=p.Color;label.Parent=gui
  end
  p.Size=Vector3.new(row[8],row[9],row[10])
  p.CFrame=cf
  p.Parent=model
  if i%100==0 then task.wait() end
 end
 model:SetAttribute("NativeRoom",true)
 model:SetAttribute("ReferenceScene",key)
 return true
end
