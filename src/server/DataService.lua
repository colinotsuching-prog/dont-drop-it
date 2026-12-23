local Players=game:GetService("Players")
local HttpService=game:GetService("HttpService")
local DataStoreService=game:GetService("DataStoreService")
local RunService=game:GetService("RunService")
local C=require(game.ReplicatedStorage.DontDrop.Config)
local Definitions=require(game.ReplicatedStorage.DontDrop.AbilityDefinitions)
local Rules=require(game.ReplicatedStorage.DontDrop.Rules)
local Keybinds=require(game.ReplicatedStorage.DontDrop.Keybinds)
local Progression=require(game.ReplicatedStorage.DontDrop.Progression)
local StyleConfig=require(game.ReplicatedStorage.DontDrop.StyleConfig)
local StyleAccess=require(script.Parent.StyleAccess)
local Catalog=require(game.ReplicatedStorage.DontDrop.CosmeticCatalog)
local Unlocks=require(game.ReplicatedStorage.DontDrop.AbilityUnlocks)
local Spins=require(script.Parent.SpinRewards)
local Owners=require(script.Parent.OwnerPrivileges)
local Balance=require(script.Parent.Balance)
local Index=require(script.Parent.LeaderboardIndex)
local Data={Profiles={},Store=nil,Closing=false,RetryDelays={.5,1,2},SaveTimeout=20}
local SESSION=game.JobId~="" and game.JobId or HttpService:GenerateGUID(false)
local function today() return os.date("!%Y-%m-%d") end
local function clone(value)return HttpService:JSONDecode(HttpService:JSONEncode(value))end
local function pauseRetry(attempt,deadline)
 local delay=Data.RetryDelays[attempt]
 if not delay or os.clock()+delay>=deadline then return false end
 task.wait(delay);return true
end
function Data.isLoaded(player)
 local p=Data.Profiles[player]
 return p~=nil and p.Loaded~=false and not p.LockLost and not p.Released and not p.Closing and not Data.Closing
end
local function defaults()
 local slots=table.create(Definitions.SlotCount,"")
 slots[1]="DoubleJump"
 return {Version=3,Coins=C.StartingCoins,XP=0,Wins=0,WinStreak=0,StreakRevision=0,PlaytimeSeconds=0,Hits=0,Perfect=0,Matches=0,BestRally=0,
  Style=StyleConfig.Default,Styles={[StyleConfig.Default]=true},StyleSlots={["1"]=StyleConfig.Default},StyleSlot=1,
  StyleMilestone=0,HardQuests={},HardClaimed={},
  Losses=0,Draws=0,BestStreak=0,Forfeits=0,LevelClaimed=1,FavoriteClaimed=false,
  Owned={DoubleJump=true},Equipped=slots[1],AbilitySlot=1,AbilitySlots=slots,Cosmetics={Classic=true},Skin="Classic",
  ScoreInventoryVersion=1,ScoreEffect=Catalog.DefaultScore,ScoreEffects={[Catalog.DefaultScore]=true},
  Day=today(),Daily={Hits=0,Matches=0,Wins=0},Claimed={},Settings={Keybinds=Keybinds.load(),ReducedMotion=false,LowEffects=false,Muted=false,ShiftLock=false,CameraFeedback=true,MusicVolume=.35,SoundVolume=.7,VFXQuality="High",VFXIntensity=1,ReducedFlashes=false}}
end
local function slotIndex(id)
 if type(id)=="string" and id:match("^%d$") then id=tonumber(id) end
 if type(id)=="number" and id>=1 and id<=StyleConfig.SlotCount and id%1==0 then return id end
end
local function abilitySlot(id)
 if type(id)=="number" and id>=1 and id<=Definitions.SlotCount and id%1==0 then return id end
end
local function loadAbilities(d,raw)
 -- A dense array survives both profile serialization and RemoteEvents even
 -- when the player keeps gaps between saved abilities.
 local slots=d.AbilitySlots
 slots[1]=d.Equipped
 if type(raw.AbilitySlots)~="table" then return end
 local seen={}
 for i=1,Definitions.SlotCount do
  local id=raw.AbilitySlots[i]
  if id=="TimeSlow" then id="TimeStop" end
  if type(id)=="string" and d.Owned[id] and not seen[id] then
   slots[i]=id
   seen[id]=true
  else
   slots[i]=""
  end
 end
 local active=abilitySlot(raw.AbilitySlot)
 if not active or slots[active]=="" then
  active=table.find(slots,d.Equipped) or table.find(slots,"") or 1
  if slots[active]=="" then slots[active]=d.Equipped end
 end
 d.AbilitySlot=active
 d.Equipped=slots[active]
