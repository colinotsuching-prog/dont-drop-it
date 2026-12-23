-- In Studio Play, exercise the actual scaled collision geometry with a separate rig.
assert(game:GetService("RunService"):IsStudio())
local server=game.ServerScriptService.DontDropServer
local W=require(server.World)
local Loft=require(server.Loft)
local Traversal=require(server.TraversalService)
local Probe=require(game.ReplicatedStorage.DontDrop.Traversal)
local player=game.Players:GetPlayers()[1]
local template=player.Character
local prior=template.Archivable
template.Archivable=true
local rig=template:Clone()
template.Archivable=prior
for _,v in rig:GetDescendants() do if v:IsA("BaseScript") then v:Destroy() end end
local root,hum=rig.HumanoidRootPart,rig.Humanoid
root.Anchored=true
rig.Parent=workspace
local standing=hum.HipHeight+root.Size.Y*.5+.04
local home=Vector3.new(-710,0,0)
local V,X,Z=Vector3.new,Vector3.xAxis,Vector3.zAxis
local m,c,s
local result={Passed=0,Failures={}}
local function check(label,value,detail)
 if value then result.Passed+=1 else table.insert(result.Failures,label.." "..tostring(detail or "")) end
end
local function arena(name,multiplier)
 if m then m:Destroy() end
 m,c=W.build(name,home,workspace.DontDropWorld,multiplier)
 s=m:GetScale()
end
local function place(pos,d)
 root.Anchored=true
 local p=home+pos*s+Vector3.yAxis*standing
 root.CFrame=CFrame.lookAt(p,p-d)
 root.AssemblyLinearVelocity=Vector3.zero
end
local function vault(label,pos,d,target)
 place(pos,d)
 local plan=Probe.find(rig,c,"Vault",d)
 check(label,plan and plan.Obstacle.Name==target and not plan.LandingOnTop and plan.Direction:Dot(d)>.99,
  plan and plan.Obstacle.Name.." "..tostring((plan.Finish-home)/s))
 return plan
end
local function radial(target,center,halfX,halfZ)
 for i=0,7 do
  local d=V(math.cos(i*math.pi/4),0,math.sin(i*math.pi/4))
  local edge=math.min(halfX/math.abs(d.X),halfZ/math.abs(d.Z))
  vault(target.." "..i,center-d*(edge+3),d,target)
 end
end
local ok,err=xpcall(function()
 for _,multiplier in {1,1.2} do
  arena("Classroom",multiplier)
  radial("Vault Pair0_0",V(0,0,-.19),5.24,4.28)
  local function mount(target,pos,d)
   place(pos,d)
   local p=Probe.find(rig,c,"Vault",d)
   check(target.." "..multiplier,p and p.Obstacle.Name==target and p.Direction:Dot(d)>.95,p and p.Obstacle.Name)
  end
  mount("Tall classroom bookcase",V(-25,0,36),Z)
  mount("Fixed cubby storage",V(29,0,0),X)
  mount("Vault Teacher",V(0,0,-29),-Z)
  for _,gap in {.55,.8,1,1.35,2} do
   vault("close desk "..gap,V(-2.72,0,-4.47-gap/s),Z,"Vault Pair0_0")
  end
  arena("Supermarket",multiplier)
  radial("Produce island",V(0,0,2),6,4)
  mount("Tall juice shelving",V(35,0,9),X)
  mount("Tall rear produce display",V(3,0,-32),-Z)
  mount("Tall drink fridge",V(33.5,0,-32),-Z)
  for _,gap in {.55,.8,1,1.35,2} do
   vault("close produce "..gap,V(0,0,-2-gap/s),Z,"Produce island")
  end
  arena("Gym",multiplier)
  mount("Basket support",V(46,0,0),X)
  vault("guardrail to benches",V(-28,0,30.6),Z,"Front guardrail")
  vault("guardrail to court",V(-28,1.64,35.54),-Z,"Front guardrail")
  for _,k in {-.7,.7} do
   vault("guardrail diagonal "..k,V(-28,0,31),V(k,0,1).Unit,"Front guardrail")
   vault("return diagonal "..k,V(-28,1.64,35.54),V(k,0,-1).Unit,"Front guardrail")
  end
  for i=0,6 do
   for _,side in {-1,1} do
    local h=1.64+i*1.08-(side>0 and .54 or 0)
    vault("aisle "..i.." "..side,V(-16+side*3,h,35.54+i*1.86),-X*side,"Aisle rail")
   end
  end
  arena("Living Room",multiplier)
  mount("Gallery bookcase",V(19.4,16.1,-27),-Z)
  for _,k in {-1,0,1} do
   vault("balcony to court "..k,V(0,16.1,-19),V(k,0,1).Unit,"Rear gallery rail safety")
  end
  for _,gap in {.55,.8,1,1.35,2} do
   vault("close gallery "..gap,V(0,16.1,-16.73-gap/s),Z,"Rear gallery rail safety")
  end
  vault("dining set",V(29,0,2),-Z,"Vault Dining")
  vault("counter and stools",V(-5,0,-9),-Z,"Vault Island")
  local actor={UserId=-999,IsBot=true,Character=rig}
  local entry={Alive=true}
  local round={sendClient=function()end,Phase="Playing",World={Collision=c},Entries={[actor]=entry},Remote={FireAllClients=function()end}}
  check("visual pad",m.Art:FindFirstChild("Loft launcher",true))
  check("no staircase",not c:FindFirstChild("Floor stair 1"))
  place(V(-27,.5,0),-Z);root.Anchored=false
  check("outside",not Loft.launch(round,actor,entry,root,hum,os.clock()))
  place(V(-27,.5,-6),-Z);root.Anchored=false;root:SetNetworkOwner(nil);task.wait(.2)
  local plan=Loft.launch(round,actor,entry,root,hum,os.clock())
  check("launch",plan and Traversal.bounce(round,actor,plan))
  if plan then
   task.wait(plan.Duration+.17)
   check("landed",not root.Anchored and (root.Position-plan.Finish).Magnitude<.4,tostring(root.Position-plan.Finish)..hum:GetState().Name..hum.FloorMaterial.Name)
  end
  Traversal.Cooldowns[actor]=nil
 end
end,debug.traceback)
if m then m:Destroy() end
rig:Destroy()
if not ok then error(err) end
return game.HttpService:JSONEncode(result)
