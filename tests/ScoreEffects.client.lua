-- Run locally in Studio Play, from the lobby.
assert(game:GetService("RunService"):IsStudio() and game.PlaceId==0)
local player=game.Players.LocalPlayer
local hook=player.PlayerScripts.DontDropClient:WaitForChild("DontDropVFXLabQA",8)
local models=workspace.DontDropLocalEffects
local lab=hook:Invoke("Open")
assert(lab.Open and #lab.Scores==5)
hook:Invoke("Loop",false)
hook:Invoke("Clean",true)
local counts={}
for angle=1,4 do
 hook:Invoke("Angle",angle)
 for i,name in lab.Scores do
  local result=hook:Invoke("Play",name)
  assert(result.ScoreIndex==i and result.Angle==angle and result.Clean)
  task.wait(.68)
  local scene=assert(models:FindFirstChild("Score · "..name),name)
  local parts,lit,sheets,curves=0,0,0,0
  for _,o in scene:GetDescendants() do
   if o:IsA("BasePart") then
    assert(o.Anchored and not(o.CanCollide or o.CanQuery or o.CanTouch))
   end
   if o:IsA("MeshPart") then
    parts+=1
    if o.Transparency<1 then lit+=1 end
   elseif o:IsA("ParticleEmitter") and o.FlipbookLayout==Enum.ParticleFlipbookLayout.Grid4x4 then
    sheets+=1
   elseif o:IsA("Beam") and o.Enabled and o.Name=="Filament" and o.CurveSize0>0 then
    curves+=1
   end
  end
  if name=="Black Hole" then
   local core=assert(scene:FindFirstChild("Event horizon"))
   assert(core.Transparency<1 and core.Color==Color3.new(0,0,0) and curves>=6,name)
   assert(sheets==0,"Unexpected external flipbooks in the Blender playback")
  else
   assert(lit>0 and sheets>0,name)
  end
  for _,other in models:GetChildren() do
   assert(not other.Name:match("^Score · ") or other==scene,"Overlapping previews")
  end
  counts[name]={Meshes=parts,Sheets=sheets,Curves=curves}
 end
end
task.wait(2.2)
assert(not workspace.CurrentCamera:FindFirstChild("Score bloom"))
for _,o in models:GetChildren() do assert(not o.Name:match("^Score · "),"Orphaned effect") end
hook:Invoke("Clean",false)
hook:Invoke("Play","Normal hit")
hook:Invoke("Close")
assert(not workspace:FindFirstChild("DontDropVFXPreviewStage"))
return game.HttpService:JSONEncode({Angles=4,Views=20,High=counts})
