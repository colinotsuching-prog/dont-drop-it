-- Static mesh batches and fast-start geometry are exported from one Blender scene.
-- Gameplay proxies never change when the higher detail surfaces come online.
local RunService=game:GetService("RunService")
local Layout=require(script.Parent.GardenLayout)
local Import=require(script.Parent.ArcadeImport)
local Plaza={}
local V,CF=Vector3.new,CFrame.new
local function group(parent,name,model)
 local folder=Instance.new(model and "Model" or "Folder")
 folder.Name=name;folder.Parent=parent
 return folder
end
local function part(parent,name,size,frame,collide,query)
 local p=Instance.new("Part")
 p.Name=name;p.Anchored=true
 p.CanCollide=collide==true;p.CanTouch=false;p.CanQuery=query==true
 p.CastShadow=false;p.Size=size;p.CFrame=frame
 p.TopSurface=Enum.SurfaceType.Smooth;p.BottomSurface=Enum.SurfaceType.Smooth
 p.Transparency=1;p.Parent=parent
 return p
end
local function surface(parent,origin,data)
 local name,title,w,h,pose,color=table.unpack(data)
 local p=part(parent,name,V(w,h,.03),CF(table.unpack(pose))+origin)
 local gui=Instance.new("SurfaceGui")
 gui.Name="Sign";gui.Face=Enum.NormalId.Back;gui.LightInfluence=.08
 gui.SizingMode=Enum.SurfaceGuiSizingMode.FixedSize
 gui.CanvasSize=Vector2.new(math.round(w/h*116),116);gui.MaxDistance=360;gui.Parent=p
 local label=Instance.new("TextLabel")
 label.Name="Heading";label.Text=title
 label.FontFace=Font.fromName("FredokaOne")
 label.TextColor3=Color3.fromHex(color);label.BackgroundTransparency=1
 label.TextWrapped=false;label.TextSize=96
 label.TextXAlignment=Enum.TextXAlignment.Center;label.TextYAlignment=Enum.TextYAlignment.Center
 label.Position=UDim2.fromScale(.04,.044);label.Size=UDim2.fromScale(.92,.91)
 label.Parent=gui
 do
  local stroke=Instance.new("UIStroke");stroke.Color=Color3.fromRGB(47,40,55)
  stroke.Thickness=8;stroke.Transparency=.02;stroke.Parent=label
 end
end
local function dress(parent,origin,row)
 local category,name,kind,color,dims,pose=table.unpack(row)
 local cf=CF(table.unpack(pose))+origin
 local size=V(table.unpack(dims))
 local disk=kind=="Disk" or kind=="Oct"
 if disk then
  cf*=CFrame.Angles(0,0,math.pi/2)
  size=V(size.Y,size.X,size.Z)
 end
 local p=part(parent,name,size,cf)
 if disk then
  p.Shape=Enum.PartType.Cylinder
 elseif kind=="Oval" then
  local m=Instance.new("SpecialMesh");m.MeshType=Enum.MeshType.Sphere;m.Parent=p
 end
 p.Material=Enum.Material.SmoothPlastic;p.Color=Color3.fromHex(color)
 p.CastShadow=size.X*size.Y*size.Z>1 and category~="Paving"
 if name=="Rim light" or name=="Direction" then p.Material=Enum.Material.Neon end
 p.Transparency=0
 if name=="Frosted lantern" or name=="Sconce light" then
  p.CastShadow=false;p.Material=Enum.Material.Neon
  local glow=Instance.new("PointLight");glow.Range=name=="Frosted lantern" and 8 or 6
  glow.Color=Color3.fromRGB(255,205,136);glow.Brightness=.78;glow.Shadows=false;glow.Parent=p
 end
end
local function training(lobby,origin)
 local net=group(lobby,"TrainingCollision")
 local function plane(name,x,y,z,w,h,d)
  return part(net,name,V(w,h,d),CF(origin+V(x,y,z)),false,true)
 end
 plane("Court floor",51,-.5,-8,24,1,52):SetAttribute("DropFloor",true)
 plane("Ceiling",51,28.5,-8,25,1,53)
 for _,sign in ipairs({-1,1}) do
  plane("Sideline",51+12.5*sign,14,-8,1,30,54)
  plane("Baseline",51,14,-8+26.5*sign,25,30,1)
 end
 plane("Hurdle",43,1.25,-14,6,2.5,1)
end
local function swap(lobby,park,origin)
 local shared=game.ReplicatedStorage.DontDrop
 if (shared:GetAttribute("DDNativeVisuals") or shared:GetAttribute("DDNativeMeshes"))or not lobby.Parent then return end
 local ok,detail=pcall(Import.build,"Garden",origin)
 if not ok then
  warn("Garden uses native surfaces. "..tostring(detail))
  return
 end
 if not lobby.Parent then detail:Destroy();return end
 detail.Parent=lobby.Art
 park:Destroy()
 lobby:SetAttribute("BlenderGarden",true)
end
function Plaza.build(origin,parent)
 local lobby=group(nil,"Lobby",true)
 local collision=group(lobby,"Collision")
 local art=group(lobby,"Art")
 local base=group(art,"Garden")
 local motion=group(lobby,"Ambient")
 local fixtures=group(lobby,"Lanterns")
 local labels=group(lobby,"Signage")
 for _,row in ipairs(Layout.Objects)do
  local parentFolder
  local motionName=row[7]
  if motionName~=""then
   parentFolder=motion:FindFirstChild(motionName) or group(motion,motionName,true)
  elseif row[4]=="FFF1B3"then parentFolder=fixtures
  else parentFolder=base:FindFirstChild(row[1])or group(base,row[1])end
  dress(parentFolder,origin,row)
 end
 for _,data in ipairs(Layout.Signs)do surface(labels,origin,data)end
 for _,row in ipairs(Layout.Collision)do
  local name,size,transform,kind=table.unpack(row)
  local p=part(collision,name,V(table.unpack(size)),CF(table.unpack(transform))+origin,true,true)
  if kind=="Floor"then p:SetAttribute("DropFloor",true)
  elseif kind=="Vault"then p:AddTag("DDTraversal");p:SetAttribute("SlideUnder",false)end
 end
 training(lobby,origin)
 -- Opening the UI is local. Voting, admission and shop transactions stay server-side.
 local gate=part(lobby,"MatchEntrance",V(11.9,11,7),CF(origin+V(18,5.5,-48.65)))
 gate:SetAttribute("Zone","Maps")
 lobby.Parent=parent
 if RunService:IsRunning() then task.defer(swap,lobby,base,origin)end
 return lobby,collision
end
return Plaza
