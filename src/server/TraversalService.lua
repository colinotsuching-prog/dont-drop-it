local RunService=game:GetService("RunService")
local Probe=require(game.ReplicatedStorage.DontDrop.Traversal)
local dashDuration=require(game.ReplicatedStorage.DontDrop.Config).DashDuration
local Traversal={Active={},Cooldowns={}}
local function follow(round,player,plan)
 local kind=plan.Kind
 local entry=round.Entries[player]
 local t=workspace:GetServerTimeNow()-(plan.InputAge or 0)
 local character=player.Character;local root=character and character:FindFirstChild("HumanoidRootPart");local hum=character and character:FindFirstChildOfClass("Humanoid")
 if not root or root.Anchored or not hum or hum.Health<=0 then return false end
 local vault=kind=="Vault"
 local autoOwner,owner,stateMachine
 if vault then
  if not root:CanSetNetworkOwnership() then return false end
  autoOwner,owner=root:GetNetworkOwnershipAuto(),root:GetNetworkOwner()
  -- Run the approved curve on the server without anchoring or letting
  -- ground friction and auto-stepping cancel the incoming stride.
  root:SetNetworkOwner(nil)
  stateMachine=hum.EvaluateStateMachine
  hum.EvaluateStateMachine=false
 end
 local boost=root:FindFirstChild("DDDashBoost")
 if boost then boost:Destroy() end
 -- A vault can travel sideways or backwards. Preserve yaw instead of
 -- forcing the character to turn to the obstacle when it lands.
 local look=root.CFrame.LookVector
 local flat=Vector3.new(look.X,0,look.Z)
 plan.Facing=CFrame.lookAt(Vector3.zero,flat.Magnitude>.01 and flat or plan.Direction)
 local phase=round.Phase
 Traversal.Active[player]=plan;Traversal.Cooldowns[player]=workspace:GetServerTimeNow()+Probe.Cooldown
 character:SetAttribute("DDTraverseStarted",t)
 character:SetAttribute("DDTraverseVelocity",plan.Velocity)
 character:SetAttribute("DDTraversing",kind);character:SetAttribute("DDTraverseUntil",t+plan.Duration);character:SetAttribute("DDTraverseDuration",plan.Duration)
 local collision={};for _,part in ipairs(character:GetDescendants()) do if part:IsA("BasePart") then collision[part]=part.CanCollide;part.CanCollide=false end end
 local autoRotate=hum.AutoRotate;hum.AutoRotate=false
 root.AssemblyAngularVelocity=Vector3.zero
 if vault then
  root.AssemblyLinearVelocity=plan.Velocity
 else
  root.Anchored=true
  root.AssemblyLinearVelocity=Vector3.zero
 end
 if entry then entry.MoveGrace=t+plan.Duration+.8;entry.ChargeStart=nil end
 round:sendClient(player,"Traversal",{Kind=kind,Until=t+plan.Duration})
 local motion={Character=character,Started=t,Plan={Kind=kind,
  Start=plan.Start,Finish=plan.Finish,Direction=plan.Direction,Duration=plan.Duration,
  Apex=plan.Apex,StandingRoot=plan.StandingRoot,LowRoot=plan.LowRoot,Facing=plan.Facing,
  Velocity=plan.Velocity,Lead=plan.Lead,Runout=plan.Runout,LandingOnTop=plan.LandingOnTop}}
 round.Remote:FireAllClients("TraversalMotion",motion)
 -- DDTraverseDuration is the motion controller's clock. A second fixed-length
 -- pose packet would resume the old vault pose after the faster landing.
 task.spawn(function()
  local completed=false
  local ok,err=xpcall(function()
   while Traversal.Active[player]==plan and character.Parent and player.Character==character and hum.Health>0 and plan.Obstacle.Parent and round.Phase==phase and (not entry or entry.Alive) do
    if round.TimeStop and round.TimeStop.Actors[player] then
     RunService.PostSimulation:Wait()
     continue
    end
    if plan.PausedFor then
     t+=plan.PausedFor
     plan.PausedFor=nil
     character:SetAttribute("DDTraverseStarted",t)
     character:SetAttribute("DDTraverseUntil",t+plan.Duration)
     motion.Started=t
     round.Remote:FireAllClients("TraversalMotion",motion)
    end
    local alpha=math.clamp((workspace:GetServerTimeNow()-t)/plan.Duration,0,1)
    if vault and root.Anchored then break end
    root.CFrame=Probe.frame(plan,alpha)
    if vault then root.AssemblyLinearVelocity=Probe.velocity(plan,alpha) end
    if alpha>=1 then completed=true;break end
    RunService.PostSimulation:Wait()
   end
  end,debug.traceback)
  -- An elimination or match transition can park this same root in the
  -- lobby while the traversal coroutine is waiting for its next heartbeat.
  local spectating=entry and not entry.Alive and round.Members and round.Members[player]
  local current=Traversal.Active[player]==plan
  if root.Parent and current and not spectating and not vault then
   root.Anchored=false
   if completed and (not entry or entry.Alive) then
    root.AssemblyAngularVelocity=Vector3.zero
    root.AssemblyLinearVelocity=plan.LandingOnTop and Vector3.zero or plan.Direction*10
   end
  end
  hum.AutoRotate=autoRotate
  for part,value in pairs(collision) do if part.Parent then part.CanCollide=value end end
  if vault then
   hum.EvaluateStateMachine=stateMachine
   if root.Parent and not root.Anchored and root:CanSetNetworkOwnership() then
    if current and not spectating then
     -- Interrupted arcs must never send the avatar skyward.
     if completed then root.AssemblyLinearVelocity=plan.Velocity
     else root.AssemblyLinearVelocity=Vector3.new(root.AssemblyLinearVelocity.X,0,root.AssemblyLinearVelocity.Z) end
    end
    if autoOwner or (owner and not owner.Parent) then root:SetNetworkOwnershipAuto()
    else root:SetNetworkOwner(owner) end
   end
  end
  character:SetAttribute("DDTraversing",nil);character:SetAttribute("DDTraverseUntil",nil);character:SetAttribute("DDTraverseDuration",nil)
  character:SetAttribute("DDTraverseStarted",nil)
  character:SetAttribute("DDTraverseVelocity",nil)
  round.Remote:FireAllClients("TraversalMotion",{Character=character,Started=t,Ended=true,Completed=completed})
  if entry and root.Parent then entry.LastPosition=root.Position;entry.LastMoveAt=workspace:GetServerTimeNow() end
  if Traversal.Active[player]==plan then Traversal.Active[player]=nil end
  if not ok then warn("Traversal ended safely: "..tostring(err)) end
 end)
 return true
