-- One local timeline for the authored mesh, decal, light and Effekseer passes.
local Assets=game:GetService("AssetService")
local ContentProvider=game:GetService("ContentProvider")
local geometry=require(game.ReplicatedStorage.DontDrop.ScoreGeometry)
local Choreography=require(script.Parent.ScoreChoreography)
local Rig={}
Rig.__index=Rig
local V,C,A=Vector3.new,CFrame.new,CFrame.Angles
local textures={
 Shock="rbxassetid://77726729025729",
 Scars="rbxassetid://96369178460908",
 Spiral="rbxassetid://77097271121020",
 Streak="rbxassetid://129807030614682",
 Fire="rbxassetid://135099535862252",
 Smoke="rbxassetid://121315145403834",
 Lightning="rbxassetid://105472429455724",
 Energy="rbxassetid://100093883002404",
}
local ids={
 Crystal="rbxassetid://90159996420751",
 Rock="rbxassetid://129943197388251",
 Flare="rbxassetid://107225146202347",
 Fang="rbxassetid://108444668574776",
 Comet="rbxassetid://136682321254813",
 Helix="rbxassetid://85199274275556",
 Crown="rbxassetid://119611851365021",
 Star="rbxassetid://98331634240124",
 Scythe="rbxassetid://117944344022039",
}
local templates,loading={},false

-- The collection can sample the same masks without creating world emitters.
function Rig.texture(name)
 return textures[name]
end

local function embedded(name)
 local data=geometry[name]
 local mesh=Assets:CreateEditableMesh()
 if not mesh then return end
 local v={}
 for i,a in data.V do v[i]=mesh:AddVertex(V(a[1],a[2],a[3])) end
 for _,f in data.F do mesh:AddTriangle(v[f[1]],v[f[2]],v[f[3]]) end
 local part=Assets:CreateMeshPartAsync(Content.fromObject(mesh))
 return part
end

function Rig.preload()
 if loading then return end
 loading=true
 require(script.Parent.VortexSurface).preload()
 Choreography.preload()
 for name,id in ids do
  task.spawn(function()
   local ok,part=pcall(function()return Assets:CreateMeshPartAsync(Content.fromUri(id))end)
   if not ok or not part then ok,part=pcall(embedded,name) end
   if ok and part then
    templates[name]=part
    pcall(function()part.DoubleSided=true end)
   else warn("Score mesh unavailable",name) end
  end)
 end
 local list={}
 for _,uri in textures do table.insert(list,uri) end
 task.spawn(function()pcall(ContentProvider.PreloadAsync,ContentProvider,list)end)
end

local function part(self,name,shape)
 local p=shape or Instance.new("Part")
 p.Name=name
 p.Anchored=true
 p.CanCollide=false
 p.CanTouch=false
 p.CanQuery=false
 p.CastShadow=false
 p.Size=V(.1,.1,.1)
 p.Transparency=1
 p.Position=self.point
 p.Parent=self.model
 return p
end

function Rig.new(fx,data,name,duration)
 local settings=fx.Settings
 local low=settings.LowEffects or settings.VFXQuality=="Low" or settings.ReducedMotion or data.Live
 local calm=settings.ReducedMotion
 local scale=calm and .64 or data.Live and .80 or 1
 local model=Instance.new("Folder")
 model.Name="Score · "..name
 local self=setmetatable({
  point=data.Point,model=model,clips={},layers=0,
  r=data.Radius*scale,h=data.Height*(data.Live and .67 or scale),
  strength=math.clamp(settings.VFXIntensity or 1,0,1)*(data.Live and .60 or calm and .68 or 1),
  calm=calm,soft=settings.ReducedFlashes or calm or data.Live,
  density=low and .37 or settings.VFXQuality=="Medium" and .68 or 1,
  speed=duration/Choreography.Duration,random=Random.new(417+data.Index),
 },Rig)
 self.base=part(self,"Contact")
 model.Parent=fx.Folder
 return self
end

function Rig:count(n)
 return math.max(1,math.round(n*self.density))
end

function Rig:add(start,life,update)
 table.insert(self.clips,{start=start,life=life,update=update})
end

function Rig:step(time)
 for i=#self.clips,1,-1 do
  local clip=self.clips[i]
  if time>=clip.start then
   local u=clip.life==0 and 1 or math.min(1,(time-clip.start)/clip.life)
   clip.update(u,time)
   if u>=1 then table.remove(self.clips,i) end
  end
 end
end

-- Interpolate the four-channel action exported alongside the Blender vertices.
function Rig.action(name,u)
 local keys=geometry[name].Keys
 for i=2,#keys do
  local a,b=keys[i-1],keys[i]
  if u<=b[1] then
   local k=math.clamp((u-a[1])/(b[1]-a[1]),0,1)
   return a[2]+(b[2]-a[2])*k,a[3]+(b[3]-a[3])*k,a[4]+(b[4]-a[4])*k
  end
 end
 return 0,0,0
end

function Rig:mesh(name,color,start,life,animate,material,template)
 template=template or templates[name]
 local p
 if template then
  p=part(self,name,template:Clone())
 else
  -- A fresh client may see its first score before the asynchronous cache warms.
  p=part(self,name)
  local skin=Instance.new("SpecialMesh")
  skin.MeshType=Enum.MeshType.FileMesh
  skin.MeshId=ids[name]
  skin.Parent=p
  local dims=geometry[name].Size
  local original=V(dims[1],dims[2],dims[3])
  local update=animate
  animate=function(u,t)
   local cf,size,alpha=update(u,t)
   skin.Scale=size/original
   return cf,V(.1,.1,.1),alpha
  end
 end
 p.Material=material or Enum.Material.Neon
 p.Color=color
 self:add(start,life,function(u,t)
  if u>=1 then p.Transparency=1;return end
  local cf,size,alpha=animate(u,t)
  p.Size=size:Max(V(.01,.01,.01))
  p.CFrame=cf+self.point
  p.Transparency=1-math.clamp(alpha*self.strength,0,1)
 end)
 return p
