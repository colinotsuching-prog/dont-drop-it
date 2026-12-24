-- Cosmetic motion is sampled after balloon interpolation and never feeds back to physics.
local Loader=require(script.Parent.VisualAssetLoader)
local Config=require(game.ReplicatedStorage.DontDrop.VFXConfig)
local Signature=require(script.Parent.BalloonSignature)
local Trails={}
Trails.__index=Trails
local V=Vector3.new
local white=Color3.new(1,1,1)
local function curve(a,b,c)
 return NumberSequence.new({NumberSequenceKeypoint.new(0,a),NumberSequenceKeypoint.new(.18,b),NumberSequenceKeypoint.new(1,c)})
end
local spectrum=ColorSequence.new({
 ColorSequenceKeypoint.new(0,Color3.fromHex("7EEBFF")),
 ColorSequenceKeypoint.new(.32,Color3.fromHex("BB9CFF")),
 ColorSequenceKeypoint.new(.66,Color3.fromHex("FF84BD")),
 ColorSequenceKeypoint.new(1,Color3.fromHex("FFDA78")),
})
function Trails.new(folder,runtime)
 local p=Instance.new("Part")
 p.Name="Cosmetic trail anchor";p.Size=V(.1,.1,.1);p.Anchored=true;p.Transparency=1
 p.CanCollide=false;p.CanTouch=false;p.CanQuery=false;p.CastShadow=false;p.Parent=folder
 local a=Instance.new("Attachment");a.Parent=p
 local b=Instance.new("Attachment");b.Parent=p
 local trail=Instance.new("Trail")
 trail.Name="Velocity tapered trail";trail.Attachment0=a;trail.Attachment1=b
 trail.FaceCamera=true;trail.Enabled=false;trail.MinLength=.08;trail.LightEmission=.38
 trail.WidthScale=curve(.49,1,0);trail.Transparency=curve(.74,.53,1);trail.Parent=p
 return setmetatable({Runtime=runtime,Clock=0,Step=0,Anchor=p,A=a,B=b,Trail=trail},Trails)
end

-- The house trail: one solid ribbon with no texture or particles, so it looks
-- the same on every client. It starts behind the balloon and stays short.
function Trails:paint(color)
 self.Tint=color
 if self.Id=="Court" then self.Trail.Color=ColorSequence.new(color) end
end
local function court(self,position,velocity,factor)
 local trail=self.Trail
 local speed=velocity.Magnitude
 local strength=math.clamp((speed-12)/38,0,1)
 if factor<=0 or strength<=0 then
  trail.Enabled=false;self.Active=false;self.LastPosition=nil
  return
 end
 local style=Config.CourtTrail
 if self.Id~="Court" then
  self.Id="Court";trail:Clear();trail.Texture=""
  trail.LightEmission=0;trail.LightInfluence=0
  trail.Lifetime=style.Life;trail.MaxLength=style.MaxLength
  trail.WidthScale=NumberSequence.new(1,0)
  trail.Color=ColorSequence.new(self.Tint or style.Color)
 end
 local shade=self.Runtime:transparency(.22)
 if shade~=self.Shade then
  self.Shade=shade
  trail.Transparency=NumberSequence.new(shade,1)
 end
 if self.LastPosition and (position-self.LastPosition).Magnitude>12 then trail:Clear() end
 self.LastPosition=position;self.Active=true
 local dir=velocity.Unit
 local side=dir:Cross(math.abs(dir.Y)>.97 and Vector3.zAxis or Vector3.yAxis).Unit
 local width=style.Width*(.35+.65*strength)*(self.Runtime.Settings().ReducedMotion and .5 or 1)
 self.Anchor.CFrame=CFrame.fromMatrix(position-dir*.95,side,side:Cross(dir),-dir)
 self.A.Position=V(-width*.5,0,0);self.B.Position=V(width*.5,0,0)
 trail.Enabled=true
end

