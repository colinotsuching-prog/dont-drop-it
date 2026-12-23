"""Check score unlocks and migration, plus the legacy artwork and renderers."""
import base64
import hashlib
import json
from pathlib import Path
from spin_fixture import spin_profiles
import re
import subprocess
import tempfile
import zlib

root = Path(__file__).resolve().parents[1]
src = root / 'src'
art = root / 'art/trail-collection'
manifest = json.loads((art / 'manifest.json').read_text())
assert len({m['rgba'] for m in manifest.values()}) == len(manifest) == 12

for key, m in manifest.items():
    size = m['size']
    mod = (src / 'shared/CosmeticTextures' / f'Trail{key}.lua').read_text()
    raw = base64.b64decode(re.search(r'buffer.fromstring\("([^"]+)"\)', mod)[1], validate=True)
    assert len(raw) == m['bytes']
    pixels = bytearray(size * size * 4)
    offset = 0
    for row in range(size):
        start, count = raw[offset:offset+2]
        offset += 2
        assert start+count <= size
        index = (row*size + start)*4
        pixels[index:index+count*4] = raw[offset:offset+count*4]
        offset += count*4
    assert offset == len(raw) and hashlib.sha256(pixels).hexdigest() == m['rgba']
    # build_trail_art.py writes just IHDR, IDAT and IEND and uses filter 0.
    png = (art / m['file']).read_bytes()
    stride = size*4
    assert zlib.decompress(png[41:-16]) == b''.join(
        b'\0'+pixels[i:i+stride] for i in range(0, len(pixels), stride)
    ), key
print('PASS 12 unique RGBA payloads match Blender PNGs', flush=True)

