local Run=game:GetService("RunService")
local Loader=require(script.Parent.VisualAssetLoader)
local Config=require(game.ReplicatedStorage.DontDrop.VFXConfig)
local Assets=require(game.ReplicatedStorage.DontDrop.VisualAssets)
local Runtime={};Runtime.__index=Runtime
-- Single-frame textures shipped with the player. Never slice these into a
-- flipbook when locally authored RGBA textures are unavailable.
local builtIn={
 BlazeBurst="fire_sparks_main.dds", InkPlume="smoke_main.dds", ArcFork="fire_sparks_main.dds",
 RiftBloom="explosion01_shockwave_main.dds",IceBranches="sparkles_main.dds",VortexCurl="forcefield_vortex_main.dds",FluxRibbon="smoke_main.dds",
 Spark="fire_sparks_main.dds",Star="sparkles_main.dds",Flash="forcefield_glow_main.dds",
 Frost="sparkles_main.dds",Confetti="SquareParticle.png",Wisp="smoke_main.dds",
 SmokeFlipbook="smoke_main.dds",FireFlipbook="fire_main.dds",
 VortexFlipbook="forcefield_vortex_main.dds",AuraFlipbook="forcefield_vortex_main.dds",
 ShockwaveFlipbook="explosion01_shockwave_main.dds",FrostBloomFlipbook="sparkles_main.dds",
 ImpactFlipbook="forcefield_glow_main.dds",Wind="smoke_main.dds",
}
local function curve(a,b,c)return NumberSequence.new({NumberSequenceKeypoint.new(0,a),NumberSequenceKeypoint.new(.18,b),NumberSequenceKeypoint.new(1,c)})end
function Runtime.new(folder,settings)
 local self=setmetatable({Folder=folder,Settings=settings,Pool={},MeshPool={},StreakPool={},ShapePool={Ring={},Spikes={}},ScrapPool={},Shapes=0,Scraps=0,Random=Random.new(),Jobs={},Active=0,MeshActive=0,Ghosts=0,Lights=0,Emitted=0,Peak=0,Dropped=0},Runtime)
 -- Return pooled effects even if drawing is suspended in a background window.
 self.Connection=Run.Heartbeat:Connect(function(dt)if #self.Jobs>0 then self:update(dt)end end)
 -- Counts drawn frames, so a reused shape can wait for one before it shows.
 self.Frame=0;self.FrameConnection=Run.RenderStepped:Connect(function()self.Frame+=1 end);return self
end
function Runtime:quality()
 local s=self.Settings();return Config.Quality[s.LowEffects and "Low"or s.VFXQuality or "High"]or Config.Quality.High
end
function Runtime:factor(position)
 local q=self:quality();local cam=workspace.CurrentCamera;local distance=cam and(cam.CFrame.Position-position).Magnitude or 0
 if distance>q.Distance then return 0 end
 local intensity=self.Settings().VFXIntensity;return q.Particles*(type(intensity)=="number"and math.clamp(intensity,0,1)or 1)*(distance>65 and .45 or 1)
end
function Runtime:transparency(value)
 local intensity=self.Settings().VFXIntensity
 return 1-(1-value)*(type(intensity)=="number"and math.clamp(intensity,0,1)or 1)
end
function Runtime:job(duration,update,finish)
 table.insert(self.Jobs,{T=0,Duration=duration,Update=update,Finish=finish})
end
function Runtime:update(dt)
 if self.Suspended then return end
 for i=#self.Jobs,1,-1 do local j=self.Jobs[i];j.T+=dt;local t=math.clamp(j.T/j.Duration,0,1)
  local ok,err=pcall(j.Update,t,dt);if not ok then warn("VFX safely stopped",err);t=1 end
  if t>=1 or err==false then
   table.remove(self.Jobs,i)
   if j.Finish then
    local finished,reason=pcall(j.Finish)
    if not finished then warn("VFX cleanup",reason) end
   end
  end
 end
end
local function anchorPart()
 local p=Instance.new("Part");p.Name="VFX anchor";p.Size=Vector3.new(.1,.1,.1);p.Transparency=1
 p.Anchored=true;p.CanCollide=false;p.CanTouch=false;p.CanQuery=false;p.CastShadow=false
 return p
end
function Runtime:anchor(position)
 if self.Active>=self:quality().Anchors then self.Dropped+=1;return end
 local p=table.remove(self.Pool)
 if not p then
  p=anchorPart()
  local attachment=Instance.new("Attachment");attachment.Name="Origin";attachment.Parent=p
 end
 p.Origin.CFrame=CFrame.identity;p.CFrame=CFrame.new(position);p.Parent=self.Folder;self.Active+=1;self.Peak=math.max(self.Peak,self.Active);return p
end
function Runtime:release(p)
 if not p then return end
 for _,child in p.Origin:GetChildren()do if child:IsA("ParticleEmitter")then child.Enabled=false;child:Clear()else child:Destroy()end end
 for _,child in p:GetChildren()do if child~=p.Origin then child:Destroy()end end
 p.Parent=nil;self.Active-=1
 if #self.Pool<80 then table.insert(self.Pool,p)else p:Destroy()end
end
function Runtime:emit(texture,position,color,count,speed,size,lifetime,direction,options)
 local factor=self:factor(position);if factor<=0 then return end
 size*=({Spark=5,Star=3.5,Flash=3,Frost=2.5,ShockwaveFlipbook=1.7,AuraFlipbook=1.5})[texture]or 1
 options=options or {};if options.Flash and self.Settings().ReducedFlashes then return end
 local p=self:anchor(position);if not p then return end
 local forward=direction and direction.Magnitude>.001 and direction.Unit or Vector3.yAxis
 p.CFrame=CFrame.lookAlong(position,forward,math.abs(forward.Y)>.999 and Vector3.zAxis or Vector3.yAxis)
 -- An anchor has a single live burst. Reuse that emitter even when the
 -- next owner needs another texture, so the pool cannot grow per skin.
 local emitter=p.Origin:FindFirstChildOfClass("ParticleEmitter")
 if not emitter then
  emitter=Instance.new("ParticleEmitter");emitter.Rate=0;emitter.Enabled=false;emitter.Parent=p.Origin
 end
 emitter.Name=texture
 emitter.FlipbookLayout=Enum.ParticleFlipbookLayout.None
 emitter.LockedToPart=options.Track~=nil
 emitter.Color=options.Gradient or ColorSequence.new(color);emitter.LightEmission=options.Light or .35;emitter.LightInfluence=options.Smoke and .6 or 0
 emitter.Lifetime=NumberRange.new(lifetime*.8,lifetime);emitter.Speed=NumberRange.new(speed*.55,speed);emitter.Drag=options.Drag or 5
 emitter.Acceleration=options.Acceleration or Vector3.zero;emitter.SpreadAngle=options.Spread or Vector2.new(45,45);emitter.EmissionDirection=Enum.NormalId.Front
 emitter.Rotation=options.Rotation and NumberRange.new(options.Rotation)or NumberRange.new(0,360);emitter.RotSpeed=NumberRange.new(options.Spin and -75 or -10,options.Spin and 75 or 10)
 emitter.Orientation=options.Velocity and Enum.ParticleOrientation.VelocityParallel or Enum.ParticleOrientation.FacingCamera
 emitter.Size=curve(size*.35,size,size*(options.Smoke and 1.8 or .05));emitter.Transparency=curve(1,options.Opacity or .18,1)
 local grid=Assets.Flipbooks[texture]
 if grid then emitter.Size=NumberSequence.new(size);emitter.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,.7),NumberSequenceKeypoint.new(.12,options.Opacity or .2),NumberSequenceKeypoint.new(.65,math.max(options.Opacity or .2,.45)),NumberSequenceKeypoint.new(1,1)})end
 local keys={};for _,key in emitter.Transparency.Keypoints do keys[#keys+1]=NumberSequenceKeypoint.new(key.Time,self:transparency(key.Value))end;emitter.Transparency=NumberSequence.new(keys)
 emitter.Brightness=options.Brightness or (options.Smoke and 1 or 1.7);emitter.LightEmission=options.Light~=nil and options.Light or(options.Smoke and .1 or .8)
 -- Content is normally warmed before gameplay; delayed first use never emits a blank texture.
 task.spawn(function()
  local ok,err=pcall(function()
  local content=Loader.texture(texture)
  if not p.Parent then return end
  if content then
   -- A hosted image is already a URI. Preserve object content for local artwork.
   if content.SourceType==Enum.ContentSourceType.Uri then
    emitter.Texture=content.Uri
   else
    emitter.TextureContent=content
   end
   emitter.FlipbookLayout=grid==8 and Enum.ParticleFlipbookLayout.Grid8x8 or grid==4 and Enum.ParticleFlipbookLayout.Grid4x4 or Enum.ParticleFlipbookLayout.None
   emitter.FlipbookMode=Enum.ParticleFlipbookMode.OneShot;emitter.FlipbookBlendFrames=true;emitter.FlipbookStartRandom=false
  else
   emitter.FlipbookLayout=Enum.ParticleFlipbookLayout.None
   if options.FallbackColor then emitter.Color=ColorSequence.new(options.FallbackColor) end
   emitter.Texture="rbxasset://textures/particles/"..(builtIn[texture]or builtIn[options.Fallback]or "sparkles_main.dds")
   if grid then emitter.Size=NumberSequence.new(size*.12,size*.95)end
   if texture=="Flash"then emitter.Size=curve(.05,size*.55,.05)end
  end
  local amount=math.max(1,math.floor(count*factor+.5));emitter:Emit(amount);self.Emitted+=amount
  end)
  if not ok then self:release(p);warn("Particle burst",texture,err);return end
  if not p.Parent then return end
  self:job(lifetime+.055,function()
   if options.Track then
    local point=options.Track()
    if point then p.Position=point else emitter:Clear() end
   end
  end,function()self:release(p)end)
 end)
 return p
end
-- A single heartbeat advances the pose and fade. Pools are bounded per template.
function Runtime:mesh(name,cf,color,duration,scale,spin,drift,options)
 if self:factor(cf.Position)<=0 then return end
 if Loader.nativeRibbons() and not Assets.Meshes[name]then
  if name=="PressureWave" or name:find("PressureCrown") then
   return self:emit("ShockwaveFlipbook",cf.Position,color,1,0,3*scale,duration,cf.UpVector,{Opacity=.55})
  elseif name=="WindRibbon" or name=="SpiralAura" or name:find("VortexFold") then
   return self:orbit(cf.Position,color,1.6*scale,duration,{Turns=.8,Axis=cf.LookVector,Width=.32*scale,EndRadius=scale*.6})
  end
  local offset=drift or cf.LookVector*(2*scale)
  return self:beam(cf.Position,cf.Position+offset,color,.14*scale,duration,.55*scale)
 end
 if self.MeshActive>=self:quality().Meshes then self.Dropped+=1;return end
 if name=="EnergyTendril"or name=="CurvedStreak"or name=="ImpactPetal"then cf*=CFrame.Angles(0,math.pi/2,0)end
 options=options or {}
 self.MeshActive+=1
 local started=os.clock()
 task.spawn(function()
  local bucket=self.MeshPool[name] or {};self.MeshPool[name]=bucket
  local p=table.remove(bucket) or Loader.mesh(name)
  local delay=os.clock()-started
  if not p or delay>=duration then
   if p then p:Destroy()end
   self.MeshActive-=1;return
  end
  p.Color=color
  local base=p:GetAttribute("BaseSize")or p.Size
  local start=options.From or .35;local final=options.To or 1.25
  local reduced=self.Settings().ReducedMotion
  p.CFrame=cf;p.Size=base*scale*start;p.Transparency=1;p.Parent=self.Folder
  self:job(duration-delay,function(t)
   t=math.min(1,t+(1-t)*delay/duration)
   local envelope=math.min(1,t/.14)*(1-t^1.6)
   local progress=1-(1-t)^3
   p.Transparency=self:transparency(1-envelope*(options.Alpha or .88))
   p.Size=base*scale*(start+(final-start)*progress)
   local frame=cf
   if options.Track then
    local point=options.Track()
    if not point then p.Transparency=1;return end
    frame=cf.Rotation+point
   end
   p.CFrame=frame*CFrame.Angles(0,0,(spin or 0)*t*(reduced and .25 or 1))+(drift or Vector3.zero)*progress
  end,function()
   self.MeshActive-=1;p.Parent=nil
   if #bucket<3 then table.insert(bucket,p) else p:Destroy() end
  end)
 end)
end

-- Cross-fade the three authored mesh silhouettes as the crest curls and breaks.
function Runtime:wave(name,cf,color,duration,size,collapse)
 local high=self:quality()==Config.Quality.High and self:factor(cf.Position)>.5 and not self.Settings().ReducedMotion
 local first,last=collapse and 1 or .24,collapse and .12 or 1.12
 local spin=collapse and -1.75 or 1.1
 if high and not Loader.nativeRibbons() then
  self:mesh(name.."1",cf,color,duration*.54,size,spin*.54,nil,{From=first,To=first+(last-first)*.8,Alpha=.7})
  self:job(duration*.4,function()end,function()
   self:mesh(name.."3",cf*CFrame.Angles(0,0,spin*.4),color,duration*.6,size,spin*.6,nil,{From=first+(last-first)*.77,To=last,Alpha=.5})
  end)
 end
 self:mesh(name,cf,color,duration,size,spin,nil,{From=first,To=last,Alpha=.82})
end
-- Native Beam/Trail texture rendering requires a published URI in this Studio build.
-- The local authoring fallback uses the same alpha texture on a pooled Blender mesh.
function Runtime:streak(a,b,color,width,duration,texture)
 local distance=(b-a).Magnitude
 if distance<.025 or self:factor(a)<=0 then return end
 if Loader.nativeRibbons()then return self:beam(a,b,color,width,duration,0,texture)end
 if self.MeshActive>=self:quality().Meshes then
  -- Preserve motion during a crowded rally with a narrower beam.
  return self:beam(a,b,color,width*.4,duration,0,texture,true)
 end
 self.MeshActive+=1
 task.spawn(function()
  local ok,p=pcall(function()return table.remove(self.StreakPool)or Loader.mesh("CurvedStreak")end)
  if not ok or not p then self.MeshActive-=1;return end
  local content=Loader.texture(texture or"Wind");if content then p.TextureContent=content end
  p.Name="Textured motion ribbon";p.Color=color;p.Transparency=1;p.Size=Vector3.new(distance,math.max(.025,width*.36),width*3.6)
  local direction=(b-a).Unit;local camera=workspace.CurrentCamera;local toCamera=camera and(camera.CFrame.Position-(a+b)*.5).Unit or Vector3.yAxis
  if toCamera.X~=toCamera.X then toCamera=Vector3.yAxis end
  local side=toCamera:Cross(direction);if side.Magnitude<.01 then side=Vector3.yAxis:Cross(direction)end;if side.Magnitude<.01 then side=Vector3.xAxis end;side=side.Unit
  local normal=side:Cross(direction).Unit
  p.CFrame=CFrame.fromMatrix((a+b)*.5,direction,normal,side);p.Parent=self.Folder
  self:job(duration,function(t)p.Transparency=self:transparency(1-math.sin(math.pi*(.07+.93*t))^.54*.99)end,function()
   p.Parent=nil;self.MeshActive-=1;if #self.StreakPool<18 then self.StreakPool[#self.StreakPool+1]=p else p:Destroy()end
  end)
 end)
end
function Runtime:beam(a,b,color,width,duration,bend,texture,filament)
 if not filament and not Loader.publishedTexture(texture or"Wind") and not Loader.nativeRibbons() then
  return self:streak(a,b,color,width,duration,texture)
 end
 if self:factor(a)<=0 or (b-a).Magnitude<.02 then return end
 local p=self:anchor(a);if not p then return end
 local first=p.Origin;local last=Instance.new("Attachment");last.Parent=p;last.Position=b-a
 first.CFrame=CFrame.Angles(0,0,math.pi/2);last.CFrame=CFrame.new(b-a)*CFrame.Angles(0,0,math.pi/2)
 local beam=Instance.new("Beam");beam.Attachment0=first;beam.Attachment1=last;beam.FaceCamera=true;beam.Segments=14;beam.Width0=0;beam.Width1=0;beam.CurveSize0=bend or 0;beam.CurveSize1=-(bend or 0);beam.Color=ColorSequence.new(color);beam.LightEmission=.5;beam.TextureMode=Enum.TextureMode.Stretch;beam.TextureSpeed=.6;beam.Transparency=NumberSequence.new(.2);beam.Parent=p
 if Loader.publishedTexture(texture or "Wind")then Loader.apply(beam,"TextureContent",texture or "Wind")end
 self:job(duration,function(t)local w=width*math.sin(math.pi*t)^.5;beam.Width0=w*2;beam.Width1=w*.24;beam.Transparency=NumberSequence.new(self:transparency(.15+.85*t));beam.CurveSize0=(bend or 0)*(1+t*.3)end,function()self:release(p)end)
end
-- A fork follows an authored direction. Move the control points twice
-- during the pulse, then pull the branches into the tip. One shared anchor.
function Runtime:discharge(a,b,color,width)
 local delta=b-a
 if delta.Magnitude<.25 or self:factor(a)<.4 or self.Settings().ReducedFlashes then return end
 local p=self:anchor(a)
 if not p then return end
 local axis=delta.Unit
 local cf=CFrame.lookAlong(a,axis,math.abs(axis.Y)>.99 and Vector3.zAxis or Vector3.yAxis)
 local nodes={p.Origin}
 local edges={}
 local offsets={Vector2.zero,Vector2.new(.62,.35),Vector2.new(-.8,-.12),Vector2.new(.16,-.43),Vector2.new(-.5,.18),Vector2.zero,Vector2.new(1.5,.92),Vector2.new(2.1,.56)}
 for i=2,8 do
  local node=Instance.new("Attachment")
  node.Parent=p;nodes[i]=node
  local edge=Instance.new("Beam")
  edge.Attachment0=nodes[i==7 and 4 or i-1];edge.Attachment1=node
  edge.FaceCamera=true;edge.Segments=2;edge.LightEmission=.72
  edge.Color=ColorSequence.new(color:Lerp(Color3.new(1,1,1),.76),color)
  edge.Width0=0;edge.Width1=0;edge.Parent=p;edges[i]=edge
 end
 local reach=math.min(1,delta.Magnitude/4)
 self:job(.215,function(t)
  local extension=1-(1-math.min(1,t*4))^2
  local shift=math.max(0,(t-.4)/.6)
  local alpha=math.sin(t*math.pi)^.6
  local fade=NumberSequence.new(self:transparency(.04+.96*t^1.8))
  for i,point in nodes do
   local offset=offsets[i]
   local wobble=math.sin(t*14+i)*.27
   local progress=i<=6 and (i-1)/5 or .58+(i-6)*.12
   local radial=cf.RightVector*offset.X*(1+wobble)+cf.UpVector*offset.Y*(1-wobble)
   point.Position=(delta*(shift+(1-shift)*progress)+radial*reach*.39*(1-shift))*extension
   local edge=edges[i]
   if edge then
    local w=alpha*width*(i>6 and .47 or 1)
    edge.Width0=w;edge.Width1=(i==6 or i==8) and 0 or w*.8;edge.Transparency=fade
   end
  end
 end,function()self:release(p)end)
end

-- Moving attachments draw a real curved trail, with a tapered tail that survives the motion.
function Runtime:orbit(center,color,radius,duration,options)
 options=options or {};if self:factor(center)<=0 then return end
 local p=self:anchor(center);if not p then return end
 local a=p.Origin;local b=Instance.new("Attachment");b.Parent=p
 local trail=Instance.new("Trail");trail.Name="Animated orbit ribbon";trail.Attachment0=a;trail.Attachment1=b
 -- A single continuous per-orbit Trail avoids rebuilding one mesh per
 -- segment. The custom brush meshes remain on impacts and directional cuts.
 trail.Enabled=false
 trail.FaceCamera=true;trail.Lifetime=.16;trail.MinLength=.025;trail.LightEmission=.38
 trail.Color=ColorSequence.new(color:Lerp(Color3.new(1,1,1),.52),color)
 trail.WidthScale=NumberSequence.new({NumberSequenceKeypoint.new(0,.14),NumberSequenceKeypoint.new(.17,.73),NumberSequenceKeypoint.new(.55,.42),NumberSequenceKeypoint.new(1,0)})
 trail.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,self:transparency(.12)),NumberSequenceKeypoint.new(.55,self:transparency(.35)),NumberSequenceKeypoint.new(1,1)})
 trail.Parent=p;if Loader.publishedTexture(options.Texture or "Wind")then Loader.apply(trail,"TextureContent",options.Texture or "Wind")end
 local axis=options.Axis or Vector3.yAxis;local basis=CFrame.lookAlong(Vector3.zero,axis,math.abs(axis.Y)>.99 and Vector3.zAxis or Vector3.yAxis);local phase=options.Phase or 0;local turns=options.Turns or 1
 local finishRadius=options.EndRadius or radius*.3;local width=options.Width or .5
 local function place(t)
  local angle=phase+t*math.pi*2*turns;local r=radius+(finishRadius-radius)*t
  local point=Vector3.new(math.cos(angle)*r,math.sin(angle)*r,(options.Height or 0)*t)
  local tangent=Vector3.new(math.cos(angle),math.sin(angle),0)*width*.5*math.sin(math.pi*(.08+.84*t))
  a.Position=basis:VectorToWorldSpace(point-tangent);b.Position=basis:VectorToWorldSpace(point+tangent)
 end
 place(0)
 self:job(duration+.16,function(t)
  if options.Track then
   local point=options.Track()
   if not point then trail.Enabled=false;return end
   center=point;p.Position=center
  end
  local age=t*(duration+.16);place(math.min(age/duration,1));trail.Enabled=age<duration and self:factor(center)>0
 end,function()self:release(p)end)
 return p
