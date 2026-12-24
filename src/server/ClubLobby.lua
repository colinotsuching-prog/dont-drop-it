-- Static mesh batches and fast-start geometry are exported from one Blender scene.
-- Gameplay proxies never change when the higher detail surfaces come online.
local RunService=game:GetService("RunService")
local Progression=require(game.ReplicatedStorage.DontDrop.Progression)
local Layout=require(script.Parent.ClubLayout)
local Lettering=require(game.ReplicatedStorage.DontDrop.Lettering)
local Import=require(script.Parent.ArcadeImport)
local Plaza={}
local V,CF=Vector3.new,CFrame.new
-- The rotunda, practice court and match hall share Blender mesh batches.
-- Use their common floor origin for both startup geometry and streamed art.
local lobbyScale=1.15
local function resize(model,origin)
 model.WorldPivot=CF(origin)
 model:ScaleTo(lobbyScale)
end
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
 local name,title,w,h,pose=table.unpack(data)
 local p=part(parent,name,V(w,h,.03),CF(table.unpack(pose))+origin)
 local gui=Instance.new("SurfaceGui")
 gui.Name="Sign";gui.Face=Enum.NormalId.Back;gui.LightInfluence=.08
 gui.SizingMode=Enum.SurfaceGuiSizingMode.FixedSize
 local pixels=math.min(240,math.floor(1536*h/w))
 gui.CanvasSize=Vector2.new(math.round(w/h*pixels),pixels);gui.MaxDistance=360;gui.Parent=p
 local label=Instance.new("TextLabel")
 label.Name="Heading";label.Text=title:upper()
 label.BackgroundTransparency=1
 label.TextWrapped=false;label.TextScaled=true
 label.TextXAlignment=Enum.TextXAlignment.Center;label.TextYAlignment=Enum.TextYAlignment.Center
 label.Position=UDim2.fromScale(.045,.075);label.Size=UDim2.fromScale(.91,.83)
 label.TextSize=pixels*.65
 label.ZIndex=2
 label.Parent=gui
 Lettering.title(label)
end
-- Match the deeper maple in the Blender render under Studio's brighter fill.
local function maple(color)
 return Color3.new(color.R*.91,color.G*.796,color.B*.73)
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
 p.CastShadow=size.X*size.Y*size.Z>1
 p.Transparency=0
 if name=="Maple flooring" then
  p.Color=maple(p.Color);p.Material=Enum.Material.WoodPlanks
 elseif color=="C4E5F7" then
  p.Transparency=.77;p.Material=Enum.Material.Glass;p.CastShadow=false
 elseif color=="FFCE85" or color=="FFF0CD" or color=="ABDDFF" or color=="399AFF" or color=="FFE0AF" or color=="7BFFC4" then
  p.Material=Enum.Material.Neon;p.CastShadow=false
 end
end
local function lighting(parent,origin,row)
 local pos,width,power,range,tint,kind=table.unpack(row)
 local window=kind=="Window"
 local size=window and V(.05,width,width) or V(width,.05,width)
 local anchor=part(parent,kind,size,CF(origin+V(table.unpack(pos))))
 local source=Instance.new("SurfaceLight")
 source.Face=window and (pos[1]>0 and Enum.NormalId.Left or Enum.NormalId.Right) or Enum.NormalId.Bottom
 source.Angle=120;source.Range=range;source.Color=Color3.fromHex(tint)
 source.Brightness=power;source.Shadows=false;source.Parent=anchor
end
local function training(lobby,origin)
 local net=group(lobby,"TrainingCollision")
 local function plane(name,x,y,z,w,h,d)
  return part(net,name,V(w,h,d),CF(origin+V(x,y,z)),false,true)
 end
 plane("Court floor",-49,-.5,0,29,1,46):SetAttribute("DropFloor",true)
 plane("Ceiling",-49,20,0,30,1,47)
 for _,sign in ipairs({-1,1}) do
  plane("Sideline",-49+15*sign,10,0,1,22,48)
  plane("Baseline",-49,10,23.5*sign,30,22,1)
 end
 plane("Hurdle",-54,1.25,-12,7,2.5,1)