catalog = (src / 'shared/CosmeticCatalog.lua').read_text()
config = (src / 'shared/VFXConfig.lua').read_text()
data = (src / 'server/DataService.lua').read_text()
controller = (src / 'client/BalloonTrailController.lua').read_text()
signature = (src / 'client/BalloonSignature.lua').read_text()
shim = '''
local function dummy(...) return {...} end
local Color3={fromHex=dummy,new=dummy,fromHSV=dummy}
local ColorSequence={new=dummy}
local ColorSequenceKeypoint={new=dummy}
local Vector2={new=dummy}
local CFrame={fromMatrix=dummy}
local Vector3={}
local mt={}
function Vector3.new(x,y,z)return setmetatable({X=x,Y=y,Z=z},mt)end
Vector3.zero=Vector3.new(0,0,0)
Vector3.zAxis=Vector3.new(0,0,1)
Vector3.yAxis=Vector3.new(0,1,0)
function mt.__add(a,b)return Vector3.new(a.X+b.X,a.Y+b.Y,a.Z+b.Z)end
function mt.__sub(a,b)return Vector3.new(a.X-b.X,a.Y-b.Y,a.Z-b.Z)end
function mt.__mul(a,b)return Vector3.new(a.X*b,a.Y*b,a.Z*b)end
function mt.__unm(a)return a*(-1)end
function Vector3:Cross(b)return Vector3.new(self.Y*b.Z-self.Z*b.Y,self.Z*b.X-self.X*b.Z,self.X*b.Y-self.Y*b.X)end
function mt.__index(a,k)
 if k=="Magnitude" then return math.sqrt(a.X*a.X+a.Y*a.Y+a.Z*a.Z) end
 if k=="Unit" then assert(a.Magnitude>0);return a*(1/a.Magnitude) end
 return Vector3[k]
end
local C={StartingCoins=300,SkinCosts={}}
local Data={Profiles={},push=dummy}
local Rules={finite=function(x)return type(x)=="number" end}
local Owners={isOwner=function()return false end}
local Definitions={ById={},SlotCount=4}
local function today()return 1 end
local native=false
local Loader={publishedTexture=function()return nil end,nativeRibbons=function()return native end}
'''
checks = '''
for _,item in Catalog.List do if item.Price>0 then C.SkinCosts[item.Id]=item.Price end end
for old,id in Catalog.Aliases do C.SkinCosts[old]=C.SkinCosts[id] end
assert(#Catalog.Trails==12 and #Catalog.Scores==5)
assert(Catalog.score("Eventide").Name=="Black Hole")
local expected={
 Air="Riptide",Galaxy="Eventide",Shadow="Eventide",Void="Eventide",
 Fire="SolarVerdict",Crimson="SolarVerdict",Golden="SolarVerdict",
 Rainbow="GlacierChoir",Frost="GlacierChoir",
 Lightning="Stormforge",Sakura="Stormforge",Butterfly="Stormforge",
}
local user,other={},{}
Data.Profiles[other]={Data=sanitize({})}
-- Fixtures from the former shop, independent of the migration implementation.
local sources={
 Air="Classic",Lightning="Basketball",Fire="Lava",Galaxy="Galaxy",Rainbow="Crystal",
 Frost="Frozen",Shadow="Watermelon",Golden="Smiley",Void="BlackHole",Crimson="Dragon",
 Sakura="Bubblegum",Butterfly="Celestial",
}
for _,id in Catalog.Trails do
 local style=Config.Trails[id]
 assert(style.Particle=="Trail"..id and Art[id])
 local legacy=sanitize({Cosmetics={[assert(sources[id])]=true},Trail=id})
 local score=assert(expected[id])
 assert(legacy.ScoreEffects[score] and legacy.ScoreEffect==score,id)
 if id~="Air" then
  local fake=sanitize({Trail=id,Trails={[id]=true}})
  assert(fake.ScoreEffect=="Riptide" and not fake.ScoreEffects[score])
  legacy.ScoreEffect="Riptide"
  assert(sanitize(legacy).ScoreEffect=="Riptide","Old trail overrode current choice")
 end
end
local marked=sanitize({Version=3,Cosmetics={Galaxy=true,Smiley=true},ScoreEffect="Eventide",Trail="Golden"})
assert(marked.ScoreEffect=="Eventide" and marked.ScoreEffects.SolarVerdict and marked.ScoreEffects.Eventide)
marked.Cosmetics.Basketball=true
assert(not sanitize(marked).ScoreEffects.Stormforge,"Legacy grants ran on a modern skin")
print("PASS 12 prior trails migrate once for existing owners and preserve the equipped effect")
local prices={Riptide=0,Stormforge=250,SolarVerdict=650,Eventide=650,GlacierChoir=800}
for i,effect in Catalog.Scores do
 local id=effect.Id
 assert(Catalog.ScoreById[id]==effect and effect.Order==i and effect.Price==prices[id])
 local d=sanitize({ScoreEffect=id,ScoreEffects={[id]=true}})
 Data.Profiles[user]={Data=d}
 assert(d.ScoreEffect=="Riptide" and d.ScoreEffects.Riptide)
 assert(Data.purchase(user,id).Status=="Invalid")
 if id~="Riptide" then
  assert(not Data.equipScoreEffect(user,id))
  d.Coins=effect.Price-1
  assert(Data.purchaseScoreEffect(user,id).Status=="Insufficient" and not d.ScoreEffects[id])
  d.Coins=effect.Price
  local result=Data.purchaseScoreEffect(user,id)
  assert(result.Status=="Purchased" and result.Id==id and result.Price==effect.Price and d.Coins==0)
  assert(not Data.equipScoreEffect(other,id))
  assert(d.ScoreEffects[id] and d.ScoreEffect=="Riptide")
 end
 local balance=d.Coins
 assert(Data.purchaseScoreEffect(user,id).Status=="Owned" and d.Coins==balance)
 assert(Data.equipScoreEffect(user,id))
 local restored=sanitize(d)
 assert(restored.ScoreEffect==id and restored.ScoreEffects[id] and restored.Skin=="Classic")
 for key in restored.Cosmetics do assert(key=="Classic","Score effect granted "..key) end
end
for _,bad in {"Fake","Air","Galaxy",1,{Id="Eventide",Price=0}} do
 assert(not Data.equipScoreEffect(user,bad) and Data.purchaseScoreEffect(user,bad).Status=="Invalid")
end
local dirty=sanitize({})
dirty.ScoreEffects={Galaxy=true,Stormforge=1,Eventide="true",Fire=true}
dirty.ScoreEffect="Stormforge"
local clean=sanitize(dirty)
for key in clean.ScoreEffects do assert(key=="Riptide") end
assert(clean.ScoreEffect=="Riptide")
print("PASS 5 independent score purchases, prices, duplicate requests, forged IDs, player isolation and reload")
local current=0
for _,item in ipairs(Catalog.List)do
 if item.Legacy then continue end
 current+=1
 local d=sanitize({})
 Data.Profiles[user]={Data=d}
 d.Coins=item.Price
 if item.Id~="Classic" then
  assert(not Data.equipSkin(user,item.Id))
  assert(not Data.equipSkin(other,item.Id))
  assert(Data.purchase(user,item.Id).Status=="Purchased")
 end
 assert(Data.purchase(user,item.Id).Status=="Owned" and d.Coins==0)
 assert(Data.equipSkin(user,item.Id))
 local restored=sanitize(d)
 assert(restored.Skin==item.Id and restored.ScoreEffect=="Riptide" and restored.Coins==0 and restored.Cosmetics[item.Id])
 for key in d.ScoreEffects do assert(key=="Riptide","Skin granted "..key) end
 for key in restored.ScoreEffects do assert(key=="Riptide","Skin granted "..key.." on rejoin") end
end
assert(current==21)
local oldScores={Azure="GlacierChoir",Sunshine="Stormforge",Pastel="Stormforge",Molten="SolarVerdict",GoldenCrown="SolarVerdict",CheckeredRacing="Riptide"}
for original,key in pairs(Catalog.Aliases) do
 local d=sanitize({Skin=original,Cosmetics={[original]=true}})
 assert(d.Skin==key and d.Cosmetics[key] and not d.Cosmetics[original] and d.ScoreEffects[oldScores[original]])
end
print("PASS 21 independent balloon purchases, reloaded equipment and legacy aliases")
local events=0
local function record() events+=1 end
local settings={}
local intensity=1
local actor={Settings=function()return settings end,factor=function()return intensity end,
  orbit=record,beam=record,emit=record,discharge=record}
local active=0
for _,item in ipairs(Catalog.List)do
 local high=not item.Legacy and (item.Rarity=="Epic" or item.Rarity=="Legendary" or item.Rarity=="Mythic")
 for _,dir in {Vector3.yAxis,-Vector3.yAxis,Vector3.new(.3,.4,.7).Unit}do
  events=0
  Signature.hit(nil,actor,Vector3.zero,dir,item.Id)
  assert((events>0)==high and events<=4,item.Id)
  events=0
  Signature.wake(item.Id,actor,Vector3.zero,dir,Vector3.zAxis,Vector3.yAxis,1,-1)
  assert(events==(high and 1 or 0),item.Id)
  settings.ReducedMotion=true
  events=0
  Signature.hit(nil,actor,Vector3.zero,dir,item.Id)
  Signature.wake(item.Id,actor,Vector3.zero,dir,Vector3.zAxis,Vector3.yAxis,1,1)
  assert(events==0)
  settings.ReducedMotion=false
  intensity=.2
  Signature.hit(nil,actor,Vector3.zero,dir,item.Id)
  assert(events==0)
  intensity=1
 end
 if high then active+=1 end
end
assert(active==11)
print("PASS 11 high-tier hit and wake accents with reduced-motion and distance checks")
for _,useNative in {true,false}do
 native=useNative
 local runtime={factor=function()return 1 end,beam=dummy,streak=dummy}
 local trail=setmetatable({Runtime=runtime,Clock=0,Step=0,Trail={Clear=dummy},Anchor={},A={},B={}},Trails)
 for _,id in Catalog.Trails do
  local count=0
  function runtime:emit(name)
   if name=="Trail"..id then count+=1 end
  end
  for _,velocity in {Vector3.new(20,7,13),Vector3.yAxis*42,-Vector3.yAxis*35} do
   for frame=1,60 do trail:update(1/60,velocity*(frame/60),velocity,true,id)end
   assert(trail.Active and trail.Trail.Enabled==native)
  end
  assert(count>3 and count<50,id.." particle count "..count)
  trail:update(1/60,Vector3.zero,Vector3.zero,true,id)
  assert(not trail.Active and not trail.Trail.Enabled)
 end
end
print("PASS 12 motion styles, native and custom, horizontal, vertical and resting")
'''
program = '\n'.join([
    shim, 'local Art={' + ','.join(key+'=true' for key in manifest) + '}',
    'local Catalog=(function()', catalog, 'end)()',
    'local StyleConfig=(function()', (src / 'shared/StyleConfig.lua').read_text(), 'end)()',
    'local Keybinds=(function()', (src / 'shared/Keybinds.lua').read_text(), 'end)()',
    'local Progression=(function()', (src / 'shared/Progression.lua').read_text(), 'end)()',
    'local Config=(function()', config, 'end)()',
    spin_profiles,
    data[data.index('function Data.isLoaded'):data.index('-- Keep fractional seconds')],
    data[data.index('function Data.canSpend'):data.index('function Data.roll')],
    data[data.index('local function transaction'):data.index('function Data.buy')],
    'local Signature=(function()', signature, 'end)()',
    'local Trails=(function()', controller[controller.index('local Trails='):], 'end)()',
    checks,
])
with tempfile.TemporaryDirectory() as folder:
    path = Path(folder) / 'trail_test.luau'
    path.write_text(program)
    subprocess.run([root.parent / 'tools/bin/luau', path], check=True)
