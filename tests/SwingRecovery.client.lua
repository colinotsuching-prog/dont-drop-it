-- Temporary Studio LocalScript in StarterPlayerScripts. Watches a real
-- server-confirmed strike without changing the swing or character.
local RunService=game:GetService("RunService")
if not RunService:IsStudio() then return end
local player=game.Players.LocalPlayer
local client=player.PlayerScripts:WaitForChild("DontDropClient")
local motion=require(client:WaitForChild("MotionController"))
local id=player.UserId
local latest
game.ReplicatedStorage:WaitForChild("DontDrop"):WaitForChild("Action").OnClientEvent:Connect(function(kind,data)
 if kind=="Effect" and data.Kind=="Hit" and data.UserId==id then
  latest=workspace:GetServerTimeNow()
 end
end)
local last
RunService.PostSimulation:Connect(function()
 local action,rig=motion.Actions[id],motion.Rigs[id]
 if not action or action.Name~="Hit" or last==action or not rig then return end
 last=action
 local sampleCount,still,travel,steps=0,0,0,0
 local prev,anchored,root=nil,false,rig.Character.HumanoidRootPart
 local stride=rig.Stride
 local joint=rig.Motors.RightUpperArm.Joint
 local origin=root.Position
 repeat
  local elapsed=workspace:GetServerTimeNow()-action.Started
  if action.ContactAt and elapsed<.32 then
   local current=joint.Transform
   if prev then
    sampleCount+=1
    if (current.LookVector-prev.LookVector).Magnitude<.00001 then still+=1 end
   end
   prev=current
  end
  if rig.Stride~=stride then steps+=1 end
  stride=rig.Stride
  travel=math.max(travel,(root.Position-origin).Magnitude)
  anchored=anchored or root.Anchored
  RunService.PostSimulation:Wait()
 until motion.Actions[id]~=action
 task.wait(.12)
 local report={frames=sampleCount,paused=still,anchored=anchored,power=action.Power,
  strideFrames=steps,travel=travel,weight=rig.Weights.RightUpperArm,contact=action.ContactAt and action.ContactAt-action.Started,
  duration=action.Duration,confirmed=latest~=nil and latest>action.Started}
 report.passed=sampleCount>1 and still==0 and report.confirmed and not anchored and report.weight<.02
 player:SetAttribute("SwingRecovery",game.HttpService:JSONEncode(report))
end)
