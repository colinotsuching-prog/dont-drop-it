local Lighting=game:GetService("Lighting")
local Art=require(script.Parent.ArtService)
local RoomKit=require(script.Parent.RoomKit)
local Boards=require(script.Parent.LobbyBoards)
local Plaza=require(script.Parent.ClubLobby)
local District=require(script.Parent.DistrictLobby)
local Collisions=require(game.ReplicatedStorage.DontDrop.CollisionData)
local Config=require(game.ReplicatedStorage.DontDrop.Config)
local World={LobbyOrigin=Vector3.new(0,0,2000)}
-- All four arenas get 8% more space per axis. Keep the previous classroom
-- and loft adjustment while leaving source packages and the lobby untouched.
local arenaScale=1.08
local baseScale={Classroom=1.1,["Living Room"]=1.1}
local mapLighting=require(game.ReplicatedStorage.DontDrop.ArenaLighting)
local defaultTime=mapLighting.Lobby.ClockTime
local traversalSurfaces={['Maple rounded desk']=true,['Teacher desk top']=true,['Coffee table']=true,['Molded chair seat']=true,['Chair back']=true,['Sofa base']=true,['Sofa back']=true,['Seat cushion']=true,['Sofa rolled arm']=true,['Steel countertop']=true,['Checkout body']=true,['Bleacher row']=true,['Bench seat']=true,['Bench back']=true}
for _,name in ipairs({'Island body','Island countertop','Fixed wall storage'})do traversalSurfaces[name]=true end
local function lobbyPrompts(model,origin,at)
 local stations={
  {"Leaderboard","View leaderboard",Vector3.new(0,4,30.8*model:GetScale())},
 }
 for _,station in ipairs(stations) do
  local anchor=Instance.new("Part");anchor.Name=station[1].."Interaction";anchor.Size=Vector3.one;anchor.Position=at or origin+station[3]
  anchor.Anchored=true;anchor.Transparency=1;anchor.CanCollide=false;anchor.CanTouch=false;anchor.CanQuery=false;anchor.Parent=model
  local prompt=Instance.new("ProximityPrompt");prompt.Name="LobbyPrompt";prompt.ActionText=station[2];prompt.ObjectText="DON'T DROP!"
  prompt:SetAttribute("DontDropPanel",station[1]);prompt.KeyboardKeyCode=Enum.KeyCode.E;prompt.GamepadKeyCode=Enum.KeyCode.ButtonL1
  prompt.MaxActivationDistance=10;prompt.RequiresLineOfSight=false;prompt.HoldDuration=0;prompt.Parent=anchor
 end
end
local function part(parent,name,size,cf,color,transparency)
 local p=Instance.new("Part");p.Name=name;p.Size=size;p.CFrame=cf;p.Anchored=true;p.Color=color;p.Transparency=transparency or 0;p.TopSurface=Enum.SurfaceType.Smooth;p.BottomSurface=Enum.SurfaceType.Smooth;p.Parent=parent;return p
