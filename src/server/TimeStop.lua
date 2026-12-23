-- The clock lives on a single match (or a single private training session).
-- Only its audience receives effects. Never change Workspace's physics clock.
local Traversal=require(script.Parent.TraversalService)
local StylePlay=require(script.Parent.StylePlay)
local Stop={}

local function pauseActor(player,stop)
 local character=player.Character
 local root=character and character:FindFirstChild("HumanoidRootPart")
 if not root or not root.Parent then return end
 local actor={
  Root=root,Character=character,Anchored=root.Anchored,
  Linear=root.AssemblyLinearVelocity,Angular=root.AssemblyAngularVelocity,
 }
 if not root.Anchored and root:CanSetNetworkOwnership() then
  actor.Manual=not root:GetNetworkOwnershipAuto()
  actor.Owner=root:GetNetworkOwner()
 end
 local boost=root:FindFirstChild("DDDashBoost")
 if boost and boost:IsA("LinearVelocity") then
  actor.Boost=boost.PlaneVelocity
  actor.Remaining=(boost:GetAttribute("DDEndsAt") or 0)-stop.Packet.Started
  boost:Destroy()
 end
 stop.Actors[player]=actor
 table.insert(stop.Packet.Characters,character)
 character:SetAttribute("DDTimeFrozenUntil",stop.Packet.Until)
 root.Anchored=true
 root.AssemblyLinearVelocity=Vector3.zero
 root.AssemblyAngularVelocity=Vector3.zero
end

local function restoreActor(player,actor,continueMotion)
 local root=actor.Root
 local character=actor.Character
 character:SetAttribute("DDTimeFrozenUntil",nil)
 if root.Parent~=character or character~=player.Character or not character.Parent then return end
 root.Anchored=actor.Anchored
 if actor.Manual and root:CanSetNetworkOwnership() then
  if not actor.Owner or actor.Owner.Parent then root:SetNetworkOwner(actor.Owner)
  else root:SetNetworkOwnershipAuto() end
 end
 root.AssemblyLinearVelocity=actor.Linear
 root.AssemblyAngularVelocity=actor.Angular
 if continueMotion and actor.Boost then Traversal.boost(root,actor.Boost,actor.Remaining) end
end

local function extend(data,key,started,elapsed)
 if data[key] and data[key]>started then
  data[key]+=elapsed
  return true
 end
 return false
end

local function resumeTimers(round,p,entry,started,elapsed)
 local plan=Traversal.Active[p]
 if plan then plan.PausedFor=(plan.PausedFor or 0)+elapsed end
 if extend(entry,"AbilityUntil",started,elapsed) then
  round:sendClient(p,"Cooldown",{Until=entry.AbilityUntil})
 end
 if extend(entry,"HitUntil",started,elapsed) then
  round:sendClient(p,"HitCooldown",{Until=entry.HitUntil,MatchId=round.MatchId,RoundId=round.RoundId})
 end
 if extend(entry,"DashUntil",started,elapsed) then
  round:sendClient(p,"DashCooldown",{Until=entry.DashUntil,Duration=entry.DashDuration})
 end
 extend(entry,"MoveGrace",started,elapsed)
 extend(entry,"LaunchUntil",started,elapsed)
 extend(Traversal.Cooldowns,p,started,elapsed)
 if entry.Buff and extend(entry.Buff,"Until",started,elapsed) then
  round:sendClient(p,"AbilityState",{Id=entry.Buff.Id,Until=entry.Buff.Until})
 end
 if extend(entry,"ReachUntil",started,elapsed) and p.Character then
  entry.ReachStarted+=elapsed
  p.Character:SetAttribute("DDReachStarted",entry.ReachStarted)
  p.Character:SetAttribute("DDReachUntil",entry.ReachUntil)
  round:sendClient(p,"AbilityState",{Id="LongArms",Until=entry.ReachUntil})
 end
 if type(p)=="table" and p.Brain then
  for _,key in ipairs({"NextPath","SwingUntil","ProgressAt","ReactAt","NextGoal"}) do
   extend(p.Brain,key,started,elapsed)
  end
 end
