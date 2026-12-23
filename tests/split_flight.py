"""Check split trajectories without a Roblox server using the actual Luau solver."""
from pathlib import Path
import re
import subprocess
import tempfile

root = Path(__file__).resolve().parents[1]
source = (root / "src/client/SplitFlight.lua").read_text()
config = (root / "src/shared/Config.lua").read_text()
constants = {
    key: re.search(rf"\b{key}\s*=\s*([0-9.]+)", config).group(1)
    for key in re.findall(r"\bC\.(\w+)", source)
}
shim = """
local C={%s}
local Vector3={new=vector.create,yAxis=vector.create(0,1,0)}
local RaycastParams={new=function() return {} end}
local Enum={RaycastFilterType={Include=1}}
local workspace={}
local casts=0
function workspace:Spherecast(p,r,d,params)
 assert(params.FilterDescendantsInstances[1]=="court" and not params.RespectCanCollide)
 casts+=1
 if d.X<0 and p.X+d.X-r< -10.5 then
  return {Distance=vector.magnitude(d)*(-10.5+r-p.X)/d.X,Normal=vector.create(1,0,0)}
 end
end
""" % ",".join(f"{key}={value}" for key,value in constants.items())
# CLI's native vector type exposes these operations through library functions.
source = source.replace("local C=require(game.ReplicatedStorage.DontDrop.Config)", "")
source = re.sub(r"([\w.]+):(Cross|Dot|Lerp)\(", lambda m: "vector."+m[2].lower()+"("+m[1]+",", source)
source = re.sub(r"(\w+)\.Magnitude", r"vector.magnitude(\1)", source)
source = source.replace("launch.Unit", "vector.normalize(launch)")
checks = r"""
local start=vector.create(0,30,-1200)
local state={Origin=start,Velocity=vector.create(0,9,-23),Collision="court",
 Right=vector.create(1,0,0),FloorY=24,QueryOnly=true}
local bounces={}
for _,side in {-1,1} do
 local expected
 for _,hz in {15,30,60,120,240} do
  local f=Flight.new(state,side,start)
  local previous,dy=start,0
  local reflected=false
  casts=0
  for frame=0,hz*4-1 do
   local age=frame/hz
   local p=Flight.sample(f,age)
   local delta=p-previous
   assert(vector.magnitude(delta)<31/hz,"discontinuous arc")
   assert(p.Y>=25.94 and p.X>=-9.16,"crossed a collider")
   if frame==0 then assert(p==start) end
   if age==.4 then assert(p.X*side>4) end
   if p.X < -7 and delta.X>0 then reflected=true end
   if dy<0 and delta.Y>0 and not bounces[side] then bounces[side]=age end
   if age==3 then expected=expected or p;assert(vector.magnitude(expected-p)<.001) end
   previous,dy=p,delta.Y
  end
  assert(casts<110)
  assert(side>0 or reflected)
 end
 -- A client whose first packet is three seconds late sees the same arc.
 local late=Flight.new(state,side,start+vector.create(50,0,0))
 assert(vector.magnitude(Flight.sample(late,3)-expected)<.001)
end
assert(bounces[1]-bounces[-1]>.2)
print("PASS independent rebound timing, floor, query-only wall, late join and 15 to 240 Hz sampling")
"""
with tempfile.NamedTemporaryFile(mode="w", suffix=".lua") as test:
    test.write(shim+"\nlocal Flight=(function()\n"+source+"\nend)()\n"+checks)
    test.flush()
    subprocess.run([root.parent/"tools/bin/luau", test.name], check=True)