end
function World.build(name,origin,parent,boundsScale)
 if name=="Lobby" then return Plaza.build(origin,parent) end
 local template=Art.ensure(name)
 local container=Instance.new("Model");container.Name=name
 local collision=Instance.new("Folder");collision.Name="Collision";collision.Parent=container
 collision:SetAttribute("ArenaOrigin",origin)
 if template then
  local art=template:Clone();art.Name="Art";art.Parent=container
  for _,p in ipairs(art:GetDescendants()) do if p:IsA("BasePart") then p.CFrame+=origin;p.Anchored=true;p.CanCollide=false;p.CanTouch=false;p.CanQuery=false end end
 end
 for _,d in ipairs(Collisions[name] or {}) do
  local rotation=d.rotation and CFrame.Angles(table.unpack(d.rotation)) or CFrame.Angles(0,d.yaw or 0,0)
  local p=part(collision,d.name,Vector3.new(table.unpack(d.s)),CFrame.new(Vector3.new(table.unpack(d.p))+origin)*rotation,d.floor and Color3.fromRGB(207,156,97) or Color3.fromRGB(221,205,175),template and 1 or 0)
  p:SetAttribute("DropFloor",d.floor);p:SetAttribute("Restitution",d.name:find("chair") and .66 or .78)
  if d.name=="Bleacher bench" or d.name=="Front guardrail" then p:SetAttribute("SeparateTier",true) end
  if d.traverse or traversalSurfaces[d.name] then
   game:GetService("CollectionService"):AddTag(p,"DDTraversal")
   p:SetAttribute("SlideUnder",d.slide or d.name=="Maple rounded desk" or d.name=="Teacher desk top" or d.name=="Coffee table")
  end
 end
 if name=="Living Room" then require(script.Parent.Loft).addCollision(collision,origin) end
 require(script.Parent.VaultTargets)(name,collision,origin)
 -- Match local lights to visible fixtures; broad mid-air fill erased furniture shadows.
 local function lightAnchor(label,position,size)
  local anchor=part(container,label,size,CFrame.new(position+origin),Color3.new(1,1,1),1)
  anchor.CanCollide=false;anchor.CanTouch=false;anchor.CanQuery=false;anchor.CastShadow=false
  return anchor
 end
 -- Short-range wall lights accent the sconces without lighting through floors.
 local function sconce(x,y,z,r)
  local a=lightAnchor("Warm practical",Vector3.new(x,y,z),Vector3.new(.5,.1,.5))
  local glow=Instance.new("PointLight")
  glow.Color=Color3.fromRGB(255,182,111);glow.Brightness=1.12
  glow.Range=r;glow.Shadows=false;glow.Parent=a
 end
 if RoomKit.is(template) then
  RoomKit.light(name,origin,container)
 elseif name=="Classroom" then
  for _,x in ipairs({-24,0,24})do for _,z in ipairs({-28,-4,20})do
   local anchor=lightAnchor("Classroom fluorescent light",Vector3.new(x,17.38,z),Vector3.new(8,.05,3.7))
   local light=Instance.new("SurfaceLight");light.Face=Enum.NormalId.Bottom;light.Angle=125;light.Range=28;light.Brightness=.43;light.Color=mapLighting[name].Fixture;light.Shadows=true;light.Parent=anchor
  end end
  for _,z in ipairs({-20,20})do
   local anchor=lightAnchor("Classroom window daylight",Vector3.new(35.1,10.6,z),Vector3.new(.05,9,18))
   local light=Instance.new("SurfaceLight");light.Face=Enum.NormalId.Left;light.Angle=108;light.Range=52;light.Brightness=.89;light.Color=Color3.fromRGB(255,248,234);light.Shadows=true;light.Parent=anchor
  end
 elseif name=="Supermarket" then
  for _,x in ipairs({-32,-16,0,16,32}) do sconce(x,15.23,-40.4,8) end
  for _,x in ipairs({-29,-10,10,29})do for _,z in ipairs({-32,-12,8,28})do
   local anchor=lightAnchor("Produce track spotlight",Vector3.new(x,18.45,z),Vector3.new(.5,.05,.5))
   local light=Instance.new("SurfaceLight");light.Face=Enum.NormalId.Bottom;light.Angle=105;light.Range=28;light.Brightness=.7;light.Color=mapLighting[name].Fixture;light.Shadows=true;light.Parent=anchor
  end end
  for _,z in ipairs({-24,0,24})do
   local anchor=lightAnchor("Market window daylight",Vector3.new(-43.2,15.5,z),Vector3.new(.05,4,19))
   local light=Instance.new("SurfaceLight");light.Face=Enum.NormalId.Right;light.Angle=110;light.Range=55;light.Brightness=.8;light.Color=Color3.fromRGB(247,250,239);light.Shadows=true;light.Parent=anchor
  end
 elseif name=="Gym" then
  for _,s in ipairs({-1,1})do
   for _,x in ipairs({-34,-17,0,17,34}) do sconce(x,23.6,s*47.9,9) end
   for _,z in ipairs({-20,0,20}) do sconce(s*54.1,15.95,z,8) end
  end
  for _,x in ipairs({-45,0,45})do for _,z in ipairs({-29,-10,10,29})do
   local anchor=lightAnchor("Gym high bay light",Vector3.new(x,27.15,z),Vector3.new(3.9,.05,3.5))
   local light=Instance.new("SurfaceLight");light.Face=Enum.NormalId.Bottom;light.Angle=115;light.Range=48;light.Brightness=1.1;light.Color=mapLighting[name].Fixture;light.Shadows=true;light.Parent=anchor
  end end
  for _,side in ipairs({-1,1})do
   local anchor=lightAnchor("Gym clerestory daylight",Vector3.new(side*54,23.5,0),Vector3.new(.05,6,90))
   local light=Instance.new("SurfaceLight");light.Face=side<0 and Enum.NormalId.Right or Enum.NormalId.Left;light.Angle=115;light.Range=60;light.Brightness=.9;light.Color=Color3.fromRGB(239,247,255);light.Shadows=true;light.Parent=anchor
  end
 elseif name=="Living Room" then
  for _,x in ipairs({11.8,28.1}) do sconce(x,6.11,-17.15,7.5) end
  for _,x in ipairs({-31,30}) do sconce(x,23.5,-31.88,9) end
  sconce(-4,7.6,-30.15,7.5)
  -- Reconstructed loft fixtures: low kitchen soffit, high living ceiling and west glazing.
  for _,x in ipairs({-13,3,19}) do for _,z in ipairs({-19,-26}) do
   local anchor=lightAnchor("Kitchen recessed downlight",Vector3.new(x,14.35,z),Vector3.new(.6,.05,.6))
   local light=Instance.new("SurfaceLight");light.Face=Enum.NormalId.Bottom;light.Angle=110;light.Range=21;light.Brightness=.55;light.Color=mapLighting[name].Fixture;light.Shadows=true;light.Parent=anchor
  end end
  for _,x in ipairs({-14,4,22}) do for _,z in ipairs({-2,19}) do
   local anchor=lightAnchor("Loft ceiling downlight",Vector3.new(x,27.8,z),Vector3.new(1,.05,1))
   local light=Instance.new("SurfaceLight");light.Face=Enum.NormalId.Bottom;light.Angle=120;light.Range=40;light.Brightness=.85;light.Color=mapLighting[name].Fixture;light.Shadows=true;light.Parent=anchor
  end end
  for _,z in ipairs({-14,14}) do
   local anchor=lightAnchor("Loft window daylight",Vector3.new(-34.6,13.5,z),Vector3.new(.05,18,17))
   local light=Instance.new("SurfaceLight");light.Face=Enum.NormalId.Right;light.Angle=110;light.Range=60;light.Brightness=1.1;light.Color=Color3.fromRGB(255,249,236);light.Shadows=true;light.Parent=anchor
  end
 end
 local energy=mapLighting[name] and mapLighting[name].Energy
 if energy then
  for _,anchor in ipairs(container:GetChildren())do
   if anchor:IsA("BasePart")then
    local fixture=anchor:FindFirstChildOfClass("SurfaceLight")
    if fixture then fixture.Brightness*=energy end
   end
  end
 end
 -- Scale the complete clone at floor level. The preview template stays at
 -- authoring scale, and repeated rounds never compound the room scaling.
 local scale=(baseScale[name] or 1)*arenaScale*(boundsScale or 1)
 container.WorldPivot=CFrame.new(origin)
 container:ScaleTo(scale)
 RoomKit.scaleLights(container,scale)
 collision:SetAttribute("RoomScale",scale)
 container.Parent=parent;return container,collision
