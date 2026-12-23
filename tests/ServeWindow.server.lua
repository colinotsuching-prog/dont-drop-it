-- Run in Studio Play on the server. Use isolated rigs and collision geometry.
assert(game:GetService("RunService"):IsStudio())
local server=game.ServerScriptService.DontDropServer
local Round=require(server.MatchSession)
local Physics=require(server.BalloonPhysics)
local Ability=require(server.AbilityService)
local Config=require(game.ReplicatedStorage.DontDrop.Config)
local Styles=require(game.ReplicatedStorage.DontDrop.StyleConfig)
local V=Vector3.new
local origin=V(500,350,500)
local scene=Instance.new("Folder")
scene.Name="ServeWindowQA"
scene.Parent=workspace
local report={Passed=0}
local function check(ok,name)
 assert(ok,name)
 report.Passed+=1
end

local function actor(id,x,z)
 local rig=Instance.new("Model")
 local root=Instance.new("Part")
 root.Name="HumanoidRootPart"
 root.Anchored=true
 root.CanCollide=false
 root.Position=origin+V(x,3,z)
 root.Parent=rig
 local hum=Instance.new("Humanoid")
 hum.RequiresNeck=false
 hum.Parent=rig
 rig.Parent=scene
 return {UserId=id,DisplayName="Test"..id,Parent=true,Character=rig,GetAttribute=function()end}
end

local ok,err=xpcall(function()
 local collision=Instance.new("Folder")
 collision:SetAttribute("ArenaOrigin",origin)
 collision.Parent=scene
 local floor=Instance.new("Part")
 floor.Anchored=true
 floor.Position=origin-V(0,.5,0)
 floor.Size=V(64,1,64)
 floor:SetAttribute("DropFloor",true)
 floor.Parent=collision
 local player,left,right=actor(1,0,0),actor(2,-9,-4),actor(3,9,-4)
 local root=player.Character.HumanoidRootPart
 local drops,lastState,lastEffect=0,nil,nil
 local ball=Physics.new(collision,function(hit)
  check(hit and hit.Instance==floor,"An untouched toss lands on the court")
  drops+=1
 end,function()end)
 local round=setmetatable({
  World={MapName="Gym"},Balloon=ball,Phase="Playing",Practice=true,RoundId=8,
  Members={[player]=true},Entries={},Data={Profiles={}},Rally=0,Longest=0,
  Remote={
   FireAllClients=function(_,kind,event) if kind=="Effect" and event.Kind=="Hit" then lastEffect=event end end,
   FireClient=function(_,_,kind,event) if kind=="State" then lastState=event end end,
  },
 },Round)
 for _,p in {player,left,right} do
  round.Entries[p]={Alive=true,Hits=0,Perfect=0,Style="Aero"}
  round.Data.Profiles[p]={Data={Equipped="Portal"}}
 end
 local function advance(seconds)
  for _=1,math.round(seconds/Config.FixedStep) do ball:step(Config.FixedStep) end
 end
 local function swing(p,aim,charge)
  round:beginCharge(p)
  local entry=round.Entries[p]
  check(entry.ChargeStart,"Receiver can charge")
  entry.ChargeStart-=charge
  round:release(p,aim,ball.Flight)
  task.wait(Config.ContactDelay+.1)
 end

 round:serve(player)
 check(ball.Serving and lastState.Serving and ball.Velocity==Vector3.yAxis*Config.ServeTossSpeed,"Opening toss and HUD")
 local maxRange=0
 while ball.Active and ball.Age<5 do
  maxRange=math.max(maxRange,(ball.Position-root.Position-V(0,1.8,0)).Magnitude)
  ball:step(Config.FixedStep)
 end
 report.Seconds=ball.Age
 check(drops==1 and ball.Age>2.75 and ball.Age<3.3,"Serve window lasts about three seconds")
 check(maxRange<Config.HitRange*Styles.multiplier("Aero","Reach"),"Short-reach players can hit the whole toss")
 round:serve(player)
 round:beginCharge(left)
 check(not round.Entries[left].ChargeStart,"A bystander cannot take the serve")
 round:beginCharge(player)
 round:release(player,Vector3.xAxis,ball.Flight-1)
 check(ball.Serving and round.Rally==0,"A stale release cannot consume the serve")
 advance(2.35)
 check(ball.Active and ball.Velocity.Y<0,"Late serve remains in play after full charge")
 swing(player,Vector3.xAxis,Config.ChargeTime)
 check(ball.Velocity.X==0 and ball.Velocity.Z==0 and ball.Velocity.Y>35,"Fully charged serve goes straight up")
 check(lastEffect.Direction==Vector3.yAxis and not lastState.Serving and not ball.Serving,"Hit effects and HUD follow the accepted shot")
 check(round.Receiver==right and round.Rally==1,"Aim still selects the receiver")
 right.Character.HumanoidRootPart.Position=origin+V(3,3,-4)
 swing(right,-Vector3.xAxis,0)
 check(ball.Velocity.X<0 and ball.Velocity.Y>0 and round.Rally==2,"Rally accepts aimed shots")

 -- An elimination may create a fresh serve with nonzero rally and flight counters.
 round:serve(player)
 local entry=round.Entries[player]
 entry.HitUntil=0
 local flight=ball.Flight
 check(Ability.activate(round,player,Vector3.xAxis),"Portal can reposition the toss")
 check(ball.Flight~=flight and ball.Serving,"Portal cannot remove the opening restriction")
 swing(player,-Vector3.yAxis,0)
 check(ball.Velocity.X==0 and ball.Velocity.Z==0 and ball.Velocity.Y>0,"Downward input still serves upward")
 check(round.Rally==3 and not ball.Serving and entry.HitUntil>workspace:GetServerTimeNow(),"Normal cooldown follows the serve")
end,debug.traceback)
scene:Destroy()
assert(ok,err)
return report
