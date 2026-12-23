-- Local Studio client test. Exercise the same assets as players with editable art disabled.
if game.PlaceId~=0 or not game:GetService("RunService"):IsStudio() then return end
local shared=game.ReplicatedStorage.DontDrop
local assets=require(shared.VisualAssets)
local provider=game:GetService("ContentProvider")
local gui=Instance.new("ScreenGui")
gui.Name="HostedArtProbes"
gui.Parent=game.Players.LocalPlayer.PlayerGui
local report={Images=0,Particles=0,Balloons=0,Failures={}}
local probes,keys={},{}
for _,group in {assets.Icons,assets.Textures} do
 for name,id in group do
  local probe=Instance.new("ImageLabel")
  probe.Image=id
  probe.Size=UDim2.fromOffset(1,1)
  probe.BackgroundTransparency=1
  probe.Parent=gui
  keys[probe]=name
  table.insert(probes,probe)
 end
end
local function load(items,category)
 local failures={}
 provider:PreloadAsync(items,function(id,status)
  if status~=Enum.AssetFetchStatus.Success then
   failures[id]=status.Name
  end
 end)
 if category=="Images" then
  local deadline=os.clock()+5
  repeat
   task.wait(.05)
   local ready=true
   for _,label in items do if not label.IsLoaded then ready=false;break end end
  until ready or os.clock()>deadline
 end
 for _,item in items do
  local id
  if item:IsA("ImageLabel") then id=item.Image
  elseif item:IsA("MeshPart") then id=item.MeshId
  else id=item.Texture end
  if failures[id] or (item:IsA("ImageLabel") and not item.IsLoaded) then
   table.insert(report.Failures,keys[item].." "..tostring(failures[id] or "not loaded"))
  else report[category]+=1 end
  item:Destroy()
 end
 for id,status in failures do table.insert(report.Failures,id.." "..status) end
end
load(probes,"Images")
gui:Destroy()
local particles={}
for name,id in assets.Textures do
 if name:match("^Trail") then
  local emitter=Instance.new("ParticleEmitter")
  emitter.Enabled=false
  emitter.Texture=id
  keys[emitter]=name
  table.insert(particles,emitter)
 end
end
load(particles,"Particles")
local meshes={}
for _,mesh in shared.PublishedArt.Balloons:GetChildren() do
 assert(mesh:IsA("MeshPart") and mesh.TextureID==assets.Textures.BalloonPalette and mesh.MeshId:match("^rbxassetid://%d+$"))
 local copy=mesh:Clone()
 keys[copy]=copy.Name
 table.insert(meshes,copy)
end
load(meshes,"Balloons")
report.Passed=#report.Failures==0 and report.Images==46 and report.Particles==12 and report.Balloons==33
return game.HttpService:JSONEncode(report)