end
function World.init()
 local existing=workspace:FindFirstChild("DontDropWorld");if existing then existing:Destroy() end
 World.Root=Instance.new("Folder");World.Root.Name="DontDropWorld";World.Root.Parent=workspace
 local shared=game.ReplicatedStorage.DontDrop
 shared:SetAttribute("DDServerProgress",.22)
 World.Lobby=World.build("Lobby",World.LobbyOrigin,World.Root)
 World.Lobby.ModelStreamingMode=Enum.ModelStreamingMode.Persistent
 local places=District.places(World.Lobby,World.LobbyOrigin)
 World.Places=places
 lobbyPrompts(World.Lobby,World.LobbyOrigin,places and places.Leaderboard)
 require(script.Parent.AbilityStation).build(World.Lobby,World.LobbyOrigin,places and places.Fountain)
 Boards.init(World.Lobby,World.LobbyOrigin,places and places.Displays)
 shared:SetAttribute("DDServerProgress",.72)
 require(script.Parent.BalloonVendor).create(World.Lobby,World.LobbyOrigin,places and places.Vendor)
 local spawn=Instance.new("SpawnLocation");spawn.Name="LobbySpawn";spawn.Size=Vector3.new(7,.3,7)
 spawn.Position=World.LobbyOrigin+Vector3.new(0,1,14*World.Lobby:GetScale())
 spawn.Transparency=1;spawn.Anchored=true;spawn.CanCollide=false;spawn.CanQuery=false;spawn.Neutral=true;spawn.Duration=0;spawn.Parent=World.Lobby
 World.Spawn=spawn
 -- Keep players in the lobby while a chosen arena is prepared on demand.
 World.MapName="Classroom"
 -- LightingStyle/PrioritizeLightingQuality are authored in the place (plugin-only writes).
 Lighting.GlobalShadows=true
 -- Warm indirect fill under the club ceiling.
 Lighting.Brightness=mapLighting.Lobby.Brightness;Lighting.ClockTime=defaultTime;Lighting.GeographicLatitude=23;Lighting.ShadowSoftness=.76
 Lighting.Ambient=mapLighting.Lobby.Ambient;Lighting.OutdoorAmbient=mapLighting.Lobby.Outdoor
 Lighting.EnvironmentDiffuseScale=.31;Lighting.EnvironmentSpecularScale=.17;Lighting.ExposureCompensation=mapLighting.Lobby.Exposure
 for _,name in ipairs({"DontDropColor","DontDropBloom","DontDropRays","DontDropDepthOfField"}) do local old=Lighting:FindFirstChild(name);if old then old:Destroy() end end
 local color=Instance.new("ColorCorrectionEffect");color.Name="DontDropColor";color.Saturation=mapLighting.Lobby.Saturation;color.Contrast=.018;color.TintColor=Color3.new(1,1,1);color.Parent=Lighting
 local bloom=Instance.new("BloomEffect");bloom.Name="DontDropBloom";bloom.Intensity=.009;bloom.Size=18;bloom.Threshold=1.5;bloom.Parent=Lighting
 local rays=Instance.new("SunRaysEffect");rays.Name="DontDropRays";rays.Intensity=.003;rays.Spread=.75;rays.Parent=Lighting
 local air=Lighting:FindFirstChild("DontDropAir") or Instance.new("Atmosphere");air.Name="DontDropAir";air.Density=.11;air.Offset=.1;air.Color=Color3.fromRGB(220,239,255);air.Decay=Color3.fromRGB(165,182,208);air.Glare=.08;air.Haze=.12;air.Parent=Lighting
