-- Studio integration tests using the real avatar and cloned Blender furniture colliders.
local Test = {}
function Test.run(Round, players, check)
 local Probe = require(game.ReplicatedStorage.DontDrop.Traversal)
 local Service = require(game.ServerScriptService.DontDropServer.TraversalService)
 local World = require(game.ServerScriptService.DontDropServer.World)
 local Tags = game:GetService("CollectionService")
 local player = players[1]
 local character, root, humanoid = player.Character, player.Character.HumanoidRootPart, player.Character.Humanoid
 local original, wasAnchored = root.CFrame, root.Anchored
 local standing = humanoid.HipHeight + root.Size.Y * .5
 local phase, endsAt, ready = Round.Phase, Round.EndsAt, Round.Ready
 Round.Phase, Round.Ready = "Lobby", {}
 local fixture
 local function position(point, facing)
  root.CFrame = CFrame.lookAt(point, point + facing)
  root.AssemblyLinearVelocity = Vector3.zero
  humanoid:Move(Vector3.zero, false)
 end
 local ok, err = xpcall(function()
  local tablePart, seat, back
  local collision=(Round.World or World).Collision
  local origin=collision:GetAttribute("ArenaOrigin") or Vector3.zero
  local scale=collision:GetAttribute("RoomScale") or 1
  local function at(x,y,z)
   return origin+Vector3.new(x,y,z)*scale
  end
  for _, part in ipairs(collision:GetChildren()) do
   if part.Name == "Maple rounded desk" and (part.Position - at(-25.72, 3.15, -23)).Magnitude < 1 then tablePart = part end
   if part.Name == "Molded chair seat" and (part.Position - at(-25.72, 1.89, -17)).Magnitude < 1 then seat = part end
   if part.Name == "Chair back" and (part.Position - at(-25.72, 2.94, -16.034)).Magnitude < 1 then back = part end
  end
  check("Desk is proportional to 5.6-stud avatar", tablePart ~= nil and math.abs(tablePart.Position.Y + tablePart.Size.Y / 2 - origin.Y - 3.3285*scale) < .03)
  check("Classroom has separate chair seat and back colliders", seat ~= nil and back ~= nil)
  if not tablePart or not seat or not back then return end
  local mapStart = at(-25.72, 0, -27.9)+Vector3.yAxis*(standing+.04)
  position(mapStart, -Vector3.zAxis)
  check("Nearby real classroom desk offers vault", Probe.find(character, World.Root, "Vault") ~= nil)
  -- Keep the start a fixed 3.8 avatar studs from the enlarged table edge.
  position(at(0, 0, -35.7)+Vector3.new(0,standing+.04,-3.8), Vector3.zAxis)
  check("Real teacher table offers slide", Probe.find(character, World.Root, "Slide") ~= nil)
  position(at(-29.8, 0, -17)+Vector3.yAxis*(standing+.04), -Vector3.xAxis)
  local mapChair = Probe.find(character, World.Root, "Vault",Vector3.xAxis)
  check("Desk and seats share one vault target when facing away", mapChair and #mapChair.Obstacles==1 and mapChair.Obstacle:GetAttribute("VaultTarget"))

  -- Space around these copies isolates front/back/side routes from adjacent desks.
  fixture = Instance.new("Folder")
  fixture.Name = "QA traversal fixture"
  fixture.Parent = World.Root
  local origin = Vector3.new(220, 0, 0)
  local floor = Instance.new("Part")
  floor.Name, floor.Anchored, floor.Size = "QA floor", true, Vector3.new(80, 1, 80)
  floor.Position, floor.Parent = origin + Vector3.new(0, -.5, 0), fixture
  local function copy(source, name, offset)
   local part = source:Clone()
   -- The isolated fixture below has fixed authored offsets. Undo the map
   -- multiplier so neighboring desktops retain the same gap as the source.
   part.Size=source.Size/scale
   part.Name, part.Position, part.Parent = name, origin + offset, fixture
   Tags:AddTag(part, "DDTraversal")
   return part
  end
  local desk = copy(tablePart, "QA desk", Vector3.new(0, 3.15, 0))
  local chairSeat = copy(seat, "QA chair seat", Vector3.new(12, 1.89, 0))
  local chairBack = copy(back, "QA chair back", Vector3.new(12, 2.94, .966))
  local start = origin + Vector3.new(-6, standing + .04, 0)
  root.Anchored = true
  for _, facing in ipairs({Vector3.xAxis, -Vector3.xAxis, Vector3.zAxis, -Vector3.zAxis}) do
   position(start, facing)
   local plan = Probe.find(character, fixture, "Vault")
   check("Desk vault works with facing dot " .. tostring(facing:Dot(Vector3.xAxis)), plan ~= nil and plan.Direction:Dot(Vector3.xAxis) > .99)
  end
  position(start, -Vector3.xAxis)
  check("Slide remains forward-only", Probe.find(character, fixture, "Slide") == nil)
  check("Invalid traversal action is rejected", Probe.find(character, fixture, "Jump") == nil)
  for _, approach in ipairs({
   {Name = "front", Position = Vector3.new(12, standing + .04, -4.8), Facing = -Vector3.zAxis},
   {Name = "back", Position = Vector3.new(12, standing + .04, 4.8), Facing = Vector3.zAxis},
   {Name = "side", Position = Vector3.new(7.5, standing + .04, 0), Facing = Vector3.zAxis},
  }) do
   position(origin + approach.Position, approach.Facing)
   local plan = Probe.find(character, fixture, "Vault")
   check("Chair vault works from " .. approach.Name .. " without facing it", plan ~= nil)
   check("Chair " .. approach.Name .. " vault clears the whole backrest", plan ~= nil and #plan.Obstacles == 2 and plan.Apex - plan.StandingRoot > chairBack.Position.Y + chairBack.Size.Y * .5)
  end
  -- Check actual approach angles, independently of the avatar's facing.
  local function allSides(label, target, width, depth, center)
   for index=0,7 do
    local angle=index*math.pi/4;local outward=Vector3.new(math.cos(angle),0,math.sin(angle))
    local edge=math.min(math.abs(outward.X)>.001 and width*.5/math.abs(outward.X) or math.huge,
     math.abs(outward.Z)>.001 and depth*.5/math.abs(outward.Z) or math.huge)
    position(Vector3.new(center.X,standing+.04,center.Z)+outward*(edge+2.8),outward)
    local plan=Probe.find(character,fixture,"Vault",-outward)
    check(label.." vault from approach "..(index*45).." degrees",plan~=nil and table.find(plan.Obstacles,target)~=nil)
   end
  end
  allSides("Desk",desk,desk.Size.X,desk.Size.Z,desk.Position)
  allSides("Chair",chairSeat,chairSeat.Size.X,chairSeat.Size.Z,chairSeat.Position)
  local wide=copy(tablePart,"QA wide teacher desk",Vector3.new(-18,3.15,0));wide.Size=Vector3.new(8,tablePart.Size.Y,3.4)
  allSides("Wide teacher table",wide,8,3.4,wide.Position);wide:Destroy()
  local paired=copy(tablePart,"QA paired desk",Vector3.new(-5.44,3.15,0))
  for _,outward in ipairs({Vector3.xAxis,-Vector3.xAxis,Vector3.zAxis,-Vector3.zAxis})do
   local center=origin+Vector3.new(-2.72,standing+.04,0)
   local half=math.abs(outward.X)>.5 and 5.24 or 1.47
   position(center+outward*(half+2.3),outward)
   local plan=Probe.find(character,fixture,"Vault",-outward)
   check("Paired desktops vault across "..tostring(outward),plan~=nil and #plan.Obstacles==2)
  end
  paired:Destroy()
  position(start - Vector3.xAxis * 20, Vector3.xAxis)
  check("Distant furniture hides traversal prompts", Probe.find(character, fixture, "Vault") == nil and Probe.find(character, fixture, "Slide") == nil)
  root.Anchored = false
  check("Server rejects distant traversal request", not Service.activate(Round, player, "Vault"))
  root.Anchored = true
  position(start, -Vector3.xAxis)
  local vault = Probe.find(character, fixture, "Vault")
  check("Fixture desk has a clear baseline route", vault ~= nil)
  if not vault then return end
  local blocker = Instance.new("Part")
  blocker.Name, blocker.Size, blocker.Anchored = "QA landing blocker", Vector3.new(4, 8, 4), true
  blocker.Position, blocker.Parent = vault.Finish, fixture
  local blockedPlan=Probe.find(character,fixture,"Vault")
  check("Blocked far landing only permits a supported mantle",not blockedPlan or blockedPlan.LandingOnTop==true)
  local alternate = copy(tablePart, "QA alternate desk", Vector3.new(-6, 3.15, 5))
  local alternatePlan = Probe.find(character, fixture, "Vault")
  check("Blocked far route finds a supported nearby landing",alternatePlan~=nil and (alternatePlan.Obstacle==alternate or alternatePlan.LandingOnTop==true))
  blocker:Destroy()
  local movingPlan = Probe.find(character, fixture, "Vault", Vector3.zAxis)
  check("A safe route along the movement hint is preferred", movingPlan ~= nil and movingPlan.Obstacle == alternate and movingPlan.Direction:Dot(Vector3.zAxis) > .99)
  if movingPlan then
   humanoid:Move(Vector3.zero, false)
   local repeated = Probe.find(character, fixture, "Vault", movingPlan.Direction)
   check("Server uses the same route when MoveDirection differs", repeated ~= nil and repeated.Obstacle == movingPlan.Obstacle and (repeated.Finish - movingPlan.Finish).Magnitude < .01)
  end
  alternate:Destroy()
  root.Anchored = false
  for index, invalid in ipairs({Vector3.new(0/0, 0, 1), Vector3.new(math.huge, 0, 0), Vector3.zero,
   Vector3.yAxis, Vector3.new(1, 1, 0), Vector3.new(100, 0, 0), {X = 1, Y = 0, Z = 0}, "right"}) do
   Service.Cooldowns[player] = 0
   check("Invalid direction hint is rejected " .. index, Probe.find(character, fixture, "Vault", invalid) == nil)
   check("Server rejects invalid direction payload " .. index, not Service.activate(Round, player, "Vault", false, invalid))
  end
  root.Anchored = true
  local ceiling = Instance.new("Part")
  ceiling.Name, ceiling.Size, ceiling.Anchored = "QA low ceiling", Vector3.new(11, .5, 8), true
  ceiling.Position, ceiling.Parent = origin + Vector3.new(-.5, 8.5, 0), fixture
  check("Low ceiling rejects the complete vault route", Probe.find(character, fixture, "Vault") == nil)
  ceiling:Destroy()
  local floorSize, floorPosition = floor.Size, floor.Position
  floor.Size, floor.Position = Vector3.new(6, 1, 20), origin + Vector3.new(-6, -.5, 0)
  local supported=Probe.find(character,fixture,"Vault")
  check("Vault cannot land over unsupported floor",not supported or supported.LandingOnTop==true)
  floor.Size, floor.Position = floorSize, floorPosition

  for _, kind in ipairs({"Vault", "Slide"}) do
   position(start, kind == "Vault" and -Vector3.xAxis or Vector3.xAxis)
   root.Anchored = false
   Service.Cooldowns[player] = 0
   local plan = Probe.find(character, World.Root, kind)
   local accepted = Service.activate(Round, player, kind, false, plan and plan.Direction)
   check(kind .. " server accepts valid route", accepted and plan ~= nil)
   check(kind .. " cannot be spammed", not Service.activate(Round, player, kind))
   if accepted and plan then
    -- Sample the release frame. After another tenth of a second a runner
    -- has already moved several studs beyond the intended touchdown.
    local deadline=workspace:GetServerTimeNow()+plan.Duration+1
    repeat game:GetService("RunService").Heartbeat:Wait()
    until not Service.Active[player] or workspace:GetServerTimeNow()>deadline
    if kind=="Vault" then
     local carried=root.AssemblyLinearVelocity:Dot(plan.Direction)
     check("Vault exits at running speed",humanoid.WalkSpeed>0 and carried>=humanoid.WalkSpeed*.9)
    end
    check(kind .. " reaches clear landing", (Vector3.new(root.Position.X, 0, root.Position.Z) - Vector3.new(plan.Finish.X, 0, plan.Finish.Z)).Magnitude < 2)
    check(kind .. " restores normal movement", not root.Anchored and humanoid.AutoRotate and character:GetAttribute("DDTraversing") == nil)
   end
  end
  -- Keep these references live so test fixtures cannot accidentally become art-only.
  check("Chair and table fixtures stay collidable", desk.CanCollide and chairSeat.CanCollide and chairBack.CanCollide)
 end, debug.traceback)
 if fixture then fixture:Destroy() end
 root.CFrame, root.Anchored, root.AssemblyLinearVelocity = original, wasAnchored, Vector3.zero
 humanoid:Move(Vector3.zero, false)
 local entry = Round.Entries[player]
 if entry then entry.LastPosition = root.Position; entry.LastMoveAt = workspace:GetServerTimeNow(); entry.MoveGrace = workspace:GetServerTimeNow() + 1 end
 Round.EndsAt, Round.Phase, Round.Ready = endsAt, phase, ready
 if not ok then error(err) end
end
return Test
