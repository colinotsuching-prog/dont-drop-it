-- Run in a Studio lobby. Step the real player on a detached stage, without
-- mutating a profile or firing a server event. No wait for a live match.
assert(game:GetService("RunService"):IsStudio())
local scripts=game.Players.LocalPlayer.PlayerScripts:WaitForChild("DontDropClient",10)
local Scores=require(scripts.ScoreEffects)
local catalog=require(game.ReplicatedStorage.DontDrop.CosmeticCatalog)
local point=Vector3.new(17.5,3,-34)
local stage=Instance.new("Folder")
local fx={Folder=stage,Runtime={},Settings={}}
local time,cues,step,finish
function fx.Runtime:job(duration,update,cleanup)
 assert(duration==2.5,"Wrong score duration")
 step,finish=update,cleanup
end
function fx:sound(kind,p)
 assert(p==point,"Sound is off contact")
 if kind=="HitBass" then table.insert(cues,time) end
end
local function run()
 local report={}
 for _,row in catalog.Scores do
  local singular=row.Id=="Eventide"
  assert(Scores.Names[row.Order]==row.Name)
  for _,quality in {"High","Low","Live","Reduced"} do
   fx.Settings={VFXQuality=quality,ReducedMotion=quality=="Reduced"}
   time,cues=0,{}
   assert(Scores.play(fx,{Index=row.Order,Point=point,Radius=21,Height=18,
    Preview=true,Live=quality=="Live"})==2.5,row.Name)
   local scene=assert(stage:FindFirstChild("Score · "..row.Name))
   assert(scene.Contact.Position==point,"Drop moved")
   local initial=#scene:GetDescendants()
   for frame=0,150 do
    time=frame/60
    step(frame/150)
    if frame==63 and quality~="Reduced" then
     if singular then
      local core=assert(scene:FindFirstChild("Event horizon"))
      assert(core.Position.X==point.X and core.Position.Z==point.Z and core.Position.Y>point.Y)
      assert(core.Size.X>6 and core.Transparency<1)
     else
      local lit=0
      for _,p in scene:GetChildren() do
       if p:IsA("BasePart") and p.Transparency<1 then lit+=1 end
      end
      assert(lit>=2,"Missing score geometry")
     end
    end
   end
   assert(#scene:GetDescendants()==initial,"Instances leaked during playback")
   if quality=="Reduced" then
    assert(#cues==0 and not scene:FindFirstChildWhichIsA("Beam",true))
   else
    assert(#cues==((singular or (row.Id=="Stormforge" and quality~="Live")) and 2 or 1))
    assert(math.abs(cues[1]-(singular and .3 or .4))<.018)
    if singular then assert(math.abs(cues[2]-2.1)<.018) end
   end
   finish()
   assert(#stage:GetChildren()==0,"Unreleased score")
  end
  table.insert(report,row.Name)
 end
 return report
end
local ok,result=xpcall(run,debug.traceback)
Scores.stop()
stage:Destroy()
assert(ok,result)
return game.HttpService:JSONEncode({FramesPerShot=151,Modes=4,Passed=result})
