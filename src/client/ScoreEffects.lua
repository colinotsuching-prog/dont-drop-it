local Run=game:GetService("RunService")
local Rig=require(script.Parent.ScoreRig)
local sequences=require(script.Parent.ScoreSequences)
local Scores={Names={},Duration=require(script.Parent.ScoreChoreography).Duration,preload=Rig.preload}
for i,sequence in sequences do Scores.Names[i]=sequence.Name end

local current
local function restoreCamera(scene)
 if scene.restore then scene.restore();scene.restore=nil end
end
local function release(scene)
 for _,sound in scene.sounds or {} do
  if sound.Parent then sound:Stop() end
 end
 if scene.bloom then scene.bloom:Destroy() end
 restoreCamera(scene)
 scene.model:Destroy()
 if current==scene then current=nil end
end

function Scores.stop()
 if current then release(current) end
end

-- A short shot after the server has ended a round. Leave the camera controller
-- in charge of its subject, rotation and zoom before every ordinary camera tick.
local function frameDrop(scene,data)
 local cam=workspace.CurrentCamera
 local center=data.Center
 local point=data.Point
 local d=center-point
 local flat=Vector3.new(d.X,0,d.Z)
 local dir=flat.Magnitude>1 and flat.Unit or Vector3.zAxis
 -- Let the pressure wave fill the edges, keeping the core in view on phones.
 local aspect=cam.ViewportSize.X/math.max(1,cam.ViewportSize.Y)
 local distance=math.max(data.Radius*1.37,data.Height*1.42)
 local eye=point+dir*distance*math.clamp(1/aspect,1,1.42)+Vector3.yAxis*data.Height*.78
 local half=(data.Size*.5):Max(Vector3.new(3,0,3))
 local x=math.clamp(eye.X,center.X-half.X+3,center.X+half.X-3)
 local z=math.clamp(eye.Z,center.Z-half.Z+3,center.Z+half.Z-3)
 local aim=point+Vector3.yAxis*math.min(data.Radius*.4,data.Height*.49)
 local view=CFrame.lookAt(Vector3.new(x,eye.Y,z),aim)
 local saved
 local function reset()
  if saved and workspace.CurrentCamera==cam then cam.CFrame=saved end
  saved=nil
 end
 Run:BindToRenderStep("ScoreRestore",Enum.RenderPriority.Camera.Value-1,reset)
 Run:BindToRenderStep("ScoreView",Enum.RenderPriority.Camera.Value+35,function()
  if cam~=workspace.CurrentCamera then return end
  saved=cam.CFrame
  cam.CFrame=view*(scene.kick or CFrame.identity)
 end)
 scene.restore=function()
  Run:UnbindFromRenderStep("ScoreRestore")
  Run:UnbindFromRenderStep("ScoreView")
  reset()
 end
end

-- Place sounds at contact even when a preview camera is across the court.
-- With no extra uploaded audio dependencies, layer the game's sound bank.
local function cue(scene,fx,at,kind,power,pitch)
 scene:add(at,0,function()
  if not fx.sound then return end
  local sound=fx:sound(kind,scene.point,power*scene.strength,pitch)
  if not sound then return end
  sound.RollOffMinDistance=math.max(10,scene.r*1.45)
  sound.RollOffMaxDistance=math.max(70,scene.r*3.5)
  sound.Volume*=power*scene.strength
  table.insert(scene.sounds,sound)
 end)
end

local function accents(scene,fx,index)
 scene.sounds={}
 if scene.soft then return end
 if index==1 then
  cue(scene,fx,.17,"Dash",.42,1.17)
  cue(scene,fx,.58,"Dash",.32,1.58)
  cue(scene,fx,.78,"Dash",.25,1.91)
 elseif index==2 then
  for i=0,3 do
   cue(scene,fx,.46+.103*i,"Perfect",.38-.046*i,1.31*2^(i/4))
  end
 elseif index==3 then
  cue(scene,fx,.23,"Dash",.47,.67)
  cue(scene,fx,.87,"Dash",.31,1.27)
  cue(scene,fx,1.82,"Bounce",.31,1.36)
 elseif index==4 then
  cue(scene,fx,.08,"Dash",.31,.68)
  cue(scene,fx,1.64,"Dash",.48,1.32)
 else
  cue(scene,fx,.48,"Landing",.64,1.74)
  cue(scene,fx,1.83,"HitBass",.74,.82)
 end