end
local function swap(lobby,shell,origin)
 local shared=game.ReplicatedStorage.DontDrop
 if not lobby.Parent then return end
 local detail=require(script.Parent.PublishedArt).club(origin)
 local ok=true
 if not detail then
  if shared:GetAttribute("DDNativeVisuals") or shared:GetAttribute("DDNativeMeshes") then return end
  ok,detail=pcall(Import.build,"Club",origin)
 end
 if not ok then
  warn("Club uses native surfaces. "..tostring(detail))
  return
 end
 if not lobby.Parent then detail:Destroy();return end
 resize(detail,origin)
 for _,part in ipairs(detail:GetChildren()) do
  if part.Reflectance>0 and part.Transparency==0 then
   part.Color=maple(part.Color);part.Reflectance=.025
  end
 end
 detail.Parent=lobby.Art
 for _,pad in ipairs(lobby.MatchPads:GetChildren()) do
  for i=1,2 do
   local badge=pad["Circle"..i].Inlay:FindFirstChild("NativeBadge")
   if badge then badge:Destroy() end
  end
 end
 shell:Destroy()
 lobby:SetAttribute("BlenderClub",true)
end
-- Mounted above the existing bench across from the ability displays.
-- Each client draws its own claim state on the same board.
local function favoriteBoard(labels,origin)
 local center=origin+V(-26.2,8.7,-21.7)
 local board=part(labels,"FavoriteBoard",V(12.6,6.8,.46),CFrame.lookAt(center,origin+V(0,8.7,0)))
 board.Transparency=0
 board.Material=Enum.Material.SmoothPlastic
 board.Color=Color3.fromHex("111A38")
 local socket=Instance.new("Attachment")
 socket.Name="Interaction";socket.Position=V(0,-3.55,-1);socket.Parent=board
 local prompt=Instance.new("ProximityPrompt")
 prompt.Name="FavoriteBonus"
 prompt.ObjectText="Like and favorite";prompt.ActionText="View "..Progression.FavoriteCoins.." coin bonus"
 prompt.RequiresLineOfSight=false;prompt.MaxActivationDistance=10
 prompt.Enabled=false
 prompt.Parent=socket
end

-- ScaleTo moves the sensors but leaves numeric attributes unchanged.
local function measurePads(lobby)
 for _,pad in ipairs(lobby.MatchPads:GetChildren()) do
  local mark=pad.Circle1
  pad:SetAttribute("CircleRadius",mark.Size.X*.5)
  pad:SetAttribute("CircleOffset",math.abs(mark.Position.Z-pad.Position.Z))
 end
end
function Plaza.build(origin,parent)
 local District=require(script.Parent.DistrictLobby)
 if District.ready()then
  return District.build(origin,parent,{group=group,resize=resize,training=training,favoriteBoard=favoriteBoard,measurePads=measurePads,scale=lobbyScale})
 end
 local lobby=group(nil,"Lobby",true)
 local collision=group(lobby,"Collision")
 local art=group(lobby,"Art")
 local base=group(art,"Club")
 local motion=group(lobby,"Ambient")
 local fixtures=group(lobby,"Lights")
 local labels=group(lobby,"Signage")
 for _,row in ipairs(Layout.Objects)do
  local parentFolder
  local motionName=row[7]
  if motionName~=""then
   parentFolder=motion:FindFirstChild(motionName) or group(motion,motionName,true)
  else parentFolder=base:FindFirstChild(row[1])or group(base,row[1])end
  dress(parentFolder,origin,row)
 end
 for _,data in ipairs(Layout.Signs)do surface(labels,origin,data)end
 favoriteBoard(labels,origin)
 for _,row in ipairs(Layout.Collision)do
  local name,size,transform,kind=table.unpack(row)
  local p=part(collision,name,V(table.unpack(size)),CF(table.unpack(transform))+origin,true,true)
  if kind=="Floor"then p:SetAttribute("DropFloor",true)
  elseif kind=="Vault"then p:AddTag("DDTraversal");p:SetAttribute("SlideUnder",false)end
 end
 training(lobby,origin)
 -- Opening the UI is local. Voting, admission and shop transactions stay server-side.
 local showcase=group(lobby,"Showcase")
 for _,row in ipairs(Layout.Anchors) do
  local frame=CF(table.unpack(row[2]))+origin
  part(showcase,row[1],Vector3.one,frame)
 end
 for _,row in ipairs(Layout.Lights) do lighting(fixtures,origin,row) end
 require(script.Parent.HallPanels).build(lobby,origin)
 resize(lobby,origin)
 lobby:SetAttribute("LobbyScale",lobbyScale)
 collision:SetAttribute("RoomScale",lobbyScale)
 measurePads(lobby)
 lobby.Parent=parent
 if RunService:IsRunning() then task.defer(swap,lobby,base,origin)end
 return lobby,collision
end
return Plaza
