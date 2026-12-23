-- An arena owns its own clock, audience, vote, hit history, physics and bots.
-- The manager owns player membership and slots. Neither is supplied by clients.
local Players=game:GetService("Players")
local C=require(game.ReplicatedStorage.DontDrop.Config)
local Catalog=require(game.ReplicatedStorage.DontDrop.CosmeticCatalog)
local Loft=require(script.Parent.Loft)
local Rules=require(game.ReplicatedStorage.DontDrop.Rules)
local Physics=require(script.Parent.BalloonPhysics)
local Ability=require(script.Parent.AbilityService)
local TimeStop=require(script.Parent.TimeStop)
local World=require(script.Parent.World)
local Data=require(script.Parent.DataService)
local Traversal=require(script.Parent.TraversalService)
local MapSelection=require(script.Parent.MapSelection)
local Bots=require(script.Parent.BotService)
local HitHistory=require(script.Parent.HitHistory)
local PadMatches=require(script.Parent.PadMatches)
local Series=require(script.Parent.MatchSeries)
local StylePlay=require(script.Parent.StylePlay)
local Styles=require(game.ReplicatedStorage.DontDrop.StyleConfig)
local padTeam = {A="Blue",B="Red"}

local Round={}
Round.__index=Round
-- A replay keeps the displayed round number, but delayed hit packets,
-- split flights and bot callbacks must never cross attempts or arenas.
local attemptId=0
local function newRoundId()
 attemptId+=1
 return attemptId
end
local function now() return workspace:GetServerTimeNow() end
local function root(player) return player.Character and player.Character:FindFirstChild("HumanoidRootPart") end
local function humanoid(player) return player.Character and player.Character:FindFirstChildOfClass("Humanoid") end
function Round:sendClient(player,kind,payload)
 if Bots.isBot(player) or not player.Parent then return end
 self.Remote:FireClient(player,kind,payload)
end

local function available(player)
 local h=humanoid(player)
 return player.Parent==Players and Data.isLoaded(player) and root(player) and h and h.Health>0
end

local function channel(session,event)
 local function deliver(_,p,...)
  if session.Members[p] and session.Manager.ByPlayer[p]==session and p.Parent==Players then
   event:FireClient(p,...)
  end
 end
 return {FireClient=deliver,FireAllClients=function(_,...)
  for p in pairs(session.Members) do deliver(nil,p,...) end
 end}
end

