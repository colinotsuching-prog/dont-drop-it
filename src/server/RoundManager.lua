-- Own the lobby, queues and the unique player -> match mapping. The lobby
-- never borrows a match's phase, roster, clock, physics or practice flags.
local Players=game:GetService("Players")
local RunService=game:GetService("RunService")
local PhysicsService=game:GetService("PhysicsService")
local C=require(game.ReplicatedStorage.DontDrop.Config)
local Ability=require(script.Parent.AbilityService)
local World=require(script.Parent.World)
local Data=require(script.Parent.DataService)
local Balance=require(script.Parent.Balance)
local AvatarHeight=require(script.Parent.AvatarHeight)
local Traversal=require(script.Parent.TraversalService)
local MapPreviews=require(script.Parent.MapPreviews)
local Bots=require(script.Parent.BotService)
local Court=require(script.Parent.TrainingCourt)
local PadMatches=require(script.Parent.PadMatches)
local MatchQueue=require(script.Parent.MatchQueue)
local FreeForAllPad=require(script.Parent.FreeForAllPad)

local Match=require(script.Parent.MatchSession)
local Round=setmetatable({
 Phase="Lobby",RoundId=0,SelectionId=0,Ready={},Queue=MatchQueue.new(),Entries={},Packets={},
 Matches={},ByPlayer={},Slots={},Removing=setmetatable({},{__mode="k"}),Data=Data,Balance=Balance,
},{__index=Match})
local function now() return workspace:GetServerTimeNow() end
local function root(player) return player.Character and player.Character:FindFirstChild("HumanoidRootPart") end
local function humanoid(player) return player.Character and player.Character:FindFirstChildOfClass("Humanoid") end
function Round:sendClient(player,kind,payload)
 if Bots.isBot(player) or not player.Parent then return end
 self.Remote:FireClient(player,kind,payload)
end

local function available(player)
 local h=humanoid(player)
 return player.Parent and Data.isLoaded(player) and root(player) and h and h.Health>0
end

function Round:sendLobby(player,counts)
 if self.ByPlayer[player] or self.Removing[player] then return end
 local ticket=self.Queue.Tickets[player]
 local state={Phase="Lobby",InMatch=false,RoundId=0,Entries={},EndsAt=0,PadMode=0,
  Remaining=0,Receiver=0,ReceiverName="",Rally=0,ReadyCount=0,ArenaBusy=false,
  QueueCounts=counts or self.Queue:counts(),BotsEnabled=Bots.enabled()}
 for _,count in pairs(state.QueueCounts) do state.ReadyCount+=count end
 if ticket then state.QueueMode=ticket.Mode;state.QueueSince=ticket.Since end
 self:sendClient(player,"State",state)
end

function Round:broadcast()
 local counts=self.Queue:counts()
 for _,player in ipairs(Players:GetPlayers()) do
  self:sendLobby(player,counts)
 end
end

function Round:queuePlayer(player,mode)
 if not MatchQueue.valid(mode) then return end
 if self.ByPlayer[player] or self.Removing[player] then return end
 if mode>=0 then
  if not available(player) then
   self:sendClient(player,"Toast",{Text="Wait for your character and profile to load.",Color="blue"});return
  end
  if self.FFAPad and not self.FFAMatch and self.FFAPad:contains(player) then
   self:sendClient(player,"Toast",{Text="Step off the FFA pad to join another queue.",Color="blue"});return
  end
  if self.Pads and self.Pads:modeOf(player) then
   self:sendClient(player,"Toast",{Text="Step out of the team circle to find a match.",Color="blue"});return
  end
  Court.leave(player)
 end
 if self.Queue:set(player,mode,now()) then
  self.Ready[player]=mode>=0 or nil
  self:broadcast()
 end
end


