-- Simulate a client with no hosted assets and no editable art. Clone only
-- modules so the real HUD, asset caches and gameplay stay untouched.
if game.PlaceId~=0 or not game:GetService("RunService"):IsStudio() then return end
local player=game.Players.LocalPlayer
local shared=game.ReplicatedStorage.DontDrop
local client=Instance.new("Folder")
client.Name="FallbackTestModules"
client.Parent=game.ReplicatedStorage
for _,module in player.PlayerScripts.DontDropClient:GetChildren() do
 if module:IsA("ModuleScript") then module:Clone().Parent=client end
end
require(client.CourtBalloonMeshes).hosted=function()return false end
local Visual=require(client.BalloonVisual)
local Split=require(client.BalloonSplitController)
local Loader=require(client.VisualAssetLoader)
Loader.publishedTexture=function()return nil end
local Runtime=require(client.VFXRuntime)
local folder=Instance.new("Folder")
folder.Name="NativeVisualsQA";folder.Parent=workspace
local report={Skins=0,Checks=0}
local function check(condition,detail)
 assert(condition,detail);report.Checks+=1
end
local runtime
local ok,err=xpcall(function()
 check(shared:GetAttribute("DDNativeVisuals")==true,"Enable DDNativeVisuals before Play")
 check(player:GetAttribute("DDBalloonReady")==true,"Balloon readiness gate never opened")
 local model=Visual.create(folder,"Classic")
 check(model:GetAttribute("NativeBalloon")==true,"Native model was not selected")
 check(model:FindFirstChild("BalloonKnot")and model:FindFirstChild("BalloonString")and model:FindFirstChild("BalloonGlint"),"Incomplete silhouette")
 local frame=CFrame.new(3,-80,0)*CFrame.Angles(.22,.72,.1)
 for _,item in require(shared.CosmeticCatalog).List do
  Visual.setSkin(model,item.Id)
  Visual.animate(model,frame,Vector3.new(.93,1.14,.93),1,Vector3.new(2,0,3))
  check((model.BalloonBody.Position-frame.Position).Magnitude<.01,"Body drift in "..item.Id)
  local patches=0
  for _,p in model:GetChildren()do
   check(p.Anchored and not p.CanQuery and not p.CanCollide and not p.CanTouch,"Cosmetic entered physics")
   if p:GetAttribute("BalloonPattern")then
    patches+=1;check(p:GetAttribute("PatternSkin")==item.Pattern and p.Transparency<1,"Stale pattern "..item.Id)
   end
  end
  check((patches>0)==(item.Pattern~="Smooth"and item.Pattern~="Metal"),"Missing or extra pattern "..item.Id)
  report.Skins+=1
 end
 local split=Split.new(folder);model:SetAttribute("Ready",true)
 local state={Started=0,Until=4,Right=Vector3.xAxis,Id="native"}
 for _,id in {"Watermelon","Smiley"}do
  Visual.setSkin(model,id);Visual.animate(model,frame,Vector3.one,2)
  split:update(model,frame.Position,true,state,2)
  check(#split.Copies==2 and #split.Copies[1].Parts==#model:GetChildren(),"Split lost details switching to "..id)
 end
 split:clear()
 local label=Instance.new("ImageLabel");label.Parent=folder
 label.Image="rbxasset://textures/particles/SquareParticle.png"
 Loader.apply(label,"ImageContent","Nav_Ability")
 Loader.apply(label,"ImageContent","Nav_Inventory")
 task.wait()
 check(label.Image==""and label:GetAttribute("DDMissingImage")==true and label:GetAttribute("DDImageName")=="Nav_Inventory","Missing icon kept prior image")
 runtime=Runtime.new(folder,function()return {VFXQuality="Low"}end)
 local at=workspace.CurrentCamera.CFrame.Position+workspace.CurrentCamera.CFrame.LookVector*8
 runtime:emit("SmokeFlipbook",at,Color3.new(1,1,1),1,1,.35,.12,Vector3.yAxis)
 runtime:mesh("WindRibbon",CFrame.new(at),Color3.new(1,1,1),.16,.4)
 runtime:beam(at,at+Vector3.xAxis,Color3.new(1,1,1),.12,.16,.1)
 task.wait(.05)
 check(runtime.Emitted>0 and folder:FindFirstChildWhichIsA("Trail",true)and folder:FindFirstChildWhichIsA("Beam",true),"Missing particle or ribbon")
 task.wait(.8)
 check(runtime.Active==0 and runtime.MeshActive==0 and #runtime.Jobs==0,"Effect leaked")
end,debug.traceback)
if runtime then
 runtime.Connection:Disconnect()
 for _,p in runtime.Pool do p:Destroy()end
end
folder:Destroy()
client:Destroy()
report.Passed=ok;report.Error=err
workspace:SetAttribute("DDNativeVisualQA",game.HttpService:JSONEncode(report))
return report
