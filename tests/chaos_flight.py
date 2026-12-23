"""Exercise Chaos Hit against the production server solver, offline."""
from pathlib import Path
import re
import subprocess
import tempfile

root = Path(__file__).resolve().parents[1]
config = (root / "src/shared/Config.lua").read_text()
rules = (root / "src/shared/Rules.lua").read_text()
rules = rules[rules.index("function Rules.balloonVelocity"):rules.index("function Rules.rarity")]
physics = (root / "src/server/BalloonPhysics.lua").read_text()
physics = physics[physics.index("local Physics="):]
constants = {
    name: re.search(rf"\b{name}\s*=\s*([0-9./]+)", config)[1]
    for name in set(re.findall(r"\bC\.(\w+)", rules + physics)) | {"FixedStep", "SnapshotRate"}
}
# CLI vectors expose the engine operations through library functions.
solver = rules + "\nlocal Physics=(function()\n" + physics + "\nend)()"
solver = re.sub(r"([\w.]+)\.Magnitude", r"vector.magnitude(\1)", solver)
solver = re.sub(r"([\w.]+)\.Unit", r"vector.normalize(\1)", solver)
solver = re.sub(r"([\w.]+):Dot\(", r"vector.dot(\1,", solver)
shim = """
local C={%s}
local Rules={}
local V=vector.create
local Vector3={new=V,zero=vector.zero}
local RaycastParams={new=function()return {} end}
local Enum={RaycastFilterType={Include=1}}
local time=0
local workspace={GetServerTimeNow=function()return time end}
local court={GetAttribute=function()return nil end}
local wall
function workspace:Spherecast(p,r,d,params)
 assert(r==C.BalloonRadius and params.FilterDescendantsInstances[1]==court)
 if wall and d.Z<0 and p.Z+d.Z-r<wall then
  return {Instance=court,Distance=vector.magnitude(d)*(wall+r-p.Z)/d.Z,Normal=V(0,0,1)}
 end
end
""" % ",".join(f"{key}={value}" for key, value in constants.items())
checks = """
local dt=C.FixedStep
local function shot(velocity)
 local ball=Physics.new(court,error,function()end)
 ball:launch(V(0,15,0),velocity)
 ball.Effects.Chaos=2.2
 return ball
end
for heading=0,7 do
 local yaw=heading*math.pi/4
 local forward=V(math.sin(yaw),0,-math.cos(yaw))
 local side=V(-forward.Z,0,forward.X)
 local launch=forward*30+V(0,9,0)
 local ball,plain=shot(launch),shot(launch)
 plain.Effects={}
 local cuts,sign,left,right=0,0,0,0
 for i=1,math.round(2.5/dt) do
  time=(i-1)*dt
  ball:step(dt)
  plain:step(dt)
  assert(math.abs(vector.magnitude(ball.Velocity)-vector.magnitude(plain.Velocity))<.001)
  assert(ball.Position.Y==plain.Position.Y and vector.dot(ball.Velocity,forward)>0)
  if i%math.round(1/(C.SnapshotRate*dt))==0 then
   local x=vector.dot(ball:visualVelocity(),side)
   if math.abs(x)>1 then
    if x*sign<0 then cuts+=1 end
    sign=math.sign(x)
   end
   local offset=vector.dot(ball.Position,side)
   left,right=math.min(left,offset),math.max(right,offset)
  end
 end
 assert(cuts==7 and left< -2.5 and right>2.5,"Too few visible cuts or too little lateral travel")
 local exit=math.deg(math.atan2(vector.dot(ball.Velocity,side),vector.dot(ball.Velocity,forward)))
 assert(math.abs(exit+57)<.05,"Final heading should stay deflected after expiry")
 assert(left< -4 and right>4,"Zigzag did not cross far enough to each side")
end
wall=-12
local ball=shot(V(0,9,-30))
for i=1,math.round(2.5/dt) do
 time=(i-1)*dt
 ball:step(dt)
 assert(ball.Position.Z>=wall+C.BalloonRadius,"Wall penetration")
end
assert(ball.CollisionSerial==1 and ball.Velocity.Z>0 and ball.Velocity.X < -1)
wall=nil
time=0
ball=shot(V(0,9,-30))
ball.Effects.Freeze=.3
ball:step(dt)
assert(ball:visualVelocity()==vector.zero and ball.Position==V(0,15,0))
time=.4
ball:step(dt)
assert(vector.magnitude(ball:visualVelocity()-ball.Velocity)<.001)
ball:launch(ball.Position,V(0,9,-30))
ball:step(dt)
assert(ball.Velocity.X==0 and ball:visualVelocity()==ball.Velocity,"New hit inherited old effects")
print("PASS Chaos Hit, seven visible cuts at eight headings, speed, lift, 57-degree exit, wall, freeze and reset")
"""
with tempfile.NamedTemporaryFile(mode="w", suffix=".luau") as test:
    test.write(shim + solver + checks)
    test.flush()
    subprocess.run([root.parent / "tools/bin/luau", test.name], check=True)
