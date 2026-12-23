-- One client-only stage for both Mythic unlocks. The result has already
-- been committed by the server. A failed load or a skip must still reveal it.
local Run=game:GetService("RunService")
local Players=game:GetService("Players")
local Lighting=game:GetService("Lighting")
local ContentProvider=game:GetService("ContentProvider")
local Assets=game:GetService("AssetService")
local CAS=game:GetService("ContextActionService")
local Input=game:GetService("UserInputService")
local player=Players.LocalPlayer
local shared=game.ReplicatedStorage.DontDrop
local ids=require(shared.CineAssets)
local data=require(shared.CineGeometry)
local audio=require(script.Parent.AudioController)
local V,hex=Vector3.new,Color3.fromHex
local Cinema={geometry=data}
Cinema.__index=Cinema
local templates,loaded={},{}
local current,started
local uri="rbxassetid://"

-- The quantized Blender data is a backup for clients waiting on a mesh ID.
local function embedded(row)
 local bytes=data.bytes()
 local m=Assets:CreateEditableMesh()
 if not m then return end
 local vertex=table.create(row.n)
 local function u(i)return buffer.readu16(bytes,i)end
 for i=0,row.n-1 do
  local index=row.offset+6*i
  local v=V(u(index),u(index+2),u(index+4))/65535-V(.5,.5,.5)
  vertex[i+1]=m:AddVertex(v*V(table.unpack(row.size)))
 end
 for i=row.offset+6*row.n,row.offset+row.length-6,6 do
  m:AddTriangle(vertex[1+u(i)],vertex[1+u(i+2)],vertex[1+u(i+4)])
 end
 return Assets:CreateMeshPartAsync(Content.fromObject(m))
end
local function loadMesh(row)
 local ok,part=pcall(function()return Assets:CreateMeshPartAsync(Content.fromUri(ids.Meshes[row.key]))end)
 -- Roblox's glTF importer turns each mesh 180° around Y. Keep the
 -- embedded copies in Blender's exported axes and correct hosted copies.
 if ok and part then part:SetAttribute("ImportedGLB",true)
 else ok,part=pcall(embedded,row) end
 if ok and part then
  pcall(function()part.DoubleSided=true end)
  templates[row.key]=part
 else warn("Mythic mesh unavailable",row.key) end
end
function Cinema.preload()
 if started then return end
 started=true
 local queue={}
 for _,set in {data.volt,data.ship,data.captain} do
  for _,row in set.parts do table.insert(queue,row) end
 end
 local index=0
 for _=1,6 do
  task.spawn(function()
   while index<#queue do
    index+=1
    loadMesh(queue[index])
   end
  end)
 end
 for _,key in {"Phantom","Volt","Arc","Flames","Vortex","Plasma","Shockwave","Sky"} do
  task.spawn(function()
   local loader=Instance.new((key=="Volt" or key=="Phantom") and "Sound" or "ImageLabel")
   if loader:IsA("Sound") then loader.SoundId=uri..ids[key] else loader.Image=uri..ids[key] end
   pcall(ContentProvider.PreloadAsync,ContentProvider,{loader})
   loader:Destroy()
   loaded[key]=true
  end)
 end
end
local function ready(id)
 if not loaded[id] or not loaded.Shockwave then return false end
 for _,set in (id=="Volt" and {data.volt} or {data.ship,data.captain}) do
  for _,row in set.parts do if not templates[row.key] then return false end end
 end
 return id=="Volt" and loaded.Plasma and loaded.Arc or id=="Phantom" and loaded.Flames and loaded.Vortex and loaded.Sky
end

local function setPart(p,model,name,pos,size,color,transparency,material)
 p.Name=name
 p.Anchored=true;p.CanCollide=false;p.CanTouch=false;p.CanQuery=false;p.CastShadow=false
 p.Size=size:Max(V(.001,.001,.001))
 p.Position=pos
 p.Color=color
 p.Transparency=transparency or 0
 p.Material=material or Enum.Material.SmoothPlastic
 p.Parent=model
 return p
end
function Cinema:part(name,pos,size,color,transparency,material)
 return setPart(Instance.new("Part"),self.model,name,pos,size,color,transparency,material)
end
local turn=CFrame.Angles(0,math.pi,0)
function Cinema:axes(part)
 return part:GetAttribute("ImportedGLB") and turn or CFrame.identity
