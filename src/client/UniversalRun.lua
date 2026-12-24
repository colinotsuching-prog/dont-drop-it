-- The shared walk, run and sprint cycles use the same alternating foot-plant
-- times. A single travel phase keeps the supporting foot as the pace changes.
local Run={}
local Court=require(script.Parent.CourtMotion)
local function blend(x)
 local t=math.clamp(x,0,1)
 return t*t*(3-2*t)
end
local function gait(phase,pace)
 local t=phase*Court.Clips.Run.Duration
 if pace<=7 then return Court.sample("Walk",t) end
 if pace<14 then return Court.blend(Court.sample("Walk",t),Court.sample("Run",t),blend((pace-7)/7)) end
 if pace>=24 then return Court.sample("Sprint",t) end
 if pace>18 then return Court.blend(Court.sample("Run",t),Court.sample("Sprint",t),blend((pace-18)/6)) end
 return Court.sample("Run",t)
end
-- The recorded walk is restrained and reads as stiff on a blocky body. Widen
-- the arms and chest only: legs and pelvis keep the plants made in Blender.
local arms={"RightUpperArm","LeftUpperArm"}
local function widen(pose,bone,amount)
 local value=pose[bone]
 if not value then return end
 local axis,angle=value:ToAxisAngle()
 pose[bone]=CFrame.new(value.Position)*CFrame.fromAxisAngle(axis,angle*amount)
end
local function character(pose,pace)
 local slow=1-blend((pace-8)/10)
 for _,bone in arms do widen(pose,bone,1.12+.38*slow) end
 widen(pose,"UpperTorso",1.15+.55*slow)
 -- Turn the head back by the chest's yaw, so the eyes stay on the balloon.
 local chest=pose.UpperTorso
 if chest then
  local _,yaw=chest:ToOrientation()
  pose.Head=CFrame.Angles(0,-yaw*.6,0)*(pose.Head or CFrame.identity)
 end
 return pose
end
function Run.sample(rig,humanoid,root,dt,vault,now)
 local traversal=rig.Character:GetAttribute("DDTraversing")
 -- MoveDirection is local input and can be zero even at speed. Use the
 -- actual travel vector for the runner, other players and spectators.
 local carry=vault~=nil or traversal=="Vault"
 local travel=vault and vault.Velocity or carry and rig.Character:GetAttribute("DDTraverseVelocity") or root.AssemblyLinearVelocity
 local velocity=root.CFrame:VectorToObjectSpace(travel)
 local speed=Vector2.new(velocity.X,velocity.Z).Magnitude
 local allowed=humanoid.Health>0 and not humanoid.Sit and not humanoid.PlatformStand
  and (carry or (humanoid.FloorMaterial~=Enum.Material.Air and not root.Anchored and not traversal))
 local target=allowed and math.clamp((speed-.5)/3,0,1)or 0
 local alpha=1-math.exp(-14*math.clamp(dt,0,.1))
 rig.RunWeight=(rig.RunWeight or 0)+(target-(rig.RunWeight or 0))*alpha
 if rig.RunWeight<.001 then return nil,rig.RunWeight end
 if target>0 then
  local paced=math.min(speed,32)
  rig.Pace=(rig.Pace or 0)+(paced-(rig.Pace or 0))*alpha
  rig.Strafe=(rig.Strafe or 0)+(velocity.X/speed-(rig.Strafe or 0))*alpha
  local strideLength=6+3*blend((paced-5)/10)+3.8*blend((paced-14)/12)
  local backwards=velocity.Z>.45*speed
  local turn=backwards and -1 or 1
  rig.Facing=(rig.Facing or turn)+(turn-(rig.Facing or turn))*alpha
  local rate=paced/strideLength*turn*2*math.pi
  rig.Stride=(rig.Stride+math.clamp(dt,0,.1)*rate)%(2*math.pi)
  if vault then
   -- Foot plants in all three gaits are half a cycle apart. Choose the
   -- nearest one once and ease the small phase correction in midair.
   if rig.VaultStart~=vault.Started then
    local nextPhase=rig.Stride+rate*math.max(0,vault.Started+vault.Duration-now)
    local plant=math.round(nextPhase/math.pi)
    rig.VaultStart=vault.Started
    rig.VaultRight=plant%2==0
    rig.VaultOffset=plant*math.pi-nextPhase
    rig.AppliedOffset=0
   end
   local phase=(now-vault.Started)/vault.Duration
   local offset=rig.VaultOffset*blend((phase-.22)/.43)
   rig.Stride=(rig.Stride+offset-rig.AppliedOffset)%(2*math.pi)
   rig.AppliedOffset=offset
  end
 end
 local pose=character(gait(rig.Stride/(2*math.pi),rig.Pace or 0),rig.Pace or 0)
 local lateral=rig.Strafe or 0
 if math.abs(lateral)>.01 then
  for _,leg in ipairs({"RightUpperLeg","LeftUpperLeg"}) do
   local pitch,yaw,roll=pose[leg]:ToOrientation()
   pose[leg]=CFrame.fromOrientation(pitch*(1-.67*math.abs(lateral)),yaw,
     roll+pitch*lateral*(rig.Facing or 1)*.66)
  end
 end
 return pose,rig.RunWeight
end
return Run
