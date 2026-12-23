-- A miniature of the actual score timeline, isolated from the match and camera.
-- Viewports draw mesh geometry. Projected masks and a few solid strokes take
-- the place of the live surface GUIs, lights, beams and particle emitters.
local Rig=require(script.Parent.ScoreRig)
local sequences=require(script.Parent.ScoreSequences)
local Preview={}
Preview.__index=Preview
local V=Vector3.new
local peak={.9,.94,.94,1.12,.9}
local tint={"FFAB27","43CFFF","1BE4EF","D242FF","AB58FF"}

local function layer(parent,name,texture,color)
 local image=Instance.new("ImageLabel")
 image.Name=name
 image.BackgroundTransparency=1
 image.Image=texture
 image.ImageColor3=color
 image.AnchorPoint=Vector2.new(.5,.5)
 image.ZIndex=parent.ZIndex
 image.Parent=parent
 return image
end

-- Frozen cards run their callbacks only during construction. The hero keeps
-- its tracks for replay, so looping never allocates another set of parts.
function Preview:add(start,life,update)
 if self.hero then
  table.insert(self.tracks,{start=start,life=life,update=update})
 elseif self.time>=start and self.time<start+life then
  update((self.time-start)/life,self.time)
 end
end

function Preview:mesh(name,color,start,life,animate,material,template)
 -- Only skip loose rubble. Some parts of the hammer use the rock fallback.
 if name=="Rock" and start>0 or not self.hero and (self.time<start or self.time>=start+life) then return end
 -- Glass can obscure its own colored core in a viewport.
 if material==Enum.Material.Glass then material=Enum.Material.SmoothPlastic end
 return Rig.mesh(self,name,color,start,life,animate,material,template)
end

function Preview:stamp(name,color,start,life,animate)
 if name=="Scars" then return end
 if not self.hero and (self.time<start or self.time>=start+life) then return end
 local mask=layer(self.root,name,Rig.texture(name),color)
 local function draw(u)
  local size,_,alpha=animate(u)
  local d=size*self.scale
  mask.Position=UDim2.fromScale(.5,self.floor)
  mask.Size=UDim2.fromScale(d/self.aspect,d*self.pitch)
  mask.ImageTransparency=1-math.clamp(alpha,0,1)
 end
 -- A card's final aspect ratio is known only after the grid lays it out.
 table.insert(self.tracks,{start=start,life=life,update=draw})
end

function Preview:ribbon(color,start,life,animate)
 -- Retain the narrow solar column and forked lightning.
 if self.index~=1 and self.index~=5 then return end
 if self.index==1 and life<.5 then return end
 if self.index==5 and life>1 then return end
 if not self.hero and (self.time<start or self.time>=start+life) then return end
 local p=Instance.new("Part")
 p.Name="Energy"
 p.Shape=Enum.PartType.Cylinder
 p.Anchored=true
 p.CanCollide=false
 p.CanQuery=false
 p.CanTouch=false
 p.Material=Enum.Material.Neon
 p.Color=color
 p.Parent=self.model
 self:add(start,life,function(u)
  local a,b,w0,w1,_,opacity=animate(u)
  local delta=b-a
  local length=delta.Magnitude
  if u>=1 or length<.02 then p.Transparency=1;return end
  local width=math.max(.02,(w0+w1)*(self.index==1 and .19 or .32))
  local up=math.abs(delta.Y)>.95*length and Vector3.xAxis or Vector3.yAxis
  p.Size=V(length,width,width)
  p.CFrame=CFrame.lookAt((a+b)*.5,b,up)*CFrame.Angles(0,math.pi/2,0)
  p.Transparency=1-opacity
 end)
end