end
-- Project the authored fracture atlas onto the actual contact plane. The
-- anchor remains invisible and never participates in collision or raycasts.
function Runtime:imprint(frame,color,size,duration)
 if self:factor(frame.Position)<.35 or self.Settings().ReducedFlashes then return end
 local texture=Loader.Textures.RiftBloom or (Loader.publishedTexture("RiftBloom") and Loader.texture("RiftBloom"))
 if not texture then return end
 local p=self:anchor(frame.Position)
 if not p then return end
 p.Size=Vector3.new(size,.02,size);p.CFrame=frame
 local surface=Instance.new("SurfaceGui")
 surface.Face=Enum.NormalId.Top;surface.LightInfluence=0;surface.CanvasSize=Vector2.new(256,256)
 surface.SizingMode=Enum.SurfaceGuiSizingMode.FixedSize;surface.Parent=p
 local stamp=Instance.new("ImageLabel")
 stamp.BackgroundTransparency=1;stamp.Size=UDim2.fromScale(1,1)
 stamp.ImageRectSize=Vector2.new(128,128);stamp.ImageContent=texture
 stamp.ImageColor3=color;stamp.ImageTransparency=1;stamp.Parent=surface
 self:job(duration,function(t)
  local i=math.min(15,math.floor(t*16))
  stamp.ImageRectOffset=Vector2.new(i%4*128,math.floor(i/4)*128)
  stamp.ImageTransparency=self:transparency(1-.9*math.min(1,t*12)*(1-t^3))
 end,function()
  p.Size=Vector3.new(.1,.1,.1);self:release(p)
 end)
