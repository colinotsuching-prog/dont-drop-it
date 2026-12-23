-- Temporary Studio integration script: actual abilities, physics, hit validation and drop rules.
local Server=game.ServerScriptService.DontDropServer
local Shared=game.ReplicatedStorage.DontDrop
local Ability=require(Server.AbilityService)
local Physics=require(Server.BalloonPhysics)
local Round=require(Server.RoundManager)
local Traversal=require(Server.TraversalService)
local Definitions=require(Shared.AbilityDefinitions)
local C=require(Shared.Config)
local player=game.Players:GetPlayers()[1]
while not player or not player.Character or not player.Character:GetAttribute("DDStandardAvatar")do task.wait(.1);player=game.Players:GetPlayers()[1]end
local root=player.Character.HumanoidRootPart;local humanoid=player.Character.Humanoid
local saved,anchored=root.CFrame,root.Anchored
local fixture=Instance.new("Folder");fixture.Name="AbilityBehaviorFixture";fixture.Parent=workspace.DontDropWorld
local function part(name,size,position)
 local p=Instance.new("Part");p.Name=name;p.Size=size;p.Position=position;p.Anchored=true;p.Parent=fixture;return p
end
local origin=Vector3.new(220,0,0)
local floor=part("Floor",Vector3.new(90,1,90),origin+Vector3.new(0,-.5,0));floor:SetAttribute("DropFloor",true)
local report={Passed=0,Failures={},Abilities={}}
local function check(name,yes,detail)if yes then report.Passed+=1 else table.insert(report.Failures,{Name=name,Detail=tostring(detail)})end end
local function near(a,b)return math.abs(a-b)<.03 end
local events={};local entry;local state;local ball
local remote={FireAllClients=function(_,kind,data)events[#events+1]={Kind=kind,Data=data}end,FireClient=function(_,who,kind,data)events[#events+1]={Kind=kind,Data=data}end}
local function setup(id)
 root.Anchored=true;root.CFrame=CFrame.new(origin+Vector3.new(0,5,0));root.AssemblyLinearVelocity=Vector3.zero
 entry={Alive=true,Hits=0,Perfect=0,AbilityUntil=0,MoveGrace=workspace:GetServerTimeNow()+120}
 ball=Physics.new(fixture,function()end,function()end);ball:launch(origin+Vector3.new(0,9,-10),Vector3.new(0,-6,-12))
 state=setmetatable({Phase="Playing",RoundId=800,Rally=0,Longest=0,StartedAt=workspace:GetServerTimeNow(),Receiver=player,Entries={[player]=entry},Balloon=ball,
  Data={Profiles={[player]={Data={Equipped=id}}}}}, {__index=Round})
 state.Remote=remote;state.sendClient=function(_,who,kind,data)remote:FireClient(who,kind,data)end;state.broadcast=function()end
 events={};return ball
end
local function activate(id)
 setup(id);local t=workspace:GetServerTimeNow();local ok=Ability.activate(state,player,Vector3.new(0,0,-1))
 report.Abilities[id]=ok==true;check(id.." activates",ok==true)
 check(id.." has its described cooldown",near(entry.AbilityUntil-t,Definitions.ById[id].Cooldown))
 local untilTime=entry.AbilityUntil;Ability.activate(state,player,Vector3.new(0,0,-1));check(id.." cannot bypass cooldown",entry.AbilityUntil==untilTime)
 return t
end
local ok,err=xpcall(function()
 local saved=require(Server.DataService).sanitize({Version=3,Equipped="FakeHit",Owned={FakeHit=true,Curveball=true}})
 check("Retired ability falls back to Quick Vault",not Definitions.ById.FakeHit and saved.Equipped=="DoubleJump" and not saved.Owned.FakeHit and saved.Owned.Curveball)
 local tiers={Common=1,Rare=2,Epic=3,Legendary=4,Mythic=5}
 for i,d in ipairs(Definitions.List) do
  if i>1 then check("Tier ordering for "..d.Id,tiers[Definitions.List[i-1].Rarity]<=tiers[d.Rarity])end
 end
 check("Overcharge remains a Rare passive",Definitions.ById.Overcharge.Rarity=="Rare" and Definitions.ById.Overcharge.Passive)
 for _,id in ipairs({"SuperHit","Curveball","WallBounce","BalloonSplit","ChaosHit"})do
  local t=activate(id);check(id.." is armed for five seconds",entry.Buff and entry.Buff.Id==id and near(entry.Buff.Until-t,5))
  local used=Ability.applyShot(entry,ball,t);check(id.." applies to one hit",used==id and entry.Buff==nil and Ability.applyShot(entry,ball,t)==nil)
  if id=="Curveball"then ball.Velocity=Vector3.new(0,0,-20);ball:step(.1);check("Curveball bends right relative to travel",ball.Velocity.X>0 and near(ball.Effects.Curve-t,2.4))
  elseif id=="ChaosHit"then local plain=Vector3.new(0,-6,-12);ball:step(.1);check("Chaos adds lateral motion",math.abs(ball.Velocity.X)>.2 and near(ball.Effects.Chaos-t,2.2))
  elseif id=="WallBounce"then
   local wall=part("Wall",Vector3.new(1,20,20),origin+Vector3.new(5,10,0));ball.Position=origin+Vector3.new(2.9,10,0);ball.Velocity=Vector3.new(20,0,0);ball:step(.1)
   check("First wall ricochet gains speed and consumes boost",ball.Velocity.X<0 and math.abs(ball.Velocity.X)>18 and ball.Effects.WallBounce==nil,ball.Velocity);wall:Destroy()
  end
  entry.Buff={Id=id,Until=t-1};check(id.." expired power cannot apply",Ability.applyShot(entry,ball,t)==nil and entry.Buff==nil)
 end
 local t=activate("LongArms");check("Long Arms lasts five seconds",near(entry.ReachUntil-t,5)and entry.Buff==nil)
 Ability.applyShot(entry,ball,t);check("Long Arms survives a hit",entry.ReachUntil>t)
 -- Compare a hit outside normal reach, with and without extended arms.
 local function hitAt(id,distance,power)
  setup(id);if id=="LongArms"or id=="SuperHit"then Ability.activate(state,player,Vector3.new(0,0,-1));if id=="LongArms"then task.wait(C.ReachBlendTime+.02)end end
  ball:launch(root.Position+Vector3.new(0,1.8,-distance),Vector3.zero)
  entry.ChargeStart=workspace:GetServerTimeNow()-(power or .5)*C.ChargeTime
  state:release(player,Vector3.new(0,0,-1),ball.Flight);task.wait(C.ContactDelay+.12)
  return entry.Hits,ball.Velocity.Magnitude,entry.ReachUntil
 end
 local normal=hitAt("DoubleJump",14,.5);local extended,_,reach=hitAt("LongArms",14,.5)
 check("Long Arms actually reaches beyond the normal hit radius",normal==0 and extended==1 and reach>workspace:GetServerTimeNow())
 local _,base=hitAt("DoubleJump",4,.4);local _,boosted=hitAt("SuperHit",4,.4)
 check("Super Hit increases real shot speed by 18 percent",boosted/base>1.16 and boosted/base<1.20,boosted/base)
 t=activate("BalloonFreeze");local pos=ball.Position;local v=ball.Velocity;ball:step(.2)
 check("Freeze suspends position for 1.2 seconds",ball.Position==pos and near(ball.Effects.Freeze-t,1.2))
 check("Freeze sends zero visual velocity",ball:visualVelocity()==Vector3.zero)
 ball.Effects.Freeze=t-1;ball:step(.1);check("Freeze releases into flight",ball.Position~=pos)
 t=activate("GravityFlip");pos=ball.Position;ball:step(.1)
 check("Gravity Flip lifts a previously descending balloon",ball.Position.Y>pos.Y and near(ball.Effects.Gravity-t,1.4))
 t=activate("TimeStop");pos=ball.Position;ball:step(.1)
 check("Time Stop holds the balloon",ball.Position==pos and near(state.TimeStop.Packet.Until-t,Definitions.ById.TimeStop.Duration))
 check("Time Stop sends zero visual velocity",ball:visualVelocity()==Vector3.zero)
 require(Server.TimeStop).cancel(state)
 t=activate("BlackHole");check("Black Hole targets the aimed point for 1.8 seconds",(ball.Effects.Pull.Position-(root.Position+Vector3.new(0,0,-15))).Magnitude<.001 and near(ball.Effects.Pull.Until-t,1.8))
 ball.Position=root.Position+Vector3.new(-10,0,-15);ball.Velocity=Vector3.zero;ball:step(.1);check("Black Hole pulls toward its aimed point",ball.Velocity.X>0)
 t=activate("Portal");check("Portal relocates through gateway and invalidates old hits",(ball.Position-(root.Position+Vector3.new(0,5,-3))).Magnitude<.001 and ball.ResetSerial==1 and ball.Flight==2 and ball.CollisionSerial==1)
 for _,id in ipairs({"BalloonFreeze","GravityFlip","TimeStop","BlackHole","Portal"})do setup(id);state.Receiver=nil;check(id.." requires incoming balloon",not Ability.activate(state,player,Vector3.new(0,0,-1))and entry.AbilityUntil==0)end
 setup("Teleport");ball.Position=root.Position+Vector3.new(0,4,-40);pos=root.Position;check("Teleport activates",Ability.activate(state,player,Vector3.new(0,0,-1)));report.Abilities.Teleport=true
 check("Teleport moves at most sixteen studs",near((root.Position-pos).Magnitude,16))
 setup("Teleport");local wall=part("Blocked blink",Vector3.new(8,10,1),root.Position+Vector3.new(0,0,-2.2));pos=root.Position
 check("Blocked teleport keeps position and cooldown",not Ability.activate(state,player,Vector3.new(0,0,-1))and entry.AbilityUntil==0 and root.Position==pos);wall:Destroy()
 activate("QuickDash");check("Quick Dash bursts toward balloon",root.AssemblyLinearVelocity.Z< -87)
 setup("QuickDash");ball.Position=root.Position+Vector3.new(0,8,0);check("Impossible dash does not spend cooldown",not Ability.activate(state,player,Vector3.new(0,0,-1))and entry.AbilityUntil==0)
 setup("DoubleJump");root.Anchored=false;root.CFrame=CFrame.new(origin+Vector3.new(-4.8,humanoid.HipHeight+root.Size.Y*.5+.04,0));local desk=part("Vault desk",Vector3.new(5,.4,3),origin+Vector3.new(0,3,0));game.CollectionService:AddTag(desk,"DDTraversal");Traversal.Cooldowns[player]=0
 check("Quick Vault follows a real nearby obstacle route",Ability.activate(state,player,Vector3.xAxis)==true and player.Character:GetAttribute("DDTraversing")=="Vault");report.Abilities.DoubleJump=player.Character:GetAttribute("DDTraversing")=="Vault"
 local quickDuration=player.Character:GetAttribute("DDTraverseDuration")
 check("Quick Vault finishes in less than half a second",quickDuration and quickDuration>0 and quickDuration<.5);task.wait(.7);desk:Destroy()
 setup("DoubleJump");root.Anchored=false;Traversal.Cooldowns[player]=0;check("No obstacle means no vault cooldown",not Ability.activate(state,player,Vector3.xAxis)and entry.AbilityUntil==0)
 for _,invalid in ipairs({false,true})do
  setup("SuperHit");state.Eligible=false;local eliminated;state.eliminate=function(_,who)eliminated=who end;local serves=0;state.serve=function()serves+=1 end
  state:floor(nil,invalid);check("Drop ends the receiver's turn without a free safety return",eliminated==player and serves==0,invalid)
 end
 setup("SuperHit");ball:launch(origin+Vector3.new(30,8,0),Vector3.zero);local flight=ball.Flight;state:serve(player)
 check("New serves use a fresh flight with no recovery mode",ball.Flight==flight+1 and ball.Recovery==nil and ball.ResetSerial==1)
end,debug.traceback)
if not ok then table.insert(report.Failures,{Name="Runtime",Detail=err})end
if player.Character then root.CFrame=saved;root.Anchored=anchored;root.AssemblyLinearVelocity=Vector3.zero end
fixture:Destroy();Traversal.Cooldowns[player]=0
workspace:SetAttribute("DontDropAbilityBehaviorQA",game.HttpService:JSONEncode(report))
