-- Run this LocalScript in Studio after the classroom has loaded.
local Run=game:GetService("RunService")
if not Run:IsStudio() then return end
local player=game.Players.LocalPlayer
local solver=require(player.PlayerScripts.DontDropClient.CameraCollisionController)
local camera=workspace.CurrentCamera
local oldSubject,oldType,oldFrame,oldFocus=camera.CameraSubject,camera.CameraType,camera.CFrame,camera.Focus
local anchor=Instance.new("Part");anchor.Name="Camera QA anchor";anchor.Anchored=true;anchor.CanCollide=false;anchor.CanQuery=false;anchor.Transparency=1;anchor.Parent=workspace
local results={}
local function check(name,passed,detail)
 table.insert(results,{name=name,passed=passed,detail=detail});assert(passed,name)
end
local ok,err=xpcall(function()
 camera.CameraType=Enum.CameraType.Custom;camera.CameraSubject=anchor
 local cases={
  {"Opaque wall with transparent proxy",Vector3.new(54,5,24),Vector3.new(70,7,24)},
  {"Chair seat",Vector3.new(-39,2,-15.144),Vector3.new(-31,2,-15.144)},
  {"Chair back",Vector3.new(-39,3,-14.178),Vector3.new(-31,3,-14.178)},
  {"Tabletop at camera height",Vector3.new(-40,3.15,-18),Vector3.new(-30,3.15,-18)},
  {"Floor",Vector3.new(0,4,24),Vector3.new(0,-4,30)},
  {"Ceiling",Vector3.new(0,30,24),Vector3.new(0,42,30)},
  {"Wall corner",Vector3.new(54,5,43),Vector3.new(69,6,57)},
  {"Shift-lock focus inside wall",Vector3.new(58,5,24),Vector3.new(70,6,24),Vector3.new(60,5,24)},
 }
 for _,case in ipairs(cases) do
  solver:reset();anchor.Position=case[2];camera.Focus=CFrame.new(case[4] or case[2]);camera.CFrame=CFrame.lookAt(case[3],case[4] or case[2]);solver:update(1/60)
  local d=solver.Debug
  check(case[1].." obstructs camera",d.Obstructed,{Wanted=d.Wanted,Allowed=d.Allowed})
  check(case[1].." leaves camera volume clear",solver:clear(camera.CFrame.Position,d.Radius))
 end
 anchor.Position=Vector3.new(0,6,24);camera.Focus=CFrame.new(anchor.Position)
 solver:reset();camera.CFrame=CFrame.lookAt(Vector3.new(0,6,34),anchor.Position);solver:update(1/60)
 check("Open space preserves zoom",math.abs(solver.Debug.Distance-10)<.001)
 local before=solver.Debug.Distance
 camera.CFrame=CFrame.lookAt(Vector3.new(0,6,44),anchor.Position);solver:update(1/60)
 check("Camera eases outward without a cut",solver.Debug.Distance>before and solver.Debug.Distance<20)
 local near=Vector3.new(60,5,24);local escaped,valid=solver:escape(near,.5)
 check("Initial overlap resolves before sweep",valid and solver:clear(escaped,.5))
end,debug.traceback)
camera.CameraSubject=oldSubject;camera.CameraType=oldType;camera.CFrame=oldFrame;camera.Focus=oldFocus;anchor:Destroy();solver:reset()
game.ReplicatedStorage:SetAttribute("CameraCollisionQA",game:GetService("HttpService"):JSONEncode({passed=ok,error=err,checks=results}))