end
function Runtime:light(position,color)
 if self.Settings().ReducedFlashes or self.Lights>=self:quality().Lights or self:factor(position)<=0 then return end
 local p=self:anchor(position);if not p then return end
 local light=Instance.new("PointLight");light.Range=8;light.Brightness=0;light.Color=color;light.Shadows=false;light.Parent=p;self.Lights+=1
 self:job(.18,function(t)light.Brightness=math.sin(math.pi*t)*.8 end,function()self:release(p);self.Lights-=1 end)
end
function Runtime:afterimages(character,direction,tint,origin)
 if not character or self.Settings().ReducedMotion or self:factor(character:GetPivot().Position)<=0 then return end
 local quality=self:quality()
 local count=origin and math.min(quality.Afterimages,1) or quality.Afterimages
 for i=1,count do task.delay((i-1)*.067,function()
  if not character.Parent or self.Ghosts>=6 then return end;self.Ghosts+=1
  local ghost=Instance.new("Model");ghost.Name="Dissolving afterimage";local count=0
  local shift=origin and (origin-character:GetPivot().Position) or -direction*.32
  for _,part in character:GetChildren()do if part:IsA("BasePart") and part.Archivable and part.Name~="HumanoidRootPart"then
   local cp=part:Clone();cp:ClearAllChildren();cp.Anchored=true;cp.CanCollide=false;cp.CanTouch=false;cp.CanQuery=false;cp.CastShadow=false;cp.Material=Enum.Material.SmoothPlastic;cp.Color=part.Color:Lerp(tint or Color3.fromRGB(179,205,244),.64);cp.Transparency=.46;cp.CFrame+=shift;cp.Parent=ghost;count+=1
  end end
  local parts=ghost:GetChildren();ghost.Parent=self.Folder
  if tint then
   local rim=Instance.new("Highlight")
   rim.FillColor=tint;rim.OutlineColor=tint:Lerp(Color3.new(1,1,1),.5)
   rim.DepthMode=Enum.HighlightDepthMode.Occluded;rim.Adornee=ghost;rim.Parent=ghost
   rim.FillTransparency=.78;rim.OutlineTransparency=.28
  end
  self:job(.35,function(t)
   local opacity=self:transparency(.46+.54*t^.87)
   for _,p in parts do p.Transparency=opacity end
   local rim=ghost:FindFirstChildOfClass("Highlight")
   if rim then rim.OutlineTransparency=self:transparency(.28+.72*t);rim.FillTransparency=.78+.22*t end
  end,function()ghost:Destroy();self.Ghosts-=1 end)
 end)end
