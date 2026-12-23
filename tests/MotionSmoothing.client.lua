local Client=game.Players.LocalPlayer.PlayerScripts:WaitForChild("DontDropClient")
local Motion=require(Client.TraversalMotion)
local Shared=game.ReplicatedStorage.DontDrop
local Clip=require(Shared.VaultMotionData)
local Sampler=require(Client.VaultPoseSampler).new(Clip)
local results={Passed=0,Failures={},Vaults=0,Slides=0,RenderSamples=0,MaxRouteError=0,MaxAngularSeam=0}
local function check(name,ok,detail)
 if ok then results.Passed+=1 else table.insert(results.Failures,{Name=name,Detail=tostring(detail)})end
end
local function log(cf)
 -- atan2 remains accurate for these tiny finite differences; acos(trace)
 -- quantizes near identity because CFrame matrix entries are float32.
 local _,_,_,xx,xy,xz,yx,yy,yz,zx,zy,zz=cf:GetComponents()
 local v=Vector3.new(zy-yz,xz-zx,yx-xy)*.5
 return v.Magnitude<1e-8 and Vector3.zero or v.Unit*math.atan2(v.Magnitude,(xx+yy+zz-1)*.5)
end
local step=1/(#Clip.Frames-1);local eps=step*.002
for i=2,#Clip.Frames-1 do
 local t=(i-1)*step;local a,b,c=Sampler:sample(t-eps),Sampler:sample(t),Sampler:sample(t+eps)
 for bone,cf in pairs(b)do
  local seam=(log(a[bone]:Inverse()*cf)/eps-log(cf:Inverse()*c[bone])/eps).Magnitude
  results.MaxAngularSeam=math.max(results.MaxAngularSeam,seam)
 end
end
check("Captured vault has continuous joint velocity",results.MaxAngularSeam<.5,results.MaxAngularSeam)
for index,frame in ipairs(Sampler.Frames)do
 local sampled=Sampler:sample((index-1)*step)
 for bone,cf in pairs(frame)do check("Cubic interpolation retains the authored pose",log(cf:Inverse()*sampled[bone]).Magnitude<.001)end
end
local Probe=require(Shared.Traversal)
local function count(kind,data)
 if kind=="TraversalMotion" and not data.Ended then
  if data.Plan.Kind=="Vault"then results.Vaults+=1 else results.Slides+=1 end
 end
end
local connection=Shared.Action.OnClientEvent:Connect(count)
game:GetService("RunService"):BindToRenderStep("MotionQASample",Enum.RenderPriority.Camera.Value+1,function()
 local now=workspace:GetServerTimeNow()
 for _,state in pairs(Motion.Active)do
  if now-state.Received>.1 then
   local p=Probe.point(state.Plan,(now-state.Started)/state.Plan.Duration)
   results.MaxRouteError=math.max(results.MaxRouteError,(state.Root.Position-p).Magnitude)
   results.RenderSamples+=1
  end
 end
end)
local hook=Instance.new("BindableFunction");hook.Name="MotionSmoothingQA";hook.Parent=Client
hook.OnInvoke=function()
 connection:Disconnect();game:GetService("RunService"):UnbindFromRenderStep("MotionQASample")
 check("Real vault and slide packets reach client",results.Vaults>0 and results.Slides>0)
 check("Render frames follow approved path smoothly",results.RenderSamples>5 and results.MaxRouteError<.08,results.MaxRouteError)
 check("Completed traversal leaves no render override",next(Motion.Active)==nil)
 return results
end
workspace:SetAttribute("DontDropMotionClientReady",true)
