-- Pose layers are applied after Animator and restored before the next evaluation.
-- All movement and hit decisions remain server-owned.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Shared = game.ReplicatedStorage.DontDrop
local Court = require(script.Parent.CourtMotion)
local VaultMotion = require(Shared.VaultMotionData)
local Config = require(Shared.Config)
local UniversalRun=require(script.Parent.UniversalRun)
local UniversalIdle=require(script.Parent.UniversalIdle)
local ReachMorph=require(script.Parent.ReachMorph)
local TraversalMotion=require(script.Parent.TraversalMotion)
local Animation = {Rigs = {}, Actions = {}, Charges = {}, Connections = {}}
local IDENTITY = CFrame.identity
local RAD = math.rad

local vaultSampler=require(script.Parent.VaultPoseSampler).new(VaultMotion)

local HIT_POWER = {Tap=.15, WeakHit=.15, MediumHit=.5, StrongHit=.8, MaximumHit=1, PowerHit=1, MidairHit=.6}
local GESTURES = {
 SuperHit="Focus", LongArms="Cast", Curveball="Sweep", QuickDash="Dash", BalloonFreeze="Cast",
 Teleport="Dash", GravityFlip="Lift", WallBounce="Ability", BalloonSplit="Cast",
 TimeStop="Gather", BlackHole="Gather", Portal="Sweep", ChaosHit="Focus", Overcharge="Focus",
 DoubleJump="Vault", Dive="Jump", Elimination="Defeat", Miss="Stumble",
}
local DURATIONS = {Vault=.66,Slide=.72}
local CONTACT = Config.ContactDelay or .13
local FULL_BODY = {Dash=true,Jump=true,Stumble=true,Landing=true,Walk=true,Run=true,Sprint=true}
local R6_BONES = {Torso = "UpperTorso", ["Right Arm"] = "RightUpperArm", ["Left Arm"] = "LeftUpperArm",
 ["Right Leg"] = "RightUpperLeg", ["Left Leg"] = "LeftUpperLeg"}
local UPPER_WEIGHTS = {LowerTorso = .35, UpperTorso = .85, Head = .65,
 RightUpperArm = 1, RightLowerArm = 1, RightHand = .85,
 LeftUpperArm = 1, LeftLowerArm = 1, LeftHand = .85}
local FULL_WEIGHTS = {LowerTorso = .8, UpperTorso = 1, Head = .8,
 RightUpperArm = 1, RightLowerArm = 1, RightHand = .8, LeftUpperArm = 1, LeftLowerArm = 1, LeftHand = .8,
 RightUpperLeg = 1, RightLowerLeg = 1, RightFoot = .8, LeftUpperLeg = 1, LeftLowerLeg = 1, LeftFoot = .8}
local VAULT_WEIGHTS = {}
for _, bone in ipairs(VaultMotion.Bones) do VAULT_WEIGHTS[bone] = 1 end
local function rotation(x, y, z)
 return CFrame.Angles(RAD(x or 0), RAD(y or 0), RAD(z or 0))
end
local function smooth(value)
 value = math.clamp(value, 0, 1)
 return value * value * (3 - 2 * value)
end
local function approach(rate, dt)
 return 1 - math.exp(-rate * math.clamp(dt, 0, .1))
end
local function traversalPose(action, elapsed, rightLead, r6)
 local kind = action.Name
 local phase = math.clamp(elapsed / action.Duration, 0, 1)
 if kind == "Vault" then return vaultSampler:running(phase,rightLead,r6) end
 local tuck = smooth(math.min(phase / .22, (1 - phase) / .24))
 if kind == "Slide" then
  -- The server already reclines the root; do not recline the torso a second time.
  return {
   LowerTorso = IDENTITY, UpperTorso = rotation(-12 * tuck, 0, 0), Head = rotation(-24 * tuck, 0, 0),
   RightUpperArm = rotation(12, -8, -10), LeftUpperArm = rotation(12, 8, 10),
   RightLowerArm = rotation(62), LeftLowerArm = rotation(62), RightHand = IDENTITY, LeftHand = IDENTITY,
   RightUpperLeg = rotation(10 * tuck, 0, -3), LeftUpperLeg = rotation(15 * tuck, 0, 3),
   RightLowerLeg = rotation(-18 * tuck), LeftLowerLeg = rotation(-25 * tuck),
   RightFoot = rotation(8 * tuck), LeftFoot = rotation(8 * tuck),
  }
 end
 return {}