end
local function assignAbility(d,id,slot)
 -- A repeat moves the ability to the requested slot. Swap any previous
 -- shortcut into the vacated slot. Ownership is never lost.
 local slots=d.AbilitySlots
 local from=table.find(slots,id)
 if from and from~=slot then slots[from]=slots[slot] end
 slots[slot]=id
 d.AbilitySlot=slot
 d.Equipped=id
 d.Passive=nil
end
-- Lifetime counters can exceed the small coordinate bounds in Rules.finite.
local function count(value,fallback)
 if type(value)~="number" or value~=value or math.abs(value)==math.huge then return fallback or 0 end
 return math.clamp(math.floor(value),0,2147483647)
end
local function sanitize(raw)
 local d=defaults()
 Spins.load(d,raw,count)
 if type(raw)~="table" then return d end
 for _,key in ipairs({"Coins","XP","Wins","WinStreak","StreakRevision","Hits","Perfect","Matches","BestRally","PlaytimeSeconds","Forfeits"}) do
  d[key]=count(raw[key],d[key])
 end
 d.WinStreak=math.min(d.WinStreak,d.Wins)
 d.BestStreak=math.clamp(count(raw.BestStreak),d.WinStreak,d.Wins)
 local nonWins=math.max(0,d.Matches-d.Wins)
 d.Draws=math.min(count(raw.Draws),nonWins)
 d.Losses=math.min(count(raw.Losses),nonWins-d.Draws)
 local level=Progression.level(d.XP)
 if type(raw.Styles)=="table" then
  for id in pairs(StyleConfig.ById) do
   if raw.Styles[id]==true then d.Styles[id]=true end
  end
 end
 -- Only the previously equipped style migrates into a usable slot. The
 -- discovery log still distinguishes a first spin from a returning style.
 if type(raw.StyleSlots)=="table" then
  for i=1,StyleConfig.SlotCount do
   local id=raw.StyleSlots[tostring(i)]
   if type(id)=="string" and StyleConfig.ById[id] then
    d.StyleSlots[tostring(i)]=id
    d.Styles[id]=true
   end
  end
  local slot=slotIndex(raw.StyleSlot)
  if slot and d.StyleSlots[tostring(slot)] then d.StyleSlot=slot end
 elseif type(raw.Style)=="string" and d.Styles[raw.Style] then
  d.StyleSlots["1"]=raw.Style
 end
 d.Style=d.StyleSlots[tostring(d.StyleSlot)]
 d.StyleMilestone=StyleConfig.milestone(math.min(level,count(raw.StyleMilestone)))
 for id,q in pairs(StyleConfig.QuestById) do
  local amount=type(raw.HardQuests)=="table" and count(raw.HardQuests[id]) or 0
  if type(raw.HardClaimed)=="table" and raw.HardClaimed[id]==true then
   d.HardClaimed[id]=true
   amount=q.Goal
  end
  d.HardQuests[id]=math.min(q.Goal,amount)
 end
 d.LevelClaimed=math.clamp(count(raw.LevelClaimed),1,level)
 d.FavoriteClaimed=raw.FavoriteClaimed==true or raw.GiftClaimed==true
 if type(raw.Owned)=="table" then for key,value in pairs(raw.Owned) do if value==true and Definitions.ById[key] then d.Owned[key]=true end end end
 -- Retain earned ownership and the active loadout when retiring Time Slow.
 if type(raw.Owned)=="table" and raw.Owned.TimeSlow==true then d.Owned.TimeStop=true end
 local equipped=raw.Equipped=="TimeSlow" and "TimeStop" or raw.Equipped
 if d.Owned[equipped] then d.Equipped=equipped end
 -- Older profiles allowed two slots. Preserve a chosen, owned passive as the
 -- single selection; version 3 never reads the removed Passive field.
 if (type(raw.Version)~="number"or raw.Version<3)and d.Owned[raw.Passive]and Definitions.ById[raw.Passive].Passive then d.Equipped=raw.Passive end
 loadAbilities(d,raw)
 -- The price lookup also includes retired aliases. Only canonical skin IDs
 -- belong in the inventory and the one-time score migration.
 if type(raw.Cosmetics)=="table" then
  for key,owned in pairs(raw.Cosmetics) do
   local item=owned==true and Catalog.resolve(key)
   if item then d.Cosmetics[item.Id]=true end
  end
 end
 local skin=Catalog.resolve(raw.Skin);if skin and d.Cosmetics[skin.Id] then d.Skin=skin.Id end
 -- Older profiles earned effects from balloons. Convert those entitlements
 -- once during load, before any new purchases can change the skin collection.
 local selected=raw.ScoreEffect
 if raw.ScoreInventoryVersion==nil then
  for id in pairs(d.Cosmetics) do
   for _,trail in ipairs(Catalog.LegacyTrailsBySkin[id]) do
    local effect=Catalog.FromTrail[trail]
    d.ScoreEffects[effect]=true
    if selected==nil and raw.Trail==trail then selected=effect end
   end
  end
 elseif raw.ScoreInventoryVersion==d.ScoreInventoryVersion and type(raw.ScoreEffects)=="table" then
  for id in pairs(Catalog.ScoreById) do
   if raw.ScoreEffects[id]==true then d.ScoreEffects[id]=true end
  end
 end
 if type(selected)=="string" and d.ScoreEffects[selected] then d.ScoreEffect=selected end
 if raw.Day==d.Day then
  for k in pairs(Progression.ById) do
   if type(raw.Daily)=="table" then d.Daily[k]=count(tonumber(raw.Daily[k])) end
   if type(raw.Claimed)=="table" then d.Claimed[k]=raw.Claimed[k]==true end
  end
 end
 if type(raw.Settings)=="table" then
  for k,default in pairs(d.Settings) do
   local value=raw.Settings[k]
   if type(default)=="number" and Rules.finite(value) then d.Settings[k]=math.clamp(value,0,1)
   elseif type(default)=="boolean" and type(value)=="boolean" then d.Settings[k]=value
   elseif k=="Keybinds" then d.Settings[k]=Keybinds.load(value)
   elseif k=="VFXQuality" and table.find({"Low","Medium","High"},value) then d.Settings[k]=value end
  end
 end
 return d
