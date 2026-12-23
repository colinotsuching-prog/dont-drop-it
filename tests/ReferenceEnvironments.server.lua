-- Run on a Studio server once the lobby is ready. No player or round mutations.
local run = game:GetService("RunService")
assert(run:IsStudio() and run:IsServer() and run:IsRunning(), "Start a Studio server first")
local shared = game.ReplicatedStorage.DontDrop
local server = game.ServerScriptService.DontDropServer
local W = require(server.World)
-- The Studio command environment can have a separate module cache.
if not W.Root then
 W.Root=workspace.DontDropWorld
 W.Lobby=W.Root.Lobby
end
local Art = require(server.ArtService)
local Config = require(shared.Config)
local Physics = require(server.BalloonPhysics)
local Traversal = require(shared.Traversal)
local Lighting = game:GetService("Lighting")
local V = Vector3.new
local up = Vector3.yAxis
local report = {Passed = true, Maps = {}, AllBlender = true}

local function lobby()
 assert(shared:GetAttribute("DDServerReady") and shared:GetAttribute("Phase") == "Lobby"
  and W.Root and W.Lobby.Parent == W.Root, "Run in a ready, idle lobby")
end

-- Simulate the actual match solver with private callbacks. Nothing is replicated to clients.
local function flight(start, velocity, target, floor)
 local result, bounced, outgoing
 local ball = Physics.new(W.Collision, function(hit)
  result = hit and hit.Instance
 end, function(hit, _, after)
  if not bounced then bounced, outgoing = hit.Instance, after end
 end)
 ball:launch(start, velocity)
 for _ = 1, math.ceil(2 / Config.FixedStep) do
  ball:step(Config.FixedStep)
  if not ball.Active or bounced then break end
 end
 if floor then
  assert(result == target and not ball.Active and not bounced, "Balloon missed "..target.Name)
 else
  assert(bounced == target and outgoing:Dot(velocity) < 0 and ball.Active, "No rebound at "..target.Name)
 end
end

-- The shared traversal planner reads only root and humanoid state. A private rig
-- lets us test backwards-facing vaults without moving or freezing live players.
local function vault(rig, targets, ray)
 local root = rig.HumanoidRootPart
 for _, part in ipairs(targets) do
  for _, axis in ipairs({Vector3.zAxis, -Vector3.zAxis, Vector3.xAxis, -Vector3.xAxis}) do
   local away = part.CFrame:VectorToWorldSpace(axis)
   local p = part.Position + away * (math.abs(part.Size:Dot(axis)) / 2 + 2.5)
   local hit = workspace:Raycast(p + 5*up, -12*up, ray)
   if hit and hit.Instance:GetAttribute("DropFloor") then
    local start = hit.Position + 3.04*up
    root.CFrame = CFrame.lookAt(start, start + away)
    local route = Traversal.find(rig, W.Arena, "Vault", -away)
    if route and table.find(route.Obstacles, part) and route.Direction:Dot(-away) > .98 then
     assert(route.Apex > math.max(route.Start.Y, route.Finish.Y), "Invalid vault trajectory")
     return part.Name
    end
   end
  end
 end
 return nil
end