end
-- Toy shapes. Each rig is one invisible part with solid, untextured beams: a
-- coloured fill over a wider dark rim. Normal blending keeps the colour in
-- sunlight, and the shapes look the same when custom artwork is unavailable.
-- They fade by getting thinner, so playback allocates nothing per frame.
local ringNodes={}
for i=1,4 do ringNodes[i]=CFrame.Angles(0,0,i*math.pi*.5) end
local spikeCount=8
local function strips(part,a,b,segments)
 local pair={}
 for i=1,2 do
  local beam=Instance.new("Beam")
  beam.Name=i==1 and "Rim" or "Fill"
  beam.Attachment0=a;beam.Attachment1=b
  beam.FaceCamera=true;beam.Segments=segments
  beam.LightEmission=0;beam.LightInfluence=0
  beam.Width0=0;beam.Width1=0
  beam.ZOffset=i==1 and 0 or .04
  beam.Parent=part;pair[i]=beam
 end
 return pair[1],pair[2]
end
local function node(part,cf)
 local a=Instance.new("Attachment")
 if cf then a.CFrame=cf end
 a.Parent=part
 return a
end
local build={}
function build.Ring()
 local rig={Kind="Ring",Part=anchorPart(),A={},Rims={},Fills={}}
 for i,cf in ringNodes do rig.A[i]=node(rig.Part,cf) end
 for i=1,4 do rig.Rims[i],rig.Fills[i]=strips(rig.Part,rig.A[i],rig.A[i%4+1],9) end
 return rig
