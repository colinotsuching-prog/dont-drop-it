local Players=game:GetService("Players")
local Audio=require(script.Parent.AudioController)
local Loader=require(script.Parent.VisualAssetLoader)
local Clock=require(script.Parent.TimeStopFX)
local Runtime=require(script.Parent.VFXRuntime)
local Scores=require(script.Parent.ScoreEffects)
local Visual=require(script.Parent.BalloonVisual)
local Compositions=require(script.Parent.VFXCompositions)
local Placement=require(script.Parent.VFXPlacement)
local Split=require(script.Parent.BalloonSplitController)
local FX={Settings={},Movement={}}
local up=Vector3.yAxis
local WHITE=Color3.fromRGB(245,250,255);local CYAN=Color3.fromRGB(151,225,255);local GOLD=Color3.fromRGB(255,221,132);local VIOLET=Color3.fromRGB(174,145,242);local HOT=Color3.fromRGB(249,129,172)
local function character(id)
 local p=id and Players:GetPlayerByUserId(id);if p then return p.Character end
 local bots=workspace:FindFirstChild("DontDropBots");if bots then for _,m in bots:GetChildren()do if m:GetAttribute("DDBotId")==id then return m end end end
end
function FX:init()
 self.Folder=Instance.new("Folder");self.Folder.Name="DontDropLocalEffects";self.Folder.Parent=workspace
 self.Runtime=Runtime.new(self.Folder,function()return self.Settings end)
 self.Split=Split.new(self.Folder)
 self:resetEffects()
 task.spawn(Scores.preload)
 task.spawn(Loader.preload);return self
end
function FX:sound(kind,position,power,pitch)
 Audio:setSettings(self.Settings)
 return Audio:play(kind,position,power,pitch)
end
function FX.revealTimeStop(parent,done)
 return Clock.reveal(parent,done,FX.Settings)
end
function FX:resetEffects()
 Clock.clear(self)
 Compositions.reset(self)
 self.ChargeAt=nil
end
function FX:trackBall(position,visible,velocity)
 if visible then
  if self.BallPosition and not velocity then self.BallVelocity=position-self.BallPosition end
  self.BallPosition=position
  if velocity then self.BallVelocity=velocity end
 elseif self.BallPosition then
  self.BallPosition=nil;self.BallVelocity=nil;self.Flights={}
 end
end
-- A swing is predicted, a hit is not. Draw only the wrist sweep on the
-- Blender contact cue. Sound, compression and sparks wait for the server.
function FX:wristSweep(hand)
 if not hand or not hand.Parent or self.Settings.ReducedMotion then return end
 local p=hand.Position
 local R=self.Runtime
 if R:factor(p)<=0 then return end
 local root=hand.Parent:FindFirstChild("HumanoidRootPart")
 if not root then return end
 local v=root.CFrame.LookVector
 R:beam(p-up*.63-v*.57,p+up*.16+v*.28,WHITE,.21,.18,.28,"FluxRibbon")
end
function FX:charge(model,power,active) Compositions.charge(self,model,power,active) end
local RED=Color3.fromHex("FF325D")
local INDIGO=Color3.fromHex("784DFF")
local INK=Color3.fromHex("32183E")
local function fromFloor(frame)return frame*CFrame.Angles(math.pi/2,0,0) end
function FX:wind(position,direction,color,scale,duration)
 local cf=Compositions.frame(position,direction)
 self.Runtime:mesh("GaleCut",cf,color,duration,scale,1.2,cf.LookVector*1.4)
 self.Runtime:emit("Wisp",position,color,2,3,scale*.8,duration,cf.LookVector,{Opacity=.64,Smoke=true})
