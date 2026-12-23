local C=require(game.ReplicatedStorage.DontDrop.Config)
local Rules=require(game.ReplicatedStorage.DontDrop.Rules)
local Physics={};Physics.__index=Physics

-- Start time in simulated seconds and heading relative to the shot, in degrees.
-- Short transitions keep the corners sharp at snapshot rate. The last leg
-- stays turned after the timer expires, including after a mirrored wall bounce.
local cuts={
 {0,67},{.20,-70},{.59,65},{.96,-74},{1.27,69},
 {1.57,-68},{1.83,72},{2.03,-57},
}
local function chaosHeading(t)
 local previous=0
 for _,cut in ipairs(cuts) do
  local u=(t-cut[1])/.039
  if u<1 then
   if u<=0 then break end
   return math.rad(previous+(cut[2]-previous)*u*u*(3-2*u))
  end
  previous=cut[2]
 end
 return math.rad(previous)
end

-- A straight drop onto furniture should roll off, not bounce in place.
-- Only probe slow top contacts. Keep the rebound's lift and all fast shots.
local driftSpeed=5.5
local function driftOffTop(ball,hit)
 local velocity=ball.Velocity
 local horizontal=Vector3.new(velocity.X,0,velocity.Z)
 if horizontal.Magnitude>=driftSpeed then return end
 local part=hit.Instance
 local offset=hit.Position-part.Position
 local radius=C.BalloonRadius
 local best,cost=nil,math.huge
 local fallback,space=nil,-math.huge
 local function edge(axis,half)
  local flat=Vector3.new(axis.X,0,axis.Z)
  if flat.Magnitude<.01 then return end
  local direction=flat.Unit
  local distance=math.max(0,half-offset:Dot(axis))+radius+.12
  local travel=direction*distance
  -- Leave room for the whole balloon, including beside walls. An adjoining
  -- display at the same height is a seam, not a downward exit.
  local wall=workspace:Spherecast(ball.Position,radius,travel,ball.Params)
  local room=wall and wall.Distance or distance
  local bias=horizontal:Dot(direction)/driftSpeed
  if room+bias>space then fallback,space=direction,room+bias end
  if wall then return end
  local below=workspace:Spherecast(ball.Position+travel,radius,-Vector3.yAxis*radius,ball.Params)
  if below and not below.Instance:GetAttribute("DropFloor") then return end
  local score=distance*(1-.5*bias)
  if score<cost then best,cost=direction,score end
 end
 local frame,half=part.CFrame,part.Size*.5
 edge(frame.RightVector,half.X)
 edge(-frame.RightVector,half.X)
 edge(frame.LookVector,half.Z)
 edge(-frame.LookVector,half.Z)
 -- On a continuous run of shelves, keep moving across the top and
 -- re-evaluate at the next contact. Normal collision sweeps still apply.
 ball.Velocity=(best or fallback)*driftSpeed+Vector3.yAxis*velocity.Y
end

function Physics.new(collision,onFloor,onBounce)
 local origin=collision:GetAttribute("ArenaOrigin") or Vector3.zero
 local initial=origin+Vector3.new(0,15,0)
 local self=setmetatable({Position=initial,BoundsOrigin=origin,Velocity=Vector3.zero,Active=false,Age=0,
  Flight=0,CollisionSerial=0,Effects={},LastSafe=initial,StuckTime=0,OnFloor=onFloor,OnBounce=onBounce},Physics)
 self.Params=RaycastParams.new();self.Params.FilterType=Enum.RaycastFilterType.Include;self.Params.FilterDescendantsInstances={collision};self.Params.RespectCanCollide=true
 return self
end
function Physics:launch(position,velocity)
 self.Serving=false
 self.Position=position;self.Velocity=velocity;self.Age=0;self.StuckTime=0;self.Active=true;self.Flight+=1;self.Effects={}
end
-- Both courts start with a higher toss. Portal changes the flight ID, so
-- keep the opening restriction until the next actual launch.
function Physics:serve(position)
 self.ResetSerial=(self.ResetSerial or 0)+1
 self:launch(position,Vector3.yAxis*C.ServeTossSpeed)
 self.Serving=true
