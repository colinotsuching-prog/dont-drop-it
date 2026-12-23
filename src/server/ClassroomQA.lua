-- Every intended vault item must have at least one safe route in the actual map.
local QA={}
function QA.run(World,player,check)
 local Probe=require(game.ReplicatedStorage.DontDrop.Traversal)
 local root=player.Character.HumanoidRootPart;local hum=player.Character.Humanoid
 local before,anchored=root.CFrame,root.Anchored;root.Anchored=true
 local standing=hum.HipHeight+root.Size.Y/2+.04
 local counts={Desks=0,Chairs=0,TeacherTables=0,Benches=0}
 local ok,err=xpcall(function()
  for _,p in ipairs(World.Collision:GetChildren())do
   local kind=({['Maple rounded desk']='Desks',['Molded chair seat']='Chairs',['Teacher desk top']='TeacherTables',['Bench seat']='Benches'})[p.Name]
   if not kind then continue end
   counts[kind]+=1
   local valid=false
   for _,axis in ipairs({Vector3.zAxis,-Vector3.zAxis,Vector3.xAxis,-Vector3.xAxis})do
    for _,gap in ipairs({2.5,3.2,4})do
     local half=(axis.X~=0 and p.Size.X or p.Size.Z)/2
     local pos=Vector3.new(p.Position.X,standing,p.Position.Z)+axis*(half+gap)
     -- Face away: eligibility must depend on a safe nearby route, not facing.
     root.CFrame=CFrame.lookAt(pos,pos+axis);root.AssemblyLinearVelocity=Vector3.zero;hum:Move(Vector3.zero,false)
     local plan=Probe.find(player.Character,World.Root,'Vault')
     if plan and table.find(plan.Obstacles,p) then valid=true;break end
    end
    if valid then break end
   end
   check('Classroom '..kind..' '..counts[kind]..' has a safe any-facing vault',valid,tostring(p.Position))
   task.wait()
  end
  check('All 18 student desks are checked',counts.Desks==18)
  check('All 19 student and teacher chairs are checked',counts.Chairs==19)
  check('Teacher table and reading bench are checked',counts.TeacherTables==1 and counts.Benches==1)
 end,debug.traceback)
 root.CFrame=before;root.Anchored=anchored
 if not ok then error(err)end
end
return QA