end
function FX:hit(data)
 local actor=data.Character or character(data.UserId)
 local R,p,d=self.Runtime,data.Position,data.Direction or -Vector3.zAxis
 local power=data.ChargePower or data.Power or .2
 local max=power>.85 or data.Ability=="SuperHit"
 local medium=max or power>.3
 local hot=power>1 and INDIGO or RED
 local color=data.Perfect and GOLD or data.Ability=="SuperHit" and GOLD or max and hot or medium and CYAN or WHITE
 local duration=max and .52 or medium and .4 or .3
 -- Replication leads the client's interpolated balloon by a few frames.
 -- Only attach to a nearby sample, never a different serve across the room.
 if self.BallPosition and (self.BallPosition-p).Magnitude<5 then p=self.BallPosition end
 local contact=Placement.contact(p,d,actor)
 local cf=Compositions.frame(contact,d)
 local hand=actor and (actor:FindFirstChild("RightHand") or actor:FindFirstChild("Right Arm"))
 Compositions.release(self,data,p,d)
 Visual.impact(data.Balloon or self.BalloonTemplate,R,contact,d,data.Skin)
 R:emit("Flash",contact,WHITE,1,0,max and .92 or .46,.16,d,{Flash=true,Light=.78})
 Compositions.burst(R,contact,d,color,max and 6.4 or medium and 3.6 or 2.5,duration*.76)
 R:wave("PressureCrown",cf,color,duration,max and 1.36 or medium and .94 or .59)
 if hand and (hand.Position-contact).Magnitude<10 then
  R:beam(hand.Position-up*.18,contact,WHITE,.31,.21,.59,"FluxRibbon")
 end
 R:mesh("GaleCut",cf*CFrame.Angles(0,0,.6),WHITE,.24,medium and .61 or .39,1.55,d*.86)
 if medium then
  R:orbit(contact,color,1.75,.29,{Axis=d,Height=-2.8,EndRadius=.67,Turns=.65,Width=.42,Texture="FluxRibbon"})
 end
 if max then
  R:light(contact,color)
  Compositions.spokes(R,cf,color,5.5,5,false)
  Compositions.spokes(R,cf*CFrame.Angles(0,0,.78),power>1 and HOT or GOLD,4,3,true)
  for _,side in {-1,1} do
   local out=cf.RightVector*side
   Compositions.smoke(R,contact+out*.96,out-d*.5,INK,3.75,.59)
   R:mesh("EnergyTendril",cf*CFrame.Angles(0,0,side*1.3),color,.43,.75,side*.8,out*1.8+d*.61)
  end
  if power>1 or data.Ability=="ChaosHit" then
   for _,side in {-1,1} do
    R:discharge(contact,contact+cf.RightVector*3.6*side+cf.UpVector*(side==1 and 2 or -1.3),color,.062)
   end
   local floor=Placement.floorFrame(contact,self.Folder,actor)
   if (contact-floor.Position).Magnitude<7 then R:imprint(floor,HOT,8,.51) end
   R:emit("VortexCurl",contact,INDIGO,1,0,6.1,.39,d,{Opacity=.25})
  end
  self:sound("HitBass",contact,1)
 end
 if data.Perfect then
  local floor=Placement.floorFrame(p,self.Folder,actor)
  R:emit("Star",contact,GOLD,10,11,.36,.52,up,{Spread=Vector2.new(115,115)})
  R:mesh("PressureCrown",fromFloor(floor),GOLD,.43,1.42,.71)
  R:imprint(floor,GOLD,5.3,.44)
  self:sound("Perfect",contact,.8)
  if self.OnPerfect then self.OnPerfect(data) end
 end
 self:sound("Hit",contact,power)
 self.HitAt=os.clock();self.HitPower=power
end
function FX:dash(data)
 local R,p=self.Runtime,data.Position
 local actor=data.Character or character(data.UserId)
 local cf=Compositions.frame(p,data.Direction)
 local quick=data.Kind=="QuickDash"
 local d,c=cf.LookVector,WHITE
 local floor=Placement.floorFrame(p,self.Folder,actor)
 local root=actor and actor:FindFirstChild("HumanoidRootPart")
 local function track()return root and root.Parent and root.Position or p end
 R:afterimages(actor,d,c)
 R:imprint(floor,c,6,.44)
 R:wave("PressureCrown",cf,c,.33,.94)
 R:light(p,c)
 Compositions.burst(R,p,-d,c,6.4,.34)
 R:emit("VortexCurl",p,c,1,0,6,.42,d,{Opacity=.08,Light=.32})
 if quick then R:discharge(p-up*1.1,p+d*3+up*.6,c,.069) end
 R:orbit(p,c,1.1,.235,{Track=track,Axis=d,Height=1,Turns=1.2,EndRadius=.35,Width=.36})
 R:job(.23,function()end,function()
  local arrive=track()
  if (arrive-p).Magnitude>1 and (arrive-p).Magnitude<36 then
   local ground=Placement.floorFrame(arrive,self.Folder,actor)
   R:imprint(ground,c,4.5,.31)
   Compositions.burst(R,ground.Position+up*.3,d,c,3.8,.25)
   -- Two parallel ribbons trace only the distance actually covered.
   for _,sign in {-1,1} do
    local shoulder=cf.RightVector*sign*.58+up*sign*.82
    R:beam(p+shoulder,arrive+shoulder*.73,c,.6,.25,sign*.33,"FluxRibbon")
   end
  end
 end)
 Compositions.smoke(R,floor.Position+up*.6,-d,INK,4.1,.45)
 Compositions.spokes(R,cf,c,4,quick and 5 or 3,quick)
 for _,side in {-1,1} do
  R:orbit(p,c,1.7,.235,{Track=track,Axis=d,Turns=.74,Phase=side*1.57,Height=1.5,EndRadius=.75,Width=.5,Texture="FluxRibbon"})
  R:mesh("GaleCut",cf*CFrame.Angles(0,0,side*1.57),WHITE,.31,.57,side*1.4,-d*.6,{Track=track})
 end
 -- Follow displacement, so wind stops at the same wall as the character.
 local last=p
 R:job(.24,function()
  local here=track()
  if (here-last).Magnitude<2.2 then return end
  if (here-last).Magnitude<16 then
   for _,side in {-1,1} do
    local offset=cf.RightVector*side*.68+up*side*.55
    R:beam(last+offset,here+offset,c,.12,.16,side*.15,"FluxRibbon",true)
   end
  end
  last=here
 end)
 self:sound("Dash",p,.5,quick and 1.58 or 1.13)
