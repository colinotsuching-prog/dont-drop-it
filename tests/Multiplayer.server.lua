-- Runs only under StudioTestService with the explicit DontDropQA test argument.
local Run=game:GetService("RunService");if not Run:IsStudio() then return end
local Test=game:GetService("StudioTestService")
local ok,args=pcall(function() return Test:GetTestArgs() end)
if not ok or type(args)~="table" or not args.DontDropQA then return end
local Players=game:GetService("Players")
local results={};local finished=false
local function check(name,condition,detail)
 table.insert(results,{name=name,passed=condition,detail=detail})
 if not condition then error("QA failed: "..name.." "..tostring(detail)) end
end
local function finish(errorMessage)
 if finished then return end;finished=true
 Test:EndTest({passed=not errorMessage,checks=results,error=errorMessage})
end
task.delay(240,function() finish("Timed out waiting for multiplayer test") end)
local success,err=xpcall(function()
 local deadline=os.clock()+75
 while os.clock()<deadline and (#Players:GetPlayers()<3 or not game.ServerStorage:FindFirstChild("DontDropStudioQA")) do task.wait(.2) end
 local Round=require(game.ServerScriptService.DontDropServer.RoundManager)
 local Data=require(game.ServerScriptService.DontDropServer.DataService)
 while os.clock()<deadline do
  local ready=true;for _,p in ipairs(Players:GetPlayers()) do if not p.Character or not p.Character:FindFirstChild("HumanoidRootPart") or not Data.Profiles[p] or not p.Character:GetAttribute("DDStandardAvatar") then ready=false end end
  if ready then break end;task.wait(.2)
 end
 local players=Players:GetPlayers();table.sort(players,function(a,b)return a.UserId<b.UserId end)
 check("Three clients connected",#players==3,#players)
 for _,p in ipairs(players) do local h=p.Character.Humanoid;check("Normal jump disabled on server",h.JumpPower==0 and h.JumpHeight==0 and not h:GetStateEnabled(Enum.HumanoidStateType.Jumping) and not h.AutoJumpEnabled) end
 for _,p in ipairs(players) do
  local h=p.Character.Humanoid;local d=h:GetAppliedDescription()
  check("Player requires standard R15 body",h.RigType==Enum.HumanoidRigType.R15 and p.Character:GetAttribute("DDStandardAvatar")==true and d.BodyTypeScale==0 and d.ProportionScale==0 and d.Torso==0 and d.LeftArm==0 and d.RightArm==0 and d.LeftLeg==0 and d.RightLeg==0)
  d:Destroy()
 end
 local Height=require(game.ServerScriptService.DontDropServer.AvatarHeight)
 for _,p in ipairs(players) do check("Spawned avatar uses medium height",math.abs((Height.measure(p.Character) or 0)-5.6)<.03,Height.measure(p.Character)) end
 for _,rig in ipairs({Enum.HumanoidRigType.R6,Enum.HumanoidRigType.R15}) do
  for _,scale in ipairs({.55,1.7}) do
   local description=Instance.new("HumanoidDescription")
   local model=Players:CreateHumanoidModelFromDescriptionAsync(description,rig);model.Parent=game.ServerStorage;model:ScaleTo(scale)
   local ok=Height.normalize(model);local height=Height.measure(model);local normalizedScale=model:GetScale();Height.normalize(model)
   check(tostring(rig).." at "..scale.." scale normalizes",ok and math.abs(height-5.6)<.03 and math.abs(model:GetScale()-normalizedScale)<.001,height)
   model:Destroy();description:Destroy()
  end
 end
 require(game.ServerScriptService.DontDropServer.CosmeticQA).run(check)
 require(game.ServerScriptService.DontDropServer.LobbyBoardsQA).run(Round,players,check)
 require(game.ServerScriptService.DontDropServer.MapSelectionQA).run(Round,players,check)
 -- The gameplay/traversal fixtures below intentionally use the classroom layout.
 Round=Round:studioStart(players,"Classroom")
 check("Shared multiplayer round",Round.Phase=="Playing" and not Round.Practice and #Round:living()==3)
 require(game.ServerScriptService.DontDropServer.TraversalQA).run(Round,players,check)
 local receiver=Round.Receiver;local other=players[1]==receiver and players[2] or players[1]
 local root=receiver.Character.HumanoidRootPart
 root.CFrame=CFrame.new(0,4,24);root.Anchored=true;Round.Entries[receiver].MoveGrace=workspace:GetServerTimeNow()+30
 Round.Balloon:launch(root.Position+Vector3.new(0,5,0),Vector3.zero)
 local flight=Round.Balloon.Flight
 Round:beginCharge(other);Round.Entries[other].ChargeStart=workspace:GetServerTimeNow()-1;Round:release(other,Vector3.yAxis,flight);task.wait(.2)
 check("Non-receiver hit rejected",Round.Rally==0 and Round.Balloon.Flight==flight)
 Round:beginCharge(receiver);Round.Entries[receiver].ChargeStart=workspace:GetServerTimeNow()-1.5;Round:release(receiver,Vector3.new(0/0,1,0),flight)
 check("Non-finite aim rejected",Round.Balloon.Flight==flight)
 Round.Balloon:launch(root.Position+Vector3.new(0,4,15),Vector3.zero);flight=Round.Balloon.Flight
 Round:beginCharge(receiver);Round.Entries[receiver].ChargeStart=workspace:GetServerTimeNow()-.75;Round:release(receiver,Vector3.yAxis,flight);task.wait(.2)
 check("Out-of-range balloon cannot be hit",Round.Rally==0 and Round.Balloon.Flight==flight)
 Round.Entries[receiver].HitUntil=0
 Round.Balloon:launch(root.Position+Vector3.new(0,4,-4),Vector3.zero);flight=Round.Balloon.Flight
 Round:beginCharge(receiver);Round.Entries[receiver].ChargeStart=workspace:GetServerTimeNow()-.75;Round:release(receiver,Vector3.new(1,.5,0).Unit,flight);task.wait(.2)
 check("Charged hit accepted",Round.Rally==1 and Round.Entries[receiver].Hits==1,{Rally=Round.Rally,Phase=Round.Phase,Active=Round.Balloon.Active,Flight=Round.Balloon.Flight,Receiver=Round.Receiver and Round.Receiver.UserId,Expected=receiver.UserId,Position=tostring(root.Position),Balloon=tostring(Round.Balloon.Position)})
 local shot=Round.Balloon.Velocity
 check("Shot follows camera aim",shot.X>20 and math.abs(shot.Z)<.01 and shot.Y>5,tostring(shot))
 local Rules=require(game.ReplicatedStorage.DontDrop.Rules)
 check("Extreme aim pitch remains a playable unit vector",math.abs(Rules.cameraShotDirection(Vector3.yAxis).Magnitude-1)<.001 and Rules.cameraShotDirection(Vector3.yAxis).Y>.99999 and Rules.cameraShotDirection(-Vector3.yAxis).Y>=.119999)
 check("Rally and elapsed time increase difficulty gradually",Rules.speed(.5,15,90)>Rules.speed(.5,0,0) and Rules.speed(1,1000,10000)<=require(game.ReplicatedStorage.DontDrop.Config).SpeedCap)
 check("Receiver passes on hit",Round.Receiver~=receiver)
 for _,pitch in ipairs({0,45,80,90})do
  Round.Receiver=receiver;Round.Entries[receiver].HitUntil=0
  Round.Balloon:launch(root.Position+Vector3.new(0,5,-1),Vector3.zero)
  Round:beginCharge(receiver);Round.Entries[receiver].ChargeStart=workspace:GetServerTimeNow()-.4
  local angle=math.rad(pitch);local aim=Vector3.new(0,math.sin(angle),-math.cos(angle))
  local actual;local launch=Round.Balloon.launch
  Round.Balloon.launch=function(self,position,velocity)actual=velocity;return launch(self,position,velocity)end
  Round:release(receiver,aim,Round.Balloon.Flight);task.wait(.22)
  Round.Balloon.launch=launch
  local valid=actual~=nil and actual.Magnitude>0 and (pitch==0 and actual.Y>=8.99 and actual.Z<0 or pitch>0 and actual.Unit:Dot(Rules.cameraShotDirection(aim))>.999)
  check("Server shot lifts flat aim and preserves upward aim at "..pitch.." degrees",valid,actual and tostring(actual))
 end
 root.Anchored=false
 local activeTarget=Round.Receiver
 local Ability=require(game.ServerScriptService.DontDropServer.AbilityService)
 local defs=require(game.ReplicatedStorage.DontDrop.AbilityDefinitions)
 local testPlayer=players[1];local testRoot=testPlayer.Character.HumanoidRootPart;local hum=testPlayer.Character.Humanoid
 local original=testRoot.CFrame;testRoot.Anchored=true;testRoot.CFrame=CFrame.new(0,8,24);hum:ChangeState(Enum.HumanoidStateType.Freefall);task.wait(.1)
 for _,def in ipairs(defs.List) do
  local entry=Round.Entries[testPlayer];entry.AbilityUntil=0;entry.DoubleUsed=false;entry.MoveGrace=workspace:GetServerTimeNow()+30
  assert(Data.studioAbility(testPlayer,def.Id))
  if def.Id=="DoubleJump" then
   testRoot.Anchored=false;local pos=Vector3.new(-25.72,hum.HipHeight+testRoot.Size.Y*.5+.04,-27.9);testRoot.CFrame=CFrame.lookAt(pos,pos+Vector3.xAxis);testRoot.AssemblyLinearVelocity=Vector3.zero
   require(game.ServerScriptService.DontDropServer.TraversalService).Cooldowns[testPlayer]=0
  end
  Round.Receiver=testPlayer;Round.Balloon:launch(testRoot.Position+Vector3.new(0,5,-10),Vector3.zero)
  Ability.activate(Round,testPlayer,Vector3.new(0,0,-1))
  check(def.Name.." activates",(entry.AbilityUntil or 0)>workspace:GetServerTimeNow())
  local expires=entry.AbilityUntil;Ability.activate(Round,testPlayer,Vector3.new(0,0,-1))
  check(def.Name.." cooldown enforced",entry.AbilityUntil==expires)
  if entry.Buff then Ability.applyShot(entry,Round.Balloon,workspace:GetServerTimeNow());check(def.Name.." buff consumed",entry.Buff==nil) end
  if def.Id=="DoubleJump" then
   check("Quick Vault stays contextual",testPlayer.Character:GetAttribute("DDTraversing")=="Vault")
   task.wait(.6);testRoot.Anchored=true;testRoot.CFrame=CFrame.new(0,8,24)
  end
 end
 testRoot.CFrame=original;testRoot.Anchored=false;Round.Receiver=activeTarget
 local target=Round.Receiver;local beforeFlight=Round.Balloon.Flight
 Round:floor(nil,true)
 check("Out-of-play balloon eliminates receiver without safety return",not Round.Entries[target].Alive and #Round:living()==2)
 check("Next receiver gets a fresh serve",Round.Balloon.Recovery==nil and Round.Balloon.Flight>beforeFlight)
 local survivor=Round.Receiver;local winner=Round:living()[1]==survivor and Round:living()[2] or Round:living()[1]
 local coins=Data.Profiles[winner].Data.Coins
 Round:floor(nil,false)
 check("Return for round 2",Round.Phase=="Preparation" and Round.RoundNumber==2 and #Round:living()==3)
 Round:startPlay()
 Round:finish(winner)
 check("Two consecutive rounds settle a match",Round.Phase=="Results" and Round.RoundNumber==2 and Data.Profiles[winner].Data.Wins==1)
 check("Server rewards winner",Data.Profiles[winner].Data.Coins>coins)
 Round:close();Round=Round.Manager;Round.Ready={}
 local p=players[1];local loadout=Data.Profiles[p].Data;local before=loadout.Coins
 local price=require(game.ServerScriptService.DontDropServer.Balance).Values.RollCost
 local roll=assert(Data.roll(p,false,2))
 check("Full collection can repeat without a refund",roll.Duplicate and roll.Refund==0 and loadout.Coins==before-price)
 check("Rolled ability is in the selected slot",loadout.Owned[roll.Id] and roll.Slot==2 and loadout.AbilitySlots[2]==roll.Id)
 check("Rolled ability equips automatically",loadout.AbilitySlot==2 and loadout.Equipped==roll.Id)
 local expected=Data.Profiles[p].Data.Equipped;Data.equip(p,"NotAnAbility");check("Invalid equip rejected",Data.Profiles[p].Data.Equipped==expected)
 Data.setting(p,"MusicVolume",.25);Data.setting(p,"SoundVolume",.75);Data.setting(p,"CameraFeedback",false)
 check("Music, sound and camera feedback settings are independent",Data.Profiles[p].Data.Settings.MusicVolume==.25 and Data.Profiles[p].Data.Settings.SoundVolume==.75 and Data.Profiles[p].Data.Settings.CameraFeedback==false)
 Data.setting(p,"MusicVolume",5);Data.setting(p,"SoundVolume",0/0);Data.setting(p,"UnknownSetting",true)
 check("Invalid settings are clamped or rejected",Data.Profiles[p].Data.Settings.MusicVolume==1 and Data.Profiles[p].Data.Settings.SoundVolume==.75 and Data.Profiles[p].Data.Settings.UnknownSetting==nil)
 local oldCoins=Data.Profiles[p].Data.Coins;Data.Profiles[p].Data.Coins=1000;Data.buy(p,"CandyStripe")
 check("Patterned balloon unlocks at its real price",Data.Profiles[p].Data.Cosmetics.CandyStripe and Data.Profiles[p].Data.Skin=="CandyStripe" and Data.Profiles[p].Data.Coins==500)
 Data.buy(p,"Classic");Data.Profiles[p].Data.Coins=oldCoins

 local World=require(game.ServerScriptService.DontDropServer.World)
 for _,name in ipairs(require(game.ReplicatedStorage.DontDrop.Config).MapNames) do
  World.loadMap(name)
  check(name.." meshes built",World.Arena:FindFirstChild("Art") and #World.Arena.Art:GetChildren()>10)
  check(name.." has 16 clear spawns",#World.SpawnPoints>=16,#World.SpawnPoints)
  local params=RaycastParams.new();params.FilterType=Enum.RaycastFilterType.Include;params.FilterDescendantsInstances={World.Collision}
  local floor=workspace:Raycast(Vector3.new(0,3,35),Vector3.new(0,-8,0),params)
  check(name.." floor tagged",floor and floor.Instance:GetAttribute("DropFloor")==true)
  if name=="Living Room" then require(game.ServerScriptService.DontDropServer.LivingRoomQA).run(World,players[1],check) end
  if name=="Classroom" then require(game.ServerScriptService.DontDropServer.ClassroomQA).run(World,players[1],check) end
  if name=="Supermarket" then require(game.ServerScriptService.DontDropServer.SupermarketQA).run(World,players[1],check) end
 end
 World.loadMap("Classroom")
 local skyParams=RaycastParams.new();skyParams.FilterType=Enum.RaycastFilterType.Include;skyParams.FilterDescendantsInstances={World.Lobby.Collision}
 local safe=true
 for _,endPoint in ipairs({Vector3.new(0,0,-123),Vector3.new(98,0,0),Vector3.new(-61,0,0),Vector3.new(0,0,30)}) do
  for i=0,40 do
   local point=World.LobbyOrigin+endPoint*(i/40)+Vector3.new(0,5,0)
   local hit=workspace:Raycast(point,Vector3.new(0,-10,0),skyParams)
   if not hit or not hit.Instance:GetAttribute("DropFloor") then safe=false end
  end
 end
 check("Lobby has continuous walkable ground",safe)

end,debug.traceback)
finish(not success and err or nil)
