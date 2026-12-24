"""Kit room fallback, assembly, light ranges and light presets, without Studio.
Uses the real RoomKit, StreetCourt, Kit, MatchLighting, ArenaLighting, KitLighting and generated Classroom layout."""
from pathlib import Path
from subprocess import run
import json
from tempfile import NamedTemporaryFile

project = Path(__file__).resolve().parents[1]
# StreetCourt expects Y-up cylinder sizes. A size already turned onto X becomes a pole.
for file in (project / "art/rebuild/layout").glob("*.json"):
    for row in json.loads(file.read_text()).get("colliders", []):
        if row.get("shape") == "Cylinder":
            assert abs(row["size"][0] - row["size"][2]) < .01, (file.name, row)
shim = """
local real={}
local M={}
local function xyz(x,y,z)return setmetatable({X=x,Y=y,Z=z},M)end
M.__index=function(a,k)if k=="Unit"then return a end end
M.__add=function(a,b)return xyz(a.X+b.X,a.Y+b.Y,a.Z+b.Z)end
local Vector3={new=xyz}
local C={}
local function cf(p)return setmetatable({Position=p},C)end
C.__mul=function(a,b)return cf(a.Position+b.Position)end
C.__index={VectorToWorldSpace=function(_,v)return v end}
local CFrame={new=function(x,y,z)return cf(type(x)=="table"and x or xyz(x or 0,y or 0,z or 0))end,Angles=function()return cf(xyz(0,0,0))end,lookAt=function(p)return cf(p)end,identity=cf(xyz(0,0,0))}
local Color3={fromRGB=function(r,g,b)return r..","..g..","..b end,fromHex=function(h)return h end,new=function()return "0"end}
local Enum={NormalId={Front="Front"}}
local parents={MeshPart="BasePart",Part="BasePart",SpotLight="Light",PointLight="Light",SurfaceLight="Light"}
local I={}
local function signal()local list={};return {Connect=function(_,f)table.insert(list,f)end,Fire=function(_,...)for _,f in list do f(...)end end}end
local function make(class,name)
 return setmetatable({},{__index=function(t,k)
  local d=rawget(t,"_d");if I[k]then return I[k]end
  if d.props[k]~=nil then return d.props[k]end
  for _,c in d.kids do if c.Name==k then return c end end
 end,__newindex=function(t,k,v)
  local d=rawget(t,"_d")
  if k=="Parent"then
   local old=d.props.Parent
   if old then local list=rawget(old,"_d").kids;table.remove(list,table.find(list,t))end
   if v then table.insert(rawget(v,"_d").kids,t)end
  end
  d.props[k]=v
 end})
end
local Instance={new=function(class,name)
 local t={};rawset(t,"_d",{class=class,kids={},attrs={},props={Name=name or class,CastShadow=true}})
 local proxy=make(class);rawset(proxy,"_d",t._d)
 if name=="DontDrop"then proxy.AttributeChanged=signal()end
 if name=="Lighting"then proxy.ChildAdded=signal()end
 return proxy
end}
function I.GetChildren(t)return table.clone(rawget(t,"_d").kids)end
function I.GetDescendants(t)local out={};for _,c in I.GetChildren(t)do table.insert(out,c);for _,g in I.GetDescendants(c)do table.insert(out,g)end end;return out end
function I.FindFirstChild(t,n)for _,c in I.GetChildren(t)do if c.Name==n then return c end end end
function I.IsA(t,c)local k=rawget(t,"_d").class;return k==c or parents[k]==c end
function I.GetAttribute(t,k)return rawget(t,"_d").attrs[k]end
function I.SetAttribute(t,k,v)rawget(t,"_d").attrs[k]=v;local e=rawget(t,"_d").props.AttributeChanged;if e then e:Fire(k)end end
function I.Clone(t)local d=rawget(t,"_d");local n=Instance.new(d.class,d.props.Name);for _,c in d.kids do I.Clone(c).Parent=n end;return n end
function I.Destroy(t)t.Parent=nil end
function I.ScaleTo(t,s)t.Scaled=s end
function I.PivotTo()end
local game=Instance.new("DataModel","game")
local function add(parent,class,name)local v=Instance.new(class,name);v.Parent=parent;return v end
local ReplicatedStorage=add(game,"Folder","ReplicatedStorage")
local ServerStorage=add(game,"Folder","ServerStorage")
local Lighting=add(game,"Folder","Lighting")
local shared=add(ReplicatedStorage,"Folder","DontDrop")
function I.GetService(_,n)return game[n]end
local server=Instance.new("Folder","server");local layouts=add(server,"Folder","CourtLayout")
local script={Parent=server}
local loaded={}
local function require(m)return assert(loaded[m],"module "..tostring(m and m.Name))end
local function module(parent,name,value)local m=add(parent,"ModuleScript",name);loaded[m]=value end
local warned=0
local function warn()warned+=1 end
"""