end
local function actionPose(action,elapsed,rightLead,r6)
 local name=action.Name
 if name=="Charge" then
  return Court.sample("Charge",elapsed*Court.Clips.Charge.Duration/Config.ChargeTime),UPPER_WEIGHTS
 elseif name=="Hit" then
  return Court.strike(action.Power,elapsed,CONTACT),UPPER_WEIGHTS
 elseif name=="Vault" or name=="Slide" then
  return traversalPose(action,elapsed,rightLead,r6),name=="Vault" and VAULT_WEIGHTS or FULL_WEIGHTS
 end
 return Court.sample(name,elapsed),FULL_BODY[name] and FULL_WEIGHTS or UPPER_WEIGHTS
end

-- This is used only while the avatar's animation package is unavailable/loading.
-- It prevents an unanimated R6, streamed rig, or unavailable package from freezing.
local function fallbackPose(rig, humanoid, root, dt)
 local velocity = root.AssemblyLinearVelocity
 local speed = Vector3.new(velocity.X, 0, velocity.Z).Magnitude
 if humanoid.FloorMaterial == Enum.Material.Air then
  return {RightUpperArm = rotation(18, 0, -12), LeftUpperArm = rotation(18, 0, 12),
   RightLowerArm = rotation(20), LeftLowerArm = rotation(20),
   RightUpperLeg = rotation(12), LeftUpperLeg = rotation(6), RightLowerLeg = rotation(-18), LeftLowerLeg = rotation(-10)}
 end
 local amount = math.clamp(speed / 14, 0, 1)
 local swing = math.sin(rig.Stride)
 local counter = -swing
 local breath = math.sin(rig.Time * 2.4) * .6
 return {UpperTorso = rotation(-3 * amount + breath, 2 * swing * amount, 0), Head = rotation(2 * amount),
  RightUpperArm = rotation(-swing * 25 * amount, 0, -3), LeftUpperArm = rotation(-counter * 25 * amount, 0, 3),
  RightLowerArm = rotation(8 + math.max(swing, 0) * 15 * amount), LeftLowerArm = rotation(8 + math.max(counter, 0) * 15 * amount),
  RightUpperLeg = rotation(swing * 32 * amount), LeftUpperLeg = rotation(counter * 32 * amount),
  RightLowerLeg = rotation(-math.max(-swing, 0) * 48 * amount), LeftLowerLeg = rotation(-math.max(-counter, 0) * 48 * amount),
  RightFoot = rotation(-swing * 8 * amount), LeftFoot = rotation(-counter * 8 * amount)}
end
local function registerJoint(rig, object)
 local part, basis
 if object:IsA("Motor6D") then
  part, basis = object.Part1, object.C0.Rotation
 elseif object:IsA("AnimationConstraint") then
  local attachment = object.Attachment1
  part = attachment and attachment.Parent
  basis = object.Attachment0 and object.Attachment0.CFrame.Rotation
 end
 if not part or not part:IsA("BasePart") or not basis then return end
 local bone = R6_BONES[part.Name] or part.Name
 if not FULL_WEIGHTS[bone] then return end
 local existing = rig.Motors[bone]
 if existing and existing.Joint == object then return end
 rig.Motors[bone] = {Joint = object, Basis = basis, InverseBasis = basis:Inverse()}
end
local function restore(rig)
 for bone, base in pairs(rig.Base) do
  local entry = rig.Motors[bone]
  if entry and entry.Joint.Parent then entry.Joint.Transform = base end
 end
end
function Animation:unbind(id)
 local rig = self.Rigs[id]
 if rig then
  restore(rig)
  ReachMorph.restore(rig)
  self.Rigs[id] = nil
 end
 self.Actions[id], self.Charges[id] = nil, nil
end
function Animation:bind(player, character)
 local humanoid = character:FindFirstChildOfClass("Humanoid")
 if not humanoid or not character:FindFirstChild("HumanoidRootPart") then return end
 self:unbind(player.UserId)
 local rig = {Character = character, Motors = {}, Base = {}, Poses = {}, Weights = {},
  Time = 0, Stride = 0, LastScan = -1, Native = false, Airborne = false, AirTime = 0, FallSpeed = 0}
 self.Rigs[player.UserId] = rig
 for _, object in ipairs(character:GetDescendants()) do registerJoint(rig, object) end
 local animate = character:FindFirstChild("Animate")
 if animate and animate:IsA("LocalScript") then animate.Enabled = true end