end
function build.Spikes()
 local rig={Kind="Spikes",Part=anchorPart(),A={},B={},Rims={},Fills={},Base={},Dir={},Reach={}}
 for i=1,spikeCount do
  rig.A[i],rig.B[i]=node(rig.Part),node(rig.Part)
  rig.Rims[i],rig.Fills[i]=strips(rig.Part,rig.A[i],rig.B[i],1)
 end
 return rig
end
-- Minor shapes give up first, so a crowd of dashes can never hide a hit.
function Runtime:takeShape(kind,position,minor)
 if self:factor(position)<=0 then return end
 local q=self:quality()
 if self.Shapes>=(minor and math.floor(q.Shapes*.6) or q.Shapes) or self.Active>=q.Anchors then self.Dropped+=1;return end
 local rig=table.remove(self.ShapePool[kind]) or build[kind]()
 rig.Since=self.Frame
 self.Shapes+=1;self.Active+=1;self.Peak=math.max(self.Peak,self.Active)
 local shade=self:transparency(0)
 if rig.Shade~=shade then
  rig.Shade=shade
  local alpha=NumberSequence.new(shade)
  for i,rim in rig.Rims do rim.Transparency=alpha;rig.Fills[i].Transparency=alpha end
 end
 return rig
end
function Runtime:giveShape(rig)
 rig.Part.Parent=nil
 self.Shapes-=1;self.Active-=1
 local pool=self.ShapePool[rig.Kind]
 if #pool<10 then table.insert(pool,rig) else rig.Part:Destroy() end