end
-- Keep fractional seconds in memory. Settle the preceding interval *before*
-- toggling either pause reason so crossing a boundary cannot award court time.
local function tickClock(player,p)
 if not p.LastTick then return end
 local now=os.clock()
 if not p.Practice and not p.OnCourt then
  local dt=math.max(0,now-p.LastTick)+(p.Partial or 0)
  local whole=math.floor(dt)
  p.Partial=dt-whole
  if whole>0 then
   p.Data.PlaytimeSeconds+=whole
   if player.Parent then player:SetAttribute("DDPlaytimeSeconds",p.Data.PlaytimeSeconds)end
  end
 end
 p.LastTick=now
end
local function startClock(player,p)
 p.LastTick=os.clock()
 if player.GetAttributeChangedSignal then
  p.OnCourt=player:GetAttribute("DDTraining")==true
  p.ClockConnection=player:GetAttributeChangedSignal("DDTraining"):Connect(function()
   tickClock(player,p)
   p.OnCourt=player:GetAttribute("DDTraining")==true
  end)
 end
end
local function closeClock(player,p)
 tickClock(player,p)
 p.LastTick=nil
 if p.ClockConnection then p.ClockConnection:Disconnect();p.ClockConnection=nil end
end
function Data.setPractice(player,active)
 local p=Data.Profiles[player]
 if not p or p.Practice==active then return end
 tickClock(player,p)
 p.Practice=active
end
function Data.endPractice()
 for player,p in pairs(Data.Profiles)do
  if p.Practice then Data.setPractice(player,false)end
 end
end
local function openStore()
 local ok,store=pcall(function()return DataStoreService:GetDataStore("DontDrop_Profiles_v1")end)
 if ok then Data.Store=store end
end
function Data.init(remote)
 Data.Remote=remote
 Spins.bind(Data)
 -- Studio sessions (even for a linked place) never read or replace live
 -- profiles. If a production store cannot open, fail closed and retry on join.
 Data.NeedsStore=game.GameId~=0 and not RunService:IsStudio()
 if Data.NeedsStore then openStore()end
 task.spawn(function()
  while task.wait(5) do
   if Data.Closing then break end
   for player,p in pairs(Data.Profiles)do
    if Data.isLoaded(player)then
     tickClock(player,p)
     if Data.daily(player) then Data.push(player) end
    end
   end
  end
 end)
 task.spawn(function()
  while task.wait(C.SaveInterval) do
   if Data.Closing then break end
   for player,p in pairs(Data.Profiles) do
    if p.Closing then task.spawn(Data.release,player)else task.spawn(Data.save,player,false)end
   end
  end
 end)
 game:BindToClose(Data.shutdown)
