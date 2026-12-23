-- Run on a Studio server after the lobby loads. No player movement or rewards.
local run=game:GetService("RunService")
assert(run:IsStudio() and run:IsServer() and run:IsRunning(),"Start a Studio server first")
local World=require(game.ServerScriptService.DontDropServer.World)
local Config=require(game.ReplicatedStorage.DontDrop.Config)
World.Root=World.Root or workspace.DontDropWorld
local count=math.max(64,game:GetService("Players").MaxPlayers)
local ffa=World.newArena(31,"FFA",count)
local teams=World.newArena(32,3,6)
local normal=World.newArena(33,2,4)
local report={}
local ok,err=xpcall(function()
 for _,name in ipairs(Config.MapNames) do
  assert(normal.loadMap(name) and teams.loadMap(name) and ffa.loadMap(name))
  local base=normal.Collision.Floor.Size
  for arena,factor in pairs({[ffa]=1.2,[teams]=1.12,[normal]=1}) do
   assert((arena.Collision.Floor.Size-base*factor).Magnitude<.01,name.." collision scale")
   assert(math.abs(arena.Arena:GetScale()-normal.Arena:GetScale()*factor)<.001,name.." art scale")
   assert(math.abs(arena.Collision:GetAttribute("RoomScale")-arena.Arena:GetScale())<.001,name.." traversal scale")
  end
  local sides=assert(teams.teamSpawns(3))
  for i=1,3 do
   assert(sides.A[i].X<teams.Origin.X and sides.B[i].X>teams.Origin.X,name.." team sides")
  end
  local ray=RaycastParams.new()
  ray.FilterType=Enum.RaycastFilterType.Include
  ray.FilterDescendantsInstances={ffa.Collision}
  local spacing=math.huge
  for i=1,count do
   local p=ffa.spawnPosition(i,count)
   local hit=workspace:Raycast(p,Vector3.new(0,-8,0),ray)
   assert(hit and hit.Instance==ffa.Collision.Floor,name.." FFA floor")
   for j=1,i-1 do
    spacing=math.min(spacing,(p-ffa.spawnPosition(j,count)).Magnitude)
   end
  end
  assert(spacing>=2,name.." duplicate or overlapping FFA spawns")
  report[name]={Players=count,MinimumSpacing=spacing}
 end
end,debug.traceback)
ffa.destroy()
teams.destroy()
normal.destroy()
assert(ok,err)
return report
