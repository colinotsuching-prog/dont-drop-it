-- The paths and reaction rig share a clock with the eleven passes in Volt.wav.
-- Nothing in this scene is parented to the live avatar or the player's camera.
local Players = game:GetService("Players")
local V, C, A = Vector3.new, CFrame.new, CFrame.Angles
local sin, cos, abs, clamp = math.sin, math.cos, math.abs, math.clamp
local tau, up = math.pi * 2, Vector3.yAxis
local ice, cyan, blue = Color3.fromHex("E1FAFF"), Color3.fromHex("52DEFF"), Color3.fromHex("2675FF")
local neon = Enum.Material.Neon

local function smooth(a, b, t)
 local x = clamp((t - a) / (b - a), 0, 1)
 return x*x*(3 - 2*x)
end

local function phase(t)
 t = clamp(t, 0, 6)
 return tau * (.12*t + 10.28*(t/6)^3)
end

local drivers = {
 Head="Neck", UpperTorso="Waist", Torso="Waist",
 RightUpperArm="RightShoulder", LeftUpperArm="LeftShoulder",
 ["Right Arm"]="RightShoulder", ["Left Arm"]="LeftShoulder",
 RightLowerArm="RightElbow", LeftLowerArm="LeftElbow",
}

local function actor(s, data)
 local source = assert(Players.LocalPlayer.Character, "Volt requires a loaded character")
 local before = source.Archivable
 source.Archivable = true
 local rig = source:Clone()
 source.Archivable = before
 assert(rig, "Could not copy the avatar")
 local root = assert(rig:FindFirstChild("HumanoidRootPart"), "Missing avatar root")
 local hum = rig:FindFirstChildOfClass("Humanoid")
 local tracks = {}
 for _, object in rig:GetDescendants() do
  if object:IsA("BaseScript") or object:IsA("Sound") or object:IsA("Animator")
    or object:IsA("Tool") or object:IsA("LayerCollector") or object:IsA("ForceField")
    or object:IsA("Beam") or object:IsA("Trail") or object:IsA("Light")
    or object:IsA("Highlight") or object:IsA("ParticleEmitter") then
   object:Destroy()
  elseif object:IsA("BasePart") then
   object.Anchored = object == root
   object.CanCollide, object.CanQuery, object.CanTouch = false, false, false
   object.LocalTransparencyModifier = 0
  elseif object:IsA("Decal") then
   object.LocalTransparencyModifier = 0
  elseif object:IsA("Motor6D") or object:IsA("AnimationConstraint") then
   local driven, basis
   if object:IsA("Motor6D") then
    driven, basis = object.Part1, object.C0.Rotation
   elseif object.Attachment0 and object.Attachment1 then
    driven, basis = object.Attachment1.Parent, object.Attachment0.CFrame.Rotation
   end
   object.Transform = CFrame.identity
   local track = driven and data.joints[drivers[driven.Name]]
   if track then
    local frames = table.create(#track)
    local inverse = basis:Inverse()
    for i, angles in track do
     frames[i] = inverse * A(angles[1], angles[2], angles[3]) * basis
    end
    table.insert(tracks, {joint=object, frames=frames, driver=drivers[driven.Name], basis=basis, inverse=inverse})
   end
  end
 end
 local height = root.Size.Y*.5 + (hum and hum.HipHeight or 2)
 if hum then
  hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
  hum.AutoRotate = false
  hum.EvaluateStateMachine = false
  if hum.RigType == Enum.HumanoidRigType.R6 then
   local leg = rig:FindFirstChild("Left Leg")
   height += leg and leg.Size.Y or 2
  end
 end
 rig.Name = "Conductor"
 rig.PrimaryPart = root
 rig:PivotTo(C(s.origin + up*height))
 rig.Parent = s.model
 return rig, height, function(t)
  local sample = math.max(0, t*data.fps)
  -- The first spark starts at ankle height. Once it outruns the head,
  -- break eye contact and search two of the tilted rings independently.
  local upAngle = -.38*(1-smooth(.07,1.82,t))
    + .24*smooth(3.91,4.46,t) - .46*smooth(4.67,5.16,t)
    + .48*smooth(5.28,5.79,t) - .26*smooth(5.95,6.14,t)
    -- Land the last head snap on the lens after the camera drops.
    - .61*smooth(7.80,7.97,t)
  local scan = .44*smooth(4.08,4.5,t) - .99*smooth(4.68,5.23,t)
    + .81*smooth(5.44,5.82,t) - .26*smooth(5.96,6.16,t)
  for _, track in tracks do
   local index = math.min(#track.frames, 1 + math.floor(sample))
   local current = track.frames[index]
   local motion = current:Lerp(track.frames[index+1] or current, sample%1)
   if track.driver=="Neck" or track.driver=="Waist" then
    local response = track.driver=="Neck" and 1 or .22
    local look = A(upAngle*response, scan*response, -.18*scan*response)
    motion = motion * track.inverse * look * track.basis
   end
   track.joint.Transform = motion
  end
 end
end

-- Adjacent Beams share a tangent at every knot. Sampling the exact past orbit
-- keeps the fast passes continuous even if a phone drops several frames.
local function ribbon(parent, count, color, opacity, width)
 local points, segments = {}, {}
 for i = 1, count+1 do
  local knot = Instance.new("Attachment")
  knot.Name = "Orbit"
  knot.Parent = parent
  points[i] = knot
  if i > 1 then
   local beam = Instance.new("Beam")
   beam.Attachment0, beam.Attachment1 = points[i-1], knot
   beam.Color = ColorSequence.new(color)
   beam.LightEmission, beam.LightInfluence, beam.FaceCamera = 1, 0, true
   beam.Segments = 5
   local a, b = (i-2)/count, (i-1)/count
   beam.Transparency = NumberSequence.new(1-opacity*(1-.88*a), 1-opacity*(1-.88*b))
   beam.Parent = parent
   segments[i-1] = beam
  end
 end
 local history = {}
 return function(path, power)
  if power < .005 then
   for _, line in segments do line.Enabled = false end
   return
  end
  for i=1,count+1 do history[i] = path((i-1)/count) end
  for i, knot in points do
   local p = history[i]
   local d = (history[i+1] or p) - (history[i-1] or p)
   local x = d.Magnitude > .0001 and d.Unit or Vector3.xAxis
   local z = x:Cross(abs(x.Y) > .97 and Vector3.zAxis or up).Unit
   knot.CFrame = CFrame.fromMatrix(p, x, z:Cross(x), z)
  end
  for i, line in segments do
   local tangent = (history[i] - history[i+1]).Magnitude * .35
   line.CurveSize0, line.CurveSize1 = tangent, tangent
   local w = width * power
   line.Width0, line.Width1 = w*(1-.94*(i-1)/count), w*(1-.94*i/count)
   line.Enabled = true
  end
 end
end

return function(s)
 local data, origin = s.geometry.volt, s.origin
 local avatar, height, animate = actor(s, data)
 local head = assert(avatar:FindFirstChild("Head"), "Missing avatar head")
 local torso = avatar:FindFirstChild("UpperTorso") or avatar:FindFirstChild("Torso") or avatar.PrimaryPart
 local scale = clamp(height/3, .72, 1.48)
 local function at(x,y,z) return origin + V(x,y,z)*scale end
 local function anchor(name, p) return s:part(name, p, Vector3.one*.08, ice, 1) end
 local stage = anchor("Induction", origin)
 local flash = s.soft and .49 or 1
 local meshes = {}
 for _, asset in data.parts do meshes[asset.name] = asset end
 local function mesh(name, color)
  local asset = meshes[name]
  local part = s:mesh(asset)
  part.Color, part.Transparency = color, 1
  local axes = s:axes(part)
  local extent, offset = V(table.unpack(asset.size)), V(table.unpack(asset.center))
  return function(frame, factor, strength)
   if strength <= .002 then
    part.Transparency = 1
    return
   end
   part.Size = extent*factor
   part.CFrame = frame * C(offset*factor) * axes
   part.Transparency = 1-clamp(strength,0,1)
  end
 end
 -- The fork is authored along +Y. Its centre is deliberately off axis.
 local function fork(color)
  local draw = mesh("VoltFork", color)
  return function(from, to, twist, width, strength)
   local d = to-from
   if d.Magnitude < .025 or strength <= .002 then
    draw(CFrame.identity, 1, 0)
    return
   end
   local y = d.Unit
   local x = y:Cross(abs(y.Z) > .97 and up or Vector3.zAxis).Unit
   draw(CFrame.fromMatrix(from,x,y,x:Cross(y))*A(0,twist,0), V(width,d.Magnitude,width), strength)
  end
 end

 local floor = s:part("Obsidian", origin-up*.2, V(210,.4,210), Color3.fromHex("101A2C"), 0, Enum.Material.Slate)
 floor.Reflectance = .055
 local back = anchor("Backlight", at(-.9,4.4,3.1))
 s:light(back, blue, 2.35, 11*scale)
 s:light(anchor("Fill",at(2.5,5.5,-4.5)), Color3.fromHex("ACCEFF"), 1.03, 12*scale)
 local spill = s:light(anchor("Bounce",at(0,.65,.75)), cyan, .22, 8*scale)
 local halo = Instance.new("Highlight")
 halo.Adornee, halo.FillTransparency = avatar, 1
 halo.DepthMode, halo.OutlineColor = Enum.HighlightDepthMode.Occluded, cyan
 halo.OutlineTransparency, halo.Parent = 1, s.model

 local core = s:part("Plasma heart", at(0,.4,-3), Vector3.one*.38, ice, 0, neon)
 core.Shape = Enum.PartType.Ball
 local corona, arc = mesh("VoltCore",cyan), mesh("VoltRing",ice)
 local orbLight = s:light(core,cyan,2.7,10*scale)
 local plasma = s:particles(core,"Plasma",cyan,1.55*scale,.32,0)
 plasma.LockedToPart = true
 plasma.Transparency=NumberSequence.new(.58,1)
 local plasmaRate = s.low and 8 or 12
 local mote = s:particles(core,"Arc",ice,.68*scale,.22,0)
 mote.Speed, mote.SpreadAngle = NumberRange.new(1,4), Vector2.new(180,180)
 mote.Rotation = NumberRange.new(-180,180)
 local ground = {}
 for i=1,s.low and 1 or 2 do
  local foot = anchor("Earthing",origin)
  local spark = s:particles(foot,"Plasma",cyan,1.14*scale,.22,0)
  spark.Speed, spark.SpreadAngle = NumberRange.new(.4,2.2), Vector2.new(65,65)
  ground[i] = {draw=fork(i==1 and cyan or ice), foot=foot, spark=spark, last=-1}
 end

 -- The main wake is a white filament with a wider blue penumbra.
 local steps = s.low and 8 or 12
 local wire = ribbon(stage, steps, ice, .98, .111*scale)
 local fringe = not s.low and ribbon(stage, steps, blue, .58, .41*scale)
 local paths = {}
 for i=1,2 do
  paths[i]=ribbon(stage, steps, i==1 and cyan or Color3.fromHex("77A8FF"), .95, .139*scale)
 end
 local function orbital(t, lane)
  t = clamp(t,0,6)
  local angle = phase(t)
  local lift = smooth(0,1.77,t)
  local tilt = smooth(1.44,4.44,t)
  local complex = smooth(3.82,5.17,t)
  local r = 3.12 + .57*tilt + .22*sin(t*2.19) - .82*smooth(5.5,6,t)
  local wave = (1-complex)*sin(angle*.51+1.1)*tilt*1.46
  local bank = lane == 0 and .48 or (lane==1 and -.72 or .93)
  local p = V(-sin(angle)*r,0,-cos(angle)*r)
  local inclination = A(0,lane*1.97*complex,0)*A(0,0,bank*tilt)
  local rise = .48 + 2.94*lift + wave
  return (inclination*p + up*rise)*scale
 end

 local eyes, body = {}, {}
 for _, sign in {-1,1} do
  local side = sign<0 and "Left" or "Right"
  local upper = avatar:FindFirstChild(side.."UpperArm") or avatar:FindFirstChild(side.." Arm") or torso
  local hand = avatar:FindFirstChild(side.."Hand") or avatar:FindFirstChild(side.."LowerArm") or upper
  local eye = s:part("Volt eye",head.Position,V(.163,.196,.092)*scale,Color3.fromHex("187BFF"),1,neon)
  eye.Shape = Enum.PartType.Ball
  local glint = s:part("Eye flare",head.Position,V(.5,.016,.037)*scale,ice,1,neon)
  eyes[sign]={eye=eye,glint=glint}
  body[sign] = {upper=upper,hand=hand,collar=fork(cyan),arm=fork(ice),side=fork(blue),
   wrist=not s.low and mesh("VoltRing",cyan)}
 end
 local eyesLight = s:light(anchor("Iris",origin),cyan,0,2.8*scale)
 local contact = anchor("Contact",origin)
 local hit = s:particles(contact,"Plasma",ice,3.7*scale,.4,0)
 local ion = s:particles(contact,"Arc",blue,2.5*scale,.42,0)
 ion.Rotation = NumberRange.new(-180,180)
 local burst = s:particles(contact,"Shockwave",cyan,9*scale,.52,0)
 local spray = s:particles(contact,"Arc",cyan,.74*scale,.55,0)
 spray.SpreadAngle, spray.Speed, spray.Drag = Vector2.new(180,180), NumberRange.new(9,28), 2.2
 spray.Rotation = NumberRange.new(-180,180)
 local fronts = {mesh("VoltRing",ice), mesh("VoltRing",blue), mesh("VoltRing",cyan)}
 local spokes = {}
 for i=1,s.low and 6 or 11 do spokes[i] = fork(i%3==0 and ice or cyan) end
 local struck, released = false, false

 local function frameCamera(t, orb)
  local open = smooth(.22,2.18,t)
  local whirl = smooth(2.02,5.99,t)
  local brace = smooth(5.78,6.69,t)
  local push = smooth(6.69,7.81,t)
  local recoil = smooth(7.885,s.calm and 8.43 or 8.19,t)
  local finish = smooth(8.14,8.91,t)
  local orbit = s.calm and -.7 or -tau-.7
  local heading = .86-.55*open+orbit*whirl-.31*brace+.54*push+.24*recoil
  local elevation = 2.24+1.7*open+(s.calm and .36 or 2.28)*sin(whirl*math.pi)
    -.72*brace+1.54*push-1.09*recoil+.24*finish
  local fov = 43+7*open-6*brace-5*push+10*recoil-6*finish
  local distance = 9.6+2.45*open-2.92*brace-3.01*push+5.34*recoil-2.23*finish
  local size = s.camera.ViewportSize
  local adapt = math.max(1, (1.42-.45*push+.22*recoil)*size.Y/math.max(1,size.X))
  local aim = at(0,2.5+.34*open+.53*brace+.45*push-.39*recoil,0)
  aim = aim:Lerp(orb, .43*(1-open)+.23*brace*(1-push))
  local eye = at(-sin(heading)*distance*adapt,elevation,-cos(heading)*distance*adapt)
  local shake = 0
  if not s.calm then
   shake = .067*smooth(6.9,6.94,t)*(1-smooth(6.94,7.19,t))
    +.105*smooth(7.94,7.98,t)*(1-smooth(7.98,8.33,t))
  end
  local roll = (s.calm and 0 or -.041*sin(whirl*math.pi)) + shake*.07*sin(t*58)
  s.camera.CFrame = CFrame.lookAt(eye, aim)*C(shake*sin(83*t),shake*cos(71*t),0)*A(0,0,roll)
  s.camera.Focus = C(aim)
  s.camera.FieldOfView = fov
  if s.dof then
   s.dof.FocusDistance = (eye-aim).Magnitude
   s.dof.InFocusRadius = 5.25-2.9*push+1.4*recoil
  end
 end

 return function(t)
  animate(t)
  local chest = torso.CFrame:PointToWorldSpace(V(0,.04,-.45)*torso.Size)
  local gain = smooth(0,6,t)
  local pinch = smooth(6,6.46,t)
  local rush = smooth(6.778,6.92,t)
  local strike = smooth(6.883,6.92,t)*(1-smooth(6.92,7.19,t))
  local charge = smooth(6.9,7.9,t)
  local breakout = smooth(7.924,7.975,t)
  local punch = breakout*(1-smooth(7.978,8.34,t))
  local fade = 1-smooth(8.55,9,t)
  local p = orbital(t,0)
  local front = chest - origin - Vector3.zAxis*scale*(2.18+.25*smooth(6.5,6.788,t))
  p = p:Lerp(front,pinch):Lerp(chest-origin,rush)
  local orb = origin+p
  frameCamera(t,orb)

  local alive = 1-smooth(6.933,7.18,t)
  local size = scale*(.276+.138*gain+.061*pinch+.136*strike)*(.97+.03*sin(t*24))
  core.CFrame = C(orb)
  core.Size = Vector3.one*size*1.36
  core.Transparency = 1-alive
  corona(C(orb)*A(5*t,9*t,4*t),size*1.56,alive)
  arc(C(orb)*A(2*t,4*t,3*t),size*1.62,alive*.89)
  orbLight.Brightness = (1.4+gain*.8)*alive*(1-pinch*.59) + flash*(strike*4.3+punch*5.7)+charge*(.35+.24*sin(t*17))
  plasma.Enabled = alive>.2
  plasma.Rate = plasmaRate
  mote.Enabled = t<6.14
  mote.Rate = (s.low and 7 or 17)*(1+.4*gain)
  spill.Brightness = .19+gain*.42+flash*(punch*3.4+strike)
  halo.OutlineTransparency = 1-(.13*gain+.26*charge+.32*punch)*fade*flash

  local cadence = math.floor(t*(s.soft and 6 or 11))
  local connect = smooth(.14,.61,t)*(1-smooth(3.77,4.85,t))
  for i, g in ground do
   local step = cadence*2.41 + 3.71*i
   local foot = origin + V(p.X + cos(step)*scale,.034,p.Z + sin(step)*scale)
   local strength = connect * (.58+.32*cos(t*13+i*3.2))
   g.draw(orb,foot,step,scale*(.86+.57*gain),strength*flash)
   g.foot.Position = foot
   if strength>.45 and cadence~=g.last then
    g.spark:Emit(1)
    g.last = cadence
   end
  end

  local tail = 1-smooth(6.17,6.49,t)
  if tail>0 then
   local rotor = smooth(3.59,4.89,t)
   local rate = .12 + 5.14*(math.min(t,6)/6)^2
   local history = .31 - rotor*.07
   -- Keep just over one revolution visible at full speed. The overshoot
   -- overlaps the start of the ring and conceals its tapered end.
   history = math.min(history, 1.115/rate)
   local function path(lane,u)
    local past = math.min(6,t) - u*history
    return orbital(past,lane):Lerp(p,pinch)
   end
   local function filament(u) return path(0,u) end
   local power = smooth(.03,.57,t)*tail
   wire(filament,power)
   if fringe then fringe(filament,power) end
   for lane, render in paths do
    render(function(u) return path(lane,u) end, rotor*tail)
   end
  elseif wire then
   wire(nil,0)
   if fringe then fringe(nil,0) end
   for _, render in paths do render(nil,0) end
  end

  contact.Position = chest
  if t>=6.92 and not struck then
   hit:Emit(1)
   ion:Emit(s.low and 2 or 4)
   struck = true
  end
  if t>=7.95 and not released then
   burst:Emit(1)
   spray:Emit(s.low and 13 or 31)
   released = true
  end
  local awakened = smooth(7.832,7.973,t)
  eyesLight.Parent.Position = head.CFrame:PointToWorldSpace(V(0,.01,-.69)*head.Size)
  eyesLight.Brightness = awakened*(.28+1.05*punch*flash)
  for sign, pair in eyes do
   local cf = head.CFrame*C(V(sign*.114,.21,-.512)*head.Size)*A(0,0,sign*.17)
   pair.eye.CFrame = cf
   pair.eye.Transparency = 1-awakened
   pair.glint.CFrame = cf*C(0,0,-.034*scale)
   pair.glint.Transparency = 1-awakened*(.33+.46*flash*punch)
   local side = body[sign]
   local start = torso.CFrame:PointToWorldSpace(V(.14*sign,.18,-.56)*torso.Size)
   local shoulder = side.upper.CFrame:PointToWorldSpace(V(.29*sign,.36,-.48)*side.upper.Size)
   local wrist = side.hand.CFrame:PointToWorldSpace(V(.08*sign,-.22,-.56)*side.hand.Size)
   local hip = torso.CFrame:PointToWorldSpace(V(.42*sign,-.62,-.57)*torso.Size)
   local intensity = math.min(1,strike*.61+charge*.61+breakout*.39)*(.86+.14*sin(25*t+sign))
   local angle = sign*cadence*2.49
   side.collar(start,shoulder,angle,.81*scale,intensity)
   side.arm(shoulder,wrist,angle+1.37,1.19*scale,intensity)
   side.side(shoulder,hip,-angle-.53,.88*scale,intensity)
   if side.wrist then
    side.wrist(side.hand.CFrame*A(.21*sin(t*4),t*5,sign*.25),scale*.68,intensity*.87)
   end
  end

  for i, ring in fronts do
   local dx = clamp((t-7.95-.057*(i-1))/.73,0,1)
   local reach = .22+(1-(1-dx)^2)*(i==1 and 14.2 or 10.74)
   local y = i==3 and (.16+dx*.76) or (3.21-2.66*dx)
   local frame = C(at(0,y,0))*A(0,t*1.53,0)*A(i==2 and .24 or 0,0,i==1 and .065 or -.074)
   ring(frame,V(reach,math.min(reach,3.49),reach)*scale,
    smooth(0,.06,dx)*(1-smooth(.18,1,dx))*flash)
  end
  local blast = clamp((t-7.95)/.63,0,1)
  for i, shoot in spokes do
   local theta = tau*i/#spokes + .12*sin(i*3.6)
   local direction = V(cos(theta),.54*sin(i*9.1)+.138,sin(theta))
   local len = (1-(1-blast)^3)*(7+2.4*sin(4.21*i))
   local start = chest+direction*(len*blast*.78)*scale
   local finish = chest+direction*len*scale
   finish = V(finish.X,math.max(finish.Y,origin.Y+.02),finish.Z)
   shoot(start,finish,cadence*1.26+i,scale*(1.07+blast),
    smooth(0,.07,blast)*(1-smooth(.18,1,blast))*flash)
  end
 end
end