end

local function accent(scene,fx,at,amount,pitch)
 cue(scene,fx,at,"HitBass",amount,pitch)
 if not scene.restore or scene.soft then return end
 scene:add(at,.24,function(u)
  local k=amount*scene.strength*(1-u)^3
  scene.kick=CFrame.Angles(.025*k*math.sin(u*25),.009*k*math.sin(u*18),0)
 end)
end

function Scores.play(fx,data)
 Scores.stop()
 local sequence=sequences[data.Index]
 if not sequence or fx.Settings.VFXIntensity==0 then return end
 local duration=sequence.Duration
 local scene=Rig.new(fx,data,sequence.Name,duration)
 current=scene
 scene.match=data.MatchId
 local ok,err=pcall(function()
  -- Face the opening shot without moving the landing or billboarding
  -- the sculpture when the player orbits it in the lab.
  if not data.Preview then
   local eye=data.Center or workspace.CurrentCamera.CFrame.Position
   local offset=eye-scene.point
   if data.Live then offset=workspace.CurrentCamera.CFrame.Position-scene.point end
   scene.heading=CFrame.Angles(0,math.atan2(offset.X,offset.Z),0)
  end
  if scene.calm then
   -- Motion accessibility keeps a quiet, recognizable mark at the drop.
   local tint=Color3.fromHex(({"FFB332","82D7FF","22D6D6","BC61ED","AB58FF"})[data.Index])
   scene:stamp((data.Index==3 or data.Index==4) and "Spiral" or "Scars",tint,0,2.45,function(u)
    return scene.r*(.85+.1*u),0,.74*math.sin(math.pi*u)
   end)
   scene:stamp("Shock",tint,.18,1.82,function(u)
    return scene.r*(.82+.4*u),0,.65*math.sin(math.pi*u)
   end)
  else
   sequence.Build(scene)
  end
  if not scene.soft then
   local bloom=Instance.new("BloomEffect")
   scene.bloom=bloom
   bloom.Name="Score bloom"
   bloom.Size=35
   bloom.Threshold=1.21
   bloom.Intensity=0
   bloom.Parent=workspace.CurrentCamera
   scene:add(sequence.Strike-.13,1.96,function(u)
    bloom.Intensity=scene.strength*.29*math.min(1,7*u)*(1-u)^1.45
   end)
  end
  if not data.Preview and not data.Live and not scene.calm and fx.Settings.CameraFeedback~=false
   and not game:GetService("VRService").VREnabled then frameDrop(scene,data) end
  if not scene.calm then
   accents(scene,fx,data.Index)
   accent(scene,fx,sequence.Strike,sequence.Collapse and .55 or .95,({.69,1.06,.8,.56,.48})[data.Index])
   if sequence.Collapse then accent(scene,fx,sequence.Collapse,1,.47) end
  end
  scene:step(0)
 end)
 if not ok then release(scene);warn("Score sequence",err);return end
 fx.Runtime:job(duration,function(u)
  if current~=scene then return false end
  scene:step(u*duration)
 end,function()
  if current==scene then release(scene) end
 end)
 return duration
end

-- Consume the landing with its following authoritative state. This avoids
-- predicting a team elimination, replay or FFA winner on the client.
function Scores.transition(fx,state)
 local data=fx.PendingScore
 fx.PendingScore=nil
 if current and current.match and (current.match~=state.MatchId or
  (current.phase and current.phase~=state.Phase)) then Scores.stop() end
 if data and data.MatchId==state.MatchId and (state.Phase=="Playing" or
  state.Phase=="Preparation" or state.Phase=="Results") then
  data.Live=state.Phase=="Playing"
  local duration=Scores.play(fx,data)
  if duration then
   current.phase=state.Phase
   if not data.Live then current.untilTime=os.clock()+duration end
  end
 end
 return current and current.untilTime
end
return Scores