end
function Animation:play(id, name, power, timestamp)
 if name == "ChargeEnd" or name == "ChargeCancel" then self:stopCharge(id); return end
 local now = workspace:GetServerTimeNow()
 local started = type(timestamp) == "number" and timestamp == timestamp and math.clamp(timestamp, now - 2, now) or now
 if name == "Charge" then
  if not self.Charges[id] then self.Charges[id] = {Name = name, Started = started} end
  return
 end
 local fixedPower=HIT_POWER[name]
 if fixedPower then power,name=fixedPower,"Hit" end
 name=GESTURES[name] or name
 local clip=Court.Clips[name]
 if not (clip or DURATIONS[name]) then return end
 power=math.clamp(type(power)=="number" and power==power and power or .5,0,2)
 local previous=self.Actions[id]
 if previous and previous.Name==name and math.abs(started-previous.Started)<.24 then
  if name=="Hit" then return end
  previous.Power=power
  return
 end
 if name=="Hit" or name=="Vault" or name=="Slide" or name=="Defeat" then self.Charges[id]=nil end
 local duration=clip and clip.Duration or DURATIONS[name]
 if name=="Hit" then
  duration=Court.strikeDuration(power,CONTACT)
 elseif clip and clip.Loop then
  duration=duration*2
 end
 self.Actions[id]={Name=name,Power=power,Started=started,Duration=duration}
end

function Animation:effect(data)
 local id,kind=data.UserId,data.Kind
 if not id or not self.Rigs[id] then return end
 local active=self.Actions[id]
 -- The hit packet controls sound and particles only. Latency must never
 -- pause, restart or rewind the already playing strike.
 if kind=="Hit" then return end
 if kind=="DoubleJump" then return end -- Quick Vault runs on the traversal clock.
 if kind=="Dash" and id==Players.LocalPlayer.UserId and active and active.Name=="Dash" then return end
 if kind=="Elimination" then
  self:play(id,"Defeat",1,data.At)
  return
 end
 if active and (active.Name=="Hit" or active.Name=="Vault" or active.Name=="Slide") then return end
 if self.Charges[id] then return end
 if kind=="Dash" or kind=="Stumble" or GESTURES[kind] then self:play(id,kind,data.Power,data.At) end
end
function Animation:stopCharge(id)
 self.Charges[id] = nil