end
local function tint(rig,color,rim)
 if rig.Color~=color then
  rig.Color=color
  local paint=ColorSequence.new(color)
  for _,beam in rig.Fills do beam.Color=paint end
 end
 if rig.Rim~=rim then
  rig.Rim=rim
  local paint=ColorSequence.new(rim)
  for _,beam in rig.Rims do beam.Color=paint end
 end
end
local function rimWidth(width)return width+math.min(.22,width*.75) end
-- A pooled rig can be drawn once with its last positions, which turns a small
-- ring into a big square. Keep it hair thin until one frame has used the new ones.
local hair=.001
function Runtime:drawn(rig)return self.Frame>rig.Since end
local function setRing(rig,radius,width,shown)
 local curve=radius*.552285
 local rim=shown and rimWidth(width) or hair
 if not shown then width=hair end
 for i,a in rig.A do
  a.Position=ringNodes[i].UpVector*-radius
  local edge,fill=rig.Rims[i],rig.Fills[i]
  edge.CurveSize0=curve;edge.CurveSize1=curve;fill.CurveSize0=curve;fill.CurveSize1=curve
  edge.Width0=rim;edge.Width1=rim;fill.Width0=width;fill.Width1=width
 end
end
-- frame looks along the ring's axis. From is the starting share of the radius;
-- values above 1 close in. Options: From, Track, Minor.
function Runtime:ring(frame,color,rim,radius,duration,width,options)
 options=options or {}
 local rig=self:takeShape("Ring",frame.Position,options.Minor)
 if not rig then return end
 local from=self.Settings().ReducedMotion and 1 or options.From or .3
 tint(rig,color,rim)
 rig.Part.CFrame=frame
 setRing(rig,radius*from,width,false)
 rig.Part.Parent=self.Folder
 self:job(duration,function(t)
  if options.Track then
   local point=options.Track()
   if not point then return false end
   rig.Part.CFrame=frame.Rotation+point
  end
  setRing(rig,radius*(from+(1-from)*(1-(1-t)^3)),width*(1-t^2.2),self:drawn(rig))
 end,function()self:giveShape(rig)end)
 return true
