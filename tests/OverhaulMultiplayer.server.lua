-- Temporary Script in ServerScriptService. Pair with the corresponding LocalScript
-- in StarterPlayerScripts and run StudioTestService with 3 clients, VFXTest=true.
if not game:GetService("RunService"):IsStudio() or game.PlaceId~=0 then return end
local test=game:GetService("StudioTestService")
local ok,args=pcall(test.GetTestArgs,test)
if not ok or type(args)~="table" or args.VFXTest~=true then return end

local players=game:GetService("Players")
local channel=Instance.new("RemoteEvent")
channel.Name="OverhaulMultiplayerQA"
local ready,reports={},{}
local stages,clients={},{}
local finished=false
local function finish(err)
 if finished then return end
 finished=true
 channel:Destroy()
 test:EndTest({passed=err==nil,error=err,stages=stages,clients=clients})
end
task.delay(150,function() finish("Multiplayer test timed out") end)
channel.OnServerEvent:Connect(function(player,command,payload)
 if command=="Ready" then ready[player]=true
 elseif command=="Report" then reports[player]=payload
 elseif command=="Error" then finish(player.Name.." "..tostring(payload)) end
end)
channel.Parent=game.ReplicatedStorage

local success,err=xpcall(function()
 local server=game.ServerScriptService.DontDropServer
 local round=require(server.RoundManager)
 local data=require(server.DataService)
 local shared=game.ReplicatedStorage.DontDrop
 local caps=require(shared.VFXConfig).Quality.High
 local function await(label,timeout,condition)
  local deadline=os.clock()+timeout
  repeat
   if condition() then return end
   task.wait(.08)
  until os.clock()>deadline or finished
  error(label.." timed out in "..tostring(round.Phase))
 end
 await("Three players with VFX runtime",90,function()
  local list=players:GetPlayers()
  if #list~=3 or not shared:GetAttribute("DDServerReady") then return false end
  for _,p in list do
   if not ready[p] or not data.isLoaded(p) or not p.Character or not p.Character:GetAttribute("DDStandardAvatar")
    or not p.Character:FindFirstChild("HumanoidRootPart") then return false end
  end
  return true
 end)
 assert(not data.NeedsStore and not data.Store,"Refusing to change saved player profiles")
 local group=players:GetPlayers()
 table.sort(group,function(a,b)return a.UserId<b.UserId end)
 local abilities={"SuperHit","LongArms","QuickDash"}
 for i,p in group do
  local profile=data.Profiles[p].Data
  profile.Owned[abilities[i]]=true
  data.equip(p,abilities[i])
  assert(profile.Equipped==abilities[i],"Equip failed for "..p.Name)
 end
 round=round:studioStart(group,"Gym")
 assert(round.Phase=="Playing" and #round:living()==3 and not round.Training and not round.Practice,"Not a real 3-player match")
 table.insert(stages,"Three connected players started a shared match")
 -- Keep all three within range of the same effects. Give Quick Dash a real
 -- horizontal target regardless of which player received the opening serve.
 for i,p in group do
  local pos=Vector3.new((i-2)*7,3.5,7)
  p.Character:PivotTo(CFrame.lookAt(pos,Vector3.new(0,pos.Y,0)))
  p.Character.HumanoidRootPart.AssemblyLinearVelocity=Vector3.zero
 end
 round.Balloon:launch(Vector3.new(0,11,-7),Vector3.new(0,7,0))
 task.wait(.28)
 -- No yields between accepted activations, no synthetic effect packets.
 local stamp=workspace:GetServerTimeNow()
 for i,p in group do
  round.Manager:handle(p,"Ability",{MatchId=round.MatchId,Direction=-Vector3.zAxis})
  local entry=round.Entries[p]
  local untilTime=entry.AbilityUntil
  assert(untilTime and untilTime>stamp,abilities[i].." rejected")
  round.Manager:handle(p,"Ability",{MatchId=round.MatchId,Direction=-Vector3.zAxis})
  assert(entry.AbilityUntil==untilTime,abilities[i].." bypassed cooldown")
 end
 assert(round.Entries[group[1]].Buff.Id=="SuperHit","Super Hit buff missing")
 assert(group[2].Character:GetAttribute("DDReachUntil")>stamp,"No arm extension")
 assert(round.Entries[group[3]].DashUntil>stamp,"No movement cooldown")
 table.insert(stages,"Simultaneous Super Hit, Long Arms and Quick Dash activated with cooldowns")
 await("Per-client effects reports",25,function()
  for _,p in group do if not reports[p] then return false end end
  return true
 end)
 for i,p in group do
  local result=reports[p]
  clients[i]=result
  for n,key in abilities do
   assert(result.Seen[key]==group[n].UserId and result.Counts[key]==1,p.Name.." missed or duplicated "..key)
  end
  assert(result.Emitted>0 and result.Peak.Active>0 and result.Peak.Jobs>0,p.Name.." had no active effects")
  assert(result.Peak.Active<=caps.Anchors and result.Peak.Meshes<=caps.Meshes and result.Peak.Lights<=caps.Lights,p.Name.." exceeded VFX limits")
 end
 table.insert(stages,"Each client saw all three actors once and stayed within its VFX limits")
end,debug.traceback)
finish(not success and err or nil)
