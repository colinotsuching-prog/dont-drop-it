-- Shared geometric eligibility. The server repeats this query before moving a player.
local C = require(script.Parent.Config)
local CollectionService = game:GetService("CollectionService")
local Traversal = {Reach = 6.5, SlideReach = 4.5, Cooldown = 1.1}
local function heightLimit(kind, scale, part)
 if kind=="Vault" and part and part:GetAttribute("TallFurniture") then return 11.5*scale end
 return (C.AvatarHeight * .80 + .05 + (kind == "Vault" and .65 or 0)) * scale
end
local function params(world)
 local ray = RaycastParams.new()
 ray.FilterType = Enum.RaycastFilterType.Include
 ray.FilterDescendantsInstances = {world}
 ray.RespectCanCollide = true
 local overlap = OverlapParams.new()
 overlap.FilterType = Enum.RaycastFilterType.Include
 overlap.FilterDescendantsInstances = {world}
 overlap.RespectCanCollide = true
 return ray, overlap
end
local function interval(part, position, direction)
 local p = part.CFrame:PointToObjectSpace(position)
 local d = part.CFrame:VectorToObjectSpace(direction)
 -- Project the slanted rail onto its mid-plane along world up. Its
 -- approach/exit distances must not depend on which stair the player is on.
 if part:GetAttribute("Rail") then
  local up=part.CFrame:VectorToObjectSpace(Vector3.yAxis)
  p-=up*(p.Y/up.Y)
  d-=up*(d.Y/up.Y)
 end
 local near, far = -math.huge, math.huge
 for _, axis in ipairs({"X", "Z"}) do
  local half = part.Size[axis] * .5
  if math.abs(d[axis]) < .001 then
   if math.abs(p[axis]) > half then return end
  else
   local a, b = (-half - p[axis]) / d[axis], (half - p[axis]) / d[axis]
   if a > b then a, b = b, a end
   near, far = math.max(near, a), math.min(far, b)
  end
 end
 if near <= far and near >= 0 then return near, far end
end
local function radius(part, axis)
 return math.abs(part.CFrame.RightVector:Dot(axis)) * part.Size.X * .5
  + math.abs(part.CFrame.UpVector:Dot(axis)) * part.Size.Y * .5
  + math.abs(part.CFrame.LookVector:Dot(axis)) * part.Size.Z * .5
end
local function footprintsTouch(a, b)
 -- Adjacent tiers have different safe landing heights. Joining them treats
 -- even the lowest accessible bench as a solid wall up to the top row.
 if a:GetAttribute("SeparateTier") or b:GetAttribute("SeparateTier") then return false end
 local delta = b.Position - a.Position
 local gap = .5 * (a.Parent:GetAttribute("RoomScale") or 1)
 -- Join neighboring physical pieces. Dedicated table-and-seat targets
 -- also span the larger gaps between a desktop and its row of seats.
 for _, direction in ipairs({a.CFrame.RightVector, a.CFrame.LookVector, b.CFrame.RightVector, b.CFrame.LookVector}) do
  local axis = Vector3.new(direction.X, 0, direction.Z)
  if axis.Magnitude > .001 then
   axis = axis.Unit
   if math.abs(delta:Dot(axis)) > radius(a, axis) + radius(b, axis) + gap then return false end
  end
 end
 return true
