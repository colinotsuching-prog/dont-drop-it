-- Studio client. Sample the actual clips and a remote runner without moving
-- a player or firing any remotes.
local modules=game.Players.LocalPlayer.PlayerScripts:WaitForChild("DontDropClient")
local run=require(modules.UniversalRun)
local sampler=require(modules.VaultPoseSampler).new(require(game.ReplicatedStorage.DontDrop.VaultMotionData))
local samples,plants=0,0
for _,r6 in {true,false} do
 for _,right in {true,false} do
  local lead=right and "RightUpperLeg" or "LeftUpperLeg"
  local trail=right and "LeftUpperLeg" or "RightUpperLeg"
  local peak=sampler:running(.45,right,r6)
  assert(peak[lead].UpVector.Z-peak[trail].UpVector.Z>.6,"Legs tuck together")
  local previous=sampler:running(0,right,r6)
  for i=1,60 do
   local pose=sampler:running(i/60,right,r6)
   local delta=0
   for bone,cf in pose do
    assert(cf.Position.Magnitude<.001,"Vault adds duplicate root travel")
    local _,angle=(previous[bone]:Inverse()*cf):ToAxisAngle()
    assert(angle<math.rad(20),"Joint snap on "..bone)
    delta+=(cf.UpVector-previous[bone].UpVector).Magnitude
   end
   assert(delta>.01,"Frozen pose")
   samples+=1
   previous=pose
  end
 end
end

for _,hz in {30,60,120} do
 for _,velocity in {Vector3.new(0,0,-24),Vector3.new(18,0,0),Vector3.new(0,0,12)} do
  for _,stride in {.32,math.pi+.32} do
   local character={DDTraversing="Vault",DDTraverseVelocity=velocity}
   function character:GetAttribute(key)return self[key]end
   local rig={Character=character,Stride=stride,RunWeight=1,Pace=velocity.Magnitude}
   local hum={Health=100,MoveDirection=Vector3.zero,FloorMaterial=Enum.Material.Air}
   local root={CFrame=CFrame.identity,AssemblyLinearVelocity=Vector3.zero}
   local vault={Started=10,Duration=.4}
   for i=1,math.round(hz*vault.Duration) do
    local _,weight=run.sample(rig,hum,root,1/hz,vault,vault.Started+i/hz)
    assert(weight>.99 and math.abs(rig.Pace-velocity.Magnitude)<.001,"Remote stride stalled")
   end
   local foot=rig.VaultRight and 1 or -1
   assert(math.cos(rig.Stride)*foot>.999,"Wrong landing foot")
   local landed=rig.Stride
   hum.FloorMaterial=Enum.Material.Wood
   root.AssemblyLinearVelocity=velocity
   character.DDTraversing=nil
   local _,weight=run.sample(rig,hum,root,1/hz)
   assert(weight>.99 and math.abs(rig.Stride-landed)>.001,"Broke stride after landing")
   plants+=1
  end
 end
end
return {PoseFrames=samples,RunningLandings=plants}
