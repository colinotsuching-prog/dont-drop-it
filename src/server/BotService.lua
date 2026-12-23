-- Local test opponents use the same receiving, charge, camera-aimed hit and traversal rules as humans.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local PathfindingService = game:GetService("PathfindingService")
local CollectionService = game:GetService("CollectionService")
local Shared = game.ReplicatedStorage.DontDrop
local Config = require(Shared.Config)
local Rules = require(Shared.Rules)
local Probe = require(Shared.Traversal)
local Height = require(script.Parent.AvatarHeight)
local World = require(script.Parent.World)
local Traversal = require(script.Parent.TraversalService)
local Bots = {}
-- IDs remain unique across overlapping rounds, even when a slot is reused.
local nextId = -1100
local random = Random.new()
local COLORS = {Color3.fromRGB(71,166,219), Color3.fromRGB(235,168,61), Color3.fromRGB(160,108,210)}
local NAMES = {"Rally", "Bounce", "Volley"}
local function now() return workspace:GetServerTimeNow() end
local function flat(value) return Vector3.new(value.X, 0, value.Z) end
local function root(actor) return actor.Character and actor.Character:FindFirstChild("HumanoidRootPart") end
function Bots.isBot(actor) return type(actor) == "table" and actor.IsBot == true end
function Bots.enabled()
 return RunService:IsStudio() or (Config.TestBots == true and game.GameId == 0)
end
function Bots.shouldFill(participants)
 return Bots.enabled() and #participants == 1 and not Bots.isBot(participants[1])
end
local function clear(squad)
 for _, actor in ipairs(squad.Actors) do
  Traversal.remove(actor)
  actor.Parent = nil
  if actor.Template then actor.Template:Destroy();actor.Template = nil end
  if actor.Brain then actor.Brain.Cancelled = true end
  if actor.Character then actor.Character:Destroy();actor.Character = nil end
 end
 squad.Actors = {};squad.Accumulator = 0
 squad.Collision = nil; squad.Ray = nil; squad.Ground = nil; squad.Overlap = nil
 -- Models from every court are direct children of the shared discovery
 -- folder for the client animation controller. Only destroy our own models.
 if squad.Folder and #squad.Folder:GetChildren() == 0 then squad.Folder:Destroy() end
 squad.Folder = nil
end
local function arm(round, actor, index)
 local model = actor.Character
 local humanoid = model:FindFirstChildOfClass("Humanoid")
 humanoid:SetStateEnabled(Enum.HumanoidStateType.Jumping, false)
 actor.Brain = {Index = index, NextGoal = 0, NextPath = 0, TotalHits = 0, Moves = 0, Vaults = 0, Misses = 0, Started = now()}
 humanoid.Died:Connect(function()
  if actor.Parent and actor.Character == model and round.Phase == "Playing" then round:eliminate(actor, "Bot fell out") end
 end)
end
-- Keep actor IDs stable without yielding to rebuild R15s between serves.
function Bots.reset(round, actor)
 local index = actor.Brain.Index
 actor.Brain.Cancelled = true
 if actor.Character then actor.Character:Destroy() end
 actor.Character = actor.Template:Clone()
 actor.Character.Parent = actor.Parent
 arm(round, actor, index)
