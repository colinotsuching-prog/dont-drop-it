-- Clients draw the server-approved path every display frame. Root ownership,
-- obstacle validation, cooldowns and the final landing remain on the server.
local RunService=game:GetService("RunService")
local player=game:GetService("Players").LocalPlayer
local Probe=require(game.ReplicatedStorage.DontDrop.Traversal)
local Motion={Active={}}
-- Draw the locally swept run-up immediately. Only the render pose changes
-- while waiting for approval. Physics still sees the unmodified character.
function Motion:anticipate(character,plan,pressedAt)
 local root=character.HumanoidRootPart
 if self.Active[character] or pressedAt<(self.NextVault or 0)
  or root.AssemblyLinearVelocity:Dot(plan.Direction)<1 then return end
 plan.Facing=root.CFrame.Rotation
 self.Active[character]={Root=root,Humanoid=character:FindFirstChildOfClass("Humanoid"),
  Started=pressedAt,Received=pressedAt,LeadTime=0,Plan=plan,Pending=true}
end
function Motion:receive(data)
 local character=data.Character
 if typeof(character)~="Instance" or not character:IsA("Model") then return end
 local root=character:FindFirstChild("HumanoidRootPart")
 if not root then return end
 local old=self.Active[character]
 if data.Ended then
  if old and old.Started==data.Started then
   if data.Completed then old.Completed=true else self.Active[character]=nil end
  end
  return
 end
 if old and not old.Pending and old.Started>=data.Started then return end
 local now=workspace:GetServerTimeNow()
 if now>=data.Started+data.Plan.Duration then return end
 local plan=data.Plan
 local initial=root.CFrame
 local alpha=math.clamp((now-data.Started)/plan.Duration,0,1)
 local leadTime=0
 if character==player.Character and plan.Kind=="Vault" then
  -- A running client may already be a step ahead of the snapshot. Start
  -- at that distance instead of compressing the stride into a shorter path.
  self.NextVault=now+Probe.Cooldown-.05
  if old and old.Pending and (old.Plan.Finish-plan.Finish).Magnitude<3 then
   initial=Probe.frame(old.Plan,(now-old.Started)/old.Plan.Duration)
  elseif self.RunningRoot==root and now-self.LastTime<.09 and (self.LastRun.Position-initial.Position).Magnitude<12 then
   local travel=math.max(0,self.LastVelocity:Dot(plan.Direction))*(now-self.LastTime)
   initial=self.LastRun+plan.Direction*travel
  end
  local delta=initial.Position-Probe.point(plan,alpha)
  local ahead=math.clamp(delta:Dot(plan.Direction),0,math.min(6,plan.Velocity.Magnitude*.16))
  leadTime=math.min(ahead/plan.Velocity.Magnitude,(1-alpha)*plan.Duration)
  alpha+=leadTime/plan.Duration
 end
 self.Active[character]={Root=root,Humanoid=character:FindFirstChildOfClass("Humanoid"),
  Started=data.Started,LeadTime=leadTime,Plan=plan,Received=now,Initial=initial,
  Offset=initial.Position-Probe.point(plan,alpha)}
