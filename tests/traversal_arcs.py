"""Run the shared vault interpolation at desktop and phone frame rates."""
from pathlib import Path
import subprocess
import tempfile

root = Path(__file__).resolve().parents[1]
source = (root / "src/shared/Traversal.lua").read_text()
source = source[source.index("local function ease("):source.index("function Traversal.frame(")]
source = source.replace("plan.Start:Lerp(", "vector.lerp(plan.Start,")
source = source.replace("(plan.Finish-plan.Start):Dot(plan.Direction)", "vector.dot(plan.Finish-plan.Start,plan.Direction)")
shim = """
local C={DashSpeed=104}
local Traversal={}
local Vector3={new=vector.create,yAxis=vector.create(0,1,0)}
"""
tests = """
local n=0
for _,hz in {15,30,60,120,240} do
 for heading=0,7 do
  local yaw=heading*math.pi/4
  local direction=vector.create(math.cos(yaw),0,math.sin(yaw))
  for _,length in {4,8,12,16} do
   for _,rise in {1.5,3.45,4.8} do
    for _,onTop in {false,true} do
     local finish=direction*length+vector.create(0,onTop and rise or 0,0)
     for _,lead in {.0,.17,.45} do
      local plan={Kind="Vault",Start=vector.zero,Finish=finish,Apex=rise+.3,
       Direction=direction,Lead=lead,Runout=onTop and .45 or .14,LandingOnTop=onTop}
      local function at(t) return Traversal.point(plan,t) end
      assert(vector.magnitude(at(-.2))<1e-5 and vector.magnitude(at(1.2)-finish)<1e-5)
      for _,speed in {0,8,23,30,33.6,50,104} do
       Traversal.timeVault(plan,speed,30,false)
       local expected=speed==0 and 30 or speed
       assert(math.abs(plan.Duration-length/expected)<.0001)
       for i=0,12 do
        local velocity=Traversal.velocity(plan,i/12)
        assert(math.abs(vector.dot(velocity,direction)-expected)<.0001,"velocity lost during vault")
       end
      end
      local previous=at(0)
      for i=1,hz do
       local t=i/hz
       local p=at(t)
       local x=vector.dot(p,direction)
       assert(math.abs(vector.dot(p-previous,direction)*hz-length)<.002,"horizontal speed changed")
       assert(p.Y>=-.0001 and p.Y<=plan.Apex+.0001,"height out of bounds")
       if x>length*lead+.001 and x<length*(1-plan.Runout)-.001 then
        assert(p.Y>rise,"body crosses through obstacle")
       end
       if onTop and x>length*lead+.001 then assert(p.Y>rise-.001) end
       previous=p
      end
      for _,t in {.25,.5,onTop and .9 or .75} do
       local delta=.0005
       local seam=vector.magnitude((at(t+delta)-at(t))-(at(t)-at(t-delta)))/delta
       assert(seam<.32,"velocity discontinuity at a segment boundary")
      end
      n+=1
     end
    end
   end
  end
 end
end
print("PASS", n, "vault and dash paths, 15 to 240Hz, 8 headings, no reversal or velocity discontinuity")
"""
with tempfile.NamedTemporaryFile(mode="w", suffix=".lua") as tmp:
    tmp.write(shim + source + tests)
    tmp.flush()
    subprocess.run([root.parent / "tools/bin/luau", tmp.name], check=True)
