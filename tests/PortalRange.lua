-- Run on the Studio server, or use python3 tests/portal_range.py offline.
-- Exercise the actual ability handler with a private balloon, no player data.
local Ability=require(game.ServerScriptService.DontDropServer.AbilityService)
local portal=require(game.ReplicatedStorage.DontDrop.AbilityDefinitions).ById.Portal
local checks=0
local function check(ok,why)
 assert(ok,why)
 checks+=1
end
check(portal.Range==30 and string.find(portal.Description,portal.Range.." studs"),"Portal tooltip and server range differ")
local params=RaycastParams.new()
params.FilterType=Enum.RaycastFilterType.Include
params.FilterDescendantsInstances={}
local forward=Vector3.new(0,0,-1)
for _,practice in {false,true} do
 local root={Position=Vector3.new(384,5,practice and 2000 or 0)}
 local player={UserId=701,Character={
  FindFirstChild=function(_,name) if name=="HumanoidRootPart" then return root end end,
  FindFirstChildOfClass=function(_,class) if class=="Humanoid" then return {Health=100} end end,
  GetAttribute=function() return nil end,
 }}
 local entry={Alive=true,AbilityUntil=0}
 local chest=root.Position+Vector3.new(0,1.8,0)
 local v=Vector3.new(0,-2,8)
 local b={Active=true,Velocity=v,Effects={},Flight=8,ResetSerial=4,CollisionSerial=12,Params=params}
 local toasts,emitted={},{}
 local state={
  Phase="Playing",Practice=practice,Receiver=player,Entries={[player]=entry},Balloon=b,
  Data={Profiles={[player]={Data={Equipped="Portal"}}}},
  sendClient=function(_,p,kind,packet)
   assert(p==player and kind=="Toast","Unexpected rejection event")
   table.insert(toasts,packet.Text)
  end,
  Remote={
   FireClient=function(_,p,kind) assert(p==player);table.insert(emitted,kind) end,
   FireAllClients=function(_,kind,data) assert(kind=="Effect");table.insert(emitted,data.Kind) end,
  },
 }
 for _,delta in {Vector3.new(30.1,0,0),Vector3.new(0,31,0),Vector3.new(18,6,24)} do
  local before=chest+delta
  b.Position=before
  check(Ability.activate(state,player,forward)==false,"Out-of-range portal accepted")
  check(entry.AbilityUntil==0 and #emitted==0,"Failed attempt triggered FX or cooldown")
  check(b.Position==before and b.Velocity==v and b.Flight==8 and b.ResetSerial==4 and b.CollisionSerial==12,"Failed attempt changed flight")
  check(toasts[#toasts]:find("30 studs"),"Missing distance hint")
 end
 b.Position=chest+Vector3.new(18,0,24)
 state.Receiver={}
 check(not Ability.activate(state,player,forward) and entry.AbilityUntil==0,"Another player's incoming ball was stolen")
 state.Receiver=player
 local start=workspace:GetServerTimeNow()
 check(Ability.activate(state,player,forward),"Portal rejected an exact 30-stud diagonal after a miss")
 check(entry.AbilityUntil>=start+portal.Cooldown and #emitted==4,"Missing cooldown or effect")
 check(b.Position==root.Position+Vector3.new(0,5,-3) and b.Velocity==v*.65,"Wrong exit or velocity")
 check(b.Flight==9 and b.ResetSerial==5 and b.CollisionSerial==13,"Stale flight not invalidated")
 check(not Ability.activate(state,player,forward) and #emitted==4,"Cooldown allowed a second teleport")
end
return {Checks=checks,Range=portal.Range}