end
function Data.load(player)
 if Data.Closing or not player.Parent then return end
 if Data.Profiles[player]then return Data.Profiles[player]end
 local profile={Data=sanitize(nil),Writable=false,Loaded=false,Loading=true,SaveHealthy=true,Status="Loading saved progress",Saving=false,Session=SESSION..":"..HttpService:GenerateGUID(false)}
 Data.Profiles[player]=profile
 if Data.NeedsStore and not Data.Store then openStore()end
 if Data.NeedsStore and not Data.Store then
  profile.Status="Saved progress unavailable · Rejoin to retry"
 elseif Data.Store and player.UserId>0 then
  local deadline=os.clock()+Data.SaveTimeout
  for attempt=1,#Data.RetryDelays+1 do
   local ok,result=pcall(function()
    return Data.Store:UpdateAsync("u_"..player.UserId,function(raw)
     local lock=type(raw)=="table"and raw.Lock
     if type(lock)=="table"and lock.Session~=profile.Session and type(lock.Time)=="number"and os.time()-lock.Time<180 then return nil end
     local d=sanitize(raw);d.Lock={Session=profile.Session,Time=os.time()};return d
    end)
   end)
   if ok and result then profile.Data=sanitize(result);profile.Writable=true;profile.Loaded=true;profile.Status="Progress saved";break end
   if not pauseRetry(attempt,deadline)then break end
  end
  if not profile.Loaded then profile.Status="Saved progress unavailable · Rejoin to retry";warn("DON'T DROP profile unavailable for",player.UserId)end
 elseif not Data.Store then
  profile.Loaded=true;profile.Status="Local practice · session progress"
 else profile.Status="A Roblox account is required to save progress"
 end
 if profile.Loaded and Owners.isOwner(player) then
  Owners.grantStyles(player,profile.Data)
  for _,def in ipairs(Definitions.List) do profile.Data.Owned[def.Id]=true end
 end
 if profile.Loaded and player.Parent and typeof(player)=="Instance" then
  local d=profile.Data
  local level=Progression.level(d.XP)
  if StyleAccess.allowed(player,d.StyleSlot,level) then
   task.spawn(StyleAccess.load,player)
  else
   -- A returning paid slot must be verified before a match can snapshot
   -- this profile. Failure must never erase the slot or saved preference.
   profile.Loaded=false
   local ok,complete=pcall(StyleAccess.load,player)
   if not StyleAccess.allowed(player,d.StyleSlot,level) then
    if not ok or not complete then profile.PendingSlot=d.StyleSlot end
    d.StyleSlot=1
    d.Style=d.StyleSlots["1"]
   end
   profile.Loaded=true
  end
 end
 profile.Loading=false
 if not player.Parent then Data.release(player);return end
 if Data.isLoaded(player)then startClock(player,profile)end
 Data.push(player)
 return profile
end
function Data.push(player,extra)
 local p=Data.Profiles[player];if not p or not player.Parent then return end
 p.StyleDirty=nil
 p.Data.Passive=nil;p.Data.Version=3
 local equipped=Definitions.ById[p.Data.Equipped]
 local passive=equipped and equipped.Passive and p.Data.Owned[equipped.Id]==true and equipped.Id or ""
 player:SetAttribute("DDProfileLoaded",Data.isLoaded(player))
 player:SetAttribute("DDProfileError",not Data.isLoaded(player)and not p.Loading and not p.Closing and p.Status or nil)
 player:SetAttribute("DDWins",p.Data.Wins);player:SetAttribute("DDSkin",p.Data.Skin);player:SetAttribute("DDScoreEffect",p.Data.ScoreEffect or Catalog.DefaultScore);player:SetAttribute("DDPassive",passive)
 player:SetAttribute("DDWinStreak",p.Data.WinStreak)
 player:SetAttribute("DDStyle",p.Data.Style)
 player:SetAttribute("DDPlaytimeSeconds",p.Data.PlaytimeSeconds)
 local packet=clone(p.Data);packet.ClaimedSpinCodes=nil;packet.SaveStatus=p.Status;packet.ProfileLoaded=Data.isLoaded(player);packet.Extra=extra
 packet.Level=Progression.level(packet.XP)
 -- Historical profiles recorded only matches and wins. Never guess whether
 -- an old non-win was a loss or a draw.
 packet.Unclassified=math.max(0,packet.Matches-packet.Wins-(packet.Losses or 0)-(packet.Draws or 0))
 player:SetAttribute("DDLevel",packet.Level)
 packet.UnlimitedGold=Owners.isOwner(player);packet.RollCost=Balance.Values.RollCost
 packet.RarityWeights=table.clone(Balance.Values.RarityWeights)
 Data.Remote:FireClient(player,"Profile",packet)