end
function Animation:update(dt,preferences)
 local now = workspace:GetServerTimeNow()
 for id, rig in pairs(self.Rigs) do
  if not rig.Character.Parent then self:unbind(id); continue end
  -- Reapply the exact last visible pose after Animator has evaluated. The
  -- normal stride, attack and traversal pose clocks must not advance.
  if self.Frozen and self.Frozen[rig.Character] then
   if not rig.Held then
    rig.Held={}
    for bone,entry in rig.Motors do rig.Held[bone]=rig.LastPose and rig.LastPose[bone] or entry.Joint.Transform end
   end
   for bone,pose in rig.Held do
    local entry=rig.Motors[bone]
    if entry and entry.Joint.Parent then entry.Joint.Transform=pose end
   end
   for _,track in {self.Actions[id],self.Charges[id]} do track.Started+=dt end
   continue
  end
  rig.Held=nil
  local humanoid = rig.Character:FindFirstChildOfClass("Humanoid")
  local root = rig.Character:FindFirstChild("HumanoidRootPart")
  if not humanoid or not root then continue end
  local reach=ReachMorph.update(rig,now)
  rig.Time += math.max(0, dt)
  if now - rig.LastScan > .35 then
   rig.LastScan = now
   for _, object in ipairs(rig.Character:GetDescendants()) do registerJoint(rig, object) end
   local animator = humanoid:FindFirstChildOfClass("Animator")
   rig.Native = animator ~= nil and #animator:GetPlayingAnimationTracks() > 0
  end
  local traversal = rig.Character:GetAttribute("DDTraversing")
  -- The local runner can already be a stride ahead of the server's
  -- snapshot. Keep the feet on the same clock as the displayed curve.
  local path = TraversalMotion.Active[rig.Character]
  local vaultPath = path and path.Plan.Kind=="Vault" and path
  if vaultPath then traversal="Vault" end
  local airborne = humanoid.FloorMaterial == Enum.Material.Air
  if traversal=="Vault" then
   -- The descending part of the vault is a step, not a freefall. A real
   -- drop (e.g. over the loft rail) starts accumulating after the vault.
   rig.AirTime, rig.FallSpeed = 0, 0
  elseif airborne then
   if not rig.Airborne and humanoid:GetState()==Enum.HumanoidStateType.Jumping
    and not self.Actions[id] and not self.Charges[id] and not traversal then
    self:play(id,"Jump")
   end
   rig.AirTime += dt
   rig.FallSpeed = math.min(rig.FallSpeed, root.AssemblyLinearVelocity.Y)
  elseif rig.Airborne then
   local active=self.Actions[id]
   if rig.AirTime>.2 and rig.FallSpeed < -10 and not self.Charges[id]
    and (not active or active.Name=="Jump") then
    self:play(id,rig.FallSpeed < -45 and "Stumble" or "Landing")
   end
   rig.AirTime, rig.FallSpeed = 0, 0
  end
  rig.Airborne = airborne
  local action = self.Actions[id]
  if action and now - action.Started >= action.Duration then self.Actions[id] = nil; action = nil end
  local charge = self.Charges[id]
  if charge and now - charge.Started > 8 then self.Charges[id] = nil; charge = nil end
  if charge and action and action.Name~="Vault" and action.Name~="Slide" then
   -- A new wind-up may start during a previous strike's recovery.
   if action.Name~="Hit" or now-action.Started>CONTACT+.12 then
    self.Actions[id]=nil
    action=nil
   end
  end
  action = action or charge
  local untilTime = rig.Character:GetAttribute("DDTraverseUntil")
  local poseTime = now
  if vaultPath then
   poseTime += vaultPath.LeadTime or 0
   untilTime = vaultPath.Started + vaultPath.Plan.Duration
  end
  if (traversal == "Vault" or traversal == "Slide" or traversal == "Bounce") and type(untilTime)=="number" and poseTime<untilTime then
   local duration = vaultPath and vaultPath.Plan.Duration or rig.Character:GetAttribute("DDTraverseDuration") or DURATIONS[traversal]
   local started = vaultPath and vaultPath.Started or rig.Character:GetAttribute("DDTraverseStarted") or untilTime - duration
   action = {Name = traversal=="Bounce" and "Jump" or traversal, Duration = duration, Started = started,
    Velocity = vaultPath and vaultPath.Plan.Velocity}
   -- A short vault must not resume an earlier dash or landing on exit.
   if traversal=="Vault" or (self.Actions[id] and self.Actions[id].Name=="Dash") then self.Actions[id]=nil end
   self.Charges[id] = nil
  end
  local vault = action and action.Name=="Vault" and action or nil
  local runPose,runWeight=UniversalRun.sample(rig,humanoid,root,dt,vault,poseTime)
  local pose, weights, envelope = {}, UPPER_WEIGHTS, 0
  if action and humanoid.Health > 0 then
   local elapsed = math.max(0, (vault and poseTime or now) - action.Started)
   pose, weights = actionPose(action, elapsed, rig.VaultRight, humanoid.RigType==Enum.HumanoidRigType.R6)
   local fadeIn = (action.Name=="Hit" or action.Name=="Landing" or action.Name=="Dash") and .045 or .085
   if vault then fadeIn=math.min(.115,action.Duration*.22) end
   if action.Name=="Hit" and elapsed>=CONTACT and not action.ContactAt then
    action.ContactAt=action.Started+CONTACT
    rig.ContactAt=action.ContactAt
    if self.OnMarker then self.OnMarker(id,"Contact",action.ContactAt,rig.Character:FindFirstChild("RightHand")) end
   end
   envelope = smooth(elapsed / fadeIn)
   if action.Duration then
    local fadeOut=vault and math.min(.16,action.Duration*.32) or .12
    if action.Name=="Hit" then fadeOut=action.Duration-CONTACT-.11 end
    envelope *= smooth((action.Duration - elapsed) / fadeOut)
   end
  end
  local fallback = not rig.Native and humanoid.Health > 0 and fallbackPose(rig, humanoid, root, dt) or nil
  local idlePose,idleWeight=UniversalIdle.sample(rig,humanoid,root,dt,action and action.Name~="Charge" and action.Name~="Hit",preferences and preferences.ReducedMotion)
  local smoothing = approach(action and action.Name == "Vault" and 70 or action and action.Name == "Hit" and 105 or action and 48 or 24, dt)
  local localVelocity=root.CFrame:VectorToObjectSpace(root.AssemblyLinearVelocity)
  local desiredLean=Vector2.new(math.clamp(localVelocity.X/24,-1,1)*-6,math.clamp(-localVelocity.Z/24,-1,1)*-4)
  if airborne or traversal or root.Anchored then desiredLean=Vector2.zero end
  rig.Lean=(rig.Lean or Vector2.zero):Lerp(desiredLean,approach(9,dt))
  -- Weight: the chest pushes into a start, rocks back on a stop and banks into
  -- a turn. A jump in speed that no player can make is a teleport, not a step.
  local speedNow=root.AssemblyLinearVelocity*Vector3.new(1,0,1)
  local change=(speedNow-(rig.SpeedBefore or speedNow))/math.max(dt,1/240)
  rig.SpeedBefore=speedNow
  local push=Vector2.zero
  if desiredLean~=Vector2.zero or speedNow.Magnitude<1 then
   if change.Magnitude<1200 and not (airborne or traversal or root.Anchored or (preferences and preferences.ReducedMotion)) then
    local side=root.CFrame:VectorToObjectSpace(change)
    push=Vector2.new(math.clamp(side.X/55,-1,1)*-8,math.clamp(-side.Z/55,-1,1)*-9)
   end
  end
  rig.Push=(rig.Push or Vector2.zero):Lerp(push,approach(8,dt))
  rig.LastPose=rig.LastPose or {}
  for bone, entry in pairs(rig.Motors) do
   local joint = entry.Joint
   if not joint.Parent then rig.Motors[bone] = nil; rig.Base[bone] = nil; continue end
   local base = joint.Transform
   rig.Base[bone] = base
   if fallback then
    local canonical = fallback[bone] or IDENTITY
    base = entry.InverseBasis * canonical * entry.Basis
   end
   if idleWeight>.001 then
    local canonical=idlePose[bone]or IDENTITY
    base=base:Lerp(entry.InverseBasis*canonical*entry.Basis,idleWeight)
   end
   if runWeight>.001 then
    local canonical=runPose[bone]or IDENTITY
    base=base:Lerp(entry.InverseBasis*canonical*entry.Basis,runWeight)
   end
   if reach>.001 and (bone:find("Arm")or bone:find("Hand"))then
    -- Hold the extended limbs in front of the body rather than letting six
    -- extra studs hang through the floor. Hit/charge poses still layer above.
    local held=bone:find("UpperArm")and rotation(82,0,bone:find("Right")and -8 or 8)
     or bone:find("LowerArm")and rotation(7)or rotation(-3)
    base=base:Lerp(entry.InverseBasis*held*entry.Basis,math.clamp(reach/Config.ReachBonus,0,1))
   end
   if bone=="LowerTorso" or bone=="UpperTorso" then
    local amount=bone=="LowerTorso" and .35 or .65
    -- Only the chest takes the push. Tilting the pelvis would lift the feet.
    local extra=bone=="UpperTorso" and rig.Push or Vector2.zero
    local lean=rotation(rig.Lean.Y*amount+extra.Y,0,rig.Lean.X*amount+extra.X)
    base=base*(entry.InverseBasis*lean*entry.Basis)
   end
   local desired = pose[bone]
   local targetWeight = desired and (weights[bone] or 0) * envelope or 0
   local weight = (rig.Weights[bone] or 0) + (targetWeight - (rig.Weights[bone] or 0)) * smoothing
   rig.Weights[bone] = weight
   local lastPose = rig.Poses[bone] or IDENTITY
   -- Retain the last pose through release; weight fades it into the current native gait.
   if desired then lastPose = lastPose:Lerp(desired, smoothing); rig.Poses[bone] = lastPose end
   if weight > .001 then
    local target = entry.InverseBasis * lastPose * entry.Basis
    -- Only the pelvis gets positional keys (compression on landings and dashes).
    -- Other tracks retain native joint translations throughout the action.
    local position=bone=="LowerTorso" and base.Position:Lerp(target.Position,weight) or base.Position
    joint.Transform = CFrame.new(position) * base.Rotation:Lerp(target.Rotation,weight)
   elseif fallback or idleWeight>.001 or runWeight>.001 or reach>.001 or bone=="LowerTorso" or bone=="UpperTorso" then
    joint.Transform = base
   end
   rig.LastPose[bone]=joint.Transform
  end
 end
