-- Run in Studio Play on the server. All rigs, physics, profiles and events
-- belong to this fixture. No real players, saved data or rounds are changed.
assert(game:GetService("RunService"):IsStudio() and game:GetService("RunService"):IsServer())
local server=game.ServerScriptService.DontDropServer
local Round=require(server.MatchSession)
local Ability=require(server.AbilityService)
local Stop=require(server.TimeStop)
local Physics=require(server.BalloonPhysics)
local History=require(server.HitHistory)
local Traversal=require(server.TraversalService)
local defs=require(game.ReplicatedStorage.DontDrop.AbilityDefinitions)
local V=Vector3.new
local scene=Instance.new("Folder")
scene.Name="TimeStopQA"
scene.Parent=workspace
local origin=V(467,338,417)
local checks=0
local delayToContact=require(game.ReplicatedStorage.DontDrop.Config).ContactDelay
local function check(value,label)
 assert(value,label)
 checks+=1
end
local function actor(id)
 local character=Instance.new("Model")
 local root=Instance.new("Part")
 root.Name="HumanoidRootPart"
 root.Position=origin+V(id*5,3,0)
 root.CanCollide=false
 root.Parent=character
 local hum=Instance.new("Humanoid")
 hum.RequiresNeck=false
 hum.Parent=character
 character.Parent=scene
 return {Character=character,Parent=true,UserId=id,GetAttribute=function() end},root