end
function Data.save(player,release,deadline)
 local profile=Data.Profiles[player]
 if not profile then return true end
 deadline=deadline or os.clock()+Data.SaveTimeout
 if release then profile.Closing=true;closeClock(player,profile)end
 if profile.Loading or profile.Saving then
  if not release then return false end
  while (profile.Loading or profile.Saving)and os.clock()<deadline do task.wait(.05)end
  if profile.Loading or profile.Saving then return false end
 end
 if profile.Released then return true end
 if not profile.Writable then return not profile.LockLost end
 tickClock(player,profile)
 profile.Saving=true
 local writeId=HttpService:GenerateGUID(false);local success=false
 for attempt=1,#Data.RetryDelays+1 do
  local snapshot=clone(profile.Data);snapshot.Passive=nil;snapshot.Version=3;snapshot.LastWrite=writeId
  if profile.PendingSlot then
   snapshot.StyleSlot=profile.PendingSlot
   snapshot.Style=snapshot.StyleSlots[tostring(profile.PendingSlot)]
  end
  local ok,result=pcall(function()
   return Data.Store:UpdateAsync("u_"..player.UserId,function(raw)
    if type(raw)~="table"then return nil end
    -- A committed release whose response was lost can be retried safely.
    if raw.LastWrite==writeId and (not raw.Lock or raw.Lock.Session==profile.Session)then return raw end
    if not raw.Lock or raw.Lock.Session~=profile.Session then return nil end
    snapshot.Lock=not release and {Session=profile.Session,Time=os.time()} or nil;return snapshot
   end)
  end)
  if ok and result then
   success=true
   -- Publish only confirmed values. Ranking outages cannot block profile saves.
   if typeof(player)=="Instance" then task.defer(Index.submit,player,result)end
   break
  end
  if ok then profile.LockLost=true;profile.Writable=false;profile.Status="Profile opened elsewhere · Rejoin to reload";break end
  profile.SaveHealthy=false;profile.Status="Save delayed · retrying"
  if not pauseRetry(attempt,deadline)then break end
 end
 profile.Saving=false
 if success then
  profile.SaveHealthy=true;profile.Status="Progress saved"
  if release then profile.Released=true;profile.Writable=false end
 elseif not profile.LockLost then warn("DON'T DROP save will retry for",player.UserId)end
 if not profile.Closing then Data.push(player)end
 return success
end
function Data.release(player,deadline)
 local profile=Data.Profiles[player];if not profile then return true end
 profile.Closing=true
 local saved=Data.save(player,true,deadline)
 if saved or profile.LockLost then
  if Data.Profiles[player]==profile then Data.Profiles[player]=nil end
 end
 return saved
end
function Data.shutdown()
 Data.Closing=true;local remaining=0;local deadline=os.clock()+25
 for player in pairs(Data.Profiles)do
  remaining+=1;task.spawn(function()Data.release(player,deadline);remaining-=1 end)
 end
 while remaining>0 and os.clock()<deadline do task.wait(.05)end
end
function Data.canSpend(player)
 local p=Data.Profiles[player];return Data.isLoaded(player)and (not Data.Store or(p.Writable and p.SaveHealthy~=false))
end
-- Only server-confirmed match events call this. A rally is one continuous
-- streak. All other counters are cumulative and survive the daily reset.
function Data.styleProgress(player,id,amount)
 local q=StyleConfig.QuestById[id]
 local p=Data.Profiles[player]
 if not q or not Data.isLoaded(player) or p.Practice or p.OnCourt then return false end
 local d=p.Data
 local before=d.HardQuests[id] or 0
 amount=count(amount)
 local after=math.min(q.Goal,id=="Rally" and math.max(before,amount) or before+amount)
 if after==before or d.HardClaimed[id] then return false end
 d.HardQuests[id]=after
 -- Several challenges can advance on the same play. Share one update,
 -- including the usual match reward packet when the play ends a match.
 if not p.StyleDirty then
  p.StyleDirty=true
  task.defer(function()
   if p.StyleDirty and Data.Profiles[player]==p and Data.isLoaded(player) then Data.push(player) end
  end)
 end
 return true