-- Coordinates perpendicular to travel keep the accents outside the balloon silhouette.
-- The up vector of a vertical shot needs an alternate reference axis.
local function axes(dir)
 local side=dir:Cross(math.abs(dir.Y)>.97 and Vector3.zAxis or Vector3.yAxis).Unit
 return side,side:Cross(dir)
end
local function accent(self,style,pos,dir,side,up,scale,detail)
 local id=self.Id
 self.Step+=1
 local parity=self.Step%2==0 and 1 or -1
 local t=self.Clock
 local r=self.Runtime
 local s=pos-dir*1.38
 local color=style.Color
 local function mote(at,vector,speed,life,rotation,acceleration,light,size)
  r:emit(style.Particle,at,white,1,speed,size or style.Size,life,vector,{
   Rotation=rotation,Spin=true,Spread=Vector2.new(13,13),Acceleration=acceleration,
   Fallback=style.Fallback,FallbackColor=color,Light=light,Drag=1.4,Opacity=.17,Smoke=id=="Shadow",
  })
 end
 if id=="Air" then
  local radial=side*math.cos(t*6)+up*math.sin(t*6)
  mote(s+radial*.42,radial,1.1,.4,22*parity,nil,.44)
 elseif id=="Lightning" then
  local peak=s+side*(.51*parity)+up*math.sin(t*22)*.33
  mote(peak,-dir,2,.18,46*parity,nil,.73)
  if detail then
   r:beam(s,peak-dir*.65,color,.065,.115,.17,"Lightning")
   r:beam(peak-dir*.65,s-dir*1.78,white,.046,.1,-.14,"Lightning")
  end
 elseif id=="Fire" then
  mote(s+up*math.sin(t*13)*.24,-dir,1.75,.36,nil,V(0,4,0),.43)
  if detail then r:emit("FireFlipbook",s,color,1,1,.93,.28,-dir,{Opacity=.53,Light=.44}) end
 elseif id=="Galaxy" then
  local radial=side*math.cos(t*7)+up*math.sin(t*7)
  mote(s+radial*.46,radial,1.55,.56,nil,nil,.31)
  if detail then r:emit("Star",s-radial*.45,white,2,1.3,.12,.38,-radial,{Spin=true}) end
 elseif id=="Rainbow" then
  mote(s,up*.45-dir,1.8,.37,parity*12,nil,.41)
 elseif id=="Frost" then
  mote(s+side*parity*.35,side*parity,1.6,.47,nil,V(0,-4,0),.43)
  if detail then r:emit("Wisp",s,color,1,1,.65,.32,-dir,{Opacity=.78,Smoke=true}) end
 elseif id=="Shadow" then
  mote(s+side*math.sin(t*11)*.35,up,1.25,.54,parity*36,V(0,.6,0),.02)
  if detail and parity==1 then r:emit("SmokeFlipbook",s,Color3.fromHex("645182"),1,.95,1.17,.45,up,{Opacity=.67,Smoke=true}) end
 elseif id=="Golden" then
  local angle=t*19
  local ray=side*math.sin(angle)+up*math.cos(angle)
  mote(s+ray*.23,ray,2.7,.4,nil,V(0,-2,0),.63)
  if detail then r:emit("Spark",s,color,3,3,.065,.25,ray-dir,{Velocity=true,Spread=Vector2.new(57,57)}) end
 elseif id=="Void" then
  local radial=side*math.cos(t*8)+up*math.sin(t*8)
  mote(s,-dir,1.5,.42,parity*31,nil,.08)
  if detail then r:emit("Spark",s+radial*.95,color,2,4,.068,.3,-radial,{Drag=.8,Velocity=true,Spread=Vector2.new(4,4)}) end
 elseif id=="Crimson" then
  mote(s+side*.35*parity,-dir,1.5,.26,32*parity,nil,.37)
 elseif id=="Sakura" then
  local lateral=math.sin(t*8)*.46
  mote(s+side*lateral,side*parity+up*.4,2.9,.7,nil,V(1.4,-6,0),.09,.4+scale*.19)
 elseif id=="Butterfly" then
  local lift=math.abs(math.sin(t*10))
  mote(s+side*parity*(.37+lift*.38),side*parity+up,2.2,.6,parity*23,V(0,5,0),.19,.67+lift*.24)
 end
