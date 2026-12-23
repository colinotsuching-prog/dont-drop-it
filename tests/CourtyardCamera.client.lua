-- Focused Studio checks for the newly authored courtyard collision proxies.
local player=game.Players.LocalPlayer
local solver=require(player.PlayerScripts.DontDropClient.CameraCollisionController)
local camera=workspace.CurrentCamera
local oldSubject,oldType,oldFrame,oldFocus=camera.CameraSubject,camera.CameraType,camera.CFrame,camera.Focus
local anchor=Instance.new("Part");anchor.Anchored=true;anchor.CanCollide=false;anchor.CanQuery=false;anchor.Transparency=1;anchor.Parent=workspace
local results={}
local function check(name,condition)
 table.insert(results,{name=name,passed=condition});assert(condition,name)
end
local ok,err=xpcall(function()
 camera.CameraType=Enum.CameraType.Custom;camera.CameraSubject=anchor
 local function v(x,y,z) return Vector3.new(x,y,z+2000) end
 local cases={
  {"Board backing",v(0,7,-45),v(0,7,-55)},
  {"Pavilion post",v(-24,5,-43.2),v(-16,5,-43.2)},
  {"Board pavilion roof",v(0,12,-49),v(0,24,-49)},
  {"Side pavilion roof",v(43,10,-9),v(43,23,-9)},
  {"Bench seat",v(21,1.85,26),v(21,1.85,34)},
  {"Bench back",v(21,3.15,28),v(21,3.15,35)},
  {"Courtyard ground",v(0,4,18),v(0,-4,24)},
 }
 for _,case in ipairs(cases) do
  solver:reset();anchor.Position=case[2];camera.Focus=CFrame.new(case[2]);camera.CFrame=CFrame.lookAt(case[3],case[2]);solver:update(1/60)
  check(case[1].." obstructs camera",solver.Debug.Obstructed)
  check(case[1].." leaves camera clear",solver:clear(camera.CFrame.Position,solver.Debug.Radius))
 end
end,debug.traceback)
camera.CameraSubject=oldSubject;camera.CameraType=oldType;camera.CFrame=oldFrame;camera.Focus=oldFocus;anchor:Destroy();solver:reset()
game.ReplicatedStorage:SetAttribute("CourtyardCameraQA",game:GetService("HttpService"):JSONEncode({passed=ok,error=err,checks=results}))