end
-- Normal owner grants are used before the regular coin price.
local function pay(d,player,kind,cost,lucky)
 local key=(lucky and "Lucky" or "Normal")..kind.."Spins"
 if (d[key] or 0)>0 then d[key]-=1;return true end
 if lucky then return false,"No Lucky "..kind.." Spins left" end
 if Owners.isOwner(player) then return true end
 if d.Coins<cost then return false,"Not enough coins" end
 d.Coins-=cost
 return true
end
-- The caller checks lobby membership. Each debit, grant and claim marker
-- changes together before sending the player a fresh profile snapshot.
function Data.styleAction(player,action,id)
 local lucky=action=="LuckySpinStyle"
 if lucky then action="SpinStyle" end
 local p=Data.Profiles[player]
 local slot
 local function respond(status,selected,coins)
  return {Action=action,Lucky=lucky,Status=status,Id=selected,Coins=coins,Slot=slot}
 end
 if not Data.canSpend(player) then return respond("Progress unavailable") end
 if p.Practice or p.OnCourt then return respond("Return to the lobby first") end
 local d=p.Data
 local status,coins
 if action=="SpinStyle" or action=="EquipStyle" then
  slot=slotIndex(id)
  if not slot then return respond("Invalid slot") end
  if not StyleAccess.verify(player,slot,Progression.level(d.XP)) then return respond("Slot locked") end
  -- A paid pass check can yield. Revalidate the same lobby profile before the debit.
  if Data.Profiles[player]~=p or p.Data~=d or not Data.canSpend(player) then return respond("Progress unavailable") end
  if p.Practice or p.OnCourt then return respond("Return to the lobby first") end
  local key=tostring(slot)
  if action=="SpinStyle" then
   local paid,reason=pay(d,player,"Style",StyleConfig.SpinCost,lucky)
   if not paid then return respond(reason) end
   id=lucky and Spins.draw("Style") or StyleConfig.draw(Random.new())
   status=id==d.StyleSlots[key] and "Duplicate" or d.Styles[id] and "Rolled" or "Unlocked"
   d.Styles[id]=true
   d.StyleSlots[key]=id
  else
   id=d.StyleSlots[key]
   if not id then return respond("Spin to fill this slot") end
   status="Equipped"
  end
  p.PendingSlot=nil
  d.StyleSlot=slot
  d.Style=id
 elseif action=="ClaimHardQuest" then
  local q=type(id)=="string" and StyleConfig.QuestById[id]
  if not q then return respond("Unknown quest") end
  if d.HardClaimed[id] then return respond("Already claimed") end
  if (d.HardQuests[id] or 0)<q.Goal then return respond("Quest incomplete") end
  d.HardClaimed[id]=true
  status,coins="Claimed",q.Coins
 elseif action=="ClaimMilestone" then
  id,coins=StyleConfig.milestone(Progression.level(d.XP),d.StyleMilestone)
  if coins<=0 then return respond("No milestone to claim") end
  d.StyleMilestone=id
  status="Claimed"
 else
  return respond("Unknown style action")
 end
 if coins then d.Coins+=coins end
 Data.push(player)
 return respond(status,id,coins)
end
function Data.roll(player,lucky,slot)
 local p=Data.Profiles[player]
 if not Data.canSpend(player) or p.Practice or p.OnCourt then return nil,"Progress unavailable" end
 local d=p.Data
 if slot==nil then slot=d.AbilitySlot end
 if not abilitySlot(slot) then return nil,"Invalid ability slot" end
 local id
 if lucky then
  id=Spins.draw("Ability")
 else
  local odds=Unlocks.options(Definitions.List,C.Rarities,Balance.Values.RarityWeights)
  id=Unlocks.choose(Definitions.List,odds,Random.new():NextNumber())
 end
 if not Definitions.ById[id] then return nil,"No abilities available" end
 local paid,reason=pay(d,player,"Ability",Balance.Values.RollCost,lucky)
 if not paid then return nil,reason end
 local duplicate=d.Owned[id]==true
 d.Owned[id]=true
 assignAbility(d,id,slot)
 Data.push(player)
 return {Id=id,Slot=slot,Duplicate=duplicate,Refund=0,Lucky=lucky==true}
