-- Cosmetic only. Walk the same short arc segments at any render rate, then
-- interpolate the last pair. A lost packet never changes either launch.
local C=require(game.ReplicatedStorage.DontDrop.Config)
local Flight={}
local step=1/24
local up=Vector3.yAxis
local gravity=up*(-1.55*C.Gravity)

function Flight.new(state,side,origin)
 local right=state.Right
 local front=up:Cross(right)
 local velocity=state.Velocity or front*C.MinSpeed
 local speed=math.clamp(velocity:Dot(front),12,40)
 -- The low, fast copy hits the floor first. The taller arc stays wide
 -- and rebounds on a different beat, even on an empty court.
 local low=side<0
 local spread=C.SplitLateralSpeed*(low and -.87 or 1.08)
 local lift=(low and 4 or 8)+math.clamp(velocity.Y*.15,0,3)
 local horizontal=front*speed*(low and .88 or .65)+right*spread
 local launch=horizontal*(state.Preview and .18 or 1)+up*lift
 local start=state.Origin or origin
 local params
 if state.Collision then
  params=RaycastParams.new()
  params.FilterType=Enum.RaycastFilterType.Include
  params.FilterDescendantsInstances={state.Collision}
  params.RespectCanCollide=not state.QueryOnly
 end
 return {Tick=0,Position=start,Velocity=launch,Normal=launch.Unit,Impact=0,Params=params,
  Floor=(state.FloorY or start.Y-6)+1.95,Rebound=low and 6.7 or 8.5}
end

local function advance(f)
 local p,v=f.Position,f.Velocity
 f.Previous=p
 local remaining=step
 -- Sweep against this arena only. Include training nets, which are
 -- queryable but do not block characters. Bound work at tight corners.
 for _=1,3 do
  local delta=(v+gravity*(remaining*.5))*remaining
  if delta.Magnitude<1e-5 then break end
  local hit=f.Params and workspace:Spherecast(p,C.BalloonRadius,delta,f.Params)
  local t,normal=1,nil
  if hit then t,normal=hit.Distance/delta.Magnitude,hit.Normal end
  -- The tall balloon shell should touch the floor before its center does.
  -- This plane also works when a streamed floor has not arrived yet.
  if delta.Y<0 and p.Y+delta.Y*t<=f.Floor then
   t,normal=math.max(0,(f.Floor-p.Y)/delta.Y),up
   p=Vector3.new(p.X,math.max(f.Floor,p.Y),p.Z)
  end
  p+=delta*t
  v+=gravity*(remaining*t)
  if not normal then break end
  remaining*=1-t
  p+=normal*.018
  local speed=v:Dot(normal)
  if speed<0 then
   local bounce=-speed*.79
   if normal.Y>.65 then bounce=math.max(f.Rebound,math.min(11,bounce)) end
   v=(v-normal*speed)*.94+normal*bounce
   f.Impact=(f.Tick+1)*step-remaining
   f.Normal=normal
  end
 end
 f.Tick+=1
 f.Position=p
 f.Velocity=v*(1-C.Drag*step)
end

function Flight.sample(f,age)
 local time=math.clamp(age,0,C.SplitDuration)/step
 while f.Tick<=time do advance(f) end
 return f.Previous:Lerp(f.Position,math.clamp(time-f.Tick+1,0,1)),f.Velocity
end

return Flight
