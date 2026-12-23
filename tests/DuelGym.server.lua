-- Studio server integration test using two private arena slots.
local run=game:GetService("RunService")
assert(run:IsStudio() and run:IsServer() and run:IsRunning(),"Start a Studio server first")
local World=require(game.ServerScriptService.DontDropServer.World)
World.Root=World.Root or workspace.DontDropWorld
local duel=World.newArena(27,1,2)
local normal=World.newArena(28,2,4)
local report={}
local ok,err=xpcall(function()
 local function compare(name,factor)
  assert(normal.loadMap(name) and duel.loadMap(name))
  assert(normal.BoundsScale==1 and duel.BoundsScale==factor,name.." safety bounds")
  local floor=duel.Collision.Floor
  assert((floor.Size-normal.Collision.Floor.Size*factor).Magnitude<.01,name.." floor scale")
  local scale=normal.Arena:GetScale()*factor
  assert(math.abs(duel.Arena:GetScale()-scale)<.001,name.." model scale")
  assert(math.abs(duel.Collision:GetAttribute("RoomScale")-scale)<.001,name.." vault scale")
  local spawns=assert(duel.teamSpawns(1))
  local a,b=spawns.A[1]-duel.Origin,spawns.B[1]-duel.Origin
  assert(a.X<0 and b.X>0,name.." team sides")
  if name=="Gym" then
   assert(math.abs(a.X+b.X)<.01 and math.abs(a.Z-b.Z)<.01,"Asymmetric Gym spawns")
   local reference=assert(normal.teamSpawns(1))
   local separation=(reference.A[1]-reference.B[1]).Magnitude
   assert(math.abs((a-b).Magnitude-separation*factor)<.01,"Gym spawn spacing")
   assert(duel.Collision["Front guardrail"]:HasTag("DDTraversal"),"Gym vault missing")
   report={Width=floor.Size.X,Depth=floor.Size.Z,StartDistance=(a-b).Magnitude}
  end
 end
 compare("Gym",.8)
 compare("Classroom",1)
 compare("Gym",.8)
end,debug.traceback)
duel.destroy()
normal.destroy()
assert(ok,err)
return report
