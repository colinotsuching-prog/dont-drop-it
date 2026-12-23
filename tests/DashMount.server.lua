-- Run on an isolated rig in Studio Play. The real player stays in the lobby.
assert(game:GetService("RunService"):IsStudio())
local shared=game.ReplicatedStorage.DontDrop
local server=game.ServerScriptService.DontDropServer
local Traversal=require(server.TraversalService)
local Session=require(server.MatchSession)
local Probe=require(shared.Traversal)
local config=require(shared.Config)
local template=game.Players:GetPlayers()[1].Character
local original=template.Archivable
template.Archivable=true
local model=template:Clone()
template.Archivable=original
local root,hum=model.HumanoidRootPart,model.Humanoid
local home=Vector3.new(-640,0,0)
local geometry=Instance.new("Folder")
geometry.Name="DashMountFixtures"
geometry.Parent=workspace.DontDropWorld
local actor={UserId=-901,IsBot=true,Character=model}
local entry={Alive=true}
local packets={}
local session=setmetatable({Phase="Playing",Entries={[actor]=entry},
 Remote={FireAllClients=function(_,kind,data)
  if kind=="TraversalMotion" and data.Plan then table.insert(packets,data.Plan) end
 end}},Session)
local report={Passed=0,Failures={}}
local function check(name,value)
 if value then report.Passed+=1 else table.insert(report.Failures,name) end
end
local function fixture(pos,size)
 local p=Instance.new("Part")
 p.Anchored=true;p.Position=home+pos;p.Size=size;p.Parent=geometry
 return p
