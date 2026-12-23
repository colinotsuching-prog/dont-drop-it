-- One private simulation per player on the court. Live profiles, votes,
-- placements, reward callbacks and the round's balloon are never borrowed.
local Players = game:GetService("Players")
local Run = game:GetService("RunService")
local shared = game.ReplicatedStorage.DontDrop
local Config = require(shared.Config)
local Catalog = require(shared.CosmeticCatalog)
local Rules = require(shared.Rules)
local Definitions = require(shared.AbilityDefinitions)
local Ability = require(script.Parent.AbilityService)
local TimeStop = require(script.Parent.TimeStop)
local Physics = require(script.Parent.BalloonPhysics)
local History = require(script.Parent.HitHistory)
local Traversal = require(script.Parent.TraversalService)

local Court = {}
local sessions = {}
local round, snapshot, geometry, center, half, connection
local serial = 0

local function now()
 return workspace:GetServerTimeNow()
end

local function lobbyOpen()
 return round.Phase == "Lobby" or round.Phase == "Intermission"
end

local function eligibleRoot(player)
 if not center or not player.Parent or not lobbyOpen() or round.ByPlayer[player] or round.Ready[player] then return end
 local character = player.Character
 local root = character and character:FindFirstChild("HumanoidRootPart")
 if not root then return end
 local p = root.Position - center
 if math.abs(p.X) > half.X or math.abs(p.Z) > half.Z or p.Y < -1 or p.Y > 14 then return end
 local hum = character:FindFirstChildOfClass("Humanoid")
 if hum and hum.Health > 0 and round.Data.isLoaded(player) then return root end
end

-- The same envelope drives desktop, mobile and gamepad. The session id
-- keeps a buffered practice input or snapshot from crossing into a real round.
local function announce(s)
 s.Remote:FireClient(s.Player, "Court", {
  Active = true, Session = s.RoundId, Equipped = s.Loadout.Equipped,
  Cooldown = s.Entries[s.Player].AbilityUntil or 0,
 })
end

local function sendBalloon(s, stamp)
 local b = s.Balloon
 snapshot:FireClient(s.Player, {
  Court = s.RoundId, Epoch = "Court:" .. s.RoundId .. ":" .. b.ResetSerial,
  Time = stamp - s.Accumulator, Position = b.Position, Velocity = b:visualVelocity(),
  FrozenUntil = s.TimeStop and s.TimeStop.Packet.Until,
  Flight = b.Flight, CollisionSerial = b.CollisionSerial, Motion = "Playing",
  Active = b.Active, Serving = b.Active and b.Serving, Skin = b.Skin, Receiver = s.Player.UserId,
  Split = s:splitState(stamp),
 })
end

local function serve(s, root, stamp)
 local ball = s.Balloon
 local p = root.Position + Rules.forward(root.CFrame.LookVector) * 4
 local margin = Config.BalloonRadius + .35
 local x, z = half.X - margin, half.Z - margin
 p = center + Vector3.new(math.clamp(p.X - center.X, -x, x), 7.4, math.clamp(p.Z - center.Z, -z, z))
 s.SplitVisual, s.RespawnAt, s.Rally, s.StartedAt = nil, nil, 0, stamp
 ball:serve(p)
 ball.Skin = s.Player:GetAttribute("DDSkin") or "Classic"
 s.LastHitter = nil
 s.HitHistory:record(stamp, ball)
 s.SendClock = 1 / Config.SnapshotRate
end

local function cancelCharge(s)
 local e = s.Entries[s.Player]
 if not e.ChargeStart then return end
 e.ChargeStart, e.ChargePassive = nil, nil
 s.Remote:FireAllClients("Pose", {UserId = s.Player.UserId, Action = "ChargeEnd", At = now()})
end

local function clearReach(s)
 local e = s.Entries[s.Player]
 e.ReachStarted, e.ReachUntil, e.Buff = nil, nil, nil
 if s.Character.Parent then
  s.Character:SetAttribute("DDReachStarted", nil)
  s.Character:SetAttribute("DDReachUntil", 0)
 end
end

