-- Integration checks against the actual Blender produce islands and their aisles.
local QA={}
function QA.run(World,player,check)
 local Probe=require(game.ReplicatedStorage.DontDrop.Traversal)
 local scale=World.Arena:GetScale()
 check("Market uses the expanded play scale",math.abs(scale-1.08)<.001,scale)
 local root=player.Character.HumanoidRootPart;local hum=player.Character.Humanoid
 local saved,anchored=root.CFrame,root.Anchored;root.Anchored=true
 local standing=hum.HipHeight+root.Size.Y*.5+.04
 local count=0
 local ok,err=xpcall(function()
  for _,p in ipairs(World.Collision:GetChildren())do
   if p.Name~="Produce island"then continue end
   count+=1
   check("Produce island "..count.." matches the enlarged mesh height",math.abs(p.Position.Y+p.Size.Y/2-3.96*scale)<.01)
   for index=0,7 do
    local angle=index*math.pi/4;local outward=Vector3.new(math.cos(angle),0,math.sin(angle))
    local edge=math.min(math.abs(outward.X)>.001 and p.Size.X*.5/math.abs(outward.X)or math.huge,
     math.abs(outward.Z)>.001 and p.Size.Z*.5/math.abs(outward.Z)or math.huge)
    local pos=Vector3.new(p.Position.X,standing,p.Position.Z)+outward*(edge+2.5)
    root.CFrame=CFrame.lookAt(pos,pos+outward);root.AssemblyLinearVelocity=Vector3.zero;hum:Move(Vector3.zero,false)
    local plan=Probe.find(player.Character,World.Root,"Vault",-outward)
    check("Produce island "..count.." vault approach "..index*45,plan~=nil and table.find(plan.Obstacles,p)~=nil)
   end
   task.wait()
  end
  check("Market has nine produce islands",count==9)
  check("Market has at least sixteen clear spawn positions",#World.SpawnPoints>=16,#World.SpawnPoints)
 end,debug.traceback)
 root.CFrame=saved;root.Anchored=anchored
 if not ok then error(err)end
end
return QA