function Round.new(manager,id,slot,group)
 local world=World.newArena(slot,group.FFA and "FFA" or group.Mode,#group.Players)
 local self=setmetatable({
  FFA=group.FFA==true,Observers={},ObserverFocus={},
  RoundNumber=1,TotalRounds=group.FFA and 1 or Series.Count,ScoreA=0,ScoreB=0,
  Manager=manager,MatchId=id,RoundId=newRoundId(),SelectionId=id,Slot=slot,World=world,Origin=world.Origin,
  Data=Data,Bots=Bots.new(slot),Members={},Entries={},Votes={},DepartedHits={A=0,B=0},MapChoices=MapSelection.draw(C.MapNames),
  Ready={},Packets={},Phase="Voting",Rally=0,Longest=0,HitHistory=HitHistory.new(),
  Accumulator=0,SendClock=0,MoveClock=0,PadMode=group.Mode>0 and group.Mode or nil,
  Ballot=group,EndsAt=now()+manager.Balance.Values.MapVoteDuration,
 },Round)
 self.Remote=channel(self,manager.Remote)
 self.Snapshot=channel(self,manager.Snapshot)
 for _,p in ipairs(group.Players) do self.Members[p]=true end
 group.Eligible=self.Members
 return self
end

function Round:vote(player,name,selectionId)
 local ballot=self.Ballot
 if self.Phase~="Voting" or not ballot or not ballot.Eligible[player] or self.SelectedMap or now()>=self.EndsAt then return false end
 if selectionId~=self.SelectionId or not MapSelection.offered(self.MapChoices,name) then return false end
 if self.Votes[player]~=name then self.Votes[player]=name;self:broadcast() end
 return true
end

local function roster(players,roundOnly)
 local entries={}
 for p,e in pairs(players) do
  local stats=roundOnly and e or Series.stats(e)
  table.insert(entries,{Id=p.UserId,Name=p.DisplayName,Alive=e.Alive,Hits=stats.Hits,Perfect=stats.Perfect,Wins=e.Wins,IsBot=Bots.isBot(p),Side=e.Side})
 end
 table.sort(entries,function(a,b)return a.Id<b.Id end)
 return entries
end

function Round:broadcast()
 local b=self.Ballot
 local state={
  Phase=self.Phase,MatchId=self.MatchId,RoundId=self.RoundId,InMatch=true,FFA=self.FFA,ArenaOrigin=self.Origin,
  RoundNumber=self.RoundNumber,TotalRounds=self.TotalRounds,RoundWinner=self.RoundWinner,ScoreA=self.ScoreA,ScoreB=self.ScoreB,
  EndsAt=self.EndsAt or 0,PadMode=self.PadMode or 0,Receiver=self.Receiver and self.Receiver.UserId or 0,
  ReceiverName=self.Receiver and self.Receiver.DisplayName or "",Remaining=#self:living(),Rally=self.Rally,
  Serving=self.Phase=="Playing" and self.Balloon and self.Balloon.Serving or false,
  Map=self.World.MapName,Entries=roster(self.Entries),Training=self.Training==true,Practice=self.Practice==true,
  BotsEnabled=Bots.enabled(),ReadyCount=0,
 }
 if self.Phase=="Preparation" or self.Phase=="Results" then
  state.LastRound=self.LastRound
  state.MatchWinnerSide=self.MatchWinnerSide
  state.Forfeit=self.Forfeit
 end
 if b then
  state.MapChoices=self.MapChoices;state.SelectionId=self.SelectionId
  state.SelectedMap=self.SelectedMap;state.Voters=#b.Players
  state.Votes=MapSelection.tally(self.MapChoices,self.Votes,b.Eligible)
 end
 for p in pairs(self.Members) do
  local packet=table.clone(state)
  local entry=self.Entries[p]
  if b then packet.MyVote=self.Votes[p];packet.Team=b.Sides[p] end
  if self.Observers and self.Observers[p] then
   packet.Observer=true;packet.Eliminated=true;packet.Spectating=true
  elseif entry then
   packet.Team=entry.Side;packet.Eliminated=not entry.Alive
   packet.Spectating=entry.Spectating==true and self.Phase=="Playing"
   packet.EliminationReason=entry.EliminationReason
  end
  self:sendClient(p,"State",packet)
 end
end

-- Retain a stream focus near this court while the observer's own character
-- is parked in the lobby. The focus is removed before releasing membership.
function Round:holdSpectator(player)
 local e=self.Entries[player]
 local observer=self.Observers and self.Observers[player]
 if not (observer or (e and not e.Alive)) or player.Parent~=Players then return end
 if not (observer and self.ObserverFocus[player] or e and e.Focus) and workspace.StreamingEnabled then
  local floor=self.World.Collision:FindFirstChildWhichIsA("BasePart",true)
  if floor and pcall(player.AddReplicationFocus,player,floor) then
   if observer then self.ObserverFocus[player]=floor else e.Focus=floor end
  end
 end
 World.toLobby(player)
 local r=root(player)
 if r then r.Anchored=true end
end

function Round:detach(p,disconnected)
 if self.Manager.ByPlayer[p]~=self then return end
 TimeStop.remove(self,p)
 if self.TimeStop and not disconnected then
  local packet=table.clone(self.TimeStop.Packet)
  packet.Kind="TimeResume"
  self:sendClient(p,"Effect",packet)
 end
 local e=self.Entries[p]
 if e and e.Side and self.Phase=="Playing" then
  -- Preserve the team's timeout tiebreak without retaining the player.
  self.DepartedHits[e.Side]+=e.Hits
 end
 if self.LastHitter==p then self.LastHitter=nil end
 if e then StylePlay.clear(p,e) end
 self.Members[p]=nil;self.Entries[p]=nil;self.Votes[p]=nil
 self.Manager.ByPlayer[p]=nil
 if e and e.Focus then pcall(p.RemoveReplicationFocus,p,e.Focus) end
 if self.Observers and self.Observers[p] then
  if self.ObserverFocus[p] then pcall(p.RemoveReplicationFocus,p,self.ObserverFocus[p]) end
  self.Observers[p]=nil;self.ObserverFocus[p]=nil
 end
 Data.setPractice(p,false)
 if not disconnected and p.Parent==Players then
  World.toLobby(p)
  self.Manager:sendLobby(p)
 end
end

function Round:dispose()
 if self.Disposed then return end
 self.Disposed=true
 self.Bots.clear()
 self.World.destroy()
 self.Manager.Slots[self.Slot]=nil
end

function Round:close(message,missing)
 if self.Closed then return end
 TimeStop.cancel(self)
 self.Closed=true
 local tickets=self.Ballot and self.Ballot.Tickets or self.PendingTickets
 self.PendingTickets=nil
 self.Phase="Closed"
 self.Manager.Matches[self.MatchId]=nil
 if self.Manager.FFAMatch==self then self.Manager.FFAMatch=nil end
 if self.Balloon then self.Balloon.Active=false end
 for p in pairs(self.Members) do
  local notice
  if p~=missing and message and p.Parent==Players then
   if tickets and tickets[p] and missing and available(p) then
    self.Manager.Queue.Tickets[p]=tickets[p]
    self.Manager.Ready[p]=true
    notice="Player left. Back in queue."
   else
    notice=message
   end
  end
  self:detach(p,p==missing and self.Manager.Removing[p])
  if notice then self.Manager:sendClient(p,"Toast",{Text=notice,Color="blue"}) end
 end
 self.Ballot=nil
 -- Loading may still own the slot until a yielding mesh or avatar build ends.
 if not self.Loading then self:dispose() end
end

-- A free-for-all has no fixed seats. Losing a voter or a loading player
-- only cancels the match if there are fewer than two competitors left.
function Round:dropBeforeServe(p,disconnected)
 if not self.FFA then self:close("A player left before the serve.",p);return end
 if self.Ballot then
  local voters=self.Ballot.Players
  local index=table.find(voters,p)
  if index then table.remove(voters,index) end
 end
 self:detach(p,disconnected)
 local first=next(self.Members)
 if not first or not next(self.Members,first) then
  self:close("FFA needs at least two players.")
 elseif not self.Loading then
  self:broadcast()
 end
end

function Round:leave(p,disconnected)
 local e=self.Entries[p]
 if not self.Members[p] then return end
 if self.Observers and self.Observers[p] then self:detach(p,disconnected);return end
 if self.Phase=="Voting" or (self.Phase=="Preparation" and not self.LastRound) then
  if disconnected then self:dropBeforeServe(p,true) end
  return
 end
 if self.Phase=="Preparation" and disconnected then
  if not self.Training and not self.Practice then Data.forfeit(p) end
  self:detach(p,true)
  if not next(self.Members) then self:close();return end
  local a,b=Series.sides(self.Entries)
  if self.PadMode and (not a or not b) then self:settle() else self:broadcast() end
  return
 end
 if not e or (self.Phase~="Results" and (self.Phase~="Playing" or e.Alive and not disconnected)) then return end
 if self.Phase=="Playing" then
  if disconnected then
   e.Forfeited=true
   if not self.Training and not self.Practice then Data.forfeit(p) end
   if e.Alive then self:eliminate(p,"Left the match") end
  elseif not e.Settled then
   -- Settle a voluntary exit once. A later team win cannot follow the
   -- player into another match or modify their new streak.
   e.Settled=true
   if not self.Training and not self.Practice then
    StylePlay.finish(self,p,e,false)
    Data.reward(p,Series.stats(e,self.Longest),false)
   end
  end
 end
 self:detach(p,disconnected)
 if not next(self.Members) then self:close()
 elseif self.Phase=="Playing" or self.Phase=="Preparation" then self:broadcast() end
end

function Round:spectate(p)
 local e=self.Entries[p]
 if self.Phase~="Playing" or not e or e.Alive or e.Spectating then return end
 e.Spectating=true
 self:broadcast()
end

function Round:living()
 local list={};for p,e in pairs(self.Entries) do if p.Parent and e.Alive and root(p) then table.insert(list,p) end end
 table.sort(list,function(a,b) return a.UserId<b.UserId end);return list
end
function Round:serve(player,reason)
 if self.Phase~="Playing" or not player or not root(player) then return end
 TimeStop.cancel(self)
 self.LastHitter=nil;self.StyleRally=nil
 self.Receiver=player;self.ChallengeStart=now();self.SplitVisual=nil
 local r=root(player)
 local p=r.Position+Rules.forward(r.CFrame.LookVector)*4+Vector3.new(0,4,0)
 self.Balloon:serve(p)
 self.Balloon.Skin=player:GetAttribute("DDSkin") or "Classic"
 if reason then self.Remote:FireAllClients("Toast",{Text=reason,Color="blue"}) end
 self:broadcast()
end
function Round:eliminate(player,reason)
 if self.Phase~="Playing" then return end
 local e=self.Entries[player];if not e or not e.Alive then return end
 TimeStop.remove(self,player)
 StylePlay.clear(player,e)
 e.Alive=false;e.ChargeStart=nil;e.ChargePassive=nil;e.ReachUntil=0;e.Placement=#self:living()+1
 if player.Character then player.Character:SetAttribute("DDReachUntil",0)end
 self.Remote:FireAllClients("Effect",{Kind="Elimination",Position=root(player) and root(player).Position or Vector3.zero,UserId=player.UserId})
 self:sendClient(player,"Eliminated",{Reason=reason,Placement=e.Placement})
 e.EliminationReason=reason
 if Bots.isBot(player) then self.Bots.eliminated(player)
 elseif not e.Forfeited then self:holdSpectator(player) end
 local living=self:living()
 if self.PadMode then
  local over,winner=PadMatches.outcome(self.Entries,living,false)
  if over then self:finish(winner);return end
  -- A teammate leaving mid-rally must not reset a valid incoming shot.
  if self.Receiver~=player and self.Receiver and self.Entries[self.Receiver] and self.Entries[self.Receiver].Alive then
   self:broadcast();return
  end
  self.Rally=0
  for _,other in ipairs(living)do
   if self.Entries[other].Side~=e.Side then self:serve(other,player.DisplayName.." is out.");return end
  end
 end
 if self.Practice or #living<=1 then self:finish(living[1])
 elseif self.FFA and self.Receiver~=player and self.Entries[self.Receiver] and self.Entries[self.Receiver].Alive then
  self:broadcast()
 else self.Rally=0;self:serve(living[1],player.DisplayName.." dropped!  "..#living.." remain.") end
end
-- Only a server-accepted hit can claim the next drop. An untouched
-- serve has a scorer only in solo practice or with one opposing survivor.
function Round:scorer()
 local hitter=self.LastHitter
 local target=self.Entries[self.Receiver]
 local e=hitter and self.Entries[hitter]
 if e and e.Alive and not e.Forfeited then return hitter end
 if self.Practice then return self.Receiver end
 local only
 for _,p in self:living() do
  if p~=self.Receiver and (not self.PadMode or self.Entries[p].Side~=target.Side) then
   if only then return nil end
   only=p
  end
 end
 return only
end
function Round:floor(position,outOfBounds)
 if self.Balloon and self.Balloon.Position then
  local landing={Kind="BalloonLanding",Position=typeof(position)=="Vector3" and position or self.Balloon.Position,
   MatchId=self.MatchId,RoundId=self.RoundId,Power=.5}
  local e=self.Entries[self.Receiver]
  if self.Phase=="Playing" and e and e.Alive and not outOfBounds and typeof(position)=="RaycastResult" then
   local floor=position.Instance
   local ceiling=self.World.Collision:FindFirstChild("Ceiling")
   local point=position.Position
   -- A bleacher tread can be narrower than one stud. Frame the effect
   -- against the court bounds while keeping the exact point of contact.
   if math.min(floor.Size.X,floor.Size.Z)<10 then
    floor=self.World.Collision:FindFirstChild("Floor") or floor
   end
   local radius=math.max(5,math.min(floor.Size.X,floor.Size.Z)*.52)
   local clearance=ceiling and ceiling.Position.Y-ceiling.Size.Y*.5-point.Y or radius
   local scorer=self:scorer()
   StylePlay.drop(self,scorer)
   local effect=Catalog.score(scorer and scorer:GetAttribute("DDScoreEffect"))
   landing.Score={Point=point,Center=floor.Position,Size=floor.Size,MatchId=self.MatchId,
    Index=effect.Order,ScorerId=scorer and scorer.UserId,Radius=radius,Height=math.clamp(clearance*.97,5,radius)}
  end
  self.Remote:FireAllClients("Effect",landing)
 end
 if self.Phase~="Playing" then return end
 local receiver=self.Receiver
 if not receiver or not self.Entries[receiver] or not self.Entries[receiver].Alive then
  self:serve(self:living()[1]);return
 end
 self:eliminate(receiver,outOfBounds and "The balloon left play."or"The balloon touched the floor.")
end
function Round:selectTarget(player,position,direction)
 local opponents={}
 for _,p in ipairs(self:living()) do
  if p~=player and (not self.PadMode or self.Entries[p].Side~=self.Entries[player].Side) then
   table.insert(opponents,{id=p.UserId,position=root(p).Position})
  end
 end
 local id=Rules.pickTarget(position,direction,opponents,player.UserId)
 for _,p in ipairs(self:living()) do if p.UserId==id then return p end end
 return player
end
function Round:beginCharge(player)
 if self.TimeStop then return end
 local e=self.Entries[player]
 if self.Phase~="Playing" or not e or not e.Alive or self.Receiver~=player or e.ChargeStart or now()<(e.HitUntil or 0) or Traversal.Active[player] then return end
 local profile=self.Data.Profiles[player];local equipped=profile and profile.Data.Equipped
 e.ChargePassive=equipped=="Overcharge"and profile.Data.Owned and profile.Data.Owned.Overcharge==true and equipped or nil
 e.ChargeStart=now();self.Remote:FireAllClients("Pose",{UserId=player.UserId,Action="Charge",At=now()})
end
function Round:splitState(stamp)
 if self.TimeStop then stamp=self.TimeStop.Packet.Started end
 if self.SplitVisual and stamp>=self.SplitVisual.Until then self.SplitVisual=nil end
 return self.SplitVisual
end
function Round:release(player,direction,flight,viewTime,viewSerial)
 if self.TimeStop then return end
 local e=self.Entries[player]
 if not e or not e.ChargeStart then return end
 local started,passive=e.ChargeStart,e.ChargePassive;e.ChargeStart=nil;e.ChargePassive=nil
 self.Remote:FireAllClients("Pose",{UserId=player.UserId,Action="ChargeEnd",At=now()})
 if self.Phase~="Playing" or not e.Alive or self.Receiver~=player or not Rules.validDirection(direction) then return end
 if flight~=self.Balloon.Flight or now()<(e.HitUntil or 0) then return end
 local power=Rules.power((now()-started)*StylePlay.scale(e,"Charge"),passive)
 local roundId=self.RoundId;e.HitUntil=now()+C.HitCooldown
 self:sendClient(player,"HitCooldown",{Until=e.HitUntil,MatchId=self.MatchId,RoundId=self.RoundId,Court=self.Player and self.RoundId or nil})
 local directionUnit=Rules.cameraShotDirection(direction)
 local releaseRoot=root(player);if not releaseRoot then return end
 local releaseFrom=releaseRoot.Position+Vector3.new(0,1.8,0)
 local releaseDelta=self.Balloon.Position-releaseFrom
 local range=C.HitRange*StylePlay.scale(e,"Reach");local buff=e.Buff
 range+=Rules.reachBonus(e.ReachStarted,e.ReachUntil,now())
 local releaseHit=workspace:Raycast(releaseFrom,releaseDelta,self.Balloon.Params)
 local releaseInRange=releaseDelta.Magnitude<=range and (not releaseHit or releaseHit.Distance>=releaseDelta.Magnitude-.6)
 local seen=self.HitHistory and self.HitHistory:positionAt(viewTime,now(),flight,viewSerial)
 local seenDelta=seen and seen-releaseFrom
 local seenHit=seenDelta and workspace:Raycast(releaseFrom,seenDelta,self.Balloon.Params)
 local seenInRange=seenDelta and seenDelta.Magnitude<=range and (not seenHit or seenHit.Distance>=seenDelta.Magnitude-.6)
 local collisionSerial=self.Balloon.CollisionSerial
 -- The local owner already turns to aim. A server CFrame write here rewinds a
 -- moving avatar to an older position when the round trip finishes.
 if Bots.isBot(player) and not Traversal.Active[player] then
  releaseRoot.CFrame=CFrame.lookAt(releaseRoot.Position,releaseRoot.Position+Rules.forward(directionUnit))
 end
 self.Remote:FireAllClients("Pose",{UserId=player.UserId,Action="Hit",Power=power,At=now()})
 local function contact()
  e.ContactPending=nil
  if self.TimeStop or self.RoundId~=roundId or self.Phase~="Playing" or self.Receiver~=player or not e.Alive or flight~=self.Balloon.Flight or not self.Balloon.Active then return end
  local r=root(player);if not r then return end
  local stamp=now()
  local from=r.Position+Vector3.new(0,1.8,0);local delta=self.Balloon.Position-from
  local obstruction=workspace:Raycast(from,delta,self.Balloon.Params)
  -- Rewind only the reach check. The balloon continues from its current position.
  -- History, flight, collision serial, age and both sightlines remain server-owned.
  local travelBudget=C.SpeedCap*(C.ContactDelay+.06)
  local currentBuffer=releaseInRange and delta.Magnitude<=range+travelBudget
  local historyBuffer=seenInRange and (self.Balloon.Position-seen).Magnitude<=C.SpeedCap*(stamp-viewTime+.06)
  local buffered=collisionSerial==self.Balloon.CollisionSerial and (currentBuffer or historyBuffer)
  if (delta.Magnitude>range and not buffered) or (obstruction and obstruction.Distance<delta.Magnitude-.6) then
   self:sendClient(player,"Toast",{Text="MISSED · Get closer to the balloon",Color="red"});return
  end
  local speed=math.min(C.SpeedCap,Rules.speed(power,self.Rally,stamp-(self.StartedAt or stamp))*StylePlay.scale(e,"Power"))
  if buff and buff.Until>stamp and buff.Id=="SuperHit" then speed=math.min(C.SpeedCap,speed*1.18) end
  local position=self.Balloon.Position
  local target=self:selectTarget(player,position,directionUnit)
  local torso=player.Character:FindFirstChild("UpperTorso") or player.Character:FindFirstChild("Torso")
  local chestY=torso and torso.Position.Y or r.Position.Y+1
  -- Aim still selects the next receiver. Only the first contact goes straight up.
  local velocity=self.Balloon.Serving and Vector3.yAxis*speed or Rules.hitVelocity(directionUnit,speed,position.Y,chestY)
  local saving=false
  if self.Balloon.Velocity.Y<0 and not self.Practice and not self.Training then
   local ground=workspace:Raycast(position,-Vector3.yAxis*(C.BalloonRadius+2),self.Balloon.Params)
   saving=ground and ground.Instance:GetAttribute("DropFloor")
  end
  StylePlay.hit(self,player,e,position,velocity,power,saving)
  self.Balloon:launch(position,velocity)
  self.Balloon.Skin=player:GetAttribute("DDSkin") or "Classic"
  self.LastHitter=player
  local ability=Ability.applyShot(e,self.Balloon,stamp)
  if ability=="BalloonSplit"then
   local forward=Rules.forward(velocity)
   -- Immutable launch sample. Repeating it in snapshots lets late clients
   -- reconstruct the decoys without creating extra authoritative balloons.
   local params=self.Balloon.Params
   self.SplitVisual={
    Id=tostring(self.RoundId)..":"..tostring(self.Balloon.Flight),Started=stamp,Until=stamp+C.SplitDuration,
    Right=Vector3.new(-forward.Z,0,forward.X),Origin=position,Velocity=velocity,
    Collision=params.FilterDescendantsInstances[1],QueryOnly=not params.RespectCanCollide,
    FloorY=self.Balloon.BoundsOrigin.Y,
   }
  end
  if ability then self:sendClient(player,"AbilityState",{Id=ability,Until=0})end
  self.Receiver=target;self.ChallengeStart=stamp
  e.Hits+=1;self.Rally+=1;self.Longest=math.max(self.Longest,self.Rally)
  local perfect=delta.Magnitude<6 and power>.8
  if perfect then e.Perfect+=1 end
  self.Remote:FireAllClients("Effect",{Kind="Hit",Skin=self.Balloon.Skin,Position=position,Direction=velocity.Unit,Power=math.min(1,power),ChargePower=power,At=stamp,Perfect=perfect,UserId=player.UserId,Ability=ability})
  self:broadcast()
 end
 e.ContactPending=true
 task.delay(C.ContactDelay,contact)
end
function Round:dash(player,direction,quick)
 if self.TimeStop then return end
 local e=self.Entries[player];local r=root(player)
 local charge=StylePlay.cancel(self,player,e)
 if self.Phase~="Playing" or not e or not e.Alive or not r or not Rules.validDirection(direction) or Traversal.Active[player] then return end
 if quick then charge=0 end
 local stamp=now();if not quick and stamp<(e.DashUntil or 0) then return end
 local flat=Vector3.new(direction.X,0,direction.Z);if flat.Magnitude<.1 then return end
 local speed=C.DashSpeed+(quick and 16 or 0)
 local start=r.Position
 if not Traversal.dash(self,player,r,flat.Unit,speed,charge) then return end
 local duration=C.DashCooldown+Styles.VoltCooldown*charge
 e.MoveGrace=math.max(e.MoveGrace or 0,stamp+.7);e.DashUntil=stamp+duration;e.DashDuration=duration
 StylePlay.dashed(self,player,e,start,flat.Unit,charge)
 if not quick then self.Remote:FireAllClients("Effect",{Kind="Dash",Position=r.Position,Direction=flat.Unit,UserId=player.UserId}) end
 self:sendClient(player,"DashCooldown",{Until=e.DashUntil,Duration=duration})
 return true
end

function Round:place(player,e)
 local r,hum=root(player),humanoid(player)
 if not r or not hum or hum.Health<=0 then return end
 local pos=e.Spawn
 player.Character:SetAttribute("DDReachUntil",0)
 player.Character:PivotTo(CFrame.lookAt(pos,self.Origin+Vector3.new(.01,pos.Y,0)))
 r.AssemblyLinearVelocity=Vector3.zero;r.AssemblyAngularVelocity=Vector3.zero;r.Anchored=true
 StylePlay.begin(player,e)
 hum.JumpPower=C.JumpPower;hum.UseJumpPower=true
 e.LastPosition=pos;e.LastMoveAt=now();e.MoveGrace=now()+6;e.StartingCharacter=player.Character
end

function Round:nextRound(number)
 self.Phase="Preparation";self.EndsAt=now()+C.Preparation
 self.RoundNumber=number;self.RoundId=newRoundId()
 self.Rally=0;self.Receiver=nil;self.LastHitter=nil;self.SplitVisual=nil
 self.Accumulator=0;self.MoveClock=0;self.SendClock=0
 self.DepartedHits={A=0,B=0}
 self.HitHistory=HitHistory.new()
 self.Balloon.Active=false;self.Balloon.Effects={}
 -- Keep the arena, physics flight sequence and seat assignments. Every
 -- player who stayed (including spectators) gets a fresh round entry.
 for p,e in pairs(self.Entries) do
  if e.Forfeited then continue end
  if e.Focus then pcall(p.RemoveReplicationFocus,p,e.Focus) end
  if e.ChargeStart then self.Remote:FireAllClients("Pose",{UserId=p.UserId,Action="ChargeEnd",At=now()}) end
  e.Alive=false
  Traversal.remove(p)
  if Bots.isBot(p) then Bots.reset(self,p) end
  StylePlay.clear(p,e)
  local fresh=Series.reset(e)
  self.Entries[p]=fresh
  self:place(p,fresh)
 end
 self:broadcast()
end

function Round:finish(winner)
 if self.Phase~="Playing" then return end
 TimeStop.cancel(self)
 if self.PadMode and not winner then
  local _,leader=PadMatches.outcome(self.Entries,self:living(),true,self.DepartedHits)
  winner=leader
 end
 local number=Series.point(self,winner)
 StylePlay.round(self)
 -- Snapshot the finished roster and per-round stats before resetting
 -- entries or moving eliminated players back onto the court.
 self.LastRound.Entries=roster(self.Entries,true)
 if number and not self.FFA then
  self:nextRound(number)
  return
 end
 self:settle()
end

-- Result and opening bulletins go only to people outside this and other
-- matches. They are independent of the recipient's own round identifiers.
local function bulletin(match,finish)
 if match.Practice or match.Training or not match.Manager.Remote then return end
 local mode=match.FFA and "Free for all" or match.PadMode and (match.PadMode.."v"..match.PadMode) or "Match"
 local message={Mode=mode,Map=match.World.MapName,Finish=finish}
 for _,player in Players:GetPlayers() do
  if not match.Manager.ByPlayer[player] and not player:GetAttribute("DDTraining") then
   match.Manager:sendClient(player,"ArenaNews",message)
  end
 end
end

function Round:settle()
 if self.Phase=="Results" or self.Closed then return end
 local winner=Series.winner(self)
 local winningSide=self.PadMode and winner and self.Entries[winner].Side
 self.MatchWinnerSide=winningSide
 local title=winner and winner.DisplayName or (self.Practice and "Rally complete" or "Draw")
 if self.PadMode then
  local a,b=Series.sides(self.Entries)
  self.Forfeit=not a or not b
  if not winner then title="Draw" elseif self.PadMode>1 then title="Team "..padTeam[winningSide].." wins!" end
 end
 self.Phase="Results";self.EndsAt=now()+C.ResultsDuration;self.Balloon.Active=false;self.SplitVisual=nil;self.Bots.stop()
 bulletin(self,if not winner then "Draw" elseif (self.PadMode or 0)>1 then title else title.." wins!" )
 -- The audience returns to the lobby without any match or quest credit.
 if self.FFA then
  for p in pairs(self.Observers) do
   self:detach(p,false)
   self.Manager:sendClient(p,"Toast",{Text=winner and (title.." won the FFA!") or "FFA complete",Color="gold"})
  end
 end
 local placements={}
 for p,e in pairs(self.Entries) do
  StylePlay.clear(p,e)
  e.ReachUntil=0;e.ChargeStart=nil;e.ChargePassive=nil
  if p.Character then p.Character:SetAttribute("DDReachUntil",0)end
  if p.Parent and not e.Forfeited and not e.Settled then
   e.Settled=true
   local won=(p==winner or (winningSide~=nil and e.Side==winningSide)) and not self.Practice
   local coins,xp=0,0
   local stats=Series.stats(e,self.Longest)
   stats.Draw=winner==nil
   if not Bots.isBot(p) then
    if not self.Practice and not self.Training then
     StylePlay.finish(self,p,e,won)
     coins,xp=Data.reward(p,stats,won)
    end
    Data.setPractice(p,false)
   end
   local place=self.PadMode and ((won or not winner) and 1 or 2) or Series.rank(self.Entries,e)
   if self.FFA then place=won and 1 or e.Placement or place end
   table.insert(placements,{Id=p.UserId,Name=p.DisplayName,Placement=place,Hits=stats.Hits,Side=e.Side,Wins=e.Wins})
   self:sendClient(p,"Results",{FFA=self.FFA,Winner=title,WinnerId=winner and winner.UserId or 0,Side=e.Side,
    LastRound=self.LastRound,MatchWinnerSide=winningSide,Forfeit=self.Forfeit,PadMode=self.PadMode or 0,
    RoundId=self.RoundId,RoundNumber=self.RoundNumber,TotalRounds=self.TotalRounds,RoundWinner=self.RoundWinner,ScoreA=self.ScoreA,ScoreB=self.ScoreB,
    Won=won,Practice=self.Practice,Training=self.Training==true,Hits=stats.Hits,Perfect=stats.Perfect,Rally=self.Longest,Coins=coins or 0,XP=xp or 0,MatchId=self.MatchId})
  end
 end
 self.Remote:FireAllClients("Placements",placements)
 if winner then
  self.Remote:FireAllClients("Pose",{UserId=winner.UserId,Action="Victory",At=now()})
  local e=self.Entries[winner]
  self.Remote:FireAllClients("Effect",{Kind="Victory",Position=e.Alive and root(winner) and root(winner).Position or e.Spawn,UserId=winner.UserId})
 end
 self:broadcast()
end

function Round:advanceBallot(stamp)
 local group=self.Ballot
 local complete=true
 for i=#group.Players,1,-1 do
  local p=group.Players[i]
  if not available(p) then
   self:dropBeforeServe(p,p.Parent~=Players)
   if self.Closed then return end
  elseif not self.Votes[p] then complete=false end
 end
 if not self.SelectedMap then
  if not complete and stamp<self.EndsAt then return end
  self.SelectedMap=MapSelection.choose(self.MapChoices,self.Votes,group.Eligible)
  self.EndsAt=stamp+C.MapRevealDuration
  self:broadcast()
 elseif stamp>=self.EndsAt then
  self.Phase="Preparation"
  self.PendingTickets=group.Tickets
  self.Ballot=nil;self.Votes={}
  self.Loading=true
  task.spawn(function()
   local ok,err=xpcall(self.start,debug.traceback,self,group,self.SelectedMap)
   self.Loading=false
   if not ok then
    warn("Arena "..self.MatchId.." could not start: "..tostring(err))
    self:close("Could not load this court. Please queue again.")
   end
   if self.Closed then self:dispose() end
  end)
 end
end

function Round:start(group,selected)
 local participants=table.clone(group.Players)
 local match=group.Mode>0 and group or nil
 local arena=self.World
 self.Phase="Preparation"
 if not arena.loadMap(selected) or self.Closed then
  if not self.Closed then self:close("Arena unavailable.") end
  return
 end
 local bots=(self.FFA or match) and {} or self.Bots.create(self,participants)
 if self.Closed then return end
 for i=#participants,1,-1 do
  local p=participants[i]
  if not self.Members[p] or not available(p) then
   if self.Members[p] then self:dropBeforeServe(p,p.Parent~=Players) end
   if self.Closed then return end
   table.remove(participants,i)
  end
 end
 local teamSpawns=match and assert(arena.teamSpawns(match.Mode),"Missing team spawn positions")
 local seats={A=0,B=0}
 for _,bot in ipairs(bots) do participants[#participants+1]=bot end
 self.Training=#bots>0;self.Practice=#participants==1
 for _,player in ipairs(participants)do
  if not Bots.isBot(player)then Data.setPractice(player,self.Practice or self.Training)end
 end
 self.Balloon=Physics.new(arena.Collision,function(...) self:floor(...) end,function(hit,pos,velocity,enhanced)
  self.Remote:FireAllClients("Effect",{Kind="Bounce",Position=pos,Normal=hit.Normal,Contact=hit.Position,Enhanced=enhanced,Power=math.min(1,velocity.Magnitude/60)})
 end)
 -- Use the same boundary margin for avatars and the balloon on enlarged maps.
 self.BoundsScale=arena.BoundsScale or 1
 self.Balloon.BoundsX=85*self.BoundsScale
 self.Balloon.BoundsZ=70*self.BoundsScale
 for i,player in ipairs(participants) do
  local side=match and match.Sides[player]
  local pos
  if teamSpawns then
   seats[side]+=1
   pos=teamSpawns[side][seats[side]]
  else
   pos=arena.spawnPosition(i,#participants)
  end
  local e={Alive=true,Hits=0,Perfect=0,Training=self.Training,Side=side,Spawn=pos,Wins=0}
  self.Entries[player]=e
  self:place(player,e)
 end

 self.EndsAt=now()+C.Preparation
 self:broadcast()
end

function Round:startPlay()
 if self.Phase~="Preparation" or self.Closed then return end
 for p in pairs(self.Members) do
  local e=self.Entries[p]
  if e and (self.LastRound or self.FFA) then
   -- A death on the last drop can finish respawning during the countdown.
   if not available(p) and now()<self.EndsAt+6 then return end
   if e.StartingCharacter~=p.Character then self:place(p,e) end
  end
  if not e or not available(p) or p.Character~=e.StartingCharacter then
   self:dropBeforeServe(p,p.Parent~=Players)
   if self.Closed then return end
  end
 end
 self.PendingTickets=nil
 for p,e in pairs(self.Entries) do
  e.StartingCharacter=nil
  if root(p) then
   root(p).Anchored=false
   if Bots.isBot(p) then root(p):SetNetworkOwner(nil) end
  end
 end
 local living=self:living()
 if #living==0 then self:close();return end
 self.Phase="Playing";self.StartedAt=now()
 if self.RoundNumber==1 then bulletin(self) end
 self.EndsAt=self.StartedAt+(self.Practice and 90 or self.Manager.Balance.Values.RoundDuration)
 local first=self.Training and self.Bots.Actors[1] or living[Random.new():NextInteger(1,#living)]
 if self.PadMode then
  for p,entry in pairs(self.Entries) do
   local color=padTeam[entry.Side]
   self:sendClient(p,"Toast",{Text=self.PadMode.."v"..self.PadMode.."   ·   Team "..color,Color=color:lower()})
  end
  self:serve(first)
  return
 end
 self:serve(first,self.FFA and "FREE FOR ALL  ·  Last player standing wins!" or self.Training and "BOT PRACTICE · Three opponents · No progression rewards" or self.Practice and "SOLO PRACTICE · Keep it up!" or "GO! Keep the balloon alive.")
end

function Round:step(dt,stamp)
 if self.Closed or self.Loading then return end
 if self.Phase=="Voting" then self:advanceBallot(stamp);return end
 if self.Phase=="Preparation" then
  if stamp>=self.EndsAt then self:startPlay() end
  return
 end
 if self.Phase=="Results" then
  if stamp>=self.EndsAt then self:close() end
  return
 end
 if self.Phase~="Playing" or not self.Balloon then return end
 local paused=TimeStop.update(self,stamp)
 if not paused then
  self.Accumulator=math.min(self.Accumulator+dt,.15)
  while self.Accumulator>=C.FixedStep and self.Phase=="Playing" do
   self.Accumulator-=C.FixedStep
   self.Balloon:step(C.FixedStep)
  end
 end
 if self.Phase~="Playing" then return end
 if not paused and self.World.MapName=="Living Room" then
  for p,e in pairs(self.Entries) do
   local r,h=root(p),humanoid(p)
   if e.Alive and r and h and not Traversal.Active[p] then
    local plan=Loft.launch(self,p,e,r,h,stamp)
    if plan and Traversal.bounce(self,p,plan) then e.LaunchUntil=stamp+1.4 end
   end
  end
 end
 if not paused then self.Bots.update(self,dt) end
 if self.Phase~="Playing" then return end
 self.HitHistory:record(stamp,self.Balloon)
 self.SendClock+=dt;self.MoveClock+=dt
 if self.SendClock>=1/C.SnapshotRate then
  self.SendClock%=1/C.SnapshotRate
  local b=self.Balloon
  self.Snapshot:FireAllClients({MatchId=self.MatchId,RoundId=self.RoundId,Time=stamp-self.Accumulator,
   FrozenUntil=self.TimeStop and self.TimeStop.Packet.Until,
   Position=b.Position,Velocity=b:visualVelocity(),Flight=b.Flight,Epoch=tostring(self.MatchId)..":"..tostring(b.ResetSerial or 0),
   CollisionSerial=b.CollisionSerial,Motion="Playing",Active=b.Active,Serving=b.Active and b.Serving,Skin=b.Skin or "Classic",
   Receiver=self.Receiver and self.Receiver.UserId or 0,Split=self:splitState(stamp)})
 end
 if self.MoveClock>=.2 then
  self.MoveClock=0
  for p,e in pairs(self.Entries) do
   local r,h=root(p),humanoid(p)
   if e.Alive and r and h then
    if h.FloorMaterial~=Enum.Material.Air then e.DoubleUsed=false end
    local elapsed=stamp-(e.LastMoveAt or stamp)
    if stamp>(e.MoveGrace or 0) and (r.Position-e.LastPosition).Magnitude>math.max(22,elapsed*100) then
     r.CFrame=CFrame.new(e.LastPosition);e.ChargeStart=nil
    end
    e.LastPosition=r.Position;e.LastMoveAt=stamp
    local offset=r.Position-self.Origin
    if offset.Y< -8 or math.abs(offset.X)>80*(self.BoundsScale or 1) or math.abs(offset.Z)>65*(self.BoundsScale or 1) then
     self:eliminate(p,"Left the arena")
     if self.Phase~="Playing" then break end
    end
   end
  end
 end
 -- FFA continues until a single survivor remains. Only the lobby has a timer.
 if not self.TimeStop and not self.FFA and stamp>=self.EndsAt and self.Phase=="Playing" then self:finish(nil) end
end
return Round