end
function FX:landing(position,power,actor)
 if self.Runtime:factor(position)<=0 then return end
 local floor=Placement.floorFrame(position,self.Folder,actor)
 local R=self.Runtime
 R:emit("SmokeFlipbook",floor.Position,Color3.fromRGB(220,216,208),4,4+power*3,1+power*.6,.43,up,{Smoke=true,Opacity=.6,Spread=Vector2.new(100,100)})
 if power>.48 then
  R:mesh("PressureCrown",fromFloor(floor),WHITE,.38,.58+power*.54,.34)
  if power>.82 then R:imprint(floor,VIOLET,4.4,.38) end
 end
end
function FX:pop(data)
 local R,p=self.Runtime,data.Position
 self.Flights={}
 local source=data.Balloon or self.BalloonTemplate
 if source and R:factor(p)>0 and not self.Popping and not self.Settings.ReducedMotion then
  local copy=source:Clone()
  self.Popping=true
  copy.Name="Elastic release"
  local pieces={}
  for _,part in copy:GetDescendants() do
   if part:IsA("BasePart") then
    if part.Transparency>=1 or not part:GetAttribute("OriginalSize") then part:Destroy()
    else pieces[part]=part.Transparency end
   elseif part:IsA("Trail") or part:IsA("Highlight") or part:IsA("ParticleEmitter") then part:Destroy() end
  end
  copy.Parent=self.Folder
  local function compress(t)
   local release=math.clamp((t-.23)/.77,0,1)
   local volume=1-.94*release
   local squash=.27*math.sin(math.min(t/.48,1)*math.pi)
   local scale=Vector3.new(1+squash,1-squash,1+squash)*volume
   Visual.animate(copy,CFrame.new(p+up*(release*.53)),scale,os.clock())
   for piece,alpha in pieces do piece.Transparency=alpha+(1-alpha)*release end
  end
  compress(0)
  R:job(.205,compress,function()copy:Destroy();self.Popping=false end)
 end
 self:landing(p,.78)
 R:emit("Wisp",p,WHITE,6,10,1.22,.42,up,{Smoke=true,Opacity=.4,Spread=Vector2.new(145,145)})
 Compositions.burst(R,p,up,WHITE,3.8,.25)
 self:sound("Landing",p,.45,1.76)
end
function FX:bounce(data)
 local p=data.Contact or data.Position
 local cf=Compositions.frame(p,data.Normal or up)
 local color=data.Enhanced and Color3.fromHex("80FFCE") or WHITE
 if data.Enhanced then
  self.Flights.WallBounce=nil
  self.Runtime:wave("PressureCrown",cf,color,.41,1.06)
  Compositions.spokes(self.Runtime,cf,color,3.8,4,true)
  self.Runtime:light(p,color)
 end
 Compositions.burst(self.Runtime,p,cf.LookVector,color,data.Enhanced and 4.6 or 1.65,.23)
 self:sound("Bounce",p,data.Power,data.Enhanced and 1.19 or 1.82)
end
function FX:sprint(actor,position,direction,speed)
 local R=self.Runtime
 if R:factor(position)<=0 then return end
 local strength=math.clamp((speed-18)/12,.28,1)
 local side=math.floor(os.clock()*5)%2==0 and 1 or -1
 local foot=actor and actor:FindFirstChild(side==1 and "RightFoot" or "LeftFoot")
 local cf=Compositions.frame(position,direction)
 local shoulder=position+cf.RightVector*side+up*.49
 local step=foot and foot.Position or position-up*2.42
 R:beam(shoulder,shoulder-direction*(1+strength*2),WHITE,.14*strength,.2,.24,"FluxRibbon")
 R:emit("Wisp",step,WHITE,1,2,.48,.27,-direction,{Smoke=true,Opacity=.73})
 if strength>.52 then R:beam(step,step-direction*1.38+up*.45,CYAN,.15,.19,.11,"FluxRibbon") end