local StylePlay=require(script.Parent.StylePlay)
local function enter(player, root, stamp, trial)
 serial += 1
 local equipped = trial or round.Data.Profiles[player].Data.Equipped
 if not Definitions.ById[equipped] then equipped = "SuperHit" end
 -- This temporary stand-in contains only the values read by the charge and
 -- ability handlers. It cannot grant a permanent ability or save a loadout.
 local gear = {Equipped = equipped, Owned = {[equipped] = true}}
 local entry = {Alive = true, Hits = 0, Perfect = 0, LastPosition = root.Position, Training = true}
 local s = {
  Player = player, Character = player.Character, Phase = "Playing", RoundId = serial,
  Practice = true, Receiver = player, Longest = 0, Accumulator = 0,
  Entries = {[player] = entry}, HitHistory = History.new(), Cooldowns = {},
  Data = {Profiles = {[player] = {Data = gear}}}, Loadout = gear,
  -- Whitelist the match handlers instead of inheriting its mutable state.
  beginCharge = round.beginCharge, release = round.release, dash = round.dash,
  splitState = round.splitState, sendClient = round.sendClient,
  selectTarget = function() return player end,
  broadcast = function() end,
 }
 StylePlay.begin(player,entry)
 sessions[player] = s
 local function private(_, kind, payload)
  if sessions[player] == s and player.Parent then round.Remote:FireClient(player, kind, payload) end
 end
 s.Remote = {FireAllClients = private, FireClient = function(_, _, kind, payload) private(nil, kind, payload) end}
 s.Balloon = Physics.new(geometry, function(hit)
  -- A dropped practice balloon can never call Round:floor or :finish.
  s.RespawnAt = now() + .34
  s.SplitVisual = nil
  local landing = {Kind = "BalloonLanding", Position = s.Balloon.Position, Power = .5, Court = s.RoundId}
  if hit and s.LastHitter then
   local choice = Catalog.score(player:GetAttribute("DDScoreEffect"))
   landing.Score = {Index = choice.Order, Point = hit.Position, Live = true,
    Radius = math.min(half.X, half.Z)*1.04, Height = 18}
  end
  private(nil, "Effect", landing)
 end, function(hit, p, v, enhanced)
  private(nil, "Effect", {Kind = "Bounce", Position = p, Normal=hit.Normal, Contact=hit.Position, Enhanced=enhanced, Power = math.min(1, v.Magnitude / 60)})
 end)
 -- Court nets are query-only so that players can freely cross the boundary.
 s.Balloon.Params.RespectCanCollide = false
 s.Balloon.BoundsOrigin = center
 s.Balloon.BoundsX, s.Balloon.BoundsZ = half.X + 1, half.Z + 1
 player:SetAttribute("DDTraining", true)
 serve(s, root, stamp)
 announce(s)
end

-- Only the server chooses a landing spot. No profile fields are written.
function Court.tryAbility(player,id)
 if type(id)~="string" or not Definitions.ById[id] or not center or not lobbyOpen() then return false end
 if not round.Data.isLoaded(player) or round.ByPlayer[player] or round.Ready[player] or sessions[player] then return false end
 if round.Pads and round.Pads:modeOf(player) then return false end
 if round.FFAPad and not round.FFAMatch and round.FFAPad:contains(player) then return false end
 local character=player.Character
 local root=character and character:FindFirstChild("HumanoidRootPart")
 local hum=character and character:FindFirstChildOfClass("Humanoid")
 if not root or root.Anchored or not hum or hum.Health<=0 then return false end
 local offset=Vector3.new((player.UserId%3-1)*4,3.4,6)
 root.CFrame=CFrame.new(center+offset)
 root.AssemblyLinearVelocity=Vector3.zero
 root.AssemblyAngularVelocity=Vector3.zero
 if eligibleRoot(player)~=root then return false end
 enter(player,root,now(),id)
 return true
end

function Court.session(player)
 return sessions[player]
end

function Court.leave(player, disconnecting)
 local s = sessions[player]
 if not s then return end
 TimeStop.cancel(s)
 if not disconnecting then cancelCharge(s) end
 -- Invalidate delayed match contact frames before touching the next session.
 s.Phase, s.Balloon.Active, s.Entries[player].Alive = "Ended", false, false
 StylePlay.clear(player,s.Entries[player])
 sessions[player] = nil
 clearReach(s)
 player:SetAttribute("DDTraining", nil)
 if not disconnecting and player.Parent then
  round.Remote:FireClient(player, "Court", {Active = false, Session = s.RoundId})
 end
