-- Local +Z is the room-facing side of the inset along the concourse.
local Run = game:GetService("RunService")
local Import = require(script.Parent.ArcadeImport)
local Kit = require(script.Parent.Kit)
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

-- The enchanted fountain. Numbers mirror art/rebuild/manifest/ability_fountain.json.
-- Every piece shares one frame on the ground; its front steps are local -Z.
local fountainKit={"ability_fountain","ability_fountain_water","ability_fountain_balloon","ability_fountain_galaxy",
 "ability_fountain_shards","ability_charm","ability_lantern"}
local glow={glow_violet="B25CFF",glow_teal="2FE6D0",glow_gold="FFC94A"}
local rings={{Count=4,Radius=4.95,Height=5.65,Speed=11,Start=38},{Count=3,Radius=4.15,Height=9,Speed=-15,Start=90}}
local lanterns={{V(-4.054,2.58,-2.533),58,"FF8FD2"},{V(3.767,2.58,-2.943),-52,"FFC94A"},{V(-.665,2.58,4.734),172,"5CF0DC"}}
local function hasFountain()
 for _,name in fountainKit do if not Kit.has(name)then return false end end
 return true
end
-- Glow parts are plain Neon. The night sky inside the balloon is a one-sided
-- shell facing inwards, so it must never be double sided or cast a shadow.
local function dress(piece,tint)
 for _,p in piece:GetDescendants()do
  if p:IsA("BasePart")then
   local color=glow[p.Name]
   if color then
    local skin=p:FindFirstChildOfClass("SurfaceAppearance")
    if skin then skin:Destroy()end
    p.Material=Enum.Material.Neon
    p.Color=Color3.fromHex(tint or color)
    p.CastShadow=false
   elseif p.Name=="starwater" or p.Name=="balloon_dream"then
    p.CastShadow=false
    if p.Name=="starwater"then pcall(function()p.DoubleSided=false end)end
   end
  end
 end
 return piece
end
local function fountain(model,frame)
 local art=Instance.new("Folder")
 art.Name="Fountain"
 for i=1,5 do dress(Kit.place(fountainKit[i],frame,art))end
 local charms=0
 for _,ring in rings do
  charms+=ring.Count
  for i=1,ring.Count do
   local a=math.rad(ring.Start+360*(i-1)/ring.Count)
   local at=V(math.cos(a)*ring.Radius,ring.Height,-math.sin(a)*ring.Radius)
   local charm=dress(Kit.place("ability_charm",frame*CFrame.lookAt(at,at*V(2,1,2)),art))
   charm:SetAttribute("Angle",a)
   charm:SetAttribute("Radius",ring.Radius)
   charm:SetAttribute("Height",ring.Height)
   charm:SetAttribute("Speed",ring.Speed)
  end
 end
 for _,row in lanterns do
  dress(Kit.place("ability_lantern",frame*CF(row[1])*CFrame.Angles(0,math.rad(row[2]),0),art),row[3])
 end
 art.Parent=model
 for _,row in {{"Plinth",.22,.44,10.5},{"Basin",1.5,2.2,9.72}}do
  local p=Kit.block(model,row[1],V(row[3],row[4],row[4]),frame*CF(0,row[2],0)*CFrame.Angles(0,0,math.pi/2))
  p.Shape=Enum.PartType.Cylinder
 end
 Kit.block(model,"Step",V(4.6,.23,1.2),frame*CF(0,.115,-5.6))
 Kit.light(model,{name="WaterLight",pos={0,3.5,-1.2},color="7F6BFF",range=15,brightness=.9},frame)
 Kit.light(model,{name="GalaxyLight",pos={0,8.7,0},color="C77CFF",range=17,brightness=.77},frame)
 Kit.light(model,{name="FrontLight",pos={0,3.6,-5.6},color="43E6D4",range=9,brightness=.4},frame)
 model:SetAttribute("Fountain",true)
 model:SetAttribute("Charms",charms)
 model:SetAttribute("FountainFrame",frame)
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

-- "at" is optional: the fountain's ground frame (front = -Z) from a court layout.
function Station.build(lobby,origin,at)
 local base=CF(origin+V(27.393198,0,-20.642255)*lobby:GetScale())*CFrame.Angles(0,math.rad(-53),0)*CF(0,0,3.45)
 if at then base=at*CFrame.Angles(0,math.pi,0)end
 local model=Instance.new("Model")
 model.Name="AbilityStation"
 model:SetAttribute("Base",base)
 local magic=hasFountain()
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
 if magic then
  -- Centre the round basin in front of the old recess, or on the layout's own spot.
  local frame=at or base*CF(0,0,3)*CFrame.Angles(0,math.pi,0)
  ledge.CFrame=frame*CF(0,3,-4.95)
  prompt.ActionText="Make a wish"
  fountain(model,frame)
  model.Parent=lobby
  return model
 end
 part(model,"Cabinet",base*CF(0,1.56,0),V(8.85,3.12,4.96),true)
 part(model,"Dome",base*CF(0,5.56,0),V(4.32,4.85,3.83),true)
 for _,s in {-1,1} do part(model,"Projector",base*CF(s*3.22,4.74,-1.08),V(1.68,3.5,.95),true) end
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
