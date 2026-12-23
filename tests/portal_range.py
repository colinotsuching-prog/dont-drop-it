"""Run PortalRange.lua against AbilityService without Studio."""
from pathlib import Path
from subprocess import run
from tempfile import NamedTemporaryFile

project = Path(__file__).resolve().parents[1]
shim = """
local V={}
local function xyz(x,y,z) return setmetatable({X=x,Y=y,Z=z},V) end
local Vector3={new=xyz}
function V.__index(a,k)
 if k=="Magnitude" then return math.sqrt(a.X*a.X+a.Y*a.Y+a.Z*a.Z) end
 if k=="Unit" then return a*(1/a.Magnitude) end
end
function V.__add(a,b) return xyz(a.X+b.X,a.Y+b.Y,a.Z+b.Z) end
function V.__sub(a,b) return xyz(a.X-b.X,a.Y-b.Y,a.Z-b.Z) end
function V.__mul(a,f) return xyz(a.X*f,a.Y*f,a.Z*f) end
function V.__eq(a,b) return a.X==b.X and a.Y==b.Y and a.Z==b.Z end
local RaycastParams={new=function() return {} end}
local Enum={RaycastFilterType={Include=1}}
local workspace={GetServerTimeNow=function() return 128 end,Spherecast=function() return nil end}
local script={Parent={TraversalService={}}}
local shared={
 Config={RarityColors={},BalloonRadius=1.35},
 Rules={validDirection=function(d) return d.Magnitude==1 end},
}
local server={}
local game={ReplicatedStorage={DontDrop=shared},ServerScriptService={DontDropServer=server}}
local function require(module) return assert(module) end
"""
source = shim
for target, path in [
    ('shared.AbilityDefinitions', 'src/shared/AbilityDefinitions.lua'),
    ('server.AbilityService', 'src/server/AbilityService.lua'),
    ('local result', 'tests/PortalRange.lua'),
]:
    source += f"\n{target}=(function()\n{(project/path).read_text()}\nend)()\n"
source += 'print(result.Checks.." Portal range checks passed at "..result.Range.." studs")\n'
with NamedTemporaryFile('w', suffix='.luau') as script:
    script.write(source)
    script.flush()
    run([str(project.parent/'tools/bin/luau'), script.name], check=True)
