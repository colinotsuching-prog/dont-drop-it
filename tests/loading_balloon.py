"""Exercise the loading balloon's production maths, offline."""
from pathlib import Path
import re
import subprocess
import tempfile

root = Path(__file__).resolve().parents[1]
source = (root / "src/loading/Loading.client.lua").read_text()
pure = source[source.index("local Pure={}"):source.index("--[[ END PURE ]]")]
assert "game" not in pure and "Instance" not in pure, "the pure block must stay engine free"
code = re.sub(r"--\[\[.*?\]\]", "", source, flags=re.S)
code = re.sub(r"--[^\n]*", "", code)
assert "require(" not in code and "rbxassetid" not in code and "EditableMesh" not in code
for signal in ("DDServerReady", "DDServerProgress", "DDServerStage", "DDServerError", "DDClientReady",
               "DDClientLoadError", "DDBalloonReady", "DDProfileLoaded", "DDProfileError", "DDAvatarReady",
               "DDAvatarError", "DDStandardAvatar", "LoadProgress", "StagesReady", "LoadError"):
    assert f'"{signal}"' in code, signal
weights = re.search(r"local progress=(\.\d+)\*worldProgress\+\(clientReady and (\.\d+) or 0\)\+(\.\d+)\*artProgress"
                    r"\+\(profileReady and (\.\d+) or 0\)\+\(avatarReady and (\.\d+) or 0\)", code)
assert weights and abs(sum(map(float, weights.groups())) - 1) < 1e-9, "loading stages must add up to 100%"
assert '"DDArtProgress"' in code

checks = """
-- Progress: monotonic, never past the target, frame rate independent, ignores a falling target.
for _,rate in {15,30,60,144} do
 local shown,speed=0,0
 for i=1,rate*4 do
  local target=i<rate and .3 or i<rate*2 and .1 or .8
  local before=shown
  shown,speed=Pure.follow(shown,speed,target,1/rate)
  assert(shown>=before and speed>=0 and shown<=.8)
  if i<rate*2 then assert(shown<=.3) end
 end
 assert(shown>.799,shown)
end
local a,av,b,bv=0,0,0,0
for _=1,30 do a,av=Pure.follow(a,av,1,1/30) end
for _=1,120 do b,bv=Pure.follow(b,bv,1,1/120) end
assert(math.abs(a-b)<1e-6)
local x,v=Pure.follow(.4,2,.41,.1)
assert(x==.41 and v==0)

-- Wobble dies out and survives a one second hitch.
local w,ws=0,2.5
local peak=0
for _=1,240 do w,ws=Pure.spring(w,ws,17,.2,1/60);peak=math.max(peak,math.abs(w)) end
assert(peak>.02 and peak<.2 and math.abs(w)<.001,peak)
w,ws=Pure.spring(0,2.5,17,.2,1)
assert(math.abs(w)<.2)

-- Timing: 1.6 s minimum, at most 1.2 s after everything is ready once past it.
for i=0,200 do
 local ready=i*.05
 local total=ready+Pure.finishDelay(ready)+Pure.PopTime
 assert(total>=Pure.MinimumShow-1e-9)
 assert(total<=math.max(Pure.MinimumShow,ready+1.2)+1e-9)
end
assert(Pure.finish(.37,0,.5)==.37 and Pure.finish(.37,.5,.5)==1 and Pure.finish(.37,9,.5)==1)
local last=.37
for i=1,50 do local n=Pure.finish(.37,i/100,.5);assert(n>=last);last=n end

-- Shape: closed, grows with progress, one belly, slimmer below than above, rounder when taut.
local lastRadius,lastRatio=0,math.huge
for step=0,20 do
 local p=step/20
 assert(Pure.radius(p)>lastRadius);lastRadius=Pure.radius(p)
 local wide,peaks,previous,rising=0,0,0,true
 for i=0,200 do
  local x,y=Pure.outline(i/200*math.pi,p)
  assert(x>=-1e-9 and x==x and y==y)
  if rising and x<previous-1e-9 then peaks+=1;rising=false
  elseif not rising then assert(x<=previous+1e-9) end
  previous=x;wide=math.max(wide,x)
 end
 assert(peaks==1 and wide>.93 and wide<1.03,wide)
 local crownX,crownY=Pure.outline(0,p)
 local neckX,neckY=Pure.outline(math.pi,p)
 assert(math.abs(crownX)<1e-9 and math.abs(neckX)<1e-9 and math.abs(neckY-Pure.bottom(p))<1e-9)
 local high,low=Pure.outline(math.pi*.25,p),Pure.outline(math.pi*.75,p)
 assert(low<high)
 local ratio=(neckY-crownY)/(2*wide)
 assert(ratio<=lastRatio+.02 and ratio>1);lastRatio=ratio
end
assert(Pure.radius(1)==1 and Pure.radius(0)<.3 and lastRatio<1.2)

-- Tension shake only past 92 percent.
assert(Pure.strain(.92)==0 and Pure.strain(.5)==0 and Pure.strain(.96)>.4 and Pure.strain(1)>.999999 and Pure.strain(1)<=1)

-- Scraps start at rest offset, slow down with drag, then fall.
local x0,y0=Pure.fling(5,-5,17,4.6,0)
assert(x0==0 and y0==0)
local x1=Pure.fling(5,-5,17,4.6,.1)
local x2=Pure.fling(5,-5,17,4.6,.2)
assert(x1>0 and x2-x1<x1 and x2<5/4.6)
local _,rise=Pure.fling(5,-5,17,4.6,.1)
local _,fall=Pure.fling(5,-5,17,4.6,1.5)
assert(rise<0 and fall>0)

-- The opening starts closed, only grows and is clear before the screen is removed.
assert(Pure.iris(0)==0 and Pure.iris(.09)==0 and Pure.iris(Pure.PopTime-.02)>=1)
local r=0
for i=0,68 do local n=Pure.iris(i/100);assert(n>=r);r=n end
print("loading balloon ok")
"""
with tempfile.TemporaryDirectory() as folder:
    script = Path(folder) / "loading.luau"
    script.write_text(pure + checks)
    subprocess.run([str(root.parent / "tools/bin/luau"), str(script)], check=True)

# Game scripts may not read a SurfaceAppearance's maps; doing so killed the lobby preload.
import pathlib as _p, re as _re
for _f in (_p.Path(__file__).resolve().parents[1] / "src").rglob("*.lua"):
    _code = _re.sub(r"--[^\n]*", "", _f.read_text())
    assert not _re.search(r"\b(ColorMap|NormalMap|RoughnessMap|MetalnessMap)\b", _code), f"{_f} reads a map"
print("no script reads SurfaceAppearance maps")