end
function Traversal.bounce(round,player,plan)
 if plan.Kind~="Bounce" or round.Phase~="Playing" or Traversal.Active[player] then return false end
 return follow(round,player,plan)
end
-- Input remotes can reach the server several physics samples ahead of
-- character replication. Reconcile only along the fully swept approach,
-- never across a lip, past an obstacle or to an arbitrary client position.
local function reconcileApproach(root,plan,takeoff,pressedAt)
 if typeof(takeoff)~="Vector3" or type(pressedAt)~="number" then return end
 local age=workspace:GetServerTimeNow()-pressedAt
 if not (age>=-.05 and age<=.32) then return end
 local speed=root.AssemblyLinearVelocity:Dot(plan.Direction)
 if speed<1 then return end
 local delta=takeoff-plan.Start
 local ahead=delta:Dot(plan.Direction)
 if not (ahead>0 and (delta-plan.Direction*ahead).Magnitude<1.5) then return end
 local length=plan.Velocity.Magnitude*plan.Duration
 local moved=math.min(ahead,speed*.25,math.max(0,length*plan.Lead-.4))
 local remaining=length-moved
 plan.Start+=plan.Direction*moved
 plan.Lead=(plan.Lead*length-moved)/remaining
 plan.Runout*=length/remaining
 plan.Duration=remaining/plan.Velocity.Magnitude
 -- Account for the time spent travelling since the button was pressed.
 plan.InputAge=math.clamp(age,0,math.min(.18,plan.Duration*.48))
