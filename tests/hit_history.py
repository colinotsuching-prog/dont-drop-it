"""Deterministic contract checks for bounded, server-owned hit history."""
from pathlib import Path
import subprocess
import tempfile

project = Path(__file__).resolve().parents[1]
shim = '''
local Vector3={}
function Vector3.new(x,y,z)
 local p={X=x,Y=y,Z=z}
 function p:Lerp(b,t) return Vector3.new(self.X+(b.X-self.X)*t,self.Y+(b.Y-self.Y)*t,self.Z+(b.Z-self.Z)*t) end
 return p
end
'''
checks = '''
local count=0
local function check(name,fn) fn();count+=1;print("PASS "..name) end
local function fixture()
 local h=History.new()
 local b={Flight=3,CollisionSerial=8,Active=true}
 for i=0,60 do b.Position=Vector3.new(i,5,0);h:record(10+i/60,b) end
 return h,b
end
check("A recent observed position is reconstructed from server samples",function()
 local h=fixture();local p=h:positionAt(10.925,11,3,8);assert(p and math.abs(p.X-55.5)<.001)
end)
check("An exact recorded timestamp remains valid",function()
 local h=fixture();assert(h:positionAt(11,11,3,8).X==60)
end)
check("Older hits cannot extend the rewind window",function()
 local h=fixture();assert(h:positionAt(10.3,11,3,8)==nil)
end)
check("Future and unobserved times are rejected",function()
 local h=fixture();assert(h:positionAt(11.01,11,3,8)==nil);assert(h:positionAt(11.01,11.1,3,8)==nil)
end)
check("Malformed timestamps cannot reach arithmetic or history",function()
 local h=fixture();for _,v in {false,"11",{},0/0,math.huge,-math.huge} do assert(h:positionAt(v,11,3,8)==nil) end
 assert(h:positionAt(nil,11,3,8)==nil)
end)
check("Old flights and incorrect collision serials are rejected",function()
 local h=fixture();assert(h:positionAt(10.9,11,2,8)==nil);assert(h:positionAt(10.9,11,3,7)==nil)
end)
check("A bounce invalidates earlier reachability",function()
 local h,b=fixture();b.CollisionSerial+=1;h:record(11.01,b)
 assert(h:positionAt(10.9,11.01,3,8)==nil);assert(h:positionAt(10.9,11.01,3,9)==nil)
end)
check("A new serve cannot reuse positions from the previous flight",function()
 local h,b=fixture();b.Flight+=1;h:record(11.01,b);assert(h:positionAt(10.9,11.01,4,8)==nil)
end)
check("An inactive balloon cannot be rewound",function()
 local h,b=fixture();b.Active=false
 h:record(11.01,b);assert(h:positionAt(10.9,11.01,3,8)==nil)
end)
check("Unknown paths during a server hitch are not invented",function()
 local h,b=fixture();b.Position=Vector3.new(90,5,0);h:record(11.3,b);assert(h:positionAt(11.15,11.3,3,8)==nil)
end)
check("An empty or reset history is safe",function()
 assert(History.new():positionAt(11,11,3,8)==nil)
end)
print(count.." hit-history contracts passed")
'''
source = shim + '\nlocal History=(function()\n' + (project/'src/server/HitHistory.lua').read_text() + '\nend)()\n' + checks
with tempfile.NamedTemporaryFile('w', suffix='.luau') as f:
    f.write(source)
    f.flush()
    subprocess.run([str(project.parent/'tools/bin/luau'), f.name], check=True)
