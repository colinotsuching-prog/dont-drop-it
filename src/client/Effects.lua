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
local Trails=require(script.Parent.BalloonTrailController)
local Config=require(game.ReplicatedStorage.DontDrop.VFXConfig)
local Catalog=require(game.ReplicatedStorage.DontDrop.CosmeticCatalog)
local P=Config.Palette
local FX={Settings={},Movement={}}
local up=Vector3.yAxis
local WHITE=Color3.fromRGB(245,250,255);local CYAN=Color3.fromRGB(151,225,255)
local function character(id)
 local p=id and Players:GetPlayerByUserId(id);if p then return p.Character end
 local bots=workspace:FindFirstChild("DontDropBots");if bots then for _,m in bots:GetChildren()do if m:GetAttribute("DDBotId")==id then return m end end end
end
-- Scraps and trail take the equipped balloon's own colour.
local function skinColor(model,skin)
 local item=Catalog.resolve(skin or model and model:GetAttribute("Skin")) or Catalog.ById.Classic
 return item.Id=="Classic" and P.Red or item.Color
end
function FX:init()
 self.Folder=Instance.new("Folder");self.Folder.Name="DontDropLocalEffects";self.Folder.Parent=workspace
 self.Runtime=Runtime.new(self.Folder,function()return self.Settings end)
 self.Split=Split.new(self.Folder)
 self.BallTrail=Trails.new(self.Folder,self.Runtime)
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
 self:trailBall()
end
function FX:trackBall(position,visible,velocity)
 if visible then
  if self.BallPosition and not velocity then self.BallVelocity=position-self.BallPosition end
  self:trailBall(position,velocity)
  self.BallPosition=position
  if velocity then self.BallVelocity=velocity end
 elseif self.BallPosition then
  self.BallPosition=nil;self.BallVelocity=nil;self.Flights={}
  self:trailBall()
 end
end
-- One tapered ribbon in the balloon's own colour. Call with nothing to hide it.
function FX:trailBall(position,velocity)
 local trail=self.BallTrail
 if not trail then return end
 local now=os.clock()
 local dt=math.clamp(now-(self.TrailAt or now),1/240,.1)
 self.TrailAt=now
 if not position then trail:update(dt,Vector3.zero,Vector3.zero,false);return end
 -- The lab moves its balloon without a velocity, so measure one.
 if not velocity then velocity=self.BallPosition and (position-self.BallPosition)/dt or Vector3.zero end
 local skin=self.BalloonTemplate and self.BalloonTemplate:GetAttribute("Skin")
 if skin~=self.TrailSkin then self.TrailSkin=skin;trail:paint(skinColor(nil,skin)) end
 trail:update(dt,position,velocity,true,"Court")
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
-- Camera-facing beams on the floor would sink half their width into it.
local function floorRing(R,floor,color,rim,radius,duration,width,options)
 local normal=floor.UpVector
 return R:ring(Compositions.frame(floor.Position+normal*width*.6,normal),color,rim,radius,duration,width,options)
end
local function dust(R,at,count,speed,size,direction)
 R:emit("SmokeFlipbook",at,P.Dust,count,speed,size,.42,direction or up,{Smoke=true,Light=0,Opacity=.3,Spread=Vector2.new(82,82)})
end
function FX:wind(position,direction,color,scale,duration)
 local cf=Compositions.frame(position,direction)
 self.Runtime:mesh("GaleCut",cf,color,duration,scale,1.2,cf.LookVector*1.4)
 self.Runtime:emit("Wisp",position,color,2,3,scale*.8,duration,cf.LookVector,{Opacity=.64,Smoke=true})