end
function Animation:init()
 if self.Initialized then return end
 self.Initialized = true
 -- Decode the small strike clips before a player needs to return a serve.
 for _,name in ipairs({"Charge","Tap","Hit","PowerHit"}) do Court.sample(name,0) end
 -- Restore the unmodified pose before Animator evaluates. This prevents additive drift
 -- when an animation package doesn't key every joint or its evaluation is throttled.
 RunService.PreAnimation:Connect(function()
  for _, rig in pairs(self.Rigs) do restore(rig) end
 end)
 local function joined(player)
  local connections = {}
  self.Connections[player.UserId] = connections
  local characterConnection
  local function characterAdded(character)
   self:unbind(player.UserId)
   if characterConnection then characterConnection:Disconnect() end
   local function tryBind()
    if player.Character ~= character then return end
    if not self.Rigs[player.UserId] then self:bind(player, character) end
   end
   characterConnection = character.DescendantAdded:Connect(function(object)
    task.defer(function()
     tryBind()
     local rig = self.Rigs[player.UserId]
     if rig and rig.Character == character then
      registerJoint(rig, object)
      if object.Name == "Animate" and object:IsA("LocalScript") then object.Enabled = true end
     end
    end)
   end)
   tryBind()
  end
  connections[#connections + 1] = player.CharacterAdded:Connect(characterAdded)
  connections[#connections + 1] = player.CharacterRemoving:Connect(function()
   if characterConnection then characterConnection:Disconnect(); characterConnection = nil end
   self:unbind(player.UserId)
  end)
  -- Include the currently streamed character connection in player cleanup.
  connections.CharacterCleanup = function() if characterConnection then characterConnection:Disconnect() end end
  if player.Character then characterAdded(player.Character) end
 end
 Players.PlayerAdded:Connect(joined)
 Players.PlayerRemoving:Connect(function(player)
  self:unbind(player.UserId)
  local connections = self.Connections[player.UserId]
  if connections then
   connections.CharacterCleanup()
   for _, connection in ipairs(connections) do connection:Disconnect() end
   self.Connections[player.UserId] = nil
  end
 end)
 for _, player in ipairs(Players:GetPlayers()) do joined(player) end
 -- Bots use the same animation path and Pose remote IDs as players. Models and
 -- their joints may stream in separately, so observe readiness and late joints.
 self.BotConnections = {}
 local function watchBot(character)
  if not character:IsA("Model") or self.BotConnections[character] then return end
  local connections = {}
  self.BotConnections[character] = connections
  local boundId
  local function tryBind()
   if not character:IsDescendantOf(workspace) then return end
   local id = character:GetAttribute("DDBotId")
   if type(id) ~= "number" or id >= 0 then return end
   if boundId and boundId ~= id then self:unbind(boundId);boundId = nil end
   local current = self.Rigs[id]
   if not current or current.Character ~= character then self:bind({UserId=id}, character) end
   if self.Rigs[id] and self.Rigs[id].Character == character then boundId = id end
  end
  connections[#connections+1] = character:GetAttributeChangedSignal("DDBotId"):Connect(tryBind)
  connections[#connections+1] = character.DescendantAdded:Connect(function(object)
   task.defer(function()
    tryBind()
    local rig = boundId and self.Rigs[boundId]
    if rig and rig.Character == character then registerJoint(rig,object) end
   end)
  end)
  connections[#connections+1] = character.AncestryChanged:Connect(function()
   if character:IsDescendantOf(workspace) then return end
   if boundId and self.Rigs[boundId] and self.Rigs[boundId].Character == character then self:unbind(boundId) end
   for _,connection in ipairs(connections) do connection:Disconnect() end
   self.BotConnections[character] = nil
  end)
  tryBind()
 end
 local function watchFolder(folder)
  if folder.Name ~= "DontDropBots" or self.BotFolder == folder then return end
  if self.BotFolderConnection then self.BotFolderConnection:Disconnect() end
  self.BotFolder = folder
  self.BotFolderConnection = folder.ChildAdded:Connect(watchBot)
  for _,character in ipairs(folder:GetChildren()) do watchBot(character) end
 end
 workspace.ChildAdded:Connect(watchFolder)
 local botFolder=workspace:FindFirstChild("DontDropBots");if botFolder then watchFolder(botFolder) end
end
return Animation