end
function Data.spinReward(player,action,payload)
 local p=Data.Profiles[player]
 if not Data.canSpend(player) or p.Practice or p.OnCourt then return false,"Progress unavailable" end
 local changed=Data.daily(player)
 local ok,message
 if action=="RedeemLuckyCode" then
  ok,message=Spins.redeem(p.Data,payload.Code)
 elseif action=="ClaimLuckyQuest" then
  ok,message=Spins.quest(p.Data,payload.Period,payload.Stamp)
 else return false,"Invalid request" end
 if changed or ok then Data.push(player) end
 return ok,message
end
function Data.equip(player,id,slot)
 local p=Data.Profiles[player]
 if not Data.isLoaded(player) or p.Practice or p.OnCourt then return false end
 local d=p.Data
 if slot==nil then slot=d.AbilitySlot end
 if not abilitySlot(slot) or type(id)~="string" or not Definitions.ById[id] or d.Owned[id]~=true then return false end
 assignAbility(d,id,slot)
 Data.push(player)
 return true
end
-- Studio's isolated match fixture bypasses the normal lobby check.
if RunService:IsStudio() then
 function Data.studioAbility(player,id)
  if not Data.isLoaded(player) or not Definitions.ById[id] then return false end
  local d=Data.Profiles[player].Data
  d.Owned[id]=true
  assignAbility(d,id,d.AbilitySlot)
  Data.push(player)
  return true
 end
end
function Data.daily(player)
 local p=Data.Profiles[player]
 local date=today()
 if not p then return false end
 local reset=Spins.refresh(p.Data)
 if p.Data.Day==date then return reset end
 p.Data.Day=date
 p.Data.Daily={Hits=0,Matches=0,Wins=0}
 p.Data.Claimed={}
 return true
end
local function recordOutcome(player,p,won)
 p.Data.WinStreak=won and (p.Data.WinStreak or 0)+1 or 0
 p.Data.BestStreak=math.max(p.Data.BestStreak or 0,p.Data.WinStreak)
 p.Data.StreakRevision=(p.Data.StreakRevision or 0)+1
 if player.Parent then player:SetAttribute("DDWinStreak",p.Data.WinStreak)end
end
function Data.forfeit(player)
 local p=Data.Profiles[player]
 if Data.isLoaded(player) and not p.Practice and not p.OnCourt then
  p.Data.Forfeits=(p.Data.Forfeits or 0)+1
  recordOutcome(player,p,false)
 end
end
function Data.reward(player,stats,won)
 if stats.Training or stats.Practice or (type(player)=="table" and player.IsBot) then return 0,0 end
 local profile=Data.Profiles[player]
 if profile and (profile.Practice or profile.OnCourt)then return 0,0 end
 local p=Data.Profiles[player];if not Data.isLoaded(player)then return end;Data.daily(player)
 local hits=count(stats.Hits);local perfect=math.min(count(stats.Perfect),hits)
 -- Cap XP per match, but keep the real totals for career statistics.
 local coins,xp=Rules.reward(math.min(hits,120),math.min(perfect,120),won)
 local d=p.Data;d.Coins+=coins;d.XP+=xp;d.Hits+=hits;d.Perfect+=perfect;d.Matches+=1;d.BestRally=math.max(d.BestRally,count(stats.Rally))
 d.Daily.Hits+=hits;d.Daily.Matches+=1
 if won then d.Wins+=1;d.Daily.Wins+=1;Spins.won(d)
 elseif stats.Draw then d.Draws=(d.Draws or 0)+1
 else d.Losses=(d.Losses or 0)+1 end
 if not stats.Draw then recordOutcome(player,p,won) end
 Data.push(player);return coins,xp
end
-- Roblox reports favorites on the player device only. This short-lived
-- request pairs the response with its owner and stops duplicate payouts.
-- It is not independent server proof of a player's vote or favorite.
function Data.beginFavorite(player)
 local p=Data.Profiles[player]
 if not Data.isLoaded(player) or p.Practice or p.OnCourt or p.Data.FavoriteClaimed then return end
 local now=os.clock()
 if now<(p.NextFavorite or 0) then return end
 p.NextFavorite=now+2
 p.FavoriteRequest=HttpService:GenerateGUID(false)
 p.FavoriteUntil=now+90
 return p.FavoriteRequest
end
function Data.finishFavorite(player,request,success)
 local p=Data.Profiles[player]
 if type(request)~="string" or not Data.isLoaded(player) or p.FavoriteRequest~=request then return end
 p.FavoriteRequest=nil
 if success~=true or os.clock()>p.FavoriteUntil or p.Data.FavoriteClaimed or p.Practice or p.OnCourt then return end
 p.Data.FavoriteClaimed=true
 p.Data.Coins+=Progression.FavoriteCoins
 Data.push(player)
 return Progression.FavoriteCoins