def mod(parent, name, path):
    return f'module({parent},"{name}",(function()\n{(project / path).read_text()}\nend)())\n'


source = shim
source += mod("server", "Kit", "src/server/Kit.lua") + mod("server", "StreetCourt", "src/server/StreetCourt.lua")
source += 'module(server,"Loft",{launchers=function(m)m:SetAttribute("LoftLauncherCount",2)end})\n'
source += mod("server", "RoomKit", "src/server/RoomKit.lua")
source += mod("shared", "ArenaLighting", "src/shared/ArenaLighting.lua") + mod("shared", "KitLighting", "src/shared/KitLighting.lua")
source += 'local Match=(function()\n' + (project / "src/client/MatchLighting.lua").read_text() + "\nend)()\n"
source += 'local classroom=(function()\n' + (project / "src/server/CourtLayout/Classroom.lua").read_text() + "\nend)()\n"
source += """
local Room=require(server.RoomKit)
local old=require(shared.ArenaLighting).Classroom.Ambient
local new=require(shared.KitLighting).Classroom.Ambient
for _,n in {"Classroom","Living Room","Supermarket","Gym"}do assert(Room.build(n)==nil,"no module must fall back: "..n)end
module(layouts,"Classroom",classroom)
assert(Room.build("Classroom")==nil,"no kit must fall back")
Match.apply({Phase="Playing",Map="Classroom"});assert(Lighting.Ambient==old,"old art keeps its light")
local kit=add(ServerStorage,"Folder","DDKit")
local names={};for _,r in classroom.placements do names[r.asset]=true end
local skipped
for n in names do if not skipped then skipped=n else add(add(kit,"Model",n),"MeshPart",n)end end
assert(Room.build("Classroom")==nil and not shared:GetAttribute("KitRoom_Classroom"),"a partly imported kit must fall back")
add(add(kit,"Model",skipped),"MeshPart",skipped)
local room=assert(Room.build("Classroom"),"complete kit must build")
assert(Room.is(room)and room:GetAttribute("ArcadeArt")and #room:GetChildren()==#classroom.placements)
for _,p in room:GetChildren()do assert(p.CastShadow==(p.Name~="lobby_skyline"and p.Name~="cls_yard"),"shadow "..p.Name)end
assert(shared:GetAttribute("KitRoom_Classroom")and Lighting.Ambient==new,"preset switches when the attribute arrives")
Match.apply({Phase="Lobby"});assert(Lighting.Ambient==require(shared.ArenaLighting).Lobby.Ambient)
local arena=Instance.new("Model","arena")
Room.light("Classroom",Vector3.new(384,0,0),arena);Room.scaleLights(arena,1.188)
local n=0
for i,p in arena.KitLights:GetChildren()do
 local l,row=p:GetChildren()[1],classroom.lights[i];n+=1
 assert(math.abs(l.Range-math.min(60,row.range*1.188))<.001 and l.Shadows==row.shadows,"light range")
end
assert(n==#classroom.lights)
module(layouts,"LivingRoom",{placements={{asset="cls_desk",pos={0,0,0},yaw=0}},colliders={},lights={}})
assert(Room.build("Living Room"):GetAttribute("LoftLauncherCount")==2 and shared:GetAttribute("KitRoom_LivingRoom"))
module(layouts,"Gym",{placements={{asset="cls_desk",yaw=0}},colliders={},lights={}})
assert(Room.build("Gym")==nil and warned==1 and shared:GetAttribute("KitRoom_Gym")==nil,"a broken layout must fall back")
local lights=require(shared.ArenaLighting)
Match.apply({Phase="Lobby"});assert(Lighting.ClockTime==lights.Lobby.ClockTime,"the indoor lobby keeps its light")
shared:SetAttribute("CourtLobby",true);assert(Lighting.ClockTime==lights.Court.ClockTime,"the court switches to sunset")
print("room kit ok")
"""
with NamedTemporaryFile("w", suffix=".luau") as script:
    script.write(source)
    script.flush()
    run([project.parent / "tools/bin/luau", script.name], check=True)