local function validate(name, stats, rig)
 W.loadMap(name)
 assert(W.Arena.Name == name and W.Collision.Parent == W.Arena, "Arena not active")
 local art = assert(W.Arena:FindFirstChild("Art"), "Missing arena art")
 local key = name:gsub(" ", "")
 local scale = (key=="LivingRoom" or key=="Classroom") and 1.188 or 1.08
 assert(math.abs(W.Arena:GetScale()-scale)<.001, "Unexpected room scale")
 stats.Scale=scale
 stats.Meshes, stats.Triangles, stats.Parts = 0, 0, 0
 for _, p in ipairs(art:GetDescendants()) do
  if p:IsA("BasePart") then
   assert(p.Anchored and not p.CanQuery and not p.CanCollide and not p.CanTouch, "Unsafe art "..p.Name)
   stats.Parts += 1
   if p:IsA("MeshPart") then
    assert(p.MeshContent.SourceType ~= Enum.ContentSourceType.None, "Empty mesh "..p.Name)
    stats.Meshes += 1
    stats.Triangles += p:GetAttribute("BlenderTriangles") or 0
   end
  end
 end
 assert(stats.Parts > 0, "Empty art")
 if art:GetAttribute("NativeRoom") then
  stats.Art = "Native fallback"
  report.AllBlender = false
 else
  stats.Art = art:GetAttribute("ReferenceScene") or "Classroom"
  assert(stats.Meshes > 0 and stats.Art == key, "Incorrect art source for "..key)
  if key ~= "Classroom" then assert(stats.Triangles > 1000, "Incomplete Blender import") end
 end
 local coll = W.Collision
 local ray, overlap = RaycastParams.new(), OverlapParams.new()
 for _, params in ipairs({ray, overlap}) do
  params.FilterType = Enum.RaycastFilterType.Include
  params.FilterDescendantsInstances = {coll}
  params.RespectCanCollide = true
 end
 local byName = {}
 local authored = {}
 stats.Vaultable, stats.Colliders = 0, 0
 for _, p in ipairs(coll:GetChildren()) do
  if p:GetAttribute("VaultTarget") then
   assert(not p.CanCollide and not p.CanQuery and p:HasTag("DDTraversal"), "Bad traversal proxy "..p.Name)
   continue
  end
  assert(p.Anchored and p.CanCollide and p.CanQuery and p.Transparency == 1, "Bad collider "..p.Name)
  if not p:GetAttribute("LoftPad") then table.insert(authored,p) end
  byName[p.Name] = byName[p.Name] or {}
  table.insert(byName[p.Name], p)
  stats.Colliders += 1
  if p:HasTag("DDTraversal") then stats.Vaultable += 1 end
 end
 local floor, ceiling = coll.Floor, coll.Ceiling
 stats.Width, stats.Depth=math.round(floor.Size.X*10)/10,math.round(floor.Size.Z*10)/10
 if scale>1 then
  local source = require(shared.CollisionData)[name]
  assert(#source==#authored and math.abs(coll:GetAttribute("RoomScale")-scale)<.001, "Missing scaled collisions")
  for i,def in ipairs(source) do
   local proxy=authored[i]
   assert(proxy.Name==def.name and (proxy.Size - V(table.unpack(def.s))*scale).Magnitude<.002 and
    (proxy.Position - V(table.unpack(def.p))*scale).Magnitude<.002,"Misaligned collision "..def.name)
  end
  local template=Art.ensure(name)
  local originals=template:GetDescendants()
  local visible=art:GetDescendants()
  assert(#originals==#visible,"Geometry count changed")
  for i,part in ipairs(originals) do
   if part:IsA("BasePart") then
    local clone=visible[i]
    assert(part.Name==clone.Name and (clone.Position-part.Position*scale).Magnitude<.002
     and (clone.Size-part.Size*scale).Magnitude<.002,"Incorrect model scale "..part.Name)
   end
  end
  -- The gym floor proxy sits .01 authored studs below its painted lines.
  local expectedTop = key=="Gym" and -.01*scale or 0
  assert(math.abs(floor.Position.Y+floor.Size.Y*.5-expectedTop)<.001,"Ground plane shifted")
 end
 assert(floor:GetAttribute("DropFloor") and not ceiling:GetAttribute("DropFloor"), "Floor/ceiling misclassified")
 local h = ceiling.Position.Y - ceiling.Size.Y / 2
 -- Only full-height panels qualify. Furniture must never mask a missing wall.
 local walls = {}
 for _, p in ipairs(coll:GetChildren()) do
  if p.Size.Y >= h-.1 and p.Position.Y - p.Size.Y/2 <= .1 then table.insert(walls,p) end
 end
 local shell = RaycastParams.new()
 shell.FilterType = Enum.RaycastFilterType.Include
 shell.FilterDescendantsInstances = walls
 for _, axis in ipairs({Vector3.xAxis, -Vector3.xAxis, Vector3.zAxis, -Vector3.zAxis}) do
  local across = axis:Cross(up)
  for _, t in ipairs({-.46,0,.46}) do
   local start = up*h*.72 + across*math.abs(floor.Size:Dot(across))*t
   local wall = workspace:Raycast(start, axis*80, shell)
   assert(wall and math.abs(wall.Distance - math.abs(floor.Size:Dot(axis))*.5)<1.5, "Open wall toward "..tostring(axis))
   if t == 0 and axis == Vector3.xAxis then flight(wall.Position-axis*4,axis*28,wall.Instance,false) end
  end
 end
 for _, sx in ipairs({-.45,0,.45}) do
  for _, sz in ipairs({-.45,0,.45}) do
   local roof = workspace:Raycast(V(floor.Size.X*sx,h-2,floor.Size.Z*sz),up*4,ray)
   assert(roof and roof.Instance == ceiling, "Open ceiling")
  end
 end
 stats.Spawns = #W.SpawnPoints
 assert(stats.Spawns >= Config.MaxPlayers, "Insufficient spawns")
 for size=1,5 do
  local teams=assert(W.teamSpawns(size),"Missing mirror spawns")
  for _,side in ipairs({"A","B"}) do
   assert(#teams[side]==size,"Not enough spawns on side "..side)
   for _,point in ipairs(teams[side]) do
    assert(table.find(W.SpawnPoints,point),"Team uses an unverified spawn")
    assert((point.X-W.Origin.X)*(side=="A" and -1 or 1)>0,"Wrong team side")
   end
  end
 end
 for i, p in ipairs(W.SpawnPoints) do
  local ground = workspace:Raycast(p,-8*up,ray)
  assert(ground and ground.Instance == floor, "Spawn lacks floor "..i)
  assert(#workspace:GetPartBoundsInBox(CFrame.new(p),V(4,6,4),overlap)==0, "Blocked spawn "..i)
  for j=1,i-1 do assert((p-W.SpawnPoints[j]).Magnitude >= 9.99, "Spawn overlap") end
 end
 flight(W.spawnPosition(1, Config.MaxPlayers), -8*up, floor, true)
 stats.Physics = "Wall bounce + floor contact"

 local function tagged(label, count)
  local parts = byName[label] or {}
  assert(#parts >= count, "Missing "..label)
  for _, p in ipairs(parts) do assert(p:HasTag("DDTraversal"), "Untagged "..label) end
  return parts
 end
 local function stairs(x, z, step, count, high)
  local previous = 0
  for i=0,count-1 do
   local point = V(x,high+3,z+i*step)
   local hit = workspace:Raycast(point, -up*(high+5), ray)
   assert(hit and hit.Instance:GetAttribute("DropFloor"), "Unsupported stair "..tostring(point))
   local rise = hit.Position.Y-previous
   assert(rise >= -.02 and rise <= .61*scale, "Unsafe step "..tostring(point).." rise "..rise)
   previous = hit.Position.Y
  end
  assert(math.abs(previous-high)<.1, "Stairs do not reach destination")
 end
 if key=="Gym" then
  tagged("Bleacher bench",48)
  assert(#byName["Basket support"]==2, "Missing basket supports")
  for _, side in ipairs({-1,1}) do
   for _, x in ipairs({-42,-14,14,42}) do stairs(x*scale,side*34.88*scale,side*.93*scale,16,8.66*scale) end
  end
  stats.Aisles = 8
  stats.Vault = vault(rig, tagged("Front guardrail",3), ray)
 elseif key=="LivingRoom" then
  local west,east=0,0
  for _,p in coll:GetChildren() do
   if p:GetAttribute("LoftPad") then
    if p.Position.X<0 then west+=1 else east+=1 end
   end
  end
  assert(west==2 and east==2 and not coll:FindFirstChild("Floor stair 1"), "Missing loft launch pads")
  local deck = coll["Floor mezzanine rear"]
  flight(V(-27,21,-22)*scale,-8*up,deck,true)
  assert(coll["Coffee table"]:GetAttribute("SlideUnder"), "Table slide disabled")
  stats.Mezzanine = true
  stats.Vault = vault(rig, tagged("Coffee table",1), ray) or vault(rig, tagged("Island countertop",1), ray)
 elseif key=="Supermarket" then
  tagged("Checkout counter",3)
  local islands = tagged("Produce island",9)
  for _, p in ipairs(islands) do flight(p.Position+7*up,-12*up,p,false) end
  stats.Islands = #islands
  stats.Vault = vault(rig,islands,ray)
 elseif key=="Classroom" then
  tagged("Molded chair seat",18)
  stats.Vault = vault(rig, tagged("Maple rounded desk",18), ray) or vault(rig, tagged("Teacher desk top",1), ray)
 end
 assert(stats.Vault, "No safe traversal route found")
end

lobby()
local rig = Instance.new("Model")
local root = Instance.new("Part")
root.Name, root.Size, root.Anchored, root.Parent = "HumanoidRootPart",V(2,2,1),true,rig
local hum = Instance.new("Humanoid")
hum.HipHeight, hum.Parent = 2, rig
for _, name in ipairs(Config.MapNames) do
 local stats = {}
 report.Maps[name] = stats
 local ok, problem = pcall(function()
  -- Resolve potentially yielding imports before swapping arena state.
  lobby()
  assert(Art.ensure(name), "Map art unavailable")
  lobby()
  local map, arena, collision, spawns = W.MapName,W.Arena,W.Collision,W.SpawnPoints
  local ambient, brightness, exposure = Lighting.Ambient, Lighting.Brightness, Lighting.ExposureCompensation
  local clock, outdoor = Lighting.ClockTime, Lighting.OutdoorAmbient
  local correction = Lighting:FindFirstChild("DontDropColor")
  local saturation = correction and correction.Saturation
  W.Arena = nil
  local passed, err = pcall(validate, name, stats, rig)
  if W.Arena then W.Arena:Destroy() end
  W.MapName, W.Arena, W.Collision, W.SpawnPoints = map, arena, collision, spawns
  Lighting.Ambient, Lighting.Brightness, Lighting.ExposureCompensation = ambient, brightness, exposure
  Lighting.ClockTime, Lighting.OutdoorAmbient = clock, outdoor
  if correction then correction.Saturation = saturation end
  if not passed then error(err,0) end
 end)
 if not ok then stats.Error = tostring(problem); report.Passed = false end
end
rig:Destroy()
local json = game:GetService("HttpService"):JSONEncode(report)
print("Reference environments",json)
return json
