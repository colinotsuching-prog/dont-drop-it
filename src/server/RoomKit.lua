-- Builds an arena room from the Blender kit. The art and lights come from
-- CourtLayout/<Room>.lua. Collision always stays in CollisionData.
local Kit=require(script.Parent.Kit)
local Court=require(script.Parent.StreetCourt)
local Layouts=script.Parent.CourtLayout
local shared=game:GetService("ReplicatedStorage").DontDrop
local V,CF=Vector3.new,CFrame.new
local maxRange=60 -- engine limit for every light
-- The layouts carry Blender lamp values, which wash out the walls in the engine.
local lampPower=.6
local Room={}
local function key(name)return (name:gsub(" ",""))end
-- False while the layout module or any one model is missing, so a partly
-- imported room keeps today's art.
function Room.ready(name)
 return Layouts:FindFirstChild(key(name))~=nil and Court.ready(key(name))
end
local function assemble(id,model)
 for _,row in require(Layouts[id]).placements do
  local cf=CF(V(table.unpack(row.pos)))*CFrame.Angles(0,math.rad(row.yaw or 0),0)
  if row.pitch then cf*=CFrame.Angles(math.rad(row.pitch),0,0)end
  local piece=Kit.place(row.asset,cf,nil,row.scale)
  -- Parts sit directly in the room, so the arena scales one flat model.
  for _,part in piece:GetDescendants()do
   if part:IsA("BasePart")then
    if row.castShadow==false then part.CastShadow=false end
    part.Parent=model
   end
  end
  piece:Destroy()
 end
 if id=="LivingRoom"then require(script.Parent.Loft).launchers(model)end
end
-- Returns the room at authoring scale around the origin, or nil to use the
-- old art. Clients read KitRoom_<Room> to pick the matching light preset.
function Room.build(name)
 local id=key(name)
 local model
 if Room.ready(id)then
  model=Instance.new("Model");model.Name=id
  local ok,err=pcall(assemble,id,model)
  if ok then
   model:SetAttribute("KitRoom",true)
   model:SetAttribute("ArcadeArt",true)
   model:SetAttribute("BlenderTrim",true)
   model:SetAttribute("ReferenceScene",id)
  else
   warn("Kit room failed, using the old art",id,err)
   model:Destroy();model=nil
  end
 end
 shared:SetAttribute("KitRoom_"..id,model~=nil or nil)
 return model
end
function Room.is(template)
 return template~=nil and template:GetAttribute("KitRoom")==true
end
function Room.light(name,origin,parent)
 local folder=Instance.new("Folder");folder.Name="KitLights"
 for _,row in require(Layouts[key(name)]).lights do
  local light=Kit.light(folder,row,CF(origin))
  if light:IsA("SurfaceLight")then
   light.Face=Enum.NormalId.Front
   if row.angle then light.Angle=row.angle end
  end
  light.Brightness*=lampPower
  light:SetAttribute("Reach",row.range)
 end
 folder.Parent=parent
end
-- Set from the authored value after ScaleTo, so it is right whether or not
-- ScaleTo changes light ranges itself.
function Room.scaleLights(container,scale)
 local folder=container:FindFirstChild("KitLights")
 if not folder then return end
 for _,light in folder:GetDescendants()do
  if light:IsA("Light")then light.Range=math.min(maxRange,light:GetAttribute("Reach")*scale)end
 end
end
return Room