end

function Stop.start(round,caster,stamp,duration)
 local ball=round.Balloon
 local packet={
  Kind="TimeStop",UserId=caster.UserId,Started=stamp,Until=stamp+duration,
  MatchId=round.MatchId,RoundId=round.RoundId,Court=round.Player and round.RoundId,
  Position=caster.Character.HumanoidRootPart.Position,Target=ball.Position,Characters={},
 }
 local stop={
  Caster=caster,Character=caster.Character,Flight=ball.Flight,Freeze=ball.Effects.Freeze,
  Actors={},Packet=packet,
 }
 round.TimeStop=stop
 ball.Effects.Freeze=packet.Until
 for player,entry in pairs(round.Entries) do
  -- Drop held swings now so the freeze cannot charge or release one later.
  if entry.ChargeStart then
   entry.ChargeStart,entry.ChargePassive=nil,nil
   round.Remote:FireAllClients("Pose",{UserId=player.UserId,Action="ChargeEnd",At=stamp})
  end
  -- Client dash releases are blocked for everyone, including the caster.
  if entry.VoltAt then StylePlay.cancel(round,player,entry) end
  if player~=caster and entry.Alive then pauseActor(player,stop) end
 end
 return packet
end

local function resume(round,stamp,release)
 local stop=round.TimeStop
 if not stop then return end
 round.TimeStop=nil
 local ball=round.Balloon
 local packet=stop.Packet
 local started=packet.Started
 local elapsed=math.max(0,stamp-started)
 for player,actor in pairs(stop.Actors) do restoreActor(player,actor,release) end
 if round.StartedAt then round.StartedAt+=elapsed end
 if round.ChallengeStart then round.ChallengeStart+=elapsed end
 if round.EndsAt then round.EndsAt+=elapsed end
 if round.SplitVisual then
  round.SplitVisual.Started+=elapsed
  round.SplitVisual.Until+=elapsed
 end
 if ball.Flight==stop.Flight then
  local effects=ball.Effects
  effects.Freeze=stop.Freeze
  for _,key in ipairs({"Freeze","Gravity","Curve","Chaos"}) do extend(effects,key,started,elapsed) end
  if effects.Pull then extend(effects.Pull,"Until",started,elapsed) end
 end
 local event=table.clone(packet)
 event.Kind="TimeResume"
 round.Remote:FireAllClients("Effect",event)
 for player in pairs(stop.Actors) do
  local entry=round.Entries[player]
  if entry and entry.Alive then resumeTimers(round,player,entry,started,elapsed) end
 end
 if release then round:broadcast() end
end

function Stop.cancel(round)
 if round.TimeStop then resume(round,workspace:GetServerTimeNow(),false) end
end

function Stop.remove(round,player)
 local stop=round.TimeStop
 if not stop then return end
 if player==stop.Caster then Stop.cancel(round);return end
 if stop.Actors[player] then
  restoreActor(player,stop.Actors[player])
  stop.Actors[player]=nil
 end
end

-- The normal simulation loops keep sending snapshots and policing movement.
-- No physics, AI, respawn, contact, or round timeout can advance while stopped.
function Stop.update(round,stamp)
 local stop=round.TimeStop
 if not stop then return false end
 local caster=stop.Caster
 local entry=round.Entries[caster]
 local valid=entry and entry.Alive and caster.Parent and caster.Character==stop.Character
  and stop.Character.Parent and stop.Character:FindFirstChild("HumanoidRootPart")
  and round.Phase=="Playing" and round.Receiver==caster and round.Balloon.Active
  and round.Balloon.Flight==stop.Flight and round.RoundId==stop.Packet.RoundId
 if not valid then resume(round,stamp,false)
 elseif stamp>=stop.Packet.Until then resume(round,stamp,true) end
 return true
end

return Stop