function Preview:sheet(name,color,start,life,pos,size,opacity)
 if not self.hero or (name~="Lightning" and name~="Fire") or size<self.r*.5 then return end
 local image=layer(self.root,name,Rig.texture(name),color)
 image.ImageRectSize=Vector2.new(256,256)
 image.ScaleType=Enum.ScaleType.Fit
 self:add(start,life,function(u)
  local frame=math.min(15,math.floor(u*16))
  image.ImageRectOffset=Vector2.new(frame%4*256,math.floor(frame/4)*256)
  image.ImageTransparency=u>=1 and 1 or 1-opacity*.85
  local d=size*self.scale
  image.Size=UDim2.fromScale(d/self.aspect,d)
  image.Position=UDim2.fromScale(.5+pos.X*self.scale/self.aspect,self.floor-pos.Y*self.scale)
 end)
end

function Preview:light()end
function Preview:dust()end
Preview.count=Rig.count

local function sample(self,time)
 for _,track in self.tracks do
  local u=(time-track.start)/track.life
  -- Before a clip starts, put it in its hidden end pose for the next loop.
  if u>=0 and u<1 then
   track.update(u,time)
   track.hidden=false
  elseif not track.hidden then
   track.update(1,time)
   track.hidden=true
  end
 end
end

local function layout(self)
 local vp=self.root.AbsoluteSize
 self.aspect=vp.X>0 and vp.Y>0 and vp.X/vp.Y or 1.45
 local range=46
 local half=math.max(self.index==4 and 15.1 or 12.8,18/math.max(self.aspect,.5))
 local aim=6.8
 self.pitch=self.index==4 and .46 or .32
 local cos=math.sqrt(1-self.pitch*self.pitch)
 self.scale=range/(2*half*(range+aim*self.pitch))
 self.floor=.5+aim*cos*self.scale
 local target=V(0,aim,0)
 self.camera.CFrame=CFrame.lookAt(target+V(0,self.pitch,cos)*range,target)
 self.camera.FieldOfView=math.deg(2*math.atan(half/range))
end

function Preview.new(parent,index,isHero)
 Rig.preload()
 local root=Instance.new("Frame")
 root.Name="ScorePreview"
 root.BackgroundTransparency=1
 root.ClipsDescendants=true
 root.Size=UDim2.fromScale(1,1)
 root.ZIndex=parent.ZIndex+1
 root.Parent=parent
 local glow=layer(root,"Glow",Rig.texture("Spiral"),Color3.fromHex(tint[index]))
 glow.Size=UDim2.fromScale(.92,.94)
 glow.Position=UDim2.fromScale(.5,.53)
 glow.ImageTransparency=.87
 local viewport=Instance.new("ViewportFrame")
 viewport.Name="ScoreGeometry"
 viewport.Size=UDim2.fromScale(1,1)
 viewport.Ambient=Color3.fromRGB(208,212,240)
 viewport.LightColor=Color3.fromRGB(255,247,229)
 viewport.LightDirection=V(-.55,-1,-.58)
 viewport.BackgroundTransparency=1
 viewport.ZIndex=root.ZIndex+1
 viewport.Parent=root
 local camera=Instance.new("Camera")
 camera.Parent=viewport
 viewport.CurrentCamera=camera
 local model=Instance.new("WorldModel")
 model.Parent=viewport
 local self=setmetatable({
  index=index,hero=isHero,model=model,root=root,camera=camera,
  time=isHero and 0 or peak[index],elapsed=0,tracks={},random=Random.new(417+index),
  r=16,h=16,point=Vector3.zero,strength=1,density=isHero and .49 or .32,
 },Preview)
 layout(self)
 sequences[index].Build(self)
 sample(self,self.time)
 root:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
  layout(self)
  sample(self,self.time)
 end)
 return self
end

function Preview:update(dt,reducedMotion)
 if not self.root or not self.hero then return end
 if reducedMotion then
  if self.time==peak[self.index] then return end
  self.time=peak[self.index]
 else
  self.elapsed+=dt
  if self.elapsed<1/30 then return end
  self.time=(self.time+self.elapsed)%sequences[self.index].Duration
  self.elapsed=0
 end
 sample(self,self.time)
end

function Preview:destroy()
 if self.root then
  self.root:Destroy()
  self.root=nil
  table.clear(self.tracks)
 end
end

return Preview