end
function Cinema:mesh(row,scale)
 local p=assert(templates[row.key],"Missing "..row.key):Clone()
 return setPart(p,self.model,row.name,self.origin,V(table.unpack(row.size))*(scale or 1),hex(row.color),
  1-(row.alpha or 1),row.neon and Enum.Material.Neon or Enum.Material.SmoothPlastic)
end
function Cinema:light(parent,color,brightness,range)
 local l=Instance.new("PointLight")
 l.Color=color;l.Range=range;l.Brightness=brightness;l.Parent=parent
 return l
end
function Cinema:particles(parent,name,color,size,life,rate)
 local e=Instance.new("ParticleEmitter")
 e.Name=name;e.Texture=uri..ids[name]
 e.FlipbookLayout=Enum.ParticleFlipbookLayout.Grid4x4
 e.FlipbookMode=Enum.ParticleFlipbookMode.OneShot
 e.FlipbookBlendFrames=true
 e.Speed=NumberRange.new(0);e.Rate=rate or 0;e.Enabled=e.Rate>0
 e.Size=NumberSequence.new(size);e.Lifetime=NumberRange.new(life)
 e.LightInfluence=0;e.LightEmission=.76;e.Brightness=self.soft and 1 or 1.55
 e.Color=ColorSequence.new(color)
 e.Transparency=NumberSequence.new(0,1)
 e.Parent=parent
 return e
end
function Cinema:save(obj,key,value)
 local old=obj[key]
 obj[key]=value
 table.insert(self.restore,function()obj[key]=old end)
end
local function overlay(s)
 local gui=Instance.new("ScreenGui")
 s.gui=gui
 gui.Name="MythicReveal";gui.DisplayOrder=500;gui.IgnoreGuiInset=true;gui.ResetOnSpawn=false
 gui.Parent=player.PlayerGui
 local function black(h,y)
  local f=Instance.new("Frame")
  f.Size=UDim2.fromScale(1,h);f.Position=UDim2.fromScale(0,y)
  f.BorderSizePixel=0;f.BackgroundColor3=Color3.new()
  f.Parent=gui
  return f
 end
 black(.052,0);black(.052,.948)
 s.cover=black(1,0)
 local skip=Instance.new("TextButton")
 skip.Name="Skip";skip.Text=Input.PreferredInput==Enum.PreferredInput.Gamepad and "B    SKIP" or "SKIP   ›"
 skip.BackgroundColor3=hex("081221");skip.BackgroundTransparency=.38;skip.AutoButtonColor=true
 skip.TextColor3=hex("E1F5FF");skip.Font=Enum.Font.GothamBold;skip.TextSize=14
 skip.Size=UDim2.fromOffset(96,40);skip.AnchorPoint=Vector2.one;skip.Position=UDim2.new(.97,0,.935,0)
 Instance.new("UICorner",skip).CornerRadius=UDim.new(1,0)
 skip.Parent=gui
 skip.Activated:Connect(function()s.skip=true end)
 local function sink(_,state,input)
  if state==Enum.UserInputState.Begin and (input.KeyCode==Enum.KeyCode.ButtonB or input.KeyCode==Enum.KeyCode.Space) then
   s.skip=true
  end
  return Enum.ContextActionResult.Sink
 end
 CAS:BindActionAtPriority("DDRevealInput",sink,false,4000,Enum.KeyCode.ButtonB,Enum.KeyCode.Space,table.unpack(Enum.PlayerActions:GetEnumItems()))
end
local function environment(s)
 for _,obj in Lighting:GetChildren() do
  if obj:IsA("Atmosphere") then s:save(obj,"Parent",nil)
  elseif obj:IsA("PostEffect") and obj.Enabled then s:save(obj,"Enabled",false) end
 end
 for key,val in {ClockTime=0,Ambient=hex("435673"),OutdoorAmbient=hex("586988"),Brightness=1.6,
  ExposureCompensation=0,FogColor=hex("071629"),FogStart=20,FogEnd=s.id=="Volt" and 110 or 158} do
  s:save(Lighting,key,val)
 end
 local bloom=Instance.new("BloomEffect")
 s.bloom=bloom
 bloom.Size=38;bloom.Threshold=.8;bloom.Intensity=s.soft and .24 or .62
 bloom.Parent=s.camera
 local dof=Instance.new("DepthOfFieldEffect")
 s.dof=dof;dof.FocusDistance=9;dof.InFocusRadius=7;dof.FarIntensity=.25;dof.NearIntensity=.08;dof.Enabled=not s.low
 dof.Parent=s.camera
 s:save(s.camera,"CameraType",Enum.CameraType.Scriptable)
 for _,key in {"FieldOfView","CFrame","Focus"} do s:save(s.camera,key,s.camera[key]) end
 if audio.Music then s:save(audio.Music,"Volume",0) end
 if audio.SFX then s:save(audio.SFX,"Volume",0) end