end
function Physics:reset(position)
 self:launch(position,Vector3.new(0,9,0))
end
function Physics:step(dt)
 if not self.Active then return end
 self.Age+=dt
 local now=workspace:GetServerTimeNow();local e=self.Effects
 if e.Freeze and now<e.Freeze then self.Age-=dt;return end
 local gravity=e.Gravity and now<e.Gravity and -C.Gravity*.6 or C.Gravity
 local acceleration=Vector3.new(0,-gravity,0)
 local angle=e.Curve and now<e.Curve and C.CurveTurnRate*dt or 0
 local chaos=e.Chaos and now<e.Chaos
 if chaos then
  e.ChaosTime=(e.ChaosTime or 0)+dt
  e.ChaosSide=e.ChaosSide or (self.Flight%2==0 and -1 or 1)
  local heading=chaosHeading(e.ChaosTime)
  angle+=(heading-(e.ChaosHeading or 0))*e.ChaosSide
  e.ChaosHeading=heading
 end
 if angle~=0 then
  -- Turn the real velocity before the sweep. Height, speed, and the
  -- collision radius stay the same as on a regular shot.
  local cosine,sine=math.cos(angle),math.sin(angle);local v=self.Velocity
  self.Velocity=Vector3.new(v.X*cosine-v.Z*sine,v.Y,v.X*sine+v.Z*cosine)
 end
 if e.Pull and now<e.Pull.Until then
  local delta=e.Pull.Position-self.Position
  if delta.Magnitude>1 then acceleration+=delta.Unit*math.min(24,delta.Magnitude*2) end
 end
 self.Velocity=Rules.balloonVelocity(self.Velocity,acceleration,dt)
 local remaining=dt
 for _=1,4 do
  local movement=self.Velocity*remaining
  if movement.Magnitude<.0001 then break end
  local hit=workspace:Spherecast(self.Position,C.BalloonRadius,movement,self.Params)
  if not hit then self.Position+=movement;break end
  self.Position+=movement.Unit*math.max(0,hit.Distance-.025)
  if hit.Instance:GetAttribute("DropFloor") and hit.Normal.Y>.65 then
   self.Active=false;self.OnFloor(hit);return
  end
  local restitution=hit.Instance:GetAttribute("Restitution") or C.Restitution
  self.Velocity=Rules.reflect(self.Velocity,hit.Normal,restitution)
  local wall=math.abs(hit.Normal.Y)<.5
  -- A reflection mirrors the remaining cuts as well as the current leg.
  if chaos and wall then e.ChaosSide=-e.ChaosSide end
  local enhanced=e.WallBounce and wall
  if enhanced then self.Velocity*=1.25;e.WallBounce=nil end
  self.Position+=hit.Normal*.05
  if hit.Normal.Y>.98 then driftOffTop(self,hit) end
  self.CollisionSerial+=1
  remaining*=math.clamp(1-hit.Distance/movement.Magnitude,0,1)
  self.OnBounce(hit,self.Position,self.Velocity,enhanced)
 end
 -- Map clones and the practice court each have their own boundary center.
 local relative=self.Position-self.BoundsOrigin
 if relative.Y< -5 or relative.Y>80 or math.abs(relative.X)>(self.BoundsX or 85) or math.abs(relative.Z)>(self.BoundsZ or 70) then self.Active=false;self.OnFloor(nil,true);return end
 if self.Velocity.Magnitude<1.8 then self.StuckTime+=dt else self.StuckTime=0;self.LastSafe=self.Position end
 if self.StuckTime>1.5 or self.Age>14 then self.Active=false;self.OnFloor(nil,true) end
end
-- Network velocity must reflect visible motion while time-altering abilities run.
function Physics:visualVelocity()
 local now=workspace:GetServerTimeNow()
 if self.Effects.Freeze and now<self.Effects.Freeze then return Vector3.zero end
 return self.Velocity
end
return Physics