end
local ok,message=xpcall(function()
 for _,child in model:GetDescendants() do
  if child:IsA("BaseScript") then child:Destroy() end
 end
 model.Name="DashTester"
 local standing=hum.HipHeight+root.Size.Y*.5+.04
 local function position(offset)
  root.CFrame=CFrame.new(home+Vector3.new(offset.X,standing,offset.Z))
  root.AssemblyLinearVelocity=Vector3.zero
  root.AssemblyAngularVelocity=Vector3.zero
  entry.DashUntil=0
 end
 fixture(Vector3.new(0,-.5,0),Vector3.new(90,1,90))
 local desk=fixture(Vector3.new(0,3,0),Vector3.new(6,.5,4))
 desk:AddTag("DDTraversal")
 root.Anchored=true
 position(Vector3.xAxis*10)
 model.Parent=workspace
 local range=Traversal.dashRange(config.DashSpeed)
 report.MountRange=range
 -- Measure reach from the near face, independently of the obstacle's depth.
 -- The clone faces -Z, so this is also a valid approach for a forward slide.
 local function atGap(gap)
  position(Vector3.zAxis*(desk.Size.Z*.5+gap))
 end
 desk:SetAttribute("SlideUnder",true)
 atGap(4.4)
 local slide=Probe.find(model,geometry,"Slide")
 check("Slide still works within 4.5 studs",slide and slide.Obstacle==desk)
 atGap(4.6)
 check("Slide keeps its 4.5 stud limit",not Probe.find(model,geometry,"Slide"))
 atGap(6.4)
 local vault=Probe.find(model,geometry,"Vault",-Vector3.zAxis)
 check("Regular vault reaches 6.4 studs",vault and vault.Obstacle==desk)
 desk:SetAttribute("SlideUnder",nil)
 desk:SetAttribute("SeparateTier",true)
 local tier=Probe.find(model,geometry,"Vault",-Vector3.zAxis)
 check("Tagged tier also gets extended vault reach",tier and tier.Obstacle==desk)
 desk:SetAttribute("SeparateTier",nil)
 atGap(6.6)
 check("Regular vault stops beyond 6.5 studs",not Probe.find(model,geometry,"Vault",-Vector3.zAxis))
 -- Getting close to a long bench end should not require approaching its center.
 local oldSize=desk.Size
 desk.Size=Vector3.new(56,.5,4)
 position(Vector3.new(23,0,8.3))
 local bench=Probe.find(model,geometry,"Vault",-Vector3.zAxis)
 check("Vault reaches far end of a long bench",bench and bench.Obstacle==desk)
 desk.Size=oldSize
 local originalPosition=desk.Position
 local oldLimit=config.AvatarHeight*.8+.05
 local function setTop(y)
  desk.Position=home+Vector3.yAxis*(y-desk.Size.Y*.5)
 end
 atGap(4.4)
 desk:SetAttribute("SlideUnder",true)
 setTop(oldLimit+.60)
 local high=Probe.find(model,geometry,"Vault",-Vector3.zAxis)
 check("Vault clears the taller obstacle",high and high.Obstacle==desk and high.Apex-standing>oldLimit+.60)
 check("Slide keeps its original height limit",not Probe.find(model,geometry,"Slide"))
 setTop(oldLimit+.70)
 check("Vault rejects heights beyond the extra .65 studs",not Probe.find(model,geometry,"Vault",-Vector3.zAxis))
 desk:SetAttribute("SlideUnder",nil)
 desk.Position=originalPosition
 for i=0,7 do
  local angle=i*math.pi/4
  local outward=Vector3.new(math.cos(angle),0,math.sin(angle))
  position(outward*10)
  local plan=Probe.dashPlan(model,geometry,-outward,range)
  check("Supported approach "..i,plan and plan.Obstacle==desk and plan.LandingOnTop)
  check("Preserves heading "..i,plan and plan.Direction:Dot(-outward)>.999)
  local away,clear=Probe.dashPlan(model,geometry,outward,range)
  check("No reverse snap "..i,not away and clear==range)
 end
 position(Vector3.xAxis*19)
 local farMount=Probe.dashPlan(model,geometry,-Vector3.xAxis,range)
 check("Reach distant desk",farMount and farMount.Obstacle==desk and farMount.LandingOnTop)
 position(Vector3.xAxis*(range+5))
 check("Reject out-of-range",not Probe.dashPlan(model,geometry,-Vector3.xAxis,range))
 -- A straight body sweep (1.05 studs on either side) misses here.
 -- Both approaches must still finish on supported ground within the desk.
 local edge=desk.Size.Z*.5+1.35
 for _,side in {-1,1} do
  position(Vector3.new(10,0,edge*side))
  local assist=Probe.dashPlan(model,geometry,-Vector3.xAxis,range)
  check("Near miss mounts desk from side "..side,assist and assist.Obstacle==desk and assist.LandingOnTop)
  if assist then
   local localFinish=desk.CFrame:PointToObjectSpace(assist.Finish)
   check("Assist stays within 25 degrees "..side,assist.Direction:Dot(-Vector3.xAxis)>=math.cos(math.rad(25)))
   check("Assisted landing has support "..side,math.abs(localFinish.Z)<desk.Size.Z*.5
    and math.abs(localFinish.X)<desk.Size.X*.5 and math.abs(assist.Finish.Y-standing-3.25)<.05)
  end
 end
 position(Vector3.new(10,0,desk.Size.Z*.5+2.1))
 local wide,clear=Probe.dashPlan(model,geometry,-Vector3.xAxis,range)
 check("Wide miss continues straight",not wide and clear==range)
 position(Vector3.xAxis*10)
 local wall=fixture(Vector3.new(6,4,0),Vector3.new(.4,8,10))
 local blocked,distance=Probe.dashPlan(model,geometry,-Vector3.xAxis,range)
 check("Wall clips dash before furniture",not blocked and distance<4)
 position(Vector3.new(10,0,edge))
 local clipped,stop=Probe.dashPlan(model,geometry,-Vector3.xAxis,range)
 check("Near miss cannot snap through a wall",not clipped and stop<4)
 -- A wall just outside the body blocks the assisted route only.
 wall.Size=Vector3.new(.4,8,4)
 local beside,beyond=Probe.dashPlan(model,geometry,-Vector3.xAxis,range)
 check("Adjacent wall blocks assistance but leaves straight dash clear",not beside and beyond==range)
 wall:Destroy()
 position(Vector3.xAxis*10)
 local ceiling=fixture(Vector3.new(0,8,0),Vector3.new(12,.4,10))
 check("Reject low headroom",not Probe.dashPlan(model,geometry,-Vector3.xAxis,range))
 ceiling:Destroy()
 position(Vector3.xAxis*19)
 root.Anchored=false;root:SetNetworkOwner(nil)
 task.wait(.3)
 report.PreMount={Position=tostring(root.Position-home),Status=hum:GetState().Name,Surface=hum.FloorMaterial.Name}
 check("Match dash accepted",session:dash(actor,-Vector3.xAxis))
 check("Real mount motion packet",#packets==1 and packets[1].LandingOnTop)
 if packets[1] then
  for _,t in {.1,.5,1} do
   check("Preserve sideways facing "..t, Probe.frame(packets[1],t).LookVector:Dot(-Vector3.zAxis)>.99)
  end
 end
 check("Reject duplicate dash",not session:dash(actor,-Vector3.xAxis))
 task.wait(.62)
 report.Mount={
  Target=packets[1] and tostring(packets[1].Finish-home), Actual=tostring(root.Position-home),
  Velocity=tostring(root.AssemblyLinearVelocity),Status=hum:GetState().Name,Standing=standing,
  Surface=hum.FloorMaterial.Name, Health=hum.Health,Owner=tostring(root:GetNetworkOwner()),
 }
 check("Lands on desk",math.abs(root.Position.Y-standing-3.25)<.28 and math.abs(root.Position.X-home.X)<2.9)
 check("Free after mounting",not root.Anchored and not model:GetAttribute("DDTraversing") and not Traversal.Active[actor])
 position(Vector3.zAxis*15)
 local from=root.Position
 check("Free dash accepted",session:dash(actor,Vector3.xAxis))
 task.wait(.34)
 report.FlatDistance=(root.Position-from):Dot(Vector3.xAxis)
 check("Extended burst",report.FlatDistance>21 and not root:FindFirstChild("DDDashBoost"))
 check("Dash cooldown holds",not session:dash(actor,Vector3.xAxis))
 position(-Vector3.xAxis*5.6)
 Traversal.Cooldowns[actor]=nil
 local plan=Probe.find(model,geometry,"Vault",Vector3.xAxis)
 check("Standing push-off travels at run speed",plan and math.abs((plan.Finish-plan.Start):Dot(plan.Direction)/plan.Duration-hum.WalkSpeed)<.01)
 check("Quick Vault",Traversal.activate(session,actor,"Vault",true,Vector3.xAxis))
 local duration=model:GetAttribute("DDTraverseDuration")
 check("Quick Vault is faster",plan and duration and duration<plan.Duration)
 task.wait(.60)
 check("Free after vault",not root.Anchored and not model:GetAttribute("DDTraversing") and not Traversal.Active[actor])

 -- Entry, flight and release should all keep the actual incoming speed,
 -- including partial stick input, a faster style and a sprint into a vault.
 for _,speed in {16,30,33.6,44} do
  position(-Vector3.xAxis*8)
  root.AssemblyLinearVelocity=Vector3.xAxis*speed
  Traversal.Cooldowns[actor]=nil
  local auto,enabled=hum.AutoRotate,hum.EvaluateStateMachine
  local success=Traversal.activate(session,actor,"Vault",false,Vector3.xAxis)
  check("Moving vault accepted at "..speed,success)
  if not success then continue end
  local plan=Traversal.Active[actor]
  local start=root.Position.X
  local length=plan.Finish.X-plan.Start.X
  check("Timing follows distance and speed",math.abs(length/plan.Duration-speed)<.01)
  local consistent=true
  local steps=0
  repeat
   local x=root.Position.X
   if x<start-.001 or root.Anchored or math.abs(root.AssemblyLinearVelocity.X-speed)>.1 then consistent=false end
   steps+=1
   start=x
   game:GetService("RunService").Heartbeat:Wait()
  until not Traversal.Active[actor] or steps>500
  check("Continuous horizontal momentum at "..speed,consistent and steps>2)
  check("Release speed at "..speed,math.abs(root.AssemblyLinearVelocity.X-speed)<.1)
  check("Normal controls restored at "..speed,not root.Anchored and hum.AutoRotate==auto
   and hum.EvaluateStateMachine==enabled and not model:GetAttribute("DDTraverseVelocity"))
 end
end,debug.traceback)
Traversal.remove(actor)
model:Destroy()
geometry:Destroy()
if not ok then table.insert(report.Failures,message) end
return game:GetService("HttpService"):JSONEncode(report)