end
-- Size and shape carry the strength: a small sky ring, a sun ring with short
-- spikes, then a red ring twice as wide with a full star. Grape is an
-- overcharge and gold with teal is a perfect hit. The star is centred on the
-- balloon with a hollow middle, so the balloon always shows through it.
local tiers={
 {Ring=P.Sky,Radius=1.9,Width=.17,Life=.26},
 {Ring=P.Sun,Radius=2.9,Width=.28,Life=.32,Star=P.Paper,Points=5,Outer=3,Spike=.5},
 {Ring=P.Red,Radius=4.4,Width=.46,Life=.4,Star=P.Sun,Points=8,Outer=4.3,Spike=.8,Streaks=5},
 {Ring=P.Grape,Radius=5.2,Width=.54,Life=.44,Star=P.Sun,Points=8,Outer=5,Spike=.9,Streaks=6},
}
function FX:hit(data)
 local actor=data.Character or character(data.UserId)
 local R,p,d=self.Runtime,data.Position,data.Direction or -Vector3.zAxis
 local power=data.ChargePower or data.Power or .2
 local max=power>Config.Power.Strong or data.Ability=="SuperHit"
 local tier=tiers[power>1 and 4 or max and 3 or power>Config.Power.Medium and 2 or 1]
 -- Replication leads the client's interpolated balloon by a few frames.
 -- Only attach to a nearby sample, never a different serve across the room.
 if self.BallPosition and (self.BallPosition-p).Magnitude<5 then p=self.BallPosition end
 local contact=Placement.contact(p,d,actor)
 local cf=Compositions.frame(contact,d)
 local rich=R:factor(p)>.4
 if self.ChargeActor and self.ChargeActor==actor then Compositions.dropCharge(self) end
 Compositions.release(self,data,p,d)
 Visual.impact(data.Balloon or self.BalloonTemplate,R,contact,d,data.Skin)
 local perfect=data.Perfect
 local main=perfect and P.Sun or tier.Ring
 R:ring(cf,main,P.Ink,tier.Radius,tier.Life,tier.Width)
 if perfect then
  -- Five long even points, held for a beat. No other hit makes this star.
  R:spikes(R.facing(p),P.Sun,P.Ink,5,2,tier.Radius+.9,1.05,.5,{Phase=math.pi*.5,Even=true,Exact=true,Hold=.45})
  local floor=Placement.floorFrame(p,self.Folder,actor)
  if (p-floor.Position).Magnitude<16 then floorRing(R,floor,P.Teal,P.Ink,3.8,.45,.34) end
  R:emit("Star",p,P.Sun,6,12,.2,.5,up,{Light=.1,Opacity=0,Spread=Vector2.new(115,115),Acceleration=-up*14})
  self:sound("Perfect",contact,.8)
  if self.OnPerfect then self.OnPerfect(data) end
 elseif tier.Star then
  R:spikes(R.facing(p),tier.Star,P.Ink,tier.Points,2,tier.Outer,tier.Spike,tier.Life*.75,{Phase=.4,Flash=true})
 end
 if max then
  R:light(contact,main)
  -- Streaks lean the way the balloon leaves, so the direction reads too.
  if rich and tier.Streaks and not self.Settings.ReducedMotion then
   R:spikes(cf+d*1.4,main,P.Ink,tier.Streaks,.9,3.6,.32,.34,{Cone=1.5,Phase=.9,Minor=true})
  end
  local floor=Placement.floorFrame(contact,self.Folder,actor)
  if (contact-floor.Position).Magnitude<9 then dust(R,floor.Position,rich and 6 or 3,9,1.5) end
  if power>1 or data.Ability=="ChaosHit" then
   for _,side in {-1,1} do
    R:discharge(contact,contact+cf.RightVector*3.6*side+cf.UpVector*(side==1 and 2 or -1.3),main,.062)
   end
  end
  self:sound("HitBass",contact,1)
 else
  R:emit("Wisp",contact,P.Paper,tier.Star and 3 or 2,5,.6,.26,d,{Smoke=true,Light=0,Opacity=.45,Spread=Vector2.new(60,60)})
 end
 self:sound("Hit",contact,power)
 self.HitAt=os.clock();self.HitPower=power
end
function FX:dash(data)
 local R,p=self.Runtime,data.Position
 local actor=data.Character or character(data.UserId)
 local cf=Compositions.frame(p,data.Direction)
 local quick=data.Kind=="QuickDash"
 local d,color=cf.LookVector,quick and P.Teal or P.Sky
 local still=self.Settings.ReducedMotion
 local root=actor and actor:FindFirstChild("HumanoidRootPart")
 local function track()return root and root.Parent and root.Position or p end
 -- The ring stays at the start while the streaks follow the runner. They stop
 -- where the body stops, so a wall never has a dash drawn through it.
 R:ring(cf,color,P.Ink,2.5,.3,.3,{Minor=true})
 if not still then
  R:spikes(cf,P.Paper,color:Lerp(P.Ink,.45),5,1.15,5.4,.3,.34,{Along=-d,Phase=.6,Hold=.5,Track=track,Minor=true})
 end
 local floor=Placement.floorFrame(p,self.Folder,actor)
 dust(R,floor.Position+up*.2,5,8,1.35,up*.5-d)
 if quick then
  R:afterimages(actor,d,color)
  R:discharge(p-up*1.1,p+d*3+up*.6,color,.069)
 end
 R:job(.25,function()end,function()
  local arrive=track()
  local moved=(arrive-p).Magnitude
  if moved<=1 or moved>=36 then return end
  local ground=Placement.floorFrame(arrive,self.Folder,actor)
  if (arrive-ground.Position).Magnitude<6 then
   dust(R,ground.Position+up*.2,3,6,1.1,d+up*.5)
   floorRing(R,ground,color,P.Ink,2,.24,.18,{Minor=true})
  end
 end)
 self:sound("Dash",p,.5,quick and 1.58 or 1.13)
end
function FX:landing(position,power,actor)
 if self.Runtime:factor(position)<=0 then return end
 local floor=Placement.floorFrame(position,self.Folder,actor)
 local R=self.Runtime
 dust(R,floor.Position+up*.15,3+math.round(power*3),4+power*5,.9+power*.7)
 if power>.48 then floorRing(R,floor,P.Paper,P.Dust:Lerp(P.Ink,.45),1.5+power*1.5,.3,.1+power*.12,{Minor=true}) end
