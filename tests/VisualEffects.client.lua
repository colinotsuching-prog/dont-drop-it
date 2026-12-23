-- Inject into PlayerScripts in an isolated Studio playtest, after the lab is ready.
local Run=game:GetService("RunService");if not Run:IsStudio()then return end
local client=game.Players.LocalPlayer:WaitForChild("PlayerScripts"):WaitForChild("DontDropClient")
assert(client:WaitForChild("DontDropVFXLabQA",60),"VFX lab did not initialize")
local player=game.Players.LocalPlayer
local deadline=os.clock()+30
while not player:GetAttribute("DDBalloonReady") and os.clock()<deadline do task.wait(.1) end
task.wait(1)
local Lab=require(client.VFXLab);local FX=require(client.Effects);local Loader=require(client.VisualAssetLoader)
local report={checks={}};local function check(name,ok,detail)report.checks[#report.checks+1]={name=name,passed=ok,detail=detail};assert(ok,name)end
-- A minimized Studio window can stop RenderStepped while PreSimulation
-- still runs. Advance the actual lab replay on Heartbeat in that case.
local lastFrame=os.clock()
local render=Run.RenderStepped:Connect(function()lastFrame=os.clock() end)
local frame=Run.Heartbeat:Connect(function(dt)
 if Lab.Open and os.clock()-lastFrame>.12 then
  report.simulatedSteps=(report.simulatedSteps or 0)+1
  Lab:update(dt)
 end
end)
local clientErrors={}
local listen=game:GetService("LogService").MessageOut:Connect(function(message,kind)
 if kind==Enum.MessageType.MessageError and message:find("DontDropClient") then table.insert(clientErrors,message) end
end)
local success,err=xpcall(function()
 Lab.Looping=false;if not Lab.Open then Lab:open()end
 Lab.Root.Visible=false;Lab.Button.Visible=false;Lab.UI:toast("Checking VFX previews. Controls return when finished.")
 local untilAt=os.clock()+15;while not Lab.Balloon and os.clock()<untilAt do task.wait(.1)end
 check("Lab uses actual character and balloon",Lab.Character~=nil and Lab.Balloon~=nil)
 check("Preview waits for the normalized R15 avatar",Lab.Character:GetAttribute("DDStandardAvatar")==true and Lab.Character:GetAttribute("DDHeightReady")==true and Lab.Character.Humanoid.RigType==Enum.HumanoidRigType.R15)
 FX.Settings.VFXQuality="High";FX.Settings.LowEffects=false;FX.Settings.VFXIntensity=1
 task.wait(1.5)
 local animationOnly={Idle=true,Walk=true,Run=true,Slide=true,Ability=true}
 local dtByName={Charge=2.15,Overcharge=2.15,["Balloon pop"]=1.1,["Enhanced bounce"]=.8,WallBounce=1.64,MidairHit=.84,Victory=1.53,BalloonSplit=4.85,LongArms=5.66}
 local clips=0
 for index,name in Lab.Choices do
  workspace:SetAttribute("DDPreviewAt",name)
  local before=FX.Runtime.Emitted
  Lab:play(name)
  local start=os.clock()
  local peak=0
  local action=false
  local maxTime=dtByName[name] or (Lab.Swing and 1.08 or .69)
  repeat
   Run.Heartbeat:Wait()
   local stats=FX.Runtime:stats()
   peak=math.max(peak,stats.Jobs)
   action=action or Lab.Motion.Actions[Lab.Id]~=nil
   assert(stats.Active<=80 and stats.Meshes<=18 and stats.Lights<=2 and stats.Ghosts<=6,"Limits on "..name)
   if os.clock()-start>.08 then
    for _,p in FX.Folder:GetDescendants() do
     if p:IsA("BasePart") then assert(not p.CanCollide and not p.CanTouch and not p.CanQuery,"VFX must never collide: "..p.Name) end
    end
   end
  until os.clock()-start>maxTime
  if animationOnly[name] then
   check("Played pose: "..name,action)
  else
   check("Preview runs: "..name,peak>0 and (FX.Runtime.Emitted>before or name=="Vault" or name=="Jump"),{Peak=peak,Particles=FX.Runtime.Emitted-before})
  end
  if Lab.Swing then
   check("Hand contact: "..name,Lab.ContactAt~=nil and Lab.ImpactPower==Lab.Swing.Power)
  end
  if name=="Balloon pop" then check("Popped",Lab.Popped and not Lab.Balloon.Parent) end
  if name=="WallBounce" or name=="Enhanced bounce" then check("Bounced: "..name,Lab.Bounced) end
  clips=index
 end
 check("All previews complete",clips==50,clips)
 workspace:SetAttribute("DDPreviewAt","Resource checks")
 Lab:play("Idle");task.wait(2)
 local count=0;for name,p in Loader.Meshes do count+=1;check("Textured custom mesh: "..name,p:IsA("MeshPart")and p.TextureContent~=Content.none and p.DoubleSided and not p.CanCollide)end
 check("Thirteen Blender mesh templates loaded",count==13,count)
 check("No texture load failures",next(Loader.Failures)==nil,Loader.Failures)
 for texture,grid in require(game.ReplicatedStorage.DontDrop.VisualAssets).Flipbooks do
  local anchor=FX.Runtime:emit(texture,Lab.Origin,Color3.new(1,1,1),1,0,4,.3,Vector3.yAxis)
  task.wait(.05);local emitter=anchor.Origin:FindFirstChild(texture)
  check("Flipbook layout: "..texture,emitter.FlipbookLayout==(grid==8 and Enum.ParticleFlipbookLayout.Grid8x8 or Enum.ParticleFlipbookLayout.Grid4x4))
 end
 task.wait(.5)
 local Placement=require(client.VFXPlacement)
 local floor=Placement.floorFrame(Lab.Origin,FX.Folder,Lab.Character)
 check("Ground effects follow elevated preview floor",math.abs(floor.Position.Y-(Lab.Origin.Y-2.93))<.02,floor.Position.Y)
 local ramp=Instance.new("Part");ramp.Size=Vector3.new(8,.5,8);ramp.CFrame=CFrame.new(Lab.Origin+Vector3.new(9,1,0))*CFrame.Angles(0,0,.25);ramp.Anchored=true;ramp.CanCollide=false;ramp.Parent=Lab.Stage
 local slope=Placement.floorFrame(ramp.Position+Vector3.new(0,4,0),FX.Folder,Lab.Character)
 check("Pressure wave aligns to sloped surfaces",slope.UpVector:Dot(ramp.CFrame.UpVector)>.999);ramp:Destroy()
 local center=Lab.Origin+Vector3.new(0,2,-3.5);local contact=Placement.contact(center,Vector3.new(0,0,-1),Lab.Character);local delta=contact-center
 check("Contact flash sits outside balloon body",(delta.X/1.5)^2+(delta.Y/1.88)^2+(delta.Z/1.5)^2>1)
 local orbit=FX.Runtime:orbit(Lab.Origin,Color3.new(1,1,1),3,.4,{EndRadius=.2,Turns=1})
 local first=orbit.Origin.Position;task.wait(.12)
 check("Orbit attachments move along curved paths",(orbit.Origin.Position-first).Magnitude>1)
 task.wait(.6);check("Orbit trail releases its pooled anchor",orbit.Parent==nil)
 for _,name in Lab.Choices do assert(not name:match("^Trail: "), "Retired trail in lab") end
 check("Fallback motion meshes stay in a bounded pool",#FX.Runtime.StreakPool<=18)
 FX.Settings.VFXIntensity=.35
 local faded=FX.Runtime:emit("Flash",Lab.Origin,Color3.new(1,1,1),1,0,1,.2,Vector3.yAxis);task.wait(.04)
 check("Intensity reduces particle opacity",faded.Origin.Flash.Transparency.Keypoints[2].Value>.7)
 FX.Settings.VFXIntensity=1;task.wait(.4)
 for _,quality in {"Low","Medium","High"}do
  FX.Settings.VFXQuality=quality
  for _=1,8 do FX:play({Kind="Hit",Position=Lab.Origin+Vector3.new(0,2,-3),Direction=Vector3.new(0,0,-1),Power=1})end
  task.wait(.12);local stats=FX.Runtime:stats();local limits=FX.Runtime:quality()
  check("Resource caps: "..quality,stats.Active<=limits.Anchors and stats.Meshes<=limits.Meshes and stats.Lights<=limits.Lights,stats)
  task.wait(1.3)
 end
 FX.Settings.ReducedFlashes=true;FX.Runtime:light(Lab.Origin,Color3.new(1,1,1));check("Reduced flashes suppress light",FX.Runtime.Lights==0)
 FX.Settings.VFXIntensity=0;local before=FX.Runtime.Emitted;FX:play({Kind="Hit",Position=Lab.Origin,Power=1});task.wait(.2);check("Zero intensity suppresses bursts",FX.Runtime.Emitted==before)
 task.wait(1);local stats=FX.Runtime:stats();check("Temporary effects fully cleaned up",stats.Active==0 and stats.Meshes==0 and stats.Ghosts==0 and stats.Lights==0 and stats.Jobs==0,stats)
 check("No client runtime errors",#clientErrors==0,clientErrors)
 for _,anchor in FX.Runtime.Pool do
  assert(#anchor.Origin:GetChildren()<=1,"Pooled emitter growth")
 end
 report.final=stats;Lab:close()
end,debug.traceback)
listen:Disconnect();render:Disconnect();frame:Disconnect()
Lab.Root.Visible=Lab.Open;Lab.Button.Visible=not Lab.Open
report.passed=success;report.error=err
workspace:SetAttribute("DontDropVisualQA",game.HttpService:JSONEncode(report))
print("DON'T DROP visual QA",success,#report.checks)