end
-- FFA has no team slots. Sample the scaled floor at avatar-sized intervals,
-- tightening spacing only when the full roster won't fit the wider grid.
local function freeForAllSpawns(arena,clear)
 local floor=arena.Collision.Floor
 local count=arena.RosterCount
 local candidates={}
 for _,step in ipairs({10,7,5,4,3,2.5,2}) do
  table.clear(candidates)
  local cols=math.floor((floor.Size.X/2-4)/step)
  local rows=math.floor((floor.Size.Z/2-4)/step)
  if (2*cols+1)*(2*rows+1)>=count then
   for z=-rows,rows do for x=-cols,cols do
    local p=arena.Origin+Vector3.new(x*step,4,z*step)
    if clear(p) then table.insert(candidates,p) end
   end end
   if #candidates>=count then break end
  end
 end
 assert(#candidates>=count,"Insufficient clear FFA spawns in "..arena.MapName)
 -- Start small groups around midcourt. Distribute larger groups across
 -- the floor in a spiral, snapping each target to an unused clear spot.
 local points={}
 local radius=math.min(floor.Size.X,floor.Size.Z)
 for i=1,count do
  local angle=count<=12 and (i-1)*2*math.pi/count or i*2.39996323
  local r=radius*(count<=12 and .22 or .44*math.sqrt(i/count))
  local target=arena.Origin+Vector3.new(math.cos(angle)*r,4,math.sin(angle)*r)
  local best,nearest=math.huge,nil
  for j,p in ipairs(candidates) do
   local distance=(p-target).Magnitude
   if distance<best then best,nearest=distance,j end
  end
  points[i]=table.remove(candidates,nearest)
 end
 return points
end
-- Build spawn coordinates in world space. All placement and mirror scoring
-- is relative to this court, including when another copy shares its map.
local function spawnPoints(arena)
 local name=arena.MapName
 local params=OverlapParams.new();params.FilterType=Enum.RaycastFilterType.Include;params.FilterDescendantsInstances={arena.Collision}
 local points={}
 local ground=RaycastParams.new();ground.FilterType=Enum.RaycastFilterType.Include;ground.FilterDescendantsInstances={arena.Collision}
 local function clear(p)
  local floor=workspace:Raycast(p,Vector3.new(0,-8,0),ground)
  if not floor or not floor.Instance:GetAttribute("DropFloor") or math.abs(floor.Position.Y-arena.Origin.Y)>.25 then return false end
  for _,hit in ipairs(workspace:GetPartBoundsInBox(CFrame.new(p),Vector3.new(4,6,4),params)) do if hit.CanCollide then return false end end
  return true
 end
 if arena.Mode=="FFA" then return freeForAllSpawns(arena,clear) end
 local scale=arena.Arena:GetScale()
 local function spawnAt(x,z)
  return arena.Origin+Vector3.new(x*scale,4,z*scale)
 end
 for _,p in ipairs({spawnAt(0,24),spawnAt(0,-18),spawnAt(-17,5),spawnAt(17,5)}) do if clear(p) then table.insert(points,p) end end
 local extentX,extentZ,step=48,32,16
 if name=="Living Room" then extentX,extentZ,step=30,30,10 end
 if name=="Classroom" then extentX,extentZ,step=28,34,10 end
 if name=="Supermarket" then extentX,extentZ,step=35,35,10 end
 for z=-extentZ,extentZ,step do for x=-extentX,extentX,step do
  local p=spawnAt(x,z);local near=false;for _,old in ipairs(points) do if (old-p).Magnitude<10 then near=true;break end end
  if not near and clear(p) then table.insert(points,p) end
 end end
 assert(#points>=Config.MaxPlayers,"Insufficient unobstructed spawn positions: "..name)
 return points
end
-- Keep the validated spawn list intact for regular matches and find nearby
-- mirror pairs around midcourt for team matches.
local function teamSpawns(arena,size)
 local candidates={A={},B={}}
 for _,point in ipairs(arena.SpawnPoints) do
  if point.X<arena.Origin.X then table.insert(candidates.A,point)
  elseif point.X>arena.Origin.X then table.insert(candidates.B,point) end
 end
 if #candidates.A<size or #candidates.B<size then return nil end
 local result={A={},B={}}
 local scale=arena.Arena:GetScale()
 for seat=1,size do
  local z=(seat-(size+1)/2)*14*scale
  local best,left,right=math.huge,nil,nil
  for i,leftPoint in ipairs(candidates.A) do
   local a=leftPoint-arena.Origin
   for j,rightPoint in ipairs(candidates.B) do
    local b=rightPoint-arena.Origin
    local score=(a.X+16*scale)^2+(b.X-16*scale)^2+(a.Z-z)^2+(b.Z-z)^2
       +(a.X+b.X)^2+(a.Z-b.Z)^2
    if score<best then best,left,right=score,i,j end
   end
  end
  result.A[seat]=table.remove(candidates.A,left)
  result.B[seat]=table.remove(candidates.B,right)
 end
 return result
end
local function bindArena(arena,slot)
 -- Each slot is well outside the bounds of its neighbors, at the same floor
 -- altitude. Recycle slots once play and spectating have both ended.
 arena.Origin=Vector3.new(slot and (slot-1)*384 or 0,0,0)
 arena.Slot=slot
 local modeScale=arena.BoundsScale or 1
 local generation=0
 function arena.destroy()
  generation+=1
  if arena.Arena then arena.Arena:Destroy() end
  arena.Arena=nil;arena.Collision=nil;arena.SpawnPoints=nil;arena.MapName=nil
 end
 function arena.loadMap(name)
  assert(table.find(Config.MapNames,name),"Map is not in the active rotation: "..tostring(name))
  arena.destroy()
  local request=generation
  local root=World.Root
  -- Art.ensure can yield. Keep this clone out of Workspace if the roster
  -- disappears or the slot is reused while its shared template is building.
  -- Scale the entire duel Gym, including its spawns and safety bounds.
  -- Base this on the queued mode so two remaining FFA players keep their court.
  local boundsScale=arena.Mode==1 and name=="Gym" and .8 or modeScale
  local model,collision=World.build(name,arena.Origin,nil,boundsScale)
  if request~=generation or root~=World.Root or not root or not root.Parent then
   model:Destroy()
   return false
  end
  if slot then
   model.Name="Arena_"..slot
   model:SetAttribute("ArenaSlot",slot)
   model:SetAttribute("MapName",name)
   model:SetAttribute("ArenaOrigin",arena.Origin)
   model.ModelStreamingMode=Enum.ModelStreamingMode.Atomic
  end
  arena.BoundsScale=boundsScale
  arena.MapName=name;arena.Arena=model;arena.Collision=collision
  model.Parent=root
  local ok,points=pcall(spawnPoints,arena)
  if not ok then arena.destroy();error(points,0) end
  arena.SpawnPoints=points
  return true
 end
 function arena.spawnPosition(index,count)
  local points=arena.SpawnPoints
  if arena.Mode=="FFA" then return assert(points[index],"FFA spawn missing") end
  return points[(index-1)%#points+1]
 end
 function arena.teamSpawns(size)
  return teamSpawns(arena,size)
 end
 return arena
end
function World.newArena(slot,mode,rosterCount)
 assert(type(slot)=="number" and slot>=1 and slot%1==0,"Expected a positive arena slot")
 local boundsScale=mode=="FFA" and 1.2 or mode==3 and 1.12 or 1
 return bindArena({Mode=mode,BoundsScale=boundsScale,RosterCount=rosterCount or game:GetService("Players").MaxPlayers},slot)
end
-- Studio map and traversal fixtures retain their original origin-based API.
bindArena(World,nil)

function World.toLobby(player)
 local c=player.Character;local root=c and c:FindFirstChild("HumanoidRootPart");local hum=c and c:FindFirstChildOfClass("Humanoid")
 if root then root.Anchored=false;root.AssemblyLinearVelocity=Vector3.zero;c:PivotTo(CFrame.new(World.Spawn.Position+Vector3.new(math.random(-6,6),3,0))) end
 if hum then hum.WalkSpeed=Config.WalkSpeed;hum.JumpPower=0;hum.JumpHeight=0;hum.AutoJumpEnabled=false;hum.UseJumpPower=true;hum:SetStateEnabled(Enum.HumanoidStateType.Jumping,false) end
end
return World
