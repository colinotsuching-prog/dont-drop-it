#!/usr/bin/env python3
"""Run the actual client interpolator with a minimal Vector3 shim in Luau CLI.

Usage: python3 dont-drop/tests/balloon_interpolator.py
No Studio session, network, or game state is required.
"""
from pathlib import Path
import subprocess
import tempfile

root = Path(__file__).resolve().parents[2]
module = root / "dont-drop/src/client/BalloonInterpolator.lua"
shim = r'''
local Vector3 = {}
local mt = {}
function Vector3.new(x,y,z) return setmetatable({X=x,Y=y,Z=z}, mt) end
Vector3.zero = Vector3.new(0,0,0)
function mt.__add(a,b) return Vector3.new(a.X+b.X,a.Y+b.Y,a.Z+b.Z) end
function mt.__sub(a,b) return Vector3.new(a.X-b.X,a.Y-b.Y,a.Z-b.Z) end
function mt.__mul(a,b)
 if type(a)=="number" then a,b=b,a end
 return Vector3.new(a.X*b,a.Y*b,a.Z*b)
end
function mt.__div(a,b) return a*(1/b) end
function mt.__index(a,key)
 if key=="Magnitude" then return math.sqrt(a.X*a.X+a.Y*a.Y+a.Z*a.Z) end
 return Vector3[key]
end
function Vector3:Dot(b) return self.X*b.X+self.Y*b.Y+self.Z*b.Z end
function Vector3:Lerp(b,t) return self+(b-self)*t end
local function typeof(v) return getmetatable(v)==mt and "Vector3" or type(v) end
'''
checks = r'''
local count = 0
local function near(actual, expected, epsilon, label)
 assert(math.abs(actual-expected)<(epsilon or 0.0001), (label or "value")..": expected "..expected..", got "..actual)
end
local function check(name, fn)
 fn(); count+=1; print("PASS "..name)
end
local function packet(t, position, velocity, flight, collision, epoch)
 return {Time=t,Position=position,Velocity=velocity,Flight=flight or 1,
  CollisionSerial=collision or 0,Epoch=epoch or 1,Motion="Playing",Active=true}
end
local function straight(t, flight)
 return packet(t,Vector3.new(t*30,8,0),Vector3.new(30,0,0),flight)
end

check("20 Hz packets render continuously at 120 Hz, including hit flight changes", function()
 local stream=Interpolator.new()
 local nextPacket=0
 local previous
 for frame=0,240 do
  local now=frame/120
  while nextPacket/20<=now+0.000001 do
   local t=nextPacket/20
   assert(stream:push(straight(t,t>=0.5 and 2 or 1)))
   nextPacket+=1
  end
  local p,_,active=stream:sample(now,1/120)
  assert(active)
  near(p.X,math.max(0,now-0.1)*30,0.0001,"buffered x")
  if previous then assert((p-previous).Magnitude<=0.2501,"packet caused a visible step") end
  previous=p
 end
end)

check("arrival jitter keeps the necessary older interpolation bracket", function()
 local stream=Interpolator.new()
 local nextPacket=0
 for frame=0,240 do
  local now=frame/120
  while nextPacket/20+(nextPacket%3)*0.012<=now+0.000001 do
   stream:push(straight(nextPacket/20))
   nextPacket+=1
  end
  local p=stream:sample(now,1/120)
  near(p.X,math.max(0,now-0.1)*30,0.0001,"jitter x")
 end
end)

check("Hermite reconstructs a smooth accelerating segment", function()
 local stream=Interpolator.new({Delay=0})
 stream:push(packet(0,Vector3.new(0,8,0),Vector3.new(20,0,0)))
 stream:push(packet(0.1,Vector3.new(2.05,8,0),Vector3.new(21,0,0)))
 local p,v=stream:sample(0.05,1/120)
 near(p.X,1.0125)
 near(v.X,20.5)
end)

check("collision and hit boundaries use a bounded segment", function()
 for _,mode in ipairs({"collision","flight","motion"}) do
  local stream=Interpolator.new({Delay=0})
  local a=packet(0,Vector3.new(0,8,0),Vector3.new(60,0,0))
  local b=packet(0.05,Vector3.new(1,8,0),Vector3.new(20,0,0))
  if mode=="collision" then b.CollisionSerial=1
  elseif mode=="flight" then b.Flight=2
  else b.Motion="Recovery" end
  stream:push(a);stream:push(b)
  local p=stream:sample(0.025,1/120)
  near(p.X,0.5,0.0001,mode)
 end
end)

check("freeze does not loop or drift despite retained simulation velocity", function()
 local stream=Interpolator.new({Delay=0})
 stream:push(packet(0,Vector3.new(4,8,0),Vector3.new(40,20,0)))
 stream:push(packet(0.05,Vector3.new(4,8,0),Vector3.new(40,20,0)))
 for _,t in ipairs({0.01,0.025,0.05,0.08,0.3}) do
  local p,v=stream:sample(t,1/120)
  near(p.X,4);near(p.Y,8);near(v.Magnitude,0)
 end
end)

check("slow-motion tangents never overshoot the observed coordinate bounds", function()
 local stream=Interpolator.new({Delay=0})
 stream:push(packet(0,Vector3.new(0,8,0),Vector3.new(200,300,0)))
 stream:push(packet(0.05,Vector3.new(0.4,8.2,0),Vector3.new(200,300,0)))
 for i=0,50 do
  local p=stream:sample(i*0.001,0.001)
  assert(p.X>=-0.0001 and p.X<=0.4001 and p.Y>=7.9999 and p.Y<=8.2001)
 end
end)

check("packet loss caps extrapolation and recovers without a positional cut", function()
 local stream=Interpolator.new({Delay=0})
 stream:push(straight(0));stream:push(straight(0.05))
 local p,v=stream:sample(0.3,1/120)
 near(p.X,3);near(v.Magnitude,0)
 stream:push(straight(0.3))
 local recovered=stream:sample(0.3,1/120)
 near(recovered.X,p.X)
 -- Once the stream returns to its normal delayed clock, the correction decays.
 stream.Delay=0.1
 local nextPacket=7
 for frame=37,240 do
  local now=frame/120
  while nextPacket/20<=now+0.000001 do
   stream:push(straight(nextPacket/20));nextPacket+=1
  end
  recovered=stream:sample(now,1/120)
 end
 near(recovered.X,57,0.01)
end)

check("server clock corrections never replay older motion", function()
 local stream=Interpolator.new({Delay=0})
 stream:push(straight(0));stream:push(straight(0.1))
 local p=stream:sample(0.08,1/120)
 local q=stream:sample(0.06,1/120)
 near(q.X,p.X)
end)

check("epochs explicitly reset history while stale packets and invalid data are ignored", function()
 local stream=Interpolator.new()
 local original=straight(1)
 stream:push(original);stream:sample(1.2,1/120)
 assert(not stream:push(straight(0.9)))
 assert(not stream:push({Time=0/0,Position=Vector3.zero,Velocity=Vector3.zero}))
 local nextRound=packet(2,Vector3.new(100,10,0),Vector3.zero,1,0,2)
 stream:push(nextRound)
 local p=stream:sample(2.01,1/120)
 near(p.X,100);assert(#stream.History==1)
 assert(original.Active==true and original.Time==1)
 stream:reset()
 local empty,_,active=stream:sample(2.1,1/120)
 assert(empty==nil and not active)
end)

check("history is bounded and inactive state hides at its timestamp", function()
 local stream=Interpolator.new({Delay=0,MaxSamples=8})
 for i=0,100 do stream:push(straight(i/20)) end
 assert(#stream.History==8)
 local last=straight(5.05);last.Active=false;stream:push(last)
 local _,_,active=stream:sample(5.025,1/120)
 assert(active)
 local p,v,visible=stream:sample(5.05,1/120)
 assert(not visible);near(p.X,151.5);near(v.Magnitude,0)
end)
check("Delayed jittery packets adapt the buffer without repeated starvation", function()
 local stream=Interpolator.new();local pending={};local nextPacket=0;local previous;local starved=0;local frames=0
 for frame=0,480 do
  local now=frame/120
  while nextPacket/20<=now do
   local t=nextPacket/20;table.insert(pending,{At=t+.19+(nextPacket%4)*.018,Packet=straight(t)});nextPacket+=1
  end
  for i=#pending,1,-1 do
   if pending[i].At<=now then stream:push(pending[i].Packet,now);table.remove(pending,i) end
  end
  local p=stream:sample(now,1/120)
  if now>1.5 and p then
   frames+=1;if stream.LastStarved then starved+=1 end
   assert(stream.VisibleTime<=now and now-stream.VisibleTime<.4,"view time must represent bounded observed history")
   if previous then
    assert((p-previous).Magnitude<1.25,"delay adaptation caused a position cut")
    assert((p-previous).Magnitude>.01,"delay adaptation visibly paused a gliding balloon")
   end
   previous=p
  end
 end
 assert(starved/frames<.05,"fixed buffer repeatedly starves behind slow packets")
 assert(previous.X>100,"the timeline must keep moving")
end)
print("All "..count.." balloon interpolation checks passed.")
'''

with tempfile.NamedTemporaryFile(mode="w", suffix=".luau") as script:
    script.write(shim + "\nlocal Interpolator = (function()\n" + module.read_text()
                 + "\nend)()\n" + checks)
    script.flush()
    subprocess.run([str(root / "tools/bin/luau"), script.name], check=True)