end

function Court.clear()
 for player in pairs(sessions) do Court.leave(player) end
end

local function equip(s, id, root, stamp)
 if type(id) ~= "string" or not Definitions.ById[id] or id == s.Loadout.Equipped then return end
 local e = s.Entries[s.Player]
 cancelCharge(s)
 clearReach(s)
 s.Cooldowns[s.Loadout.Equipped] = e.AbilityUntil
 e.AbilityUntil = s.Cooldowns[id] or 0
 s.Loadout.Equipped = id
 s.Loadout.Owned = {[id] = true}
 serve(s, root, stamp)
 announce(s)
end

-- Called only after the normal server token bucket and payload checks.
function Court.handle(player, action, payload)
 local s = sessions[player]
 if payload.Court == nil then
  if not s then return false end
  if action == "Sync" then announce(s) end
  -- Queue, profile sync and preferences still use the original round.
  return action ~= "Vote" and action ~= "Queue" and action ~= "Ready" and action ~= "Sync" and action ~= "Setting"
 end
 if not s or payload.Court ~= s.RoundId then return true end
 local root = eligibleRoot(player)
 if not root or s.Character ~= player.Character then Court.leave(player); return true end
 if s.TimeStop then return true end
 local stamp = now()
 if action == "CourtEquip" then
  equip(s, payload.Id, root, stamp)
 elseif action == "CourtReset" and stamp >= (s.NextReset or 0) then
  s.NextReset = stamp + .35
  cancelCharge(s)
  serve(s, root, stamp)
 elseif action == "ChargeBegin" then
  s:beginCharge(player)
 elseif action == "ChargeCancel" then
  cancelCharge(s)
 elseif action == "Hit" then
  s:release(player, payload.Direction, payload.Flight, payload.ViewTime, payload.CollisionSerial)
 elseif action == "Ability" then
  Ability.activate(s, player, payload.Direction)
 elseif action == "Awaken" then
  StylePlay.awaken(s,player)
 elseif action == "DashBegin" then
  StylePlay.hold(s,player,stamp)
 elseif action == "DashCancel" then
  StylePlay.cancel(s,player,s.Entries[player])
 elseif action == "Dash" then
  s:dash(player, payload.Direction)
 elseif action == "Traverse" then
  Traversal.activate(s, player, payload.Kind, false, payload.Direction,payload.Takeoff,payload.PressedAt)
 end
 return true
end

local function tickSession(s, root, stamp, dt)
 if not TimeStop.update(s,stamp) then
  if s.RespawnAt and stamp >= s.RespawnAt then serve(s, root, stamp) end
  s.Accumulator = math.min(s.Accumulator + dt, .15)
  while s.Accumulator >= Config.FixedStep do
   s.Balloon:step(Config.FixedStep)
   s.Accumulator -= Config.FixedStep
  end
 end
 s.HitHistory:record(stamp, s.Balloon)
 s.SendClock += dt
 if s.SendClock >= 1 / Config.SnapshotRate then
  s.SendClock %= 1 / Config.SnapshotRate
  sendBalloon(s, stamp)
 end
end

function Court.init(manager, snapshots, collision)
 if connection then connection:Disconnect(); Court.clear() end
 round, snapshot, geometry, center = manager, snapshots, collision, nil
 for _, part in ipairs(collision:GetChildren()) do
  if part:IsA("BasePart") and part:GetAttribute("DropFloor") then
   half = part.Size * .5
   center = part.Position + Vector3.yAxis * half.Y
   break
  end
 end
 if not center then warn("Training court needs a DropFloor collision surface"); return end
 local scan = 0
 connection = Run.Heartbeat:Connect(function(dt)
  if not lobbyOpen() then
   if next(sessions) then Court.clear() end
   return
  end
  local stamp = now()
  scan += dt
  if scan >= .1 then
   scan %= .1
   for _, player in ipairs(Players:GetPlayers()) do
    if not sessions[player] then
     local root = eligibleRoot(player)
     if root then enter(player, root, stamp) end
    end
   end
  end
  for player, session in pairs(sessions) do
   local root = eligibleRoot(player)
   if root and session.Character == player.Character then
    tickSession(session, root, stamp, dt)
   else
    Court.leave(player)
   end
  end
 end)
end

return Court