end
-- A ring held open by its owner, who draws it each frame and must release it.
function Runtime:halo(position)
 local rig=self:takeShape("Ring",position)
 if not rig then return end
 local halo={}
 function halo.draw(frame,color,rim,radius,width)
  if not rig then return end
  tint(rig,color,rim)
  rig.Part.CFrame=frame
  setRing(rig,radius,width,self:drawn(rig))
  if not rig.Part.Parent then rig.Part.Parent=self.Folder end
 end
 function halo.release()
  if rig then self:giveShape(rig);rig=nil end
 end
 return halo
end
function Runtime.facing(position)
 local camera=workspace.CurrentCamera
 local eye=camera and camera.CFrame.Position or position+Vector3.zAxis
 local d=eye-position
 if d.Magnitude<.01 then return CFrame.new(position) end
 return CFrame.lookAlong(position,d,math.abs(d.Unit.Y)>.99 and Vector3.zAxis or Vector3.yAxis)
end
-- Chunky tapered spikes around a hollow centre, so whatever is inside stays
-- visible. The tips jump out, then the bases chase them until nothing is left.
-- Options: Phase; Cone (lean along the frame's look); Along (parallel streaks);
-- Hold (share of life at full size); Tip (tip width / base width); Even; Exact;
-- Flash (skipped with Reduced flashes); Track; Minor.
function Runtime:spikes(frame,color,rim,count,inner,outer,width,duration,options)
 options=options or {}
 local settings=self.Settings()
 if options.Flash and settings.ReducedFlashes then return end
 local rig=self:takeShape("Spikes",frame.Position,options.Minor)
 if not rig then return end
 if not options.Exact then count=math.max(3,math.round(count*(.55+.45*self:factor(frame.Position)))) end
 count=math.min(count,spikeCount)
 local still=settings.ReducedMotion
 local along=options.Along and frame:VectorToObjectSpace(options.Along).Unit
 for i=1,spikeCount do
  local shown=i<=count
  rig.Rims[i].Enabled=shown;rig.Fills[i].Enabled=shown
  if shown then
   local angle=(options.Phase or 0)+(i-1)/count*math.pi*2
   local radial=Vector3.new(math.cos(angle),math.sin(angle),-(options.Cone or 0))
   if not along then radial=radial.Unit end
   local reach=(along and outer or outer-inner)*((options.Even or i%2==1) and 1 or .66)
   rig.Base[i]=radial*inner;rig.Dir[i]=along or radial;rig.Reach[i]=reach
  end
 end
 tint(rig,color,rim)
 rig.Part.CFrame=frame
 local hold=options.Hold or .25
 local tip=options.Tip or 0
 local function draw(t)
  local head=still and 1 or 1-(1-math.min(1,t/.3))^3
  local tail=still and 0 or t<=hold and 0 or ((t-hold)/(1-hold))^2
  local w=width*(still and 1-t^2.5 or 1-.7*tail)
  local edge=rimWidth(w)
  if not self:drawn(rig) then w=hair;edge=hair end
  for i=1,count do
   local base,dir,reach=rig.Base[i],rig.Dir[i],rig.Reach[i]*head
   rig.A[i].Position=base+dir*reach*tail
   rig.B[i].Position=base+dir*reach
   rig.Rims[i].Width0=edge;rig.Rims[i].Width1=edge*tip+(edge-w)*.6
   rig.Fills[i].Width0=w;rig.Fills[i].Width1=w*tip
  end
 end
 draw(0)
 rig.Part.Parent=self.Folder
 self:job(duration,function(t)
  if options.Track then
   local point=options.Track()
   if not point then return false end
   rig.Part.CFrame=frame.Rotation+point
  end
  draw(t)
 end,function()self:giveShape(rig)end)
 return true
end
-- Torn latex: thin glossy wedges with air drag. They tumble, settle on Floor
-- and shrink away. Skipped with Reduced motion. Options: Floor, Lift, String.
function Runtime:scraps(position,colors,count,speed,size,duration,options)
 options=options or {}
 local factor=self:factor(position)
 if factor<=0 or self.Settings().ReducedMotion then return end
 local room=self:quality().Scraps-self.Scraps
 count=math.min(room,math.max(2,math.round(count*factor)))
 if count<=0 then self.Dropped+=1;return end
 local rng=self.Random
 local shade=self:transparency(0)
 local pieces=table.create(count)
 for i=1,count do
  local p=table.remove(self.ScrapPool)
  if not p then
   p=anchorPart();p.Name="Latex scrap";p.Shape=Enum.PartType.Wedge
   p.Material=Enum.Material.SmoothPlastic;p.Reflectance=.12
  end
  local cord=options.String and i==count and count>3
  local s=size*rng:NextNumber(.65,1.2)
  local angle=(i+rng:NextNumber(-.3,.3))/count*math.pi*2
  local out=Vector3.new(math.cos(angle),rng:NextNumber(.15,.95)*(options.Lift or 1),math.sin(angle))
  local full=cord and Vector3.new(.09,size*2.1,.09) or Vector3.new(.12,s*rng:NextNumber(.55,.85),s)
  p.Color=cord and Config.Palette.String or colors[(i-1)%#colors+1]
  p.Transparency=shade;p.Size=full
  pieces[i]={Part=p,Size=full,Start=position+out*size*.6,
   Velocity=out*speed*rng:NextNumber(.7,1.15)*(cord and .35 or 1),
   Turn=CFrame.Angles(rng:NextNumber(0,6),rng:NextNumber(0,6),0),
   SpinX=rng:NextNumber(5,13),SpinY=rng:NextNumber(-9,9)}
  p.CFrame=pieces[i].Turn+pieces[i].Start
  p.Parent=self.Folder
 end
 self.Scraps+=count
 local floor=(options.Floor or -math.huge)+.1
 self:job(duration,function(t)
  local age=t*duration
  local travel=(1-math.exp(-3.4*age))/3.4
  local fall=10*(age-travel)
  local left=t>.7 and math.max(.03,1-(t-.7)/.3) or 1
  for _,piece in pieces do
   local at=piece.Start+piece.Velocity*travel-Vector3.yAxis*fall
   if not piece.Rest and at.Y<=floor then piece.Rest=age end
   if at.Y<floor then at=Vector3.new(at.X,floor,at.Z) end
   local turn=piece.Rest or age
   piece.Part.CFrame=CFrame.new(at)*piece.Turn*CFrame.Angles(turn*piece.SpinX,turn*piece.SpinY,0)
   if left<1 then piece.Part.Size=piece.Size*left end
  end
 end,function()
  self.Scraps-=count
  for _,piece in pieces do
   piece.Part.Parent=nil
   if #self.ScrapPool<24 then table.insert(self.ScrapPool,piece.Part) else piece.Part:Destroy() end
  end
 end)
end
function Runtime:stats()
 local cached=#self.StreakPool
 for _,bucket in self.MeshPool do cached+=#bucket end
 return {Active=self.Active,Meshes=self.MeshActive,Ghosts=self.Ghosts,Lights=self.Lights,Jobs=#self.Jobs,Shapes=self.Shapes,Scraps=self.Scraps,Pooled=#self.Pool,PooledMeshes=cached,Emitted=self.Emitted,Peak=self.Peak,Dropped=self.Dropped}end
return Runtime
