local C=require(script.Parent.Config)
local Rules={}
function Rules.finite(x) return type(x)=="number" and x==x and math.abs(x)<1e7 end
function Rules.validDirection(v)
 return typeof(v)=="Vector3" and Rules.finite(v.X) and Rules.finite(v.Y) and Rules.finite(v.Z) and v.Magnitude>0.5 and v.Magnitude<2
end
function Rules.power(elapsed,passive)
 if not Rules.finite(elapsed) then return 0 end
 local normal=math.clamp(elapsed/C.ChargeTime,0,1)
 if passive~="Overcharge" or elapsed<=C.ChargeTime then return normal end
 -- The first half charges normally. Beyond 100%, each additional percent
 -- takes longer: t/T=(q+2q²)/3, reaching 200% after six seconds total.
 local extra=math.clamp((elapsed-C.ChargeTime)/C.OverchargeTime,0,1)
 return 1+(math.sqrt(1+24*extra)-1)/4
end
function Rules.reachBonus(started,untilTime,now)
 -- Server timestamps are Unix-scale numbers, unlike bounded coordinates.
 local function validTime(value)return type(value)=="number"and value==value and math.abs(value)<1e12 end
 if not validTime(untilTime)or not validTime(now)or now>=untilTime then return 0 end
 local fadeIn=validTime(started)and math.clamp((now-started)/C.ReachBlendTime,0,1)or 1
 local fadeOut=math.clamp((untilTime-now)/C.ReachBlendTime,0,1)
 local t=math.min(fadeIn,fadeOut)
 return C.ReachBonus*t*t*(3-2*t)
end
function Rules.forward(look)
 local flat=Vector3.new(look.X,0,look.Z)
 return flat.Magnitude>.01 and flat.Unit or Vector3.new(0,0,-1)
end
function Rules.inFront(look,delta)
 local flat=Vector3.new(delta.X,0,delta.Z)
 return flat.Magnitude<1.25 or Rules.forward(look):Dot(flat.Unit)>=.2
end
function Rules.shotDirection(look)
 return (Rules.forward(look)+Vector3.new(0,.5,0)).Unit
end
function Rules.cameraShotDirection(look)
 -- Preserve camera yaw and the full upward pitch. A slight lift keeps a flat
 -- camera tap airborne; the server repeats this clamp for remote payloads.
 local unit=look.Unit
 local pitch=math.clamp(unit.Y,.12,1)
 return Rules.forward(unit)*math.sqrt(1-pitch*pitch)+Vector3.new(0,pitch,0)
end
function Rules.speed(power,rally,elapsed)
 local pressure=math.min(9,math.max(0,rally or 0)*.28)+math.min(3,math.max(0,elapsed or 0)/60)
 local normal=math.clamp(power,0,1)
 local extra=math.clamp(power-1,0,1)
 return math.min(C.SpeedCap,C.MinSpeed+(C.MaxSpeed-C.MinSpeed)*normal^1.18+(C.SpeedCap-C.MaxSpeed)*extra+pressure)
end
-- Lift is velocity, never a position correction. Low saves rise back above the
-- hitter's actual torso; aiming higher still wins over this minimum arc.
function Rules.hitVelocity(direction,speed,balloonY,chestY)
 local rise=math.max(0,chestY+C.BalloonRadius+C.HitChestClearance-balloonY)
 local low,high=0,C.SpeedCap
 for _=1,16 do
  local v=(low+high)*.5
  local apex=v/C.Drag-C.Gravity/(C.Drag*C.Drag)*math.log(1+C.Drag*v/C.Gravity)
  if apex<rise+.12 then low=v else high=v end
 end
 local up=math.min(speed,math.max(direction.Y*speed,C.MinimumHitLift,high))
 return Rules.forward(direction)*math.sqrt(math.max(0,speed*speed-up*up))+Vector3.new(0,up,0)
end
function Rules.balloonVelocity(velocity,acceleration,dt)
 local nextVelocity=(velocity+acceleration*dt)*math.exp(-C.Drag*dt)
 if nextVelocity.Y<0 and acceleration.Y<0 then
  -- Quadratic air resistance approaches a gentle terminal descent smoothly.
  -- It never clamps height or prevents the balloon from touching the floor.
  local resistance=math.max(0,C.Gravity-C.Drag*C.BalloonFallSpeed)/(C.BalloonFallSpeed*C.BalloonFallSpeed)
  local fall=-nextVelocity.Y
  nextVelocity=Vector3.new(nextVelocity.X,-fall/(1+resistance*fall*dt),nextVelocity.Z)
 end
 return nextVelocity.Magnitude>C.SpeedCap and nextVelocity.Unit*C.SpeedCap or nextVelocity
end
function Rules.reflect(v,normal,restitution) return (v-2*v:Dot(normal)*normal)*restitution end
function Rules.rarity(value,weights)
 weights=weights or C.RarityWeights
 local total=0;for _,weight in ipairs(weights)do total+=weight end
 value=math.clamp(value,0,100)/100*total
 local sum=0
 for i,weight in ipairs(weights) do sum+=weight; if value<sum then return C.Rarities[i] end end
 return "Mythic"
end
function Rules.reward(hits,perfect,won)
 -- A match pays once, independent of individual rally length and team size.
 return won and C.WinCoins or C.ParticipationCoins, 30+hits*6+perfect*10+(won and 120 or 0)
end
function Rules.pickTarget(origin,direction,opponents,previousId)
 local best,score=nil,0.72
 table.sort(opponents,function(a,b) return a.id<b.id end)
 for _,opponent in ipairs(opponents) do
  local delta=opponent.position-origin
  local dot=delta.Magnitude>0.01 and direction:Dot(delta.Unit) or -1
  if dot>score then best,score=opponent.id,dot end
 end
 if best then return best end
 for _,opponent in ipairs(opponents) do if opponent.id>previousId then return opponent.id end end
 return opponents[1] and opponents[1].id
end
return Rules