end

function Trails:update(dt,position,velocity,visible,id,skin)
 self.Clock+=dt
 local r=self.Runtime
 local factor=visible and r:factor(position) or 0
 if id=="Court" then court(self,position,velocity,factor);return end
 local speed=velocity.Magnitude
 local strength=math.clamp((speed-8)/40,0,1)
 local enabled=factor>0 and strength>.03
 if not enabled then
  self.Active=false;self.Trail.Enabled=false;self.RibbonPosition=nil;self.LastPosition=nil
  return
 end
 id=Config.Trails[id] and id or "Air"
 local style=Config.Trails[id]
 local published=Loader.publishedTexture(style.Texture)
 local native=published~=nil or Loader.nativeRibbons()
 if self.Id~=id or self.Native~=native then
  self.Id=id;self.Native=native;self.Step=0;self.Trail:Clear();self.Trail.Texture=""
  self.RibbonPosition=nil;self.NextParticle=0;self.NextRibbon=0
  if published then Loader.apply(self.Trail,"TextureContent",style.Texture) end
  self.Trail.Lifetime=style.Life
  self.Trail.Color=id=="Rainbow" and spectrum or ColorSequence.new(style.Color)
 end
 if self.LastPosition and (position-self.LastPosition).Magnitude>12 then self.Trail:Clear();self.RibbonPosition=nil end
 self.LastPosition=position;self.Active=true
 local dir=velocity.Unit
 local side,up=axes(dir)
 local width=style.Width*(.38+.62*strength)*math.sqrt(factor)
 local s=position-dir*.95
 local function offset(t)
  if id=="Air" then return (side*math.cos(t*6)+up*math.sin(t*6))*.36 end
  if id=="Crimson" then return (side*math.cos(t*14)+up*math.sin(t*14))*.33 end
  if id=="Lightning" then return side*(math.sin(t*57)*.24)+up*(math.cos(t*67)*.24) end
  if id=="Sakura" or id=="Butterfly" then return side*(math.sin(t*8)*.35) end
  return Vector3.zero
 end
 local shift=offset(self.Clock)
 self.Trail.Enabled=native
 if native then
  self.Anchor.CFrame=CFrame.fromMatrix(s+shift,side,up,-dir)
  self.A.Position=V(-width/2,0,0);self.B.Position=V(width/2,0,0)
 elseif self.Clock>=self.NextRibbon then
  local prev=self.RibbonPosition
  if prev then
   local color=id=="Rainbow" and Color3.fromHSV(self.Clock*.69%1,.59,1) or style.Color
   r:streak(prev+self.LastShift,s+shift,color,width*.74,style.Life,style.Texture)
   if id=="Crimson" and factor>.62 then
    r:streak(prev-self.LastShift,s-shift,Color3.fromHex("FF937A"),width*.46,.22,"Streak")
   end
  end
  self.RibbonPosition=s;self.LastShift=shift;self.NextRibbon=self.Clock+.069/math.max(.5,math.sqrt(factor))
 end
 if self.Clock>=self.NextParticle then
  self.NextParticle=self.Clock+style.Rate/((.62+strength*.67)*math.max(.28,math.sqrt(factor)))
  accent(self,style,position,dir,side,up,strength,factor>.62)
  if skin and factor>.62 and strength>.28 and self.Clock>=(self.NextSignature or 0) then
   self.NextSignature=self.Clock+.23
   self.Sign=self.Sign==1 and -1 or 1
   Signature.wake(skin,r,position,dir,side,up,self.Clock,self.Sign)
  end
 end
end
return Trails