end
function Motion:update(now)
 local localChar=player.Character
 local localRoot=localChar and localChar:FindFirstChild("HumanoidRootPart")
 if localRoot and not localRoot.Anchored and not self.Active[localChar] then
  self.RunningRoot,self.LastRun,self.LastTime=localRoot,localRoot.CFrame,now
  self.LastVelocity=localRoot.AssemblyLinearVelocity
 end
 for character,state in pairs(self.Active) do
  if (character:GetAttribute("DDTimeFrozenUntil") or 0)>now then continue end
  local root,plan=state.Root,state.Plan
  local vault=plan.Kind=="Vault"
  local age=now-state.Started+state.LeadTime
  local elapsed=age-plan.Duration
  local localVault=vault and character==localChar
  if not character.Parent or not root.Parent or not state.Humanoid or state.Humanoid.Health<=0
   or (vault and root.Anchored) or elapsed>.28
   or (elapsed>=0 and not localVault and (vault or not root.Anchored or elapsed>.12)) then
   self.Active[character]=nil
  elseif state.Pending then
   if age>.28 or elapsed>=0 or not plan.Obstacle.Parent then
    self.Active[character]=nil
   else
    self.PhysicalRoot,self.PhysicalFrame=root,root.CFrame
    self.VisualFrame=Probe.frame(plan,age/plan.Duration)
    root.CFrame=self.VisualFrame
   end
  elseif localVault and elapsed>=0 then
   -- During the ownership handoff a replicated landing can hold the
   -- previous frame twice. Continue the stride only in clear space.
   local h=state.Humanoid
   local delta=root.Position-plan.Finish
   if delta.Magnitude>8 then self.Active[character]=nil;continue end
   if state.Completed or not character:GetAttribute("DDTraversing") then
    state.ReleasedAt=state.ReleasedAt or now
   end
   local direction=plan.Direction
   local running=h.MoveDirection:Dot(direction)>.75
   if running then
    local advance=math.min(elapsed,.23)*plan.Velocity.Magnitude-delta:Dot(direction)
    if advance>.002 and advance<5 then
     local ray=RaycastParams.new()
     ray.FilterType=Enum.RaycastFilterType.Exclude
     ray.FilterDescendantsInstances={character}
     ray.RespectCanCollide=true
     local offset=direction*advance
     -- The replica can still be partway down the arc. Start the
     -- handoff from the swept landing, never from a stale airborne Y.
     if not state.ReleasedAt then offset-=Vector3.yAxis*delta.Y end
     if not workspace:Blockcast(root.CFrame,Vector3.new(2.1,4.9,1.65),offset,ray) then root.CFrame+=offset end
    end
   end
   if not state.ReleasedAt or now==state.ReleasedAt then root.AssemblyLinearVelocity=plan.Velocity end
   if state.ReleasedAt and (not running or now-state.ReleasedAt>.065) then self.Active[character]=nil end
  else
   local alpha=math.clamp(age/plan.Duration,0,1)
   local target=Probe.frame(plan,alpha)
   -- Sideways/backwards vaults must not drag a locked shoulder around the
   -- obstacle. Preserve the local camera's yaw, including mid-vault turns.
   if character==player.Character and player:GetAttribute("DDShiftLockActive") and workspace.CurrentCamera then
    local aim=workspace.CurrentCamera.CFrame.LookVector
    local yaw=Vector3.new(aim.X,0,aim.Z)
    if yaw.Magnitude>.01 then
     local _,blend=Probe.point(plan,alpha)
     target=CFrame.lookAt(target.Position,target.Position+yaw)*CFrame.Angles(math.rad(75)*blend,0,0)
    end
   end
   -- Ease any small initial packet delay into the approved trajectory.
   local enter=math.clamp((now-state.Received)/.08,0,1)
   local blend=enter*enter*(3-2*enter)
   local display=state.Initial:Lerp(target,blend)
   if plan.Kind=="Vault" and blend<1 then
    -- Fade the packet correction only. The vault itself keeps moving
    -- from the first frame, even when the initial position is exact.
    display=display.Rotation+target.Position+state.Offset*(1-blend)
   end
   root.CFrame=display
   if localVault then root.AssemblyLinearVelocity=Probe.velocity(plan,alpha) end
  end
 end
end
function Motion:init(remote)
 RunService.PreSimulation:Connect(function()
  local root=self.PhysicalRoot
  if root and root.Parent and (root.Position-self.VisualFrame.Position).Magnitude<.01 then
   root.CFrame=self.PhysicalFrame
  end
  self.PhysicalRoot=nil
 end)
 remote.OnClientEvent:Connect(function(kind,data)
  if kind=="TraversalMotion" then self:receive(data) end
 end)
 RunService:BindToRenderStep("DontDropTraversalMotion",Enum.RenderPriority.Camera.Value-1,function()
  self:update(workspace:GetServerTimeNow())
 end)
end
return Motion
