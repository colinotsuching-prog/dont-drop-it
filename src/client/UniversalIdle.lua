-- Shared ready stance for players and test bots, independent of avatar packs.
-- The pelvis/legs stay still: breathing never drags planted feet across the floor.
local Idle={}
local Court=require(script.Parent.CourtMotion)
function Idle.sample(rig,humanoid,root,dt,suppressed,reducedMotion)
 local speed=Vector2.new(root.AssemblyLinearVelocity.X,root.AssemblyLinearVelocity.Z).Magnitude
 local intent=humanoid.MoveDirection and humanoid.MoveDirection.Magnitude or 0
 local allowed=not suppressed and humanoid.Health>0 and not humanoid.Sit and not humanoid.PlatformStand
  and humanoid.FloorMaterial~=Enum.Material.Air and not rig.Character:GetAttribute("DDTraversing")
 local target=allowed and math.clamp(1-math.max(speed/1.5,intent),0,1)or 0
 local rate=target<(rig.IdleWeight or 0)and 16 or 9
 rig.IdleWeight=(rig.IdleWeight or 0)+(target-(rig.IdleWeight or 0))*(1-math.exp(-rate*math.clamp(dt,0,.1)))
 if rig.IdleWeight<.001 then return nil,rig.IdleWeight end
 local pose=Court.sample("Idle",reducedMotion and 0 or rig.Time)
 -- These six bones are intentionally unkeyed in Blender. Keep them at rest
 -- in game too, even when an avatar's native package shifts its footing.
 for _,side in ipairs({"Left","Right"}) do
  pose[side.."UpperLeg"]=CFrame.identity
  pose[side.."LowerLeg"]=CFrame.identity
  pose[side.."Foot"]=CFrame.identity
 end
 pose.LowerTorso=CFrame.identity
 return pose,rig.IdleWeight
end
return Idle