end
local function groupParts(parts)
 local groups, visited = {}, {}
 for _, seed in ipairs(parts) do
  if visited[seed] then continue end
  local group = {seed}
  visited[seed] = true
  local index = 1
  while index <= #group do
   for _, other in ipairs(parts) do
    if not visited[other] and footprintsTouch(group[index], other) then
     visited[other] = true
     group[#group + 1] = other
    end
   end
   index += 1
  end
  groups[#groups + 1] = group
 end
 return groups
end
local function ease(x)
 x = math.clamp(x, 0, 1)
 return x*x*(3-2*x)
end

-- Time is distance along the floor. Only the height eases, so uphill and
-- downhill motion never borrow speed from the horizontal stride.
function Traversal.timeVault(plan, incomingSpeed, runSpeed, quick)
 local distance=(plan.Finish-plan.Start):Dot(plan.Direction)
 -- A runner pressed against a collider has no forward velocity left.
 -- A standing vault uses their own run speed as a push-off.
 local speed=incomingSpeed>.5 and math.min(incomingSpeed,C.DashSpeed) or runSpeed
 if quick then speed=math.max(speed,runSpeed/.72) end
 plan.Duration=distance/math.max(1,speed)
 plan.Velocity=plan.Direction*(distance/plan.Duration)
end

local function vaultHeight(plan,t)
 local rise,fall=math.max(.001,plan.Lead),math.max(.001,plan.Runout)
 local crest=plan.Apex-.2
 local y=plan.Start.Y+(crest-plan.Start.Y)*ease(t/rise)
  +(plan.Finish.Y-crest)*ease((t-1+fall)/fall)
 -- A rounded crest keeps the hips travelling even on a wide tabletop.
 local arch=4*t*(1-t)
 return y+.2*arch*arch
end

function Traversal.point(plan, alpha)
 alpha = math.clamp(alpha, 0, 1)
 if plan.Kind=="Bounce" then
  return plan.Start:Lerp(plan.Finish,alpha)+Vector3.yAxis*(4*plan.Apex*alpha*(1-alpha)),0
 end
 if plan.Kind == "Slide" then
  local p = plan.Start:Lerp(plan.Finish, alpha)
  local blend = math.min(1, alpha / .18, (1 - alpha) / .18)
  p = Vector3.new(p.X, p.Y - (plan.StandingRoot - plan.LowRoot) * blend, p.Z)
  return p, blend
 end
 local p=plan.Start:Lerp(plan.Finish,alpha)
 return Vector3.new(p.X,vaultHeight(plan,alpha),p.Z),0
end

function Traversal.velocity(plan,alpha)
 if alpha<=0 or alpha>=1 then return plan.Velocity end
 local dt=math.min(.001,alpha,1-alpha)
 local vy=(vaultHeight(plan,alpha+dt)-vaultHeight(plan,alpha-dt))/(2*dt*plan.Duration)
 return plan.Velocity+Vector3.yAxis*vy
end
function Traversal.frame(plan,alpha)
 local p,blend=Traversal.point(plan,alpha)
 local rotation=plan.Facing or CFrame.lookAt(Vector3.zero,plan.Direction)
 return CFrame.new(p)*rotation*CFrame.Angles(plan.Kind=="Slide" and math.rad(75)*blend or 0,0,0)
end
local function bodyBox(plan, position, blend)
 if plan.Kind == "Slide" then
  local size = Vector3.new(1.65, 1.7 + (C.AvatarHeight - 1.85) * (1 - blend), 1.6 + 3.2 * blend)
  return CFrame.lookAt(position + Vector3.new(0, .05, 0), position + Vector3.new(0, .05, 0) + plan.Direction), size
 end
 local center = position + Vector3.new(0, C.AvatarHeight * .5 - plan.StandingRoot + .07, 0)
 -- Keep the body over a single narrow stair when crossing a gym aisle.
 local width=plan.Aisle and 1.7 or 2.1
 return CFrame.lookAt(center, center + plan.Direction), Vector3.new(width, C.AvatarHeight - .15, 1.65)
end
local function clearRoute(plan, ray, overlap)
 if plan.Kind=="Vault" then
  local distance=(plan.Finish-plan.Start):Dot(plan.Direction)
  -- The last fraction of a stud must be clear before the feet cross
  -- the lip. Short approaches use the tucked body for takeoff only.
  local function room(position,direction,narrow)
   local cf,size=bodyBox(plan,position,0)
   if narrow then size=Vector3.new(.7,size.Y,.7) end
   local hit=workspace:Blockcast(cf,size,direction*distance*.47,ray)
   return hit and math.clamp((hit.Distance-.04)/distance,.001,.47) or .47
  end
  local cf,size=bodyBox(plan,plan.Start,0)
  plan.CloseStart=plan.CloseStart or #workspace:GetPartBoundsInBox(cf,size,overlap)>0
  plan.Lead=room(plan.Start,plan.Direction,plan.CloseStart)
  if not plan.CloseStart and plan.Lead*distance<.65 then
   plan.CloseStart=true
   plan.Lead=room(plan.Start,plan.Direction,true)
  end
  plan.Runout=room(plan.Finish,-plan.Direction)
  if not plan.LandingOnTop then
   -- Leave at least one running frame past a floor landing. A narrow
   -- pocket in front of a wall would immediately kill the exit velocity.
   local landing,body=bodyBox(plan,plan.Finish,0)
   if workspace:Blockcast(landing,body,plan.Direction*.6,ray) then return false end
  end
 end
 local previousFrame, previousSize
 -- Check the full standing body at both endpoints and the whole swept volume.
 -- Obstacles are never excluded from clearance, even when they belong to this group.
 -- Sample the actual lip and both sides of the arc even when a very
 -- short approach occupies less than a frame of a long crossing.
 for i = 0, 28 do
  local t=i/28
  if plan.Kind=="Vault" then
   if i<=8 then t=plan.Lead*i/8
   elseif i>=20 then t=1-plan.Runout*(28-i)/8
   else t=plan.Lead+(1-plan.Lead-plan.Runout)*(i-8)/12 end
  end
  local p, blend = Traversal.point(plan,t)
  local cf, size = bodyBox(plan, p, blend)
  local footprint=size
  if plan.CloseStart and i<8 then footprint=Vector3.new(.7,size.Y,.7) end
  for _, hit in ipairs(workspace:GetPartBoundsInBox(cf, footprint, overlap)) do
   if hit.CanCollide then return false end
  end
  if previousFrame then
   local delta = cf.Position - previousFrame.Position
   if delta.Magnitude > .001 then
    -- Use the same tucked footprint for the sweep as the overlap query.
    -- The full torso and head height is checked throughout the rise.
    local sweep=footprint:Min(previousSize)
    if workspace:Blockcast(previousFrame, sweep, delta, ray) then return false end
   end
  end
  previousFrame, previousSize = cf, footprint
 end
 return true
end
local function landingHeight(position, expectedGround, direction, ray, tolerance)
 local right = Vector3.new(-direction.Z, 0, direction.X)
 local height
 -- A central ray alone can allow the avatar to land on the edge of a table or void.
 for _, offset in ipairs({Vector3.zero, right * .75, -right * .75, direction * .55, -direction * .55}) do
  local allowance=tolerance or .55
  local hit = workspace:Raycast(position + offset + Vector3.new(0,3+allowance,0),Vector3.new(0,-7-allowance*2,0),ray)
  if not hit or hit.Normal.Y < .85 or math.abs(hit.Position.Y - expectedGround) > (tolerance or .55) then return end
  if height and math.abs(hit.Position.Y - height) > .3 then return end
  height = height or hit.Position.Y
 end
 return height
end
local function directionHint(value)
 if typeof(value) ~= "Vector3" then return end
 for _, component in ipairs({value.X, value.Y, value.Z}) do
  if component ~= component or math.abs(component) == math.huge then return end
 end
 if math.abs(value.Y) > .05 then return end
 local horizontal = Vector3.new(value.X, 0, value.Z)
 if horizontal.Magnitude < .5 or horizontal.Magnitude > 1.5 then return end
 return horizontal.Unit
end
function Traversal.find(character, world, kind, requestedDirection, allowRunLead)
 if kind ~= "Vault" and kind ~= "Slide" then return end
 local root = character and character:FindFirstChild("HumanoidRootPart")
 local hum = character and character:FindFirstChildOfClass("Humanoid")
 if not root or not hum or hum.Health <= 0 or not world then return end
 local forward = root.CFrame.LookVector
 forward = Vector3.new(forward.X, 0, forward.Z)
 if forward.Magnitude < .5 then
  if kind == "Slide" then return end
  forward = Vector3.zAxis
 else
  forward = forward.Unit
 end
 local ray, overlap = params(world)
 local ground = workspace:Raycast(root.Position, Vector3.new(0, -7, 0), ray)
 if not ground or ground.Normal.Y < .8 then return end
 local standing = root.Position.Y - ground.Position.Y
 if standing > hum.HipHeight + root.Size.Y * .5 + .7 or standing < 1 then return end
 local parts = {}
 for _, part in ipairs(CollectionService:GetTagged("DDTraversal")) do
  if part:IsA("BasePart") and (part.CanCollide or kind=="Vault" and part:GetAttribute("VaultTarget")) and part:IsDescendantOf(world) then
   -- Check the nearest edge, including the ends of long benches and counters.
   local p = part.CFrame:PointToObjectSpace(root.Position)
   local h = part.Size * .5
   if (p - p:Min(h):Max(-h)).Magnitude >= 16 then continue end
   parts[#parts + 1] = part
  end
 end
 local movement = hum.MoveDirection
 movement = Vector3.new(movement.X, 0, movement.Z)
 local preferred
 if requestedDirection ~= nil then
  preferred = directionHint(requestedDirection)
  if not preferred then return end
 else
  preferred = movement.Magnitude > .1 and movement.Unit or nil
 end
 local candidates = {}
 for _, group in ipairs(groupParts(parts)) do
  -- Collision folders carry the same arena scale on the client and server.
  -- Only obstacle limits scale. Avatar clearance and prompt reach stay fixed.
  local scale = group[1].Parent:GetAttribute("RoomScale") or 1
  local top, slideUnder, center = -math.huge, false, Vector3.zero
  for _, part in ipairs(group) do
   top = math.max(top, part.Position.Y + radius(part, Vector3.yAxis))
   slideUnder = slideUnder or part:GetAttribute("SlideUnder") == true
   center += part.Position
  end
  center /= #group
  local rail=group[1]:GetAttribute("Rail")
  local height = top - ground.Position.Y
  if height <= .45 or not rail and height >= heightLimit(kind, scale, group[1]) or (kind == "Slide" and not slideUnder) then continue end
  local directions = {}
  local function addDirection(vector)
   vector = Vector3.new(vector.X, 0, vector.Z)
   if vector.Magnitude < .05 then return end
   vector = vector.Unit
   for _, direction in ipairs(directions) do if vector:Dot(direction) > .995 then return end end
   directions[#directions + 1] = vector
  end
  if kind == "Slide" then
   addDirection(forward)
  else
   -- Vault follows movement when that route crosses furniture. Otherwise it
   -- searches toward nearby furniture, independently of where the avatar faces.
   if preferred then
    addDirection(preferred)
    for _,degrees in {14,-14,29,-29} do
     addDirection(CFrame.Angles(0,math.rad(degrees),0)*preferred)
    end
   end
   addDirection(center - root.Position)
   for _, part in ipairs(group) do
    local localRoot = part.CFrame:PointToObjectSpace(root.Position)
    local closest = part.CFrame:PointToWorldSpace(Vector3.new(
     math.clamp(localRoot.X, -part.Size.X * .5, part.Size.X * .5), 0,
     math.clamp(localRoot.Z, -part.Size.Z * .5, part.Size.Z * .5)))
    addDirection(closest - root.Position)
    addDirection(part.Position - root.Position)
   end
  end
  for _, direction in ipairs(directions) do
   local near, far, target = math.huge, -math.huge, nil
   for _, part in ipairs(group) do
    local partNear,partFar = interval(part, root.Position, direction)
    if partNear and partNear < near then near, target = partNear, part end
    -- Exit on the chosen line, not at the farthest corner of a long counter.
    if partFar then far=math.max(far,partFar) end
   end
   local reach=kind=="Vault" and Traversal.Reach or Traversal.SlideReach
   -- A key press can beat the replicated runner to the server. Only
   -- extend the approach in the direction the server sees them moving.
   -- The entire path is still swept from the server's actual position.
   if allowRunLead and kind=="Vault" and preferred and preferred:Dot(direction)>.99 then
    local speed=math.clamp(root.AssemblyLinearVelocity:Dot(direction),0,hum.WalkSpeed)
    reach+=math.min(7.5,speed*.25)
   end
   if target and near<=reach then
    local crest=top
    if rail then
     local up=target.CFrame.UpVector
     local delta=root.Position+direction*((near+far)*.5)-target.Position
     crest=target.Position.Y+(target.Size.Y*.5-delta.X*up.X-delta.Z*up.Z)/up.Y
     if crest-ground.Position.Y>heightLimit(kind,scale)+.4 or crest<=ground.Position.Y+.35 then continue end
    end
    local dot=preferred and direction:Dot(preferred) or 0
    local priority=dot>.999 and 0 or dot>.95 and 1 or dot>.85 and 2 or 3
    candidates[#candidates+1]={Parts=group,Part=target,Near=near,Far=far,Top=crest,Scale=scale,
     Direction=direction,Priority=priority,Combined=target:GetAttribute("VaultTarget")==true, Rail=rail}
   end
  end
 end
 table.sort(candidates, function(a, b)
  if a.Priority~=b.Priority then return a.Priority<b.Priority end
  if a.Near~=b.Near then return a.Near<b.Near end
  return a.Combined and not b.Combined
 end)
 for _, candidate in ipairs(candidates) do
  local direction = candidate.Direction
  local function tryPlan(point,expected,tolerance,onTop)
   local height=landingHeight(Vector3.new(point.X,expected,point.Z),expected,direction,ray,tolerance)
   -- At the loft edge, clear the rail then let gravity take over. Check
   -- the floor below first so this can never lead off the map.
   if not height and candidate.Rail and not onTop then
    local below=workspace:Raycast(Vector3.new(point.X,expected+.2,point.Z),-Vector3.yAxis*(22*candidate.Scale),ray)
    if below and below.Normal.Y>.85 and below.Position.Y<expected-tolerance then height=expected end
   end
   if not height then return end
   local endpoint=Vector3.new(point.X,height+standing,point.Z)
   local plan={Kind=kind,Obstacle=candidate.Part,Obstacles=candidate.Parts,Direction=direction,
    Start=root.Position,Finish=endpoint,StandingRoot=standing,LowRoot=1.05,LandingOnTop=onTop,
    CloseStart=kind=="Vault" and candidate.Near<1.5,Aisle=candidate.Part.Name=="Aisle rail",
    Apex=math.max(candidate.Top,height)+standing+(candidate.Rail and .82 or .3),Ground=ground.Position.Y,
    Duration=.72,World=world}
   if kind=="Vault" then
    local v=root.AssemblyLinearVelocity
    Traversal.timeVault(plan,Vector2.new(v.X,v.Z).Magnitude,hum.WalkSpeed)
   end
   if clearRoute(plan,ray,overlap)then return plan end
  end
  if candidate.Far-candidate.Near<=C.AvatarHeight*3.25*candidate.Scale then
   local clearances=kind=="Vault" and {4.3,3.2,2.1,1.1} or {4.2}
   if candidate.Rail then
    clearances={1.7,2.4,3.1,4.1,5.2,6.3}
   elseif kind=="Vault" and candidate.Part:GetAttribute("SeparateTier") and not candidate.Combined then
    -- Narrow seats require a landing near the center of a tread.
    clearances={1.63,2.1,1.1,3.49}
   end
   for _,clearance in ipairs(clearances)do
    local plan=tryPlan(root.Position+direction*(candidate.Far+clearance),ground.Position.Y,kind=="Vault"and C.AvatarHeight*.8*candidate.Scale or .55,false)
    if plan then return plan end
   end
  end
  -- Broad counters beside walls need a safe mantle onto their top instead of
  -- an impossible landing behind the wall. The full body/support checks still apply.
  if kind=="Vault" and not candidate.Combined and not candidate.Rail then
   local partNear,partFar=interval(candidate.Part,root.Position,direction)
   local depths={candidate.Near+2.1,partNear and (partNear+partFar)*.5 or candidate.Near+1,candidate.Near+1.05}
   for _,depth in ipairs(depths)do
    local plan=tryPlan(root.Position+direction*depth,candidate.Top,.15,true)
    if plan then return plan end
   end
  end
 end
end

-- The body cast determines the stopping distance. Only the ledge probe is
-- wider, so brushing a wall to one side never shortens an ordinary dash.
function Traversal.dashPlan(character,world,direction,range)
 local root=character and character:FindFirstChild("HumanoidRootPart")
 local hum=character and character:FindFirstChildOfClass("Humanoid")
 direction=directionHint(direction)
 if not direction or not world or not root or not hum or hum.Health<=0 then return nil,0 end
 local ray,overlap=params(world)
 local start=root.Position
 local ground=workspace:Raycast(start,-Vector3.yAxis*7,ray)
 local rest=hum.HipHeight+root.Size.Y*.5
 local standing=ground and start.Y-ground.Position.Y or rest
 local grounded=ground and ground.Normal.Y>=.85 and math.abs(standing-rest)<.7
 local plan={Kind="Vault",Start=start,Direction=direction,StandingRoot=grounded and standing or rest}
 local cf,size=bodyBox(plan,start,0)
 local hit=workspace:Blockcast(cf,size,direction*range,ray)
 local stop=hit and math.max(0,hit.Distance-.12) or range
 if not grounded then return nil,stop end
 hit=hit or workspace:Blockcast(cf,size+Vector3.new(1.6,0,0),direction*range,ray)
 if not hit or not CollectionService:HasTag(hit.Instance,"DDTraversal") then return nil,stop end
 local part=hit.Instance
 local top=part.Position.Y+radius(part,Vector3.yAxis)
 local rise=top-ground.Position.Y
 local scale=part.Parent:GetAttribute("RoomScale") or 1
 if rise<=.45 or rise>=heightLimit("Vault",scale,part) then return nil,stop end
 local right=Vector3.new(-direction.Z,0,direction.X)
 local function mount(aim)
  local near,far=interval(part,start,aim)
  if not near or near>=range then return end
  plan.Direction=aim
  if aim~=direction then
   local facing=bodyBox(plan,start,0)
   local first=workspace:Blockcast(facing,size,aim*range,ray)
   if not first or first.Instance~=part then return end
  end
  local center=(near+far)*.5
  for _,distance in ipairs({math.min(center,near+1.6,range),center,near+1.05}) do
   if distance>range or distance>=far or math.abs(aim:Dot(right))*distance>2.95 then continue end
   local point=start+aim*distance
   local height=landingHeight(Vector3.new(point.X,top,point.Z),top,aim,ray,.15)
   if not height then continue end
   plan.Finish=Vector3.new(point.X,height+standing,point.Z)
   plan.Apex=math.max(height,top)+standing+.3
   plan.Obstacle=part
   plan.LandingOnTop=true
   Traversal.timeVault(plan,math.max(34,Vector2.new(root.AssemblyLinearVelocity.X,root.AssemblyLinearVelocity.Z).Magnitude),hum.WalkSpeed)
   if clearRoute(plan,ray,overlap) then return true end
  end
 end
 if mount(direction) then return plan,stop end
 -- On a glancing approach, ease onto the nearest supported strip of the
 -- same ledge. Direct hits keep their heading and no turn exceeds 25 degrees.
 local depth=math.min(range,hit.Distance+2.5)
 local probe=part.CFrame:PointToObjectSpace(start+direction*depth)
 local half=part.Size*.5
 local inset=Vector3.new(math.max(0,half.X-.95),0,math.max(0,half.Z-.95))
 local inside=part.CFrame:PointToWorldSpace(probe:Min(inset):Max(-inset))
 local lateral=(inside-start):Dot(right)
 if math.abs(lateral)>.05 then
  local aim=(direction*depth+right*math.clamp(lateral,-2.8,2.8)).Unit
  if aim:Dot(direction)>=.9064 and mount(aim) then return plan,stop end
 end
 return nil,stop
end
return Traversal