end

function Data.claim(player,key,expectedLevel,expectedDay)
 local p=Data.Profiles[player]
 if type(key)~="string" or not Data.isLoaded(player) or p.OnCourt or p.Practice then return end
 if Data.daily(player) then Data.push(player) end
 local d=p.Data
 local coins,xp,lucky=0,0,0
 -- Each marker and its grant change together, before the next yield. No
 -- reward amount or target level is ever taken from the client.
 if key=="Level" then
  local nextLevel=(d.LevelClaimed or 1)+1
  if expectedLevel~=nil and expectedLevel~=nextLevel then return end
  if nextLevel>Progression.level(d.XP) then return end
  d.LevelClaimed=nextLevel
  coins=Progression.reward(nextLevel)
  if nextLevel%5==0 then
   lucky=Progression.LuckyPerMilestone
   d.LuckyStyleSpins+=lucky
   d.LuckyAbilitySpins+=lucky
  end
 else
  local taskInfo=Progression.ById[key]
  if expectedDay~=nil and expectedDay~=d.Day then return end
  if not taskInfo or d.Claimed[key] or d.Daily[key]<taskInfo.Goal then return end
  d.Claimed[key]=true
  coins,xp=taskInfo.Coins,taskInfo.XP
 end
 d.Coins+=coins
 d.XP+=xp
 Data.push(player)
 return coins,xp,lucky
end
local function transaction(player,status,id,price)
 local result={Status=status,Id=id,Price=price or 0}
 Data.push(player,{Cosmetic=result});return result
end
local function purchase(player,item,collection)
 local p=Data.Profiles[player]
 if not p or not item then return {Status="Invalid"}end
 if not Data.canSpend(player)then return transaction(player,"Unavailable",item.Id)end
 local owned=p.Data[collection]
 if owned[item.Id]then return transaction(player,"Owned",item.Id)end
 local unlimited=Owners.isOwner(player)
 if not unlimited and p.Data.Coins<item.Price then return transaction(player,"Insufficient",item.Id,item.Price)end
 -- No yield between validation, debit and grant; repeated requests cannot charge twice.
 if not unlimited then p.Data.Coins-=item.Price end
 owned[item.Id]=true
 return transaction(player,"Purchased",item.Id,item.Price)
end
function Data.purchase(player,key)
 return purchase(player,Catalog.resolve(key),"Cosmetics")
end
function Data.purchaseScoreEffect(player,key)
 -- The presentation helper has a default for missing IDs. Purchases require an exact match.
 local item=type(key)=="string" and Catalog.ScoreById[key]
 return purchase(player,item,"ScoreEffects")
end
function Data.equipSkin(player,key)
 local p=Data.Profiles[player];local item=Catalog.resolve(key)
 if not Data.isLoaded(player)or not item or not p.Data.Cosmetics[item.Id] then return false end
 p.Data.Skin=item.Id;transaction(player,"Equipped",item.Id);return true
end
function Data.equipScoreEffect(player,key)
 if not Data.isLoaded(player) or type(key)~="string" or not Catalog.ScoreById[key] then return false end
 local d=Data.Profiles[player].Data
 if not d.ScoreEffects or not d.ScoreEffects[key] then return false end
 d.ScoreEffect=key
 Data.push(player)
 return true
end
function Data.buy(player,key)
 local result=Data.purchase(player,key)
 if result.Status=="Purchased"or result.Status=="Owned"then Data.equipSkin(player,key)end
 return result
end
-- Exposed pure migration for save/load QA; all persistence still uses UpdateAsync.
Data.sanitize=sanitize
function Data.setting(player,key,value)
 local p=Data.Profiles[player];if not Data.isLoaded(player)or type(key)~="string" then return end
 local current=p.Data.Settings[key]
 if key=="Keybinds" then
  local updated=Keybinds.change(current,value)
  if updated then p.Data.Settings.Keybinds=updated;Data.push(player) end
  return
 end
 if key=="VFXQuality"and type(value)=="string"and table.find({"Low","Medium","High"},value)then p.Data.Settings[key]=value;p.Data.Settings.LowEffects=false;Data.push(player);return end
 if type(current)=="number" and Rules.finite(value) then p.Data.Settings[key]=math.clamp(value,0,1);Data.push(player)
 elseif type(current)=="boolean" and type(value)=="boolean" then p.Data.Settings[key]=value;Data.push(player) end
end
return Data