end
function FX:play(data)
 if not self.Runtime or not data then return end
 data.Position=data.Position or Vector3.zero
 if data.Kind=="TimeStop" then
  local ok,err=pcall(Clock.start,self,data)
  if not ok then Clock.clear(self);warn("Time Stop",err) end
 elseif data.Kind=="TimeResume" then Clock.event(self,data)
 elseif data.Kind=="Hit"then self:hit(data)
 elseif data.Kind=="Dash"then self:dash(data)
 elseif data.Kind=="BalloonLanding"then
  if data.Court then
   if data.Score then Scores.play(self,data.Score) end
  else self.PendingScore=data.Score end
  self:pop(data)
 elseif data.Kind=="Landing" or data.Kind=="Stumble" then self:landing(data.Position,data.Power or .4);self:sound("Landing",data.Position,data.Power)
 elseif data.Kind=="Jump"then self:wind(data.Position-up*2,up,WHITE,.42,.3);self:landing(data.Position,.27,data.Character)
 elseif data.Kind=="Vault"then
  local actor=data.Character or character(data.UserId)
  local root=actor and actor:FindFirstChild("HumanoidRootPart")
  self.Runtime:orbit(data.Position,CYAN,1.3,(data.Duration or .66)*.83,{Axis=data.Direction or Vector3.zAxis,Track=function()return root and root.Parent and root.Position end,Width=.33,Turns=.65,EndRadius=.54,Texture="FluxRibbon"})
  task.delay((data.Duration or .66)*.3,function()
   if actor and not actor.Parent then return end
   local hand=actor and(actor:FindFirstChild("LeftHand")or actor:FindFirstChild("Left Arm"))
   self.Runtime:emit("Spark",hand and hand.Position or data.Position+Vector3.yAxis,WHITE,3,3,.16,.25,Vector3.yAxis)
  end)
 elseif data.Kind=="Sprint"then self:sprint(data.Character,data.Position,data.Direction or Vector3.zAxis,28)
 elseif data.Kind=="Bounce"then self:bounce(data)
 elseif data.Kind=="Victory"then
  for i,c in {CYAN,HOT,GOLD,VIOLET,Color3.fromRGB(145,231,184)}do
   self.Runtime:emit("Confetti",data.Position+Vector3.new(0,3,0),c,8,13,.2,1.3,Vector3.yAxis,{Spin=true,Acceleration=Vector3.new(0,-12,0),Spread=Vector2.new(75,75),Light=0,Opacity=0})
  end;Audio:victory(data.Position)
 elseif data.Kind=="Elimination" or data.Kind=="Defeat" then self.Hands[data.UserId or 0]=nil;self.Reach[data.UserId or 0]=nil;self:landing(data.Position,.5);self.Runtime:emit("Wisp",data.Position,HOT,4,3,1,.6,Vector3.yAxis,{Smoke=true,Opacity=.65});self:sound("Elimination",data.Position,.4)
 else Compositions.activate(self,data,data.Character or character(data.UserId))end
end
function FX:updateMovement(dt)
 local now=os.clock();if now-(self.MoveScan or 0)<.1 then return end;self.MoveScan=now
 local actors={};for _,p in Players:GetPlayers()do if p.Character then actors[#actors+1]=p.Character end end
 local bots=workspace:FindFirstChild("DontDropBots");if bots then for _,m in bots:GetChildren()do actors[#actors+1]=m end end
 local seen={}
 for _,model in actors do
  local root=model:FindFirstChild("HumanoidRootPart");local hum=model:FindFirstChildOfClass("Humanoid")
  if not root or not hum then continue end
  seen[model]=true;local state=self.Movement[model]or {Air=false,At=0,Fall=0};self.Movement[model]=state
  local velocity=root.AssemblyLinearVelocity;local air=hum.FloorMaterial==Enum.Material.Air;local traversing=model:GetAttribute("DDTraversing")
  if traversing=="Vault"and not state.Vault then self:play({Kind="Vault",Character=model,Position=root.Position,Direction=root.CFrame.LookVector,Duration=model:GetAttribute("DDTraverseDuration")})end
  state.Vault=traversing=="Vault"
  if air then state.Fall=math.max(state.Fall,-velocity.Y)
  elseif state.Air and state.Fall>7 and not traversing then self:landing(root.Position,math.clamp(state.Fall/65,.1,1),model);state.Fall=0 end
  if not air and not traversing and Vector3.new(velocity.X,0,velocity.Z).Magnitude>20 and now-state.At>.24 then
   state.At=now;self:sprint(model,root.Position,velocity.Unit,velocity.Magnitude)
  end
  state.Air=air
 end
 for m in pairs(self.Movement)do if not seen[m]then self.Movement[m]=nil end end
end
return FX
