-- Local +Z is the room-facing side of the inset along the concourse.
local Run = game:GetService("RunService")
local Import = require(script.Parent.ArcadeImport)
local Station = {}
local V, CF = Vector3.new, CFrame.new
local function part(parent,name,cf,size,solid)
 local p=Instance.new("Part")
 p.Anchored=true
 p.CanTouch=false
 p.CanCollide=solid
 p.CanQuery=solid
 p.Transparency=1
 p.CastShadow=false
 p.Name=name
 p.CFrame=cf
 p.Size=size
 p.Parent=parent
 return p
end

local function native(model,base)
 local shell=Instance.new("Model")
 shell.Name="PressSurfaces"
 for _,r in require(script.Parent.PressSurfaces) do
  local name,shape,pos,size,hex=table.unpack(r)
  local cf=base*CF(pos)
  if shape=="Front" then cf*=CFrame.Angles(0,math.pi/2,0)
  elseif shape=="Post" then cf*=CFrame.Angles(0,0,math.pi/2) end
  local p=part(shell,name,cf,size,false)
  p.Shape=shape=="Block" and Enum.PartType.Block or shape=="Ball" and Enum.PartType.Ball or Enum.PartType.Cylinder
  p.Color=Color3.fromHex(hex)
  p.Transparency=name=="Optical dome" and .8 or 0
  p.Material=hex=="FFF2C1" and Enum.Material.Neon or Enum.Material.SmoothPlastic
  p.CastShadow=shape=="Block"
 end
 local a,b=V(-4.6,2.09,-.04),V(-5.32,4.54,.06)
 local handle=part(shell,"Handle",base*CFrame.lookAt((a+b)/2,b)*CFrame.Angles(0,math.pi/2,0),V((b-a).Magnitude,.218,.218),false)
 handle.Shape=Enum.PartType.Cylinder
 handle.Color=Color3.fromHex("F3C66E")
 handle.Transparency=0
 shell.Parent=model
 return shell
end

function Station.build(lobby,origin)
 local base=CF(origin+V(27.393198,0,-20.642255)*lobby:GetScale())*CFrame.Angles(0,math.rad(-53),0)*CF(0,0,3.45)
 local model=Instance.new("Model")
 model.Name="AbilityStation"
 model:SetAttribute("Base",base)
 part(model,"Cabinet",base*CF(0,1.56,0),V(8.85,3.12,4.96),true)
 part(model,"Dome",base*CF(0,5.56,0),V(4.32,4.85,3.83),true)
 for _,s in {-1,1} do part(model,"Projector",base*CF(s*3.22,4.74,-1.08),V(1.68,3.5,.95),true) end
 local ledge=part(model,"Reader",base*CF(0,2.38,2.87),V(.1,.1,.1),false)
 local prompt=Instance.new("ProximityPrompt")
 prompt.Name="LobbyPrompt"
 prompt.ActionText="Open ability lab"
 prompt.ObjectText="Abilities"
 prompt:SetAttribute("DontDropPanel","Roll")
 prompt.KeyboardKeyCode=Enum.KeyCode.E
 prompt.GamepadKeyCode=Enum.KeyCode.ButtonX
 prompt.MaxActivationDistance=10
 prompt.RequiresLineOfSight=false
 prompt.Parent=ledge
 local shell=native(model,base)
 model.Parent=lobby
 if Run:IsRunning() and not (game.ReplicatedStorage.DontDrop:GetAttribute("DDNativeVisuals") or game.ReplicatedStorage.DontDrop:GetAttribute("DDNativeMeshes")) then
  task.defer(function()
   local ok,art=pcall(Import.build,"AbilityPress",Vector3.zero)
   if not ok then return end
   if not model.Parent then art:Destroy();return end
   for _,surface in art:GetChildren() do surface.CFrame=base*surface.CFrame end
   art.Parent=model
   shell:Destroy()
  end)
 end
 return model
end
return Station