end
function Traversal.activate(round,player,kind,quick,directionHint,takeoff,pressedAt)
 if round.TimeStop then return false end
 if kind~="Vault" and kind~="Slide" then return false end
 if round.Phase=="Preparation" or round.Phase=="Results" then return false end
 local entry=round.Entries[player]
 if round.Phase=="Playing" and (not entry or not entry.Alive) then return false end
 if Traversal.Active[player] or workspace:GetServerTimeNow()<(Traversal.Cooldowns[player] or 0) then return false end
 local plan=Probe.find(player.Character,workspace:FindFirstChild("DontDropWorld"),kind,directionHint,true)
 if not plan then return false end
 if kind=="Vault" then reconcileApproach(player.Character.HumanoidRootPart,plan,takeoff,pressedAt) end
 if quick and kind=="Vault" then
  local hum=player.Character:FindFirstChildOfClass("Humanoid")
  Probe.timeVault(plan,plan.Velocity.Magnitude,hum.WalkSpeed,true)
 end
 return follow(round,player,plan)
end

-- Include the short coast after the boost when looking for a landing.
function Traversal.dashRange(speed)
 return speed*(dashDuration+.06)
end

function Traversal.dash(round,player,root,direction,speed,charge)
 local world=workspace:FindFirstChild("DontDropWorld")
 local duration=dashDuration
 local mount,clear
 if charge and charge>0 then
  -- Keep the normal dash velocity and gravity. Extend the boost rather
  -- than teleporting or multiplying velocity through thin walls.
  local coast=.073
  duration+=(dashDuration+coast)*charge
  local distance=(duration+coast)*speed
  local params=RaycastParams.new()
  params.FilterType=Enum.RaycastFilterType.Exclude
  params.FilterDescendantsInstances={player.Character}
  params.RespectCanCollide=true
  local hit=workspace:Blockcast(CFrame.lookAt(root.Position,root.Position+direction),Vector3.new(2.1,4.9,1.65),direction*distance,params)
  clear=hit and math.max(0,hit.Distance-.35) or distance
  if hit then speed=math.min(speed,clear/(duration+coast)) end
 else
  mount,clear=Probe.dashPlan(player.Character,world,direction,Traversal.dashRange(speed))
 end
 if mount then return follow(round,player,mount) end
 if clear<.35 then return false end
 -- Preserve gravity and lateral collision response. The short horizontal
 -- boost keeps the humanoid motor from cancelling a dash on the first step.
 local previous=root:FindFirstChild("DDDashBoost")
 if previous then previous:Destroy() end
 local velocity=direction*math.min(speed,clear/(duration+.02))
 root.AssemblyLinearVelocity=velocity+Vector3.yAxis*root.AssemblyLinearVelocity.Y
 Traversal.boost(root,Vector2.new(velocity.X,velocity.Z),duration)
 return true
end

-- A stopped dash is recreated with only its remaining boost. Debris still
-- cleans up each original actuator on its normal, unpaused deadline.
function Traversal.boost(root,planeVelocity,duration)
 local pivot=root:FindFirstChild("RootAttachment") or root:FindFirstChild("RootRigAttachment")
 if pivot and not root.Anchored and duration>0 then
  local boost=Instance.new("LinearVelocity")
  boost.Name="DDDashBoost"
  boost.Attachment0=pivot
  boost.RelativeTo=Enum.ActuatorRelativeTo.World
  boost.VelocityConstraintMode=Enum.VelocityConstraintMode.Plane
  boost.PrimaryTangentAxis=Vector3.xAxis
  boost.SecondaryTangentAxis=Vector3.zAxis
  boost.PlaneVelocity=planeVelocity
  boost.MaxForce=root.AssemblyMass*1200
  boost:SetAttribute("DDEndsAt",workspace:GetServerTimeNow()+duration)
  boost.Parent=root
  game:GetService("Debris"):AddItem(boost,duration)
 end
end
function Traversal.remove(player)
 local root=player.Character and player.Character:FindFirstChild("HumanoidRootPart")
 local boost=root and root:FindFirstChild("DDDashBoost")
 if boost then boost:Destroy() end
 Traversal.Active[player]=nil;Traversal.Cooldowns[player]=nil
end
return Traversal
