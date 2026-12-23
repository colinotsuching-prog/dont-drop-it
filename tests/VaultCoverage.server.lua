-- Exhaustive live-map approach audit using actual collision geometry and normalized avatar.
local World=require(game.ServerScriptService.DontDropServer.World)
local probeSource=game.ReplicatedStorage.DontDrop.Traversal:Clone();probeSource.Name="TraversalAudit";probeSource.Parent=game.ReplicatedStorage.DontDrop
local Probe=require(probeSource)
local player=game.Players:GetPlayers()[1];local character=player.Character
local root=character.HumanoidRootPart;local humanoid=character.Humanoid
local original,anchored=root.CFrame,root.Anchored;root.Anchored=true
local standing=humanoid.HipHeight+root.Size.Y*.5
local results={Maps={}};local fixture
local ok,err=xpcall(function()
 for _,name in ipairs({'Classroom','Living Room','Supermarket','Gym','Lobby'})do
  fixture=World.build(name,Vector3.new(500,0,0),workspace)
  local ray=RaycastParams.new();ray.FilterType=Enum.RaycastFilterType.Include;ray.FilterDescendantsInstances={fixture};ray.RespectCanCollide=true
  local tagged={};for _,p in fixture:GetDescendants()do if p:IsA('BasePart')and p:HasTag('DDTraversal')then tagged[#tagged+1]=p end end
  local report={Objects=#tagged,Reachable=0,Routes=0,Missed={}}
  for index,p in ipairs(tagged)do
   local successes=0
   for i=0,7 do
    local angle=i*math.pi/4;local outward=p.CFrame:VectorToWorldSpace(Vector3.new(math.cos(angle),0,math.sin(angle)));outward=Vector3.new(outward.X,0,outward.Z).Unit
    local edge=math.min(math.abs(math.cos(angle))>.001 and p.Size.X*.5/math.abs(math.cos(angle))or math.huge,math.abs(math.sin(angle))>.001 and p.Size.Z*.5/math.abs(math.sin(angle))or math.huge)
    local start=p.Position+outward*(edge+2.6)
    local ground=workspace:Raycast(Vector3.new(start.X,p.Position.Y+p.Size.Y*.5+5,start.Z),Vector3.new(0,-20,0),ray)
    if ground and ground.Normal.Y>.9 then
     local point=Vector3.new(start.X,ground.Position.Y+standing+.04,start.Z)
     root.CFrame=CFrame.lookAt(point,point+outward);root.AssemblyLinearVelocity=Vector3.zero;humanoid:Move(Vector3.zero)
     local plan=Probe.find(character,fixture,'Vault',-outward)
     if plan and table.find(plan.Obstacles,p)then successes+=1;report.Routes+=1 end
    end
   end
   if successes>0 then report.Reachable+=1 else report.Missed[#report.Missed+1]={Name=p.Name,Position=tostring(p.Position-Vector3.new(500,0,0)),Size=tostring(p.Size)}end
   if index%8==0 then task.wait()end
  end
  results.Maps[name]=report;fixture:Destroy();fixture=nil;task.wait()
 end
end,debug.traceback)
if fixture then fixture:Destroy()end
root.CFrame=original;root.Anchored=anchored;root.AssemblyLinearVelocity=Vector3.zero
probeSource:Destroy()
results.Error=not ok and err or nil
workspace:SetAttribute('DontDropVaultCoverage',game:GetService('HttpService'):JSONEncode(results))
