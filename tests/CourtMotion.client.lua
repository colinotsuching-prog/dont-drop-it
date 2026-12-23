-- Execute on a Studio client after spawning. No remote messages or avatar changes.
local modules=game.Players.LocalPlayer.PlayerScripts:WaitForChild("DontDropClient")
local court=require(modules.CourtMotion)
local count,steps,worst=0,0,0
for name,clip in pairs(court.Clips) do
 count+=1
 local previous=court.sample(name,0)
 for step=1,math.ceil(60*clip.Duration) do
  local nextPose=court.sample(name,math.min(step/60,clip.Duration))
  for _,bone in ipairs(clip.Bones) do
   local a,b=previous[bone],nextPose[bone]
   local _,angle=(a:Inverse()*b):ToAxisAngle()
   assert(angle==angle and angle<math.rad(50),name.." step at "..step.." on "..bone)
   assert(math.abs(b.RightVector:Cross(b.UpVector):Dot(-b.LookVector)-1)<.001,name.." invalid rotation")
   worst=math.max(worst,math.deg(angle))
   steps+=1
  end
  previous=nextPose
 end
end
for _,case in ipairs({{"Tap",.15},{"Hit",.55},{"PowerHit",1}}) do
 local clip=court.Clips[case[1]]
 local expected=court.sample(case[1],clip.Markers.Contact).RightUpperArm
 for _,delay in ipairs({.08,.13,.18}) do
  local atContact=court.strike(case[2],delay,delay).RightUpperArm
  local _,angle=(expected:Inverse()*atContact):ToAxisAngle()
  assert(angle<.001,case[1].." failed retiming")
 end
end
-- Strike animation must keep advancing immediately after contact for
-- tap, blended, normal, power and overcharged strikes on all refresh rates.
local samples=0
for _,power in ipairs({.1,.32,.55,.82,1,2}) do
 local duration=court.strikeDuration(power,.13)
 assert(duration>=.499 and duration<=.741)
 for _,hz in ipairs({30,60,120}) do
  local previous=court.strike(power,.13,.13).RightUpperArm
  for i=1,math.floor(.1*hz) do
   local current=court.strike(power,.13+i/hz,.13).RightUpperArm
   assert((current.LookVector-previous.LookVector).Magnitude>.00001,"swing paused after contact at "..power.." / "..hz)
   samples+=1
   previous=current
  end
 end
end
assert(count==20)
return string.format("PASS %d actions, %d joint steps, peak %.1f degrees/frame, 9 contact retimes, %d post-contact samples",count,steps,worst,samples)
