-- Run in an idle Studio client with no active court. No remote events or profile edits.
local run=game:GetService("RunService")
assert(run:IsStudio() and run:IsRunning() and run:IsClient())
local player=game.Players.LocalPlayer
local client=player.PlayerScripts:WaitForChild("DontDropClient",10)
local clock=require(client.TimeStopFX)
local duration=require(game.ReplicatedStorage.DontDrop.AbilityDefinitions).ById.TimeStop.Duration
local audio=require(client.AudioController)
local previous=audio.play
assert(not player.PlayerGui:FindFirstChild("Chronostasis"))
local fx={Folder=Instance.new("Folder",workspace),Runtime={},Settings={}}
local emitter=Instance.new("ParticleEmitter",fx.Folder)
emitter.Rate=0
emitter.TimeScale=.62
local ok,result=xpcall(function()
 if not audio.Initialized then audio.play=function()end end
 local pos=player.Character:GetPivot().Position
 local now=workspace:GetServerTimeNow()
 local packet={Kind="TimeStop",Started=now,Until=now+duration,Target=pos+Vector3.new(0,2,2),Position=pos,Characters={},UserId=player.UserId}
 clock.start(fx,packet)
 local beam=Instance.new("Beam")
 beam.TextureSpeed=-2
 beam.Parent=fx.Folder
 task.wait(.44)
 local s=assert(fx.Stasis)
 assert(emitter.TimeScale==0 and beam.TextureSpeed==0 and fx.Runtime.Suspended)
 local angle=s.Dial.Second.Rotation
 task.wait(.22)
 assert(angle==s.Dial.Second.Rotation and angle==180)
 assert(s.Caption.Text=="TIME STOP" and duration==4)
 clock.event(fx,{Kind="TimeResume",Until=packet.Until-1})
 assert(fx.Stasis==s and fx.Runtime.Suspended and s.Caption.Text=="TIME STOP")
 clock.event(fx,{Kind="TimeResume",Until=packet.Until})
 assert(not fx.Stasis and not fx.Runtime.Suspended and s.Caption.Text=="TIME RESUMES")
 assert(math.abs(emitter.TimeScale-.62)<.001 and beam.TextureSpeed==-2)
 task.wait(.55)
 assert(not fx.TimeView and not s.Screen.Parent and not s.World.Parent and not s.Blur.Parent and not s.Grade.Parent)
 fx.Settings.ReducedMotion=true
 packet.Started=workspace:GetServerTimeNow()
 packet.Until=packet.Started+duration
 clock.start(fx,packet)
 assert(not fx.Stasis.Lens and #fx.Stasis.Ripples==0)
 clock.clear(fx)
 assert(not fx.TimeView and not fx.Runtime.Suspended and math.abs(emitter.TimeScale-.62)<.001)
 return "PASS: particles and new beams, four-second stop, hand stop, stale event, resume, cleanup and reduced motion"
end,debug.traceback)
clock.clear(fx)
fx.Folder:Destroy()
audio.play=previous
assert(ok,result)
return result