end
local function run(s)
 Cinema.preload()
 local id=s.id
 local deadline=os.clock()+6
 while not ready(id) and os.clock()<deadline do
  if s.owner.Dead or s.skip then return end
  Run.Heartbeat:Wait()
 end
 if s.owner.Dead or s.skip or workspace.CurrentCamera~=s.camera then return end
 if not ready(id) then warn("Mythic assets still loading",id);return end
 local sound=Instance.new("Sound")
 sound.SoundId=uri..ids[id];sound.Volume=s.settings.Muted and 0 or (s.settings.SoundVolume or .7)
 sound.Name="Soundtrack";sound.Parent=s.model
 local makeScene=require(id=="Volt" and script.Parent.VoltAwakening or script.Parent.PhantomAwakening)
 s.model.Parent=workspace
 local update=makeScene(s)
 if s.owner.Dead or s.skip or workspace.CurrentCamera~=s.camera then return end
 environment(s)
 local length=id=="Volt" and 9 or 10
 -- A cached soundtrack may still wait for the device's mixer. Hold the
 -- opening fade until playback actually advances, bounded for silent devices.
 sound:Play()
 if sound.Volume>0 then
  local untilAt=os.clock()+.75
  while sound.TimePosition<=0 and os.clock()<untilAt do
   if s.done or s.skip or s.owner.Dead or workspace.CurrentCamera~=s.camera then return end
   Run.Heartbeat:Wait()
  end
 end
 if s.done or s.skip or s.owner.Dead or workspace.CurrentCamera~=s.camera then return end
 local start=os.clock()-sound.TimePosition
 local function render()
  local t=os.clock()-start
  if Run:IsStudio() then
   local seek=s.gui:GetAttribute("StudyFrame")
   if type(seek)=="number" then t=seek end
   s.gui:SetAttribute("Time",t)
  end
  if t>=length then s.done=true;return end
  if s.camera.CameraType~=Enum.CameraType.Scriptable then s.camera.CameraType=Enum.CameraType.Scriptable end
  update(t)
  s.cover.BackgroundTransparency=math.clamp(math.min(t/.27,(length-t)/.34),0,1)
 end
 render()
 Run:BindToRenderStep("DDMythicCamera",Enum.RenderPriority.Last.Value-2,function()
  if s.done or s.skip then return end
  local ok,err=pcall(render)
  if not ok then s.err=err;s.done=true end
 end)
 while not s.done and not s.skip and not s.owner.Dead and player.Character==s.character
  and workspace.CurrentCamera==s.camera and s.gui.Parent do Run.Heartbeat:Wait() end
 if s.err then error(s.err) end
end
local function cleanup(s)
 if current~=s then return end
 s.done=true
 Run:UnbindFromRenderStep("DDMythicCamera")
 CAS:UnbindAction("DDRevealInput")
 if s.dof then s.dof:Destroy() end
 if s.bloom then s.bloom:Destroy() end
 s.model:Destroy()
 for i=#s.restore,1,-1 do pcall(s.restore[i]) end
 if s.gui then s.gui:Destroy() end
 current=nil
end
function Cinema.cancel(owner)
 if current and current.owner==owner then cleanup(current) end
end
function Cinema.play(id,owner)
 if current or owner.Dead or (id~="Volt" and id~="Phantom") then return end
 local settings=owner.Profile.Settings or {}
 local s=setmetatable({id=id,owner=owner,model=Instance.new("Folder"),origin=V(0,3200,0),
  character=player.Character,camera=workspace.CurrentCamera,restore={},settings=settings,
  calm=settings.ReducedMotion,soft=settings.ReducedFlashes or settings.ReducedMotion,
  low=Input.TouchEnabled or settings.LowEffects or settings.VFXQuality=="Low"},Cinema)
 current=s
 s.model.Name="DDMythicStage"
 local ok,err=xpcall(function()
  overlay(s)
  s:save(owner.Root.Parent,"Visible",false)
  run(s)
 end,debug.traceback)
 cleanup(s)
 if not ok then warn("Mythic reveal",err) end
end
return Cinema