end
-- The loading screen's pop in the world: the skin splits at once into tumbling
-- latex, one shock ring runs out and the string drops.
function FX:pop(data)
 local R,p=self.Runtime,data.Position
 self.Flights={}
 self:trailBall()
 local color=skinColor(data.Balloon or self.BalloonTemplate)
 local floor=Placement.floorFrame(p,self.Folder)
 local gap=(p-floor.Position).Magnitude
 local grounded=gap>.01 and gap<7
 R:ring(R.facing(p),P.Paper,color:Lerp(P.Ink,.35),4.6,.34,.34,{From=.36})
 R:spikes(R.facing(p),color,P.Ink,7,.8,3.1,.75,.24,{Flash=true,Hold=.1})
 R:scraps(p,{color,color:Lerp(P.Ink,.32),color:Lerp(P.Paper,.28)},8,19,1.15,1.25,
  {Floor=grounded and floor.Position.Y or p.Y-7,String=true})
 if grounded then dust(R,floor.Position+up*.15,5,7,1.4) end
 self:sound("Landing",p,.45,1.76)
end
-- A flat red cross above the head that holds long enough to read, then dust where they stood.
function FX:eliminate(data)
 local R,p=self.Runtime,data.Position
 local floor=Placement.floorFrame(p,self.Folder,data.Character or character(data.UserId))
 local mark=p+up*4.7
 R:spikes(R.facing(mark),P.Red,P.Ink,4,.05,2.3,.62,.85,{Phase=math.pi*.25,Even=true,Exact=true,Hold=.6,Tip=.85})
 floorRing(R,floor,P.Red,P.Ink,3.4,.45,.34)
 dust(R,floor.Position+up*.2,6,7,1.6)
 R:scraps(p,{P.Red,P.Ink},4,13,.7,1,{Floor=floor.Position.Y})
 self:sound("Elimination",p,.4)
end
-- A gold crown of spikes overhead and brand confetti in two short volleys.
function FX:victory(data)
 local R,p=self.Runtime,data.Position
 local floor=Placement.floorFrame(p,self.Folder,data.Character or character(data.UserId))
 local crown=p+up*2.2
 floorRing(R,floor,P.Sun,P.Ink,5,.6,.5)
 R:spikes(R.facing(crown),P.Sun,P.Ink,8,2.6,4.8,.8,.75,{Phase=math.pi*.5,Hold=.45,Exact=true})
 local function volley(colors)
  for i,color in colors do
   local side=i%2==0 and 1 or -1
   R:emit("Confetti",p+up*2.6,color,9,17,.24,1.25,Vector3.new(side*.4,1,0),
    {Spin=true,Light=0,Opacity=0,Brightness=1,Drag=2.4,Acceleration=-up*15,Spread=Vector2.new(38,38)})
  end
 end
 volley({P.Red,P.Sun})
 R:scraps(p+up*2.4,{P.Teal,P.Red,P.Sky,P.Sun},5,17,.75,1.5,{Floor=floor.Position.Y,Lift=1.8})
 if not self.Settings.ReducedMotion then R:job(.24,function()end,function()volley({P.Teal,P.Sky})end) end
 Audio:victory(p)
end
function FX:bounce(data)
 local R=self.Runtime
 local p=data.Contact or data.Position
 local cf=Compositions.frame(p,data.Normal or up)
 if data.Enhanced then
  self.Flights.WallBounce=nil
  R:ring(cf,P.Go,P.Ink,3.2,.36,.36)
  R:spikes(cf,P.Paper,P.Ink,6,1.3,3.4,.42,.28,{Cone=.35,Flash=true})
  R:light(p,P.Go)
 else R:ring(cf,P.Paper,P.Sky:Lerp(P.Ink,.4),1.4,.2,.14,{Minor=true}) end
 R:emit("Wisp",p,P.Paper,data.Enhanced and 4 or 2,5,.6,.25,cf.LookVector,{Smoke=true,Light=0,Opacity=.45,Spread=Vector2.new(70,70)})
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
  Compositions.dropCharge(self)
  self:trailBall()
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
  local way=data.Direction or Vector3.zAxis
  if not self.Settings.ReducedMotion then
   self.Runtime:spikes(Compositions.frame(data.Position,way),P.Sky,P.Ink,3,1.1,2.8,.22,(data.Duration or .66)*.7,
    {Along=-way,Hold=.55,Minor=true,Track=function()return root and root.Parent and root.Position or nil end})
  end
  task.delay((data.Duration or .66)*.3,function()
   if actor and not actor.Parent then return end
   local hand=actor and(actor:FindFirstChild("LeftHand")or actor:FindFirstChild("Left Arm"))
   dust(self.Runtime,hand and hand.Position or data.Position+up,3,3,.7)
  end)
 elseif data.Kind=="Sprint"then self:sprint(data.Character,data.Position,data.Direction or Vector3.zAxis,28)
 elseif data.Kind=="Bounce"then self:bounce(data)
 elseif data.Kind=="Victory"then self:victory(data)
 elseif data.Kind=="Elimination" or data.Kind=="Defeat" then
  self.Hands[data.UserId or 0]=nil;self.Reach[data.UserId or 0]=nil
  self:eliminate(data)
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