end
local function create(squad, round, participants)
 clear(squad)
 if not Bots.shouldFill(participants) then return {} end
 local actors = squad.Actors
 for index = 1, #NAMES do
  local description = Instance.new("HumanoidDescription")
  description.BodyTypeScale = 0;description.ProportionScale = 0
  description.HeightScale = 1;description.WidthScale = 1;description.DepthScale = 1;description.HeadScale = 1
  description.TorsoColor = COLORS[index];description.LeftArmColor = COLORS[index];description.RightArmColor = COLORS[index]
  description.LeftLegColor = Color3.fromRGB(44,53,72);description.RightLegColor = description.LeftLegColor
  description.HeadColor = Color3.fromRGB(233,191,152)
  local ok, model = pcall(function() return Players:CreateHumanoidModelFromDescriptionAsync(description, Enum.HumanoidRigType.R15) end)
  description:Destroy()
  -- Character creation can yield past a cancellation or the next match.
  if actors ~= squad.Actors then
   if ok then model:Destroy() end
   return {}
  end
  if not ok then warn("Test bot creation failed: " .. tostring(model));continue end
  local folder = workspace:FindFirstChild("DontDropBots")
  if not folder then
   folder = Instance.new("Folder");folder.Name = "DontDropBots";folder.Parent = workspace
  end
  squad.Folder = folder
  nextId -= 1
  local actor = {IsBot = true, UserId = nextId, DisplayName = NAMES[index] .. " [BOT]", Character = model, Parent = folder}
  function actor:GetAttribute(name) return self.Character and self.Character:GetAttribute(name) end
  model.Name = "TestBot_" .. squad.Slot .. "_" .. index
  model:SetAttribute("ArenaSlot", squad.Slot)
  if round.World and round.World.SpawnPoints then
   model:PivotTo(CFrame.new(round.World.spawnPosition(#participants + index, #participants + #NAMES)))
  end
  model:SetAttribute("DDBot", true);model:SetAttribute("DDBotId", actor.UserId);model:SetAttribute("DDDisplayName", actor.DisplayName)
  model:SetAttribute("DDSkin", index == 1 and "Azure" or index == 2 and "Sunshine" or "Orchid")
  model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
  model.Parent = folder
  local humanoid = model:FindFirstChildOfClass("Humanoid")
  local part = root(actor)
  if not humanoid or not part or not Height.normalize(model) then model:Destroy();continue end
  humanoid.DisplayName = actor.DisplayName;humanoid.NameDisplayDistance = 60;humanoid.HealthDisplayDistance = 0
  humanoid.WalkSpeed = Config.WalkSpeed;humanoid.UseJumpPower = true;humanoid.JumpPower = 0;humanoid.JumpHeight = 0
  humanoid.AutoJumpEnabled = false;humanoid:SetStateEnabled(Enum.HumanoidStateType.Jumping, false)
  if not humanoid:FindFirstChildOfClass("Animator") then Instance.new("Animator", humanoid) end
  for _, object in ipairs(model:GetDescendants()) do
   if object:IsA("BasePart") then object.CollisionGroup = "DontDropPlayers" end
  end
  part.Anchored = false;part:SetNetworkOwner(nil);part.Anchored = true
  model.Archivable = true
  actor.Template = model:Clone()
  arm(round, actor, index)
  squad.Actors[#squad.Actors + 1] = actor
 end
 return squad.Actors
end
function Bots.eliminated(actor)
 local humanoid = actor.Character and actor.Character:FindFirstChildOfClass("Humanoid")
 if humanoid then humanoid:Move(Vector3.zero, false) end
 Traversal.remove(actor)
 -- Keep its adapter for placements; remove the defeated physical opponent.
 if actor.Character then actor.Character:Destroy();actor.Character = nil end
end
local function stop(squad)
 for _, actor in ipairs(squad.Actors) do
  local humanoid = actor.Character and actor.Character:FindFirstChildOfClass("Humanoid")
  if humanoid then humanoid:Move(Vector3.zero, false) end
 end
end
local function navigationParams(squad, round)
 if not squad.Collision or squad.Collision ~= round.Balloon.Params.FilterDescendantsInstances[1] then
  squad.Collision = round.Balloon.Params.FilterDescendantsInstances[1]
  squad.Ray = RaycastParams.new();squad.Ray.FilterType = Enum.RaycastFilterType.Include
  squad.Ray.FilterDescendantsInstances = {squad.Collision};squad.Ray.RespectCanCollide = true
  squad.Overlap = OverlapParams.new();squad.Overlap.FilterType = Enum.RaycastFilterType.Include
  squad.Overlap.FilterDescendantsInstances = {squad.Collision};squad.Overlap.RespectCanCollide = true
  local floors = {}
  for _, part in ipairs(squad.Collision:GetDescendants()) do
   if part:IsA("BasePart") and part.CanCollide and part:GetAttribute("DropFloor") then floors[#floors + 1] = part end
  end
  squad.Ground = RaycastParams.new();squad.Ground.FilterType = Enum.RaycastFilterType.Include
  squad.Ground.FilterDescendantsInstances = floors;squad.Ground.RespectCanCollide = true
 end
end
local function clearGoal(squad, position, standing, currentY)
 -- Search floors at the bot's current level, never the ceiling above the room.
 -- Geometry clearance below still rejects furniture, walls and unsupported goals.
 local p = Vector3.new(position.X, currentY + 3, position.Z)
 local ground = workspace:Raycast(p, Vector3.new(0, -(standing + 7), 0), squad.Ground)
 if not ground or ground.Normal.Y < .85 or not ground.Instance:GetAttribute("DropFloor") then return end
 p = Vector3.new(p.X, ground.Position.Y + standing, p.Z)
 local center = p + Vector3.new(0, Config.AvatarHeight * .5 - standing + .1, 0)
 for _, hit in ipairs(workspace:GetPartBoundsInBox(CFrame.new(center), Vector3.new(2.2, Config.AvatarHeight - .2, 2.2), squad.Overlap)) do
  if hit.CanCollide then return end
 end
 return p
end
local function nearestGoal(squad, position, standing, currentY)
 for _, offset in ipairs({Vector3.zero, Vector3.new(3,0,0), Vector3.new(-3,0,0), Vector3.new(0,0,3), Vector3.new(0,0,-3),
  Vector3.new(5,0,3), Vector3.new(-5,0,3), Vector3.new(5,0,-3), Vector3.new(-5,0,-3)}) do
  local goal = clearGoal(squad, position + offset, standing, currentY)
  if goal then return goal end
 end
end
local function roamGoal(squad, round, actor, standing)
 local part, brain = root(actor), actor.Brain
 local points = (round.World or World).SpawnPoints or {}
 if #points == 0 then return end
 local start = random:NextInteger(1, #points)
 for offset = 0, #points - 1 do
  local index = (start + offset - 1) % #points + 1
  local point = points[index]
  local distance = flat(point - part.Position).Magnitude
  if distance > 10 and distance < 65 then
   local goal = clearGoal(squad, point, standing, part.Position.Y)
   if goal then brain.RoamChoices = (brain.RoamChoices or 0) + 1;return goal end
  end
 end
end
local function intercept(balloon, position)
 local p, velocity = balloon.Position, balloon.Velocity
 local best = p
 for i = 1, 30 do
  local dt = .1
  velocity = (velocity + Vector3.new(0, -Config.Gravity * dt, 0)) * math.exp(-Config.Drag * dt)
  local movement = velocity * dt
  local hit = movement.Magnitude > .001 and workspace:Spherecast(p, Config.BalloonRadius, movement, balloon.Params)
  if hit then
   if hit.Instance:GetAttribute("DropFloor") and hit.Normal.Y > .65 then break end
   p += movement.Unit * math.max(0, hit.Distance - .03)
   velocity = Rules.reflect(velocity, hit.Normal, Config.Restitution);p += hit.Normal * .06
  else p += movement end
  best = p
  local time = i * dt
  if time > .2 and p.Y < position.Y + 6 and flat(p - position).Magnitude < Config.WalkSpeed * math.max(0, time - .15) + 5 then return p end
 end
 return best
end
local function chooseOpponent(round, actor)
 local opponents = {}
 for _, other in ipairs(round:living()) do if other ~= actor then opponents[#opponents + 1] = other end end
 table.sort(opponents, function(a, b)
  if Bots.isBot(a) ~= Bots.isBot(b) then return not Bots.isBot(a) end
  return a.UserId < b.UserId
 end)
 if #opponents == 0 then return end
 return opponents[random:NextNumber() < .65 and 1 or random:NextInteger(1, #opponents)]
end
local function requestPath(actor, goal, roundId)
 local brain, part = actor.Brain, root(actor)
 if brain.PathBusy or now() < brain.NextPath or not part then return end
 brain.PathBusy = true;brain.NextPath = now() + .8
 local start = part.Position
 task.spawn(function()
  local path = PathfindingService:CreatePath({AgentRadius = 2, AgentHeight = 6, AgentCanJump = false, AgentCanClimb = false, WaypointSpacing = 4})
  local ok = pcall(function() path:ComputeAsync(start, goal) end)
  if not brain.Cancelled and actor.Parent and brain.RoundId == roundId then
   if ok and path.Status == Enum.PathStatus.Success then brain.Path = path:GetWaypoints();brain.Waypoint = 2;brain.PathGoal = goal
   else brain.Path = nil end
   brain.PathBusy = false
  end
  path:Destroy()
 end)
end
local function move(squad, round, actor, goal)
 local brain, part = actor.Brain, root(actor)
 local humanoid = actor.Character:FindFirstChildOfClass("Humanoid")
 local delta = flat(goal - part.Position)
 if delta.Magnitude < 1.1 then humanoid:Move(Vector3.zero, false);return end
 local direction = delta.Unit
 local obstruction = workspace:Blockcast(CFrame.lookAt(part.Position, part.Position + direction), Vector3.new(2.1, 4.8, 1.7), direction * math.min(8, delta.Magnitude), squad.Ray)
 if obstruction then
  if obstruction.Distance < Probe.Reach and CollectionService:HasTag(obstruction.Instance, "DDTraversal") then
   local plan = Probe.find(actor.Character, workspace:FindFirstChild("DontDropWorld"), "Vault", direction)
   if plan and plan.Direction:Dot(direction) > .65 and Traversal.activate(round, actor, "Vault", false, plan.Direction) then
    brain.Vaults += 1;brain.Path = nil;return
   end
  end
  if not brain.PathGoal or flat(brain.PathGoal - goal).Magnitude > 5 or not brain.Path then requestPath(actor, goal, round.RoundId) end
  local waypoints = brain.Path
  if waypoints then
   while waypoints[brain.Waypoint] and flat(waypoints[brain.Waypoint].Position - part.Position).Magnitude < 2.2 do brain.Waypoint += 1 end
   local point = waypoints[brain.Waypoint]
   if point and point.Action ~= Enum.PathWaypointAction.Jump then goal = point.Position else brain.Path = nil end
  else
   local side = Vector3.new(-direction.Z, 0, direction.X) * (brain.Index % 2 == 0 and 1 or -1)
   local clear = not workspace:Blockcast(CFrame.new(part.Position), Vector3.new(2.1,4.8,1.7), side * 3, squad.Ray)
   if clear then goal = part.Position + side * 3 else humanoid:Move(Vector3.zero, false);return end
  end
 else brain.Path = nil end
 humanoid:MoveTo(goal);brain.Moves += 1
end
local function update(squad, round, dt)
 if not round.Training or round.Phase ~= "Playing" or not round.Balloon then return end
 squad.Accumulator += dt
 if squad.Accumulator < .08 then return end
 squad.Accumulator = 0;navigationParams(squad, round)
 local time, balloon = now(), round.Balloon
 for _, actor in ipairs(squad.Actors) do
  if round.Phase ~= "Playing" then return end
  local entry, part = round.Entries[actor], root(actor)
  local humanoid = actor.Character and actor.Character:FindFirstChildOfClass("Humanoid")
  if not entry or not entry.Alive then continue end
  if not part or not humanoid or humanoid.Health <= 0 or not actor.Character.Parent then
   round:eliminate(actor, "Bot left the arena");continue
  end
  local brain = actor.Brain;brain.RoundId = round.RoundId
  if actor.Character:GetAttribute("DDTraversing") or part.Anchored then continue end
  if brain.SwingUntil then
   if time < brain.SwingUntil then continue end
   brain.SwingUntil=nil
   brain.NextGoal=0
   humanoid.AutoRotate=true
  end
  if time >= (brain.ProgressAt or 0) then
   if brain.ProgressPosition and brain.Goal and flat(brain.Goal-part.Position).Magnitude > 3 and flat(part.Position-brain.ProgressPosition).Magnitude < .7 then
    brain.Path = nil;brain.PathGoal = nil;brain.NextPath = 0;brain.NextGoal = 0;brain.Goal = nil
    brain.Reroutes = (brain.Reroutes or 0) + 1
   end
   brain.ProgressAt = time + 1.2;brain.ProgressPosition = part.Position
  end
  local receiving = round.Receiver == actor
  if receiving and brain.Flight ~= balloon.Flight then
   brain.Flight = balloon.Flight;brain.ReactAt = time + random:NextNumber(.12, .25)
   brain.ChargeFor = random:NextNumber(.5, .85);brain.Opponent = chooseOpponent(round, actor)
   brain.Miss = entry.Hits > 0 and random:NextNumber() < .12
   if brain.Miss then brain.Misses += 1 end
   brain.NextGoal = 0
  end
  if receiving and time >= (brain.ReactAt or 0) then
   if not entry.ChargeStart and not brain.Miss then round:beginCharge(actor) end
   local delta = balloon.Position + balloon.Velocity * Config.ContactDelay - (part.Position + Vector3.new(0,1.8,0))
   if entry.ChargeStart and time - entry.ChargeStart >= brain.ChargeFor and delta.Magnitude < Config.HitRange - .6 and delta.Y > -2.5 then
    local look = flat(delta)
    if look.Magnitude > .2 and not workspace:Raycast(part.Position + Vector3.new(0,1.8,0), delta, balloon.Params) then
     -- Follow through with a short step, then resume steering at contact.
     humanoid.AutoRotate = false
     humanoid:Move(look.Unit*.22, false)
     brain.SwingUntil = time + Config.ContactDelay;brain.TotalHits = entry.Hits;brain.Attempts = (brain.Attempts or 0) + 1
     round:release(actor, Rules.shotDirection(look.Unit), balloon.Flight)
     continue
    end
   end
  elseif entry.ChargeStart then
   entry.ChargeStart = nil;round.Remote:FireAllClients("Pose", {UserId = actor.UserId, Action = "ChargeEnd", At = time})
  end
  humanoid.AutoRotate = true
  local reached = brain.Goal and flat(brain.Goal-part.Position).Magnitude < 2
  if time >= brain.NextGoal or (not receiving and reached) then
   brain.NextGoal = time + (receiving and .25 or 5)
   local standing = humanoid.HipHeight + part.Size.Y * .5
   local destination
   if receiving then
    local predicted = intercept(balloon, part.Position)
    local opponent = brain.Opponent and root(brain.Opponent)
    if not opponent then brain.Opponent = chooseOpponent(round, actor);opponent = brain.Opponent and root(brain.Opponent) end
    local shot = opponent and flat(opponent.Position - predicted) or flat((round.Origin or Vector3.zero) - predicted)
    if shot.Magnitude < .1 then shot = Vector3.zAxis end
    destination = predicted - shot.Unit * 4.5
    brain.Goal = nearestGoal(squad, destination, standing, part.Position.Y) or brain.Goal or roamGoal(squad, round, actor, standing)
   else
    brain.Goal = roamGoal(squad, round, actor, standing) or brain.Goal
   end
  end
  if brain.Goal then move(squad, round, actor, brain.Goal) end
 end
end

local function bind(squad, slot)
 squad.Slot = slot
 squad.Actors = {}
 squad.Accumulator = 0
 function squad.create(round, participants) return create(squad, round, participants) end
 function squad.clear() clear(squad) end
 function squad.update(round, dt) update(squad, round, dt) end
 function squad.stop() stop(squad) end
 return squad
end

function Bots.new(slot)
 return bind({
  isBot = Bots.isBot, enabled = Bots.enabled,
  shouldFill = Bots.shouldFill, eliminated = Bots.eliminated,
 }, slot)
end

-- Existing standalone Studio exercises can use the service at the origin.
return bind(Bots, 0)