end
local ok,err=xpcall(function()
 local caster,body=actor(1)
 local other,opponent=actor(2)
 local bot,npc=actor(3)
 bot.IsBot=true
 local outside,unrelated=actor(4)
 local geometry=Instance.new("Folder")
 geometry:SetAttribute("ArenaOrigin",origin)
 geometry.Parent=scene
 local ball=Physics.new(geometry,function()error("unexpected floor")end,function()end)
 local aim=-Vector3.zAxis
 local p=body.Position+V(0,2,-4)
 local v=V(10,-8,2)
 local events={}
 local ended={}
 local snapshot,updates=nil,0
 local remote={
  FireAllClients=function(_,kind,event)
   if kind=="Pose" and event.Action=="ChargeEnd" then ended[event.UserId]=true end
   if kind=="Effect" then table.insert(events,event) end
  end,
  FireClient=function(_,who,kind,event)
   if kind=="Effect" then table.insert(events,event) end
  end,
 }
 local round=setmetatable({
  Phase="Playing",Practice=true,Origin=origin,MatchId=13,RoundId=9,Remote=remote,
  Members={},World={MapName="Gym"},Balloon=ball,Receiver=caster,Entries={},Data={Profiles={}},
  HitHistory=History.new(),Rally=0,Longest=0,Accumulator=0,SendClock=0,MoveClock=0,
  Bots={update=function() updates+=1 end},
  Snapshot={FireAllClients=function(_,event) snapshot=event end},
  StartedAt=workspace:GetServerTimeNow(),EndsAt=workspace:GetServerTimeNow()+1,
 },Round)
 for _,player in ipairs({caster,other,bot}) do
  round.Entries[player]={Alive=true,Hits=0,Perfect=0,LastPosition=player.Character.HumanoidRootPart.Position}
  round.Data.Profiles[player]={Data={Equipped="TimeStop"}}
 end
 local entry=round.Entries[caster]
 local function begin()
  ball:launch(p,v)
  round.Receiver=caster
  entry.AbilityUntil=0
  entry.HitUntil=0
  check(Ability.activate(round,caster,aim),"Time Stop activates")
  return round.TimeStop.Packet
 end
 ball:launch(p,v)
 check(not Ability.activate(round,other,aim),"Only the incoming receiver can stop time")
 opponent.AssemblyLinearVelocity=V(6,3,4)
 local speed=opponent.AssemblyLinearVelocity
 local pivot=Instance.new("Attachment")
 pivot.Name="RootAttachment"
 pivot.Parent=opponent
 Traversal.boost(opponent,Vector2.new(10,20),.2)
 round:beginCharge(caster)
 check(entry.ChargeStart,"Caster can charge before using Time Stop")
 entry.Style="Volt"
 require(server.StylePlay).hold(round,caster,workspace:GetServerTimeNow())
 local slowSpeed=caster.Character.Humanoid.WalkSpeed
 local packet=begin()
 check(not entry.VoltAt and caster.Character.Humanoid.WalkSpeed>slowSpeed,"Caster held dash and charge slowdown cleared")
 check(not entry.ChargeStart and not entry.ChargePassive and ended[caster.UserId],"Existing charge cancelled on activation")
 local duration=defs.ById.TimeStop.Duration
 check(duration==4 and packet.Kind=="TimeStop" and packet.Until-packet.Started==duration,"Four-second clock")
 check(entry.AbilityUntil-packet.Started==24,"Cooldown remains at 24s")
 check(#packet.Characters==2 and packet.Target==ball.Position,"Audience and frozen target")
 check(opponent.Anchored and npc.Anchored and not body.Anchored and not unrelated.Anchored,"Only active opponents freeze")
 check(opponent.Parent:GetAttribute("DDTimeFrozenUntil")==packet.Until,"Freeze marker")
 check(not opponent:FindFirstChild("DDDashBoost"),"Opponent dash paused")
 check(not Ability.activate(round,caster,aim) and not Ability.activate(round,other,aim),"No overlapping time stops")
 check(not round:dash(other,aim) and not round:dash(caster,aim),"No dash while frozen")
 local ends=round.EndsAt
 local split={Started=packet.Started-1,Until=packet.Started+.5}
 round.SplitVisual=split
 ball.Effects.Chaos=packet.Started+.3
 round.Entries[other].DashUntil=packet.Started+.5
 round:step(.12,packet.Until-.01)
 check(round.TimeStop and ball.Age==0 and updates==0 and round.Phase=="Playing","Physics, timeout and bots stopped")
 check(ball.Position==p and ball.Velocity==v and snapshot.Velocity==Vector3.zero,"Frozen snapshot retains physical momentum")
 check(snapshot.Split==split,"Split remains suspended")
 round:step(.01,packet.Until)
 check(not round.TimeStop and not opponent.Anchored and not npc.Anchored,"Automatic thaw")
 check((opponent.AssemblyLinearVelocity-speed).Magnitude<.001,"Opponent momentum restored")
 check(opponent.DDDashBoost.PlaneVelocity==Vector2.new(10,20),"Opponent dash resumes in the original direction")
 check(round.EndsAt==ends+duration and ball.Effects.Chaos>packet.Until,"Clock and live buff restored")
 check(split.Until==packet.Until+.5 and round.Entries[other].DashUntil==packet.Until+.5,"Split and dash timers resume")
 check(ball:visualVelocity()==v and ball.Position==p,"Ball resumes with previous momentum")
 check(not Ability.activate(round,caster,aim),"Cooldown survives resume")
 round:step(.07,packet.Until+.08)
 check(ball.Position~=p and updates==1,"Motion restarts")

 packet=begin()
 local effectCount=#events
 local flight=ball.Flight
 for _,actor in ipairs({caster,other,bot}) do
  round:beginCharge(actor)
  check(not round.Entries[actor].ChargeStart,"Cannot charge while frozen")
  round:release(actor,aim,flight)
 end
 check(#events==effectCount and entry.Hits==0 and entry.HitUntil==0 and not entry.ContactPending,"Frozen hits have no effect")
 round:step(.01,packet.Started+3.1)
 check(round.TimeStop and opponent.Anchored and ball.Position==p,"Still frozen past three seconds")
 round:step(.01,packet.Until)
 check(#events==effectCount+1 and events[#events].Kind=="TimeResume","Only a resume signal is sent")
 check(entry.Hits==0 and round.Rally==0 and ball.Flight==flight and ball.Velocity==v,"No automatic swing at thaw")
 round:release(caster,aim,flight)
 check(not entry.ContactPending and entry.HitUntil==0,"A held release alone cannot cause a hit")

 begin()
 Stop.remove(round,caster)
 check(not round.TimeStop and not npc.Anchored and not opponent.Anchored and entry.Hits==0,"Caster exit unlocks opponents")
 begin()
 round:serve(caster)
 check(not round.TimeStop and not opponent.Anchored and ball.Serving,"New serves always clear the effect")

 -- Keep the fixture in range during the ordinary contact delay.
 packet=begin()
 round:step(.01,packet.Until)
 body.Anchored=true
 round:beginCharge(caster)
 check(entry.ChargeStart,"A fresh press can charge immediately after thaw")
 round:release(caster,aim,ball.Flight)
 check(entry.ContactPending and entry.Hits==0,"A fresh swing still uses the normal contact delay")
 task.wait(delayToContact+.1)
 check(not entry.ContactPending and entry.Hits==1 and round.Rally==1 and events[#events].Kind=="Hit","A fresh swing hits once")
end,debug.traceback)
scene:Destroy()
assert(ok,err)
return {Passed=checks}