end

function Rig:stamp(name,color,start,life,animate)
 self.layers+=1
 local y=.036+self.layers*.012
 local p=part(self,name)
 local surface=Instance.new("SurfaceGui")
 surface.Face=Enum.NormalId.Top
 surface.SizingMode=Enum.SurfaceGuiSizingMode.FixedSize
 surface.CanvasSize=Vector2.new(1024,1024)
 surface.LightInfluence=0
 surface.Brightness=self.soft and 1 or 2.45
 surface.Parent=p
 local image=Instance.new("ImageLabel")
 image.Size=UDim2.fromScale(1,1)
 image.BackgroundTransparency=1
 image.Image=textures[name]
 image.ImageColor3=color
 image.ImageTransparency=1
 image.Parent=surface
 self:add(start,life,function(u)
  if u>=1 then surface.Enabled=false;return end
  local size,angle,opacity=animate(u)
  p.Size=V(size,.02,size)
  p.CFrame=C(self.point+V(0,y,0))*A(0,angle,0)
  image.ImageTransparency=1-math.clamp(opacity*self.strength,0,1)
 end)
end

function Rig:socket(offset)
 local a=Instance.new("Attachment")
 a.Position=offset or Vector3.zero
 a.Parent=self.base
 return a
end

-- Undulating, tapered streamers. Both tangents are defined in contact space.
function Rig:ribbon(color,start,life,animate)
 local a,b=self:socket(),self:socket()
 local beam=Instance.new("Beam")
 beam.Enabled=false
 beam.Attachment0=a
 beam.Attachment1=b
 beam.Segments=self.density<.5 and 7 or 16
 beam.Color=ColorSequence.new(color,color:Lerp(Color3.new(1,1,1),.64))
 beam.FaceCamera=true
 beam.LightInfluence=0
 beam.LightEmission=.8
 beam.Brightness=self.soft and 1 or 2.2
 beam.Texture=textures.Streak
 beam.TextureMode=Enum.TextureMode.Stretch
 beam.TextureSpeed=self.calm and 0 or 1.6/self.speed
 beam.Parent=self.base
 self:add(start,life,function(u)
  if u>=1 then beam.Enabled=false;return end
  local from,to,tail,tip,bend,opacity=animate(u)
  a.Position=from
  b.Position=to
  beam.Width0=tail
  beam.Width1=tip
  beam.CurveSize0=bend
  beam.CurveSize1=-bend
  beam.Transparency=NumberSequence.new(1-math.clamp(opacity*self.strength,0,1))
  beam.Enabled=true
 end)
 return a,b
end

function Rig:sheet(name,color,start,life,pos,size,opacity,velocity,spin)
 local emitter=Instance.new("ParticleEmitter")
 emitter.Enabled=false
 emitter.Texture=textures[name]
 emitter.FlipbookLayout=Enum.ParticleFlipbookLayout.Grid4x4
 emitter.FlipbookMode=Enum.ParticleFlipbookMode.OneShot
 emitter.FlipbookBlendFrames=true
 emitter.FlipbookStartRandom=false
 emitter.Lifetime=NumberRange.new(life*self.speed)
 emitter.Speed=NumberRange.new(0)
 emitter.Acceleration=(velocity or Vector3.zero)/(self.speed*self.speed)
 emitter.Size=NumberSequence.new(size*.85,size*1.1)
 emitter.Color=ColorSequence.new(color)
 emitter.Transparency=NumberSequence.new(1-opacity*self.strength,1)
 emitter.LightInfluence=0
 emitter.LightEmission=name=="Smoke" and .05 or .82
 emitter.Brightness=self.soft and 1 or 1.7
 emitter.RotSpeed=NumberRange.new(self.calm and 0 or spin or 0)
 emitter.Parent=self:socket(pos)
 self:add(start,0,function()emitter:Emit(1)end)
end

function Rig:dust(color,start,duration,count,speed,gravity)
 local p=Instance.new("ParticleEmitter")
 p.Enabled=false
 p.Texture=textures.Streak
 p.Size=NumberSequence.new(self.r*.066,0)
 p.Speed=NumberRange.new(speed*.35/self.speed,speed/self.speed)
 p.Acceleration=V(0,gravity/(self.speed*self.speed),0)
 p.SpreadAngle=Vector2.new(82,82)
 p.Drag=1.5/self.speed
 p.LightEmission=1
 p.LightInfluence=0
 p.Color=ColorSequence.new(Color3.new(1,1,1),color)
 p.Transparency=NumberSequence.new(1-self.strength,1)
 p.Lifetime=NumberRange.new(duration*self.speed*.52,duration*self.speed)
 p.Parent=self:socket(V(0,.5,0))
 self:add(start,0,function()p:Emit(self:count(count))end)
end

function Rig:light(color,start,duration,pos,range,power)
 if self.soft then return end
 local light=Instance.new("PointLight")
 light.Brightness=0
 light.Color=color
 light.Range=math.min(60,range)
 light.Parent=self:socket(pos)
 self:add(start,duration,function(u)
  light.Brightness=power*self.strength*math.min(1,16*u)*(1-u)^2
 end)
end

return Rig
