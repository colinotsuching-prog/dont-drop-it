local C=require(game.ReplicatedStorage.DontDrop.Config)
local Definitions=require(game.ReplicatedStorage.DontDrop.AbilityDefinitions)
local Rules=require(game.ReplicatedStorage.DontDrop.Rules)
local Traversal=require(script.Parent.TraversalService)
local TimeStop=require(script.Parent.TimeStop)
local Ability={}
local function unavailable(gameState,player,message)
 if gameState.sendClient then gameState:sendClient(player,"Toast",{Text=message,Color="blue"})end
 return false
end
function Ability.activate(gameState,player,direction)
 if gameState.TimeStop then return false end
 local entry=gameState.Entries[player];local profile=gameState.Data.Profiles[player]
 if not entry or not entry.Alive or not profile or gameState.Phase~="Playing" then return end
 local d=Definitions.ById[profile.Data.Equipped];if not d or d.Passive then return end
 local now=workspace:GetServerTimeNow();if now<(entry.AbilityUntil or 0) then return end
 local root=player.Character and player.Character:FindFirstChild("HumanoidRootPart")
 if player.Character and player.Character:GetAttribute("DDTraversing") then return end
 local hum=player.Character and player.Character:FindFirstChildOfClass("Humanoid")
 local physics=gameState.Balloon;if not root or not hum or hum.Health<=0 or not physics or not physics.Active then return false end
 direction=Rules.validDirection(direction) and direction.Unit or root.CFrame.LookVector
 local incoming={BalloonFreeze=true,GravityFlip=true,TimeStop=true,BlackHole=true,Portal=true}
 if incoming[d.Id] and gameState.Receiver~=player then return unavailable(gameState,player,"Use this ability when the balloon is coming to you.")end
 local id=d.Id;local departure=root.Position
 if id=="DoubleJump" then
  if not Traversal.activate(gameState,player,"Vault",true) then return unavailable(gameState,player,"Move near furniture with a clear vault route.")end
 elseif id=="QuickDash" then
  local delta=physics.Position-root.Position
  local flat=Vector3.new(delta.X,0,delta.Z)
  if flat.Magnitude<.1 or not gameState:dash(player,flat.Unit,true)then return unavailable(gameState,player,"The balloon is already directly above you.")end
  direction=flat.Unit
 elseif id=="Teleport" then
  local delta=physics.Position-root.Position;delta=Vector3.new(delta.X,0,delta.Z)
  if delta.Magnitude<1 then return unavailable(gameState,player,"You are already beside the balloon.")end
  local movement=delta.Unit*math.min(16,delta.Magnitude-1)
  local hit=workspace:Blockcast(root.CFrame,Vector3.new(3,5,3),movement,physics.Params)
  if hit then movement=movement.Unit*math.max(0,hit.Distance-.5) end
  if movement.Magnitude<.25 then return unavailable(gameState,player,"There is no clear space to teleport.")end
  root.CFrame+=movement;entry.LastPosition=root.Position;entry.MoveGrace=now+.5
 elseif id=="BalloonFreeze" then physics.Effects.Freeze=now+1.2
 elseif id=="GravityFlip" then
  physics.Effects.Gravity=now+1.4
  physics.Velocity=Vector3.new(physics.Velocity.X,math.max(4,physics.Velocity.Y),physics.Velocity.Z)
 elseif id=="LongArms" then
  entry.ReachStarted=now;entry.ReachUntil=now+C.ReachDuration
  player.Character:SetAttribute("DDReachStarted",now);player.Character:SetAttribute("DDReachUntil",entry.ReachUntil)
 elseif id=="TimeStop" then
  if entry.ContactPending then return unavailable(gameState,player,"Finish your swing first.") end
  TimeStop.start(gameState,player,now,d.Duration)
 elseif id=="BlackHole" then
  local destination=root.Position+direction*15
  local hit=workspace:Raycast(root.Position,direction*15,physics.Params)
  if hit then destination=hit.Position-direction*2 end
  physics.Effects.Pull={Until=now+1.8,Position=destination}
 elseif id=="Portal" then
  -- Match the hit HUD's chest origin. Only the server's current, real
  -- balloon counts, even during a split or a delayed input.
  local distance=(physics.Position-(root.Position+Vector3.new(0,1.8,0))).Magnitude
  if not (distance<=d.Range) then
   return unavailable(gameState,player,"Move within "..d.Range.." studs of the balloon to use Portal.")
  end
  local destination=root.Position+Vector3.new(0,5,0)+direction*3
  local hit=workspace:Spherecast(root.Position+Vector3.new(0,2,0),C.BalloonRadius,destination-root.Position-Vector3.new(0,2,0),physics.Params)
  if hit then return unavailable(gameState,player,"The portal exit is blocked.")end
  gameState.Remote:FireAllClients("Effect",{Kind="PortalLink",Position=physics.Position,Target=destination,UserId=player.UserId})
  physics.Position=destination;physics.Velocity*=.65
  physics.ResetSerial=(physics.ResetSerial or 0)+1;physics.Flight+=1;physics.CollisionSerial+=1
 else entry.Buff={Id=id,Until=now+5} end
 entry.AbilityUntil=now+d.Cooldown
 -- Reuse the accepted activation event to time local visual envelopes.
 local expires=({BalloonFreeze=physics.Effects.Freeze,GravityFlip=physics.Effects.Gravity,
  BlackHole=physics.Effects.Pull and physics.Effects.Pull.Until,LongArms=entry.ReachUntil})[id]
 if entry.Buff and entry.Buff.Id==id then expires=entry.Buff.Until end
 local effect=gameState.TimeStop and gameState.TimeStop.Packet or {Kind=id,Until=expires,Position=root.Position,Origin=departure,Target=(id=="BlackHole" and physics.Effects.Pull and physics.Effects.Pull.Position)or physics.Position,Direction=direction,UserId=player.UserId,Color=C.RarityColors[d.Rarity]}
 gameState.Remote:FireAllClients("Effect",effect)
 gameState.Remote:FireClient(player,"Cooldown",{Until=entry.AbilityUntil})
 gameState.Remote:FireClient(player,"AbilityState",{Id=id,Until=entry.ReachUntil and id=="LongArms"and entry.ReachUntil or entry.Buff and entry.Buff.Id==id and entry.Buff.Until or 0})
 return true
end
function Ability.applyShot(entry,physics,now)
 local buff=entry.Buff
 if not buff then return nil end
 if buff.Until<now then entry.Buff=nil;return nil end
 entry.Buff=nil
 local id=buff.Id
 if id=="Curveball" then physics.Effects.Curve=now+2.4
 elseif id=="WallBounce" then physics.Effects.WallBounce=true
 elseif id=="ChaosHit" then physics.Effects.Chaos=now+2.2 end
 return id
end
return Ability