-- Spectators receive this court's view and snapshots without an entry.
-- They cannot affect the ballot, the last-player count or the payout.
function Round:spectateFFA(player)
 local match=self.FFAMatch
 if not match or match.Phase~="Playing" or match.Closed or not self.FFAPad:canSpectate(player) then return end
 if self.ByPlayer[player] or self.Removing[player] or not available(player) or Traversal.Active[player] or Court.session(player) then return end
 if self.Queue.Tickets[player] or (self.Pads and self.Pads:modeOf(player)) then
  self:sendClient(player,"Toast",{Text="Leave your queue to spectate.",Color="blue"})
  return
 end
 match.Members[player]=true
 match.Observers[player]=true
 self.ByPlayer[player]=match
 match:holdSpectator(player)
 match:broadcast()
 if match.TimeStop then match:sendClient(player,"Effect",match.TimeStop.Packet) end
 return true
end

function Round:beginBallot(group)
 if group.FFA and (self.FFAMatch or #group.Players<2) then return end
 -- Claim the entire roster without yielding. Never hand a ticket/seat to
 -- a second court, including while the first court is still loading.
 for _,p in ipairs(group.Players) do
  if self.ByPlayer[p] or self.Removing[p] or not available(p) then return end
 end
 local slot=1
 while self.Slots[slot] do slot+=1 end
 self.SelectionId+=1
 local session=Match.new(self,self.SelectionId,slot,group)
 self.Matches[session.MatchId]=session;self.Slots[slot]=session
 if group.FFA then self.FFAMatch=session end
 for _,p in ipairs(group.Players) do
  self.ByPlayer[p]=session
  self.Queue:set(p,-1);self.Ready[p]=nil
  Court.leave(p)
 end
 session:broadcast()
 return session
end

function Round:scanQueues(stamp)
 local function eligible(p)
  return not self.ByPlayer[p] and not self.Removing[p] and available(p)
   and not Traversal.Active[p] and not Court.session(p)
 end
 if self.FFAPad then
  local group=self.FFAPad:scan(Players:GetPlayers(),stamp,function(p)
   return not self.Queue.Tickets[p] and eligible(p) and not (self.Pads and self.Pads:modeOf(p))
  end,self.FFAMatch)
  if group then self:beginBallot(group)end
 end
 if self.Pads then
  local players=Players:GetPlayers()
  local function padEligible(p)return not self.Queue.Tickets[p] and eligible(p)end
  -- Taking one deck leaves the other decks' seats and countdowns intact.
  for _=1,#self.Pads.Stations do
   local key=self.Pads:scan(players,stamp,padEligible,false)
   if not key then break end
   local group=self.Pads:take(key)
   if not group or not self:beginBallot(group) then break end
  end
 end
 while true do
  local group=self.Queue:next(eligible)
  if not group or not self:beginBallot(group) then break end
 end
end

local StylePlay=require(script.Parent.StylePlay)
local styles={LuckySpinStyle=true,SpinStyle=true,EquipStyle=true,ClaimHardQuest=true,ClaimMilestone=true}
local gameplay={Awaken=true,DashBegin=true,DashCancel=true,Hit=true,ChargeBegin=true,ChargeCancel=true,Ability=true,Dash=true,Traverse=true}
function Round:handle(player,action,payload)
 if type(action)~="string" or (self.Removing and self.Removing[player]) then return end
 local t=now();local bucket=self.Packets[player] or {At=t,Tokens=20};self.Packets[player]=bucket
 bucket.Tokens=math.min(20,bucket.Tokens+(t-bucket.At)*12);bucket.At=t
 if bucket.Tokens<1 then return end;bucket.Tokens-=1
 if (action=="Roll" or action=="LuckyRoll") and payload~=nil and type(payload)~="table" then return end
 payload=type(payload)=="table" and payload or {}
 if action=="RedeemLuckyCode" or action=="ClaimLuckyQuest" then
  if self.ByPlayer[player] or Court.session(player) or payload.Court~=nil then return end
  if action=="RedeemLuckyCode" then
   if t<(bucket.NextCode or 0) then return end
   bucket.NextCode=t+1
  end
  local ok,line=Data.spinReward(player,action,payload)
  self:sendClient(player,"SpinMessage",{Text=line,Success=ok,Action=action})
  return
 end
 if styles[action] then
  if self.ByPlayer[player] or Court.session(player) or payload.Court~=nil then return end
  if action=="SpinStyle" or action=="LuckySpinStyle" then
   if t<(bucket.NextStyle or 0) then return end
   bucket.NextStyle=t+1
  end
  local result=Data.styleAction(player,action,payload.Id)
  if result then self:sendClient(player,"StyleResult",result) end
  return
 end
 if Court.handle(player,action,payload)then return end
 local match=self.ByPlayer[player]
 if match and match.Observers and match.Observers[player] and action~="LeaveMatch" and action~="Sync" then return end
 if action=="Vote" then
  -- The isolated Studio ballot tests also feed this handler.
  local ballot=match or (self.Ballot and self)
  if ballot and (payload.MatchId==nil or payload.MatchId==ballot.MatchId) then
   ballot:vote(player,payload.Map,payload.SelectionId)
  end
 elseif action=="Spectate" or action=="LeaveMatch" then
  if not match or payload.MatchId~=match.MatchId or (payload.RoundId~=nil and payload.RoundId~=match.RoundId) then return end
  if action=="Spectate" then match:spectate(player) else match:leave(player,false) end
 elseif action=="Sync" then
  Data.push(player)
  if match then match:broadcast() else self:sendLobby(player) end
 elseif action=="Queue" then
  self:queuePlayer(player,payload.Mode)
 elseif action=="Ready" and payload.Value==false then
  self:queuePlayer(player,-1)
 elseif action=="TryAbility" then
  if match or t<(bucket.TrialAt or 0) then return end
  bucket.TrialAt=t+1
  if not Court.tryAbility(player,payload.Id) then
   self:sendClient(player,"Toast",{Text="Leave the queue before entering practice.",Color="blue"})
  end
 elseif gameplay[action] then
  if not match then
   if action=="Traverse" and payload.MatchId==nil then Traversal.activate(self,player,payload.Kind,false,payload.Direction,payload.Takeoff,payload.PressedAt) end
   return
  end
  if payload.MatchId~=match.MatchId or match.Phase~="Playing" or (payload.RoundId~=nil and payload.RoundId~=match.RoundId) then return end
  local entry=match.Entries[player]
  if not entry or not entry.Alive then return end
  if match.TimeStop then return end
  if action=="Traverse" then Traversal.activate(match,player,payload.Kind,false,payload.Direction,payload.Takeoff,payload.PressedAt)
  elseif action=="ChargeBegin" then match:beginCharge(player)
  elseif action=="ChargeCancel" then
   entry.ChargeStart=nil;entry.ChargePassive=nil
   match.Remote:FireAllClients("Pose",{UserId=player.UserId,Action="ChargeEnd",At=t})
  elseif action=="Hit" then match:release(player,payload.Direction,payload.Flight,payload.ViewTime,payload.CollisionSerial)
  elseif action=="Awaken" then
   if payload.RoundId==match.RoundId then StylePlay.awaken(match,player) end
  elseif action=="DashBegin" then StylePlay.hold(match,player,t)
  elseif action=="DashCancel" then StylePlay.cancel(match,player,entry)
  elseif action=="Dash" then match:dash(player,payload.Direction)
  elseif action=="Ability" then Ability.activate(match,player,payload.Direction) end
 elseif action=="Roll" or action=="LuckyRoll" then
  if not match and payload.MatchId==nil and t>(bucket.RollAt or 0) then
   bucket.RollAt=t+1;local result,reason=Data.roll(player,action=="LuckyRoll",payload.Slot)
   if result then self:sendClient(player,"Roll",result) else self:sendClient(player,"Toast",{Text=reason or "Check your coins and wait for your profile to load.",Color="gold"}) end
  end
 elseif action=="Equip" then if not match and payload.MatchId==nil then Data.equip(player,payload.Id,payload.Slot) end
 elseif action=="Buy" then Data.buy(player,payload.Id)
 elseif action=="BuyCosmetic" then Data.purchase(player,payload.Id)
 elseif action=="BuyScoreEffect" then Data.purchaseScoreEffect(player,payload.Id)
 elseif action=="EquipSkin" then Data.equipSkin(player,payload.Id)
 elseif action=="EquipScoreEffect" then Data.equipScoreEffect(player,payload.Id)
 elseif action=="FavoriteStart" and not match then
  local request=Data.beginFavorite(player)
  if request then self:sendClient(player,"FavoritePrompt",{Request=request}) end
 elseif action=="FavoriteResult" then
  local coins=Data.finishFavorite(player,payload.Request,not match and payload.Success)
  if coins then
   self:sendClient(player,"Toast",{Text="Favorite bonus  +"..coins.." coins",Color="green"})
  elseif payload.Success==true then
   self:sendClient(player,"Toast",{Text="Check your favorite bonus in the lobby.",Color="blue"})
  end
 elseif action=="Claim" and not match then
  local coins,xp,lucky=Data.claim(player,payload.Id,payload.Level,payload.Day)
  if coins then
   local text="+"..coins.." coins"..(xp>0 and " and +"..xp.." XP" or "")
   if lucky and lucky>0 then text..="  ·  +"..lucky.." of each Lucky Spin" end
   self:sendClient(player,"Toast",{Text=text,Color="green"})
  end
 elseif action=="Setting" then Data.setting(player,payload.Key,payload.Value)
 end
end

-- Automated Studio runs can pick a specific arena and skip the vote. This
-- is never dispatched from a player action.
function Round:studioStart(players,name)
 assert(RunService:IsStudio())
 local group={Players=players,Sides={},Mode=0}
 local session=assert(self:beginBallot(group))
 session.SelectedMap=name or session.MapChoices[1]
 session.EndsAt=now()
 repeat task.wait(.1) until session.Closed or session.Phase=="Playing" or session.Phase=="Results"
 return session
end

function Round:init(remote,snapshot)
 self.Remote=remote;self.Snapshot=snapshot
 Data.init(remote);Balance.init();World.init()
 Court.init(self,snapshot,World.Lobby.TrainingCollision)
 game.ReplicatedStorage.DontDrop:SetAttribute("Phase","Lobby")
 task.spawn(MapPreviews.ensureChoices,C.MapNames)
 local pads=World.Lobby:FindFirstChild("MatchPads")
 if pads then self.Pads=PadMatches.new(pads) end
 self.FFAPad=FreeForAllPad.new(World.Lobby,World.LobbyOrigin)
 self.FFAPad.Prompt.Triggered:Connect(function(player)self:spectateFFA(player)end)
 if RunService:IsStudio() then
  local debugHook=Instance.new("BindableFunction");debugHook.Name="DontDropStudioQA";debugHook.Parent=game.ServerStorage
  debugHook.OnInvoke=function(command,payload)
   local player=Players:GetPlayers()[1]
   local match=self.ByPlayer[player]
   if command=="CourtSnapshot" then
    local session=player and Court.session(player)
    local e=session and session.Entries[player]
    local profile=player and Data.Profiles[player]
    local stats=profile and profile.Data
    return {Session=session and session.RoundId,Equipped=session and session.Loadout.Equipped,
     Hits=e and e.Hits,Cooldown=e and e.AbilityUntil,Serial=session and session.Balloon.ResetSerial,
     Flight=session and session.Balloon.Flight,Position=session and session.Balloon.Position,
     Active=session and session.Balloon.Active,Profile=stats and {Equipped=stats.Equipped,Coins=stats.Coins,Wins=stats.Wins,
     Streak=stats.WinStreak,Playtime=stats.PlaytimeSeconds,XP=stats.XP}}

   elseif command=="Start" then
    if not match then task.spawn(self.studioStart,self,{player}) end;return true
   elseif command=="Lobby" then
    if match then match:close() else self:queuePlayer(player,-1);World.toLobby(player);self:sendLobby(player) end
    return true
   elseif not match then return {Phase="Lobby",BotCount=0}
   elseif command=="Snapshot" then
    local e=match.Entries[player]
    local ball=match.Balloon
    return {Phase=match.Phase,Training=match.Training==true,BotCount=#match.Bots.Actors,MapChoices=match.MapChoices,
     SelectionId=match.SelectionId,MatchId=match.MatchId,Map=match.World.MapName,Rally=match.Rally,
     RoundNumber=match.RoundNumber,TotalRounds=match.TotalRounds,RoundId=match.RoundId,
     ScoreA=match.ScoreA,ScoreB=match.ScoreB,RoundWinner=match.RoundWinner,
     LastRound=match.LastRound,MatchWinnerSide=match.MatchWinnerSide,Forfeit=match.Forfeit,
     Receiver=match.Receiver and match.Receiver.UserId,Flight=ball and ball.Flight,Position=ball and ball.Position,
     Velocity=ball and ball.Velocity,Active=ball and ball.Active,Hits=e and e.Hits,ChargeStart=e and e.ChargeStart,
     Coins=Data.Profiles[player] and Data.Profiles[player].Data.Coins,Eliminated=e and not e.Alive,Spectating=e and e.Spectating}
   elseif command=="Serve" then match:serve(player);return true
   elseif command=="SetBalloon" then match.Balloon:launch(payload.Position,payload.Velocity);return true
   elseif command=="Ability" then
    if not Data.studioAbility(player,payload) then return false end
    match.Entries[player].AbilityUntil=0;return true
   elseif command=="Floor" then match:floor(nil,payload==true);return true end
  end
 end
 pcall(function() PhysicsService:RegisterCollisionGroup("DontDropPlayers") end)
 PhysicsService:CollisionGroupSetCollidable("DontDropPlayers","DontDropPlayers",false)
 local function character(player,c)
  local hum=c:WaitForChild("Humanoid");c:WaitForChild("HumanoidRootPart")
  if c~=player.Character then return end
  for _,p in ipairs(c:GetDescendants()) do if p:IsA("BasePart") then p.CollisionGroup="DontDropPlayers" end end
  c.DescendantAdded:Connect(function(p) if p:IsA("BasePart") then p.CollisionGroup="DontDropPlayers" end end)
  hum.UseJumpPower=true;hum.JumpPower=0;hum.JumpHeight=0;hum.AutoJumpEnabled=false;hum:SetStateEnabled(Enum.HumanoidStateType.Jumping,false);hum.WalkSpeed=C.WalkSpeed;World.toLobby(player)
  AvatarHeight.queue(player,c)
  local session=self.ByPlayer[player]
  if session and session.Phase=="Playing" then
   local e=session.Entries[player]
   if e and e.Alive then session:eliminate(player,"Character reset") else session:holdSpectator(player) end
  elseif session and session.Phase=="Preparation" and session.LastRound and session.Entries[player] then
   session:place(player,session.Entries[player])
  end
  hum.Died:Connect(function()
   local match=self.ByPlayer[player]
   if match and match.Phase=="Playing" and player.Character==c then match:eliminate(player,"Out of bounds") end
  end)
 end
 local function joined(player)
  player.AutoJumpEnabled=false
  player.RespawnLocation=World.Spawn
  player.CharacterAppearanceLoaded:Connect(function(c) AvatarHeight.queue(player,c) end)
  player.CharacterAdded:Connect(function(c) character(player,c) end)
  if player.Character then task.spawn(character,player,player.Character) end
  task.spawn(Data.load,player)
 end
 Players.PlayerAdded:Connect(joined);for _,p in ipairs(Players:GetPlayers()) do joined(p) end

 Players.PlayerRemoving:Connect(function(p)
  self.Removing[p]=true
  Court.leave(p,true)
  if self.Pads then self.Pads:release(p) end
  self.Queue:set(p,-1);self.Ready[p]=nil;self.Packets[p]=nil
  local match=self.ByPlayer[p]
  if match then match:leave(p,true) end
  Traversal.remove(p)
  Data.release(p)
 end)
 remote.OnServerEvent:Connect(function(...) self:handle(...) end)
 RunService.Heartbeat:Connect(function(dt)
  local stamp=now()
  for _,session in pairs(self.Matches) do
   local ok,err=xpcall(session.step,debug.traceback,session,dt,stamp)
   if not ok then
    warn("Match "..session.MatchId.." stopped: "..tostring(err))
    session:close("This court closed. Please queue again.")
   end
  end
 end)
 task.spawn(function()
  local nextUpdate,nextBalance=0,now()+30
  while true do
   local stamp=now()
   self:scanQueues(stamp)
   if stamp>=nextUpdate then self:broadcast();nextUpdate=stamp+.5 end
   if stamp>=nextBalance then task.spawn(Balance.refresh);nextBalance=stamp+30 end
   task.wait(.125)
  end
 end)
end
return Round
