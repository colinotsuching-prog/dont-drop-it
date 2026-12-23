-- Separate one-client Studio test: {DontDropBotQA=true}. The three-human suite stays bot-free.
local RunService = game:GetService("RunService")
if not RunService:IsStudio() then return end
local TestService = game:GetService("StudioTestService")
local ok, args = pcall(function() return TestService:GetTestArgs() end)
if not ok or type(args) ~= "table" or not args.DontDropBotQA then return end
local Players = game:GetService("Players")
local results, finished = {}, false
local function check(name, condition, detail)
 results[#results + 1] = {name = name, passed = condition, detail = detail}
 if not condition then error("Bot QA failed: " .. name .. " " .. tostring(detail)) end
end
local function finish(message)
 if finished then return end;finished = true
 TestService:EndTest({passed = message == nil, error = message, checks = results})
end
task.delay(180, function() finish("Bot QA timed out") end)
local success, err = xpcall(function()
 local deadline = os.clock() + 75
 while os.clock() < deadline and (#Players:GetPlayers() ~= 1 or not game.ServerStorage:FindFirstChild("DontDropStudioQA")) do task.wait(.2) end
 check("Bot test has exactly one human client", #Players:GetPlayers() == 1)
 local player = Players:GetPlayers()[1]
 local Round = require(script.Parent.RoundManager)
 local Data = require(script.Parent.DataService)
 local Bots = require(script.Parent.BotService)
 local Height = require(script.Parent.AvatarHeight)
 while os.clock() < deadline and (not Data.Profiles[player] or not player.Character or not player.Character:GetAttribute("DDStandardAvatar")) do task.wait(.2) end
 check("Human profile and standard avatar are ready", Data.Profiles[player] ~= nil and player.Character ~= nil and player.Character:GetAttribute("DDStandardAvatar") == true)
 check("Test bots are enabled in Studio", Bots.enabled())
 check("One human requests test opponents", Bots.shouldFill({player}))
 check("Human multiplayer does not request bots", not Bots.shouldFill({player, player, player}))
 local profile = Data.Profiles[player].Data
 local saved = {Coins = profile.Coins, XP = profile.XP, Wins = profile.Wins, Matches = profile.Matches, Hits = profile.Hits}
 local testMap=args.DontDropBotMap or "Classroom"
 Round=Round:studioStart({player},testMap)
 Bots=Round.Bots
 check("Solo test creates three server opponents", #Bots.Actors == 3)
 check("Training uses four-player elimination rules", Round.Training == true and not Round.Practice and #Round:living() == 4)
 local origins, ids = {}, {}
 for _, bot in ipairs(Bots.Actors) do
  local character, hum = bot.Character, bot.Character:FindFirstChildOfClass("Humanoid")
  local root = character.HumanoidRootPart
  origins[bot] = root.Position
  check("Bot has a unique reserved ID " .. bot.DisplayName, bot.UserId < -1000 and not ids[bot.UserId] and character:GetAttribute("DDBotId") == bot.UserId)
  ids[bot.UserId] = true
  check("Bot uses a medium R15 body " .. bot.DisplayName, hum.RigType == Enum.HumanoidRigType.R15 and math.abs((Height.measure(character) or 0) - 5.6) < .03)
  check("Server owns bot physics " .. bot.DisplayName, root:GetNetworkOwner() == nil)
  check("Bot has no profile or normal jump " .. bot.DisplayName, Data.Profiles[bot] == nil and hum.JumpPower == 0 and not hum:GetStateEnabled(Enum.HumanoidStateType.Jumping))
 end
 -- The first serve goes to a bot, so no scripted human hit is needed to prove its AI.
 local hitDeadline, actualHits, actualMotion = os.clock() + 15, 0, false
 local distances={}
 while os.clock() < hitDeadline and (actualHits == 0 or not actualMotion) and Round.Phase == "Playing" do
  task.wait(.1);actualHits = 0
  for _, bot in ipairs(Bots.Actors) do
   local entry = Round.Entries[bot]
   actualHits += entry and entry.Hits or 0
   local root = bot.Character and bot.Character:FindFirstChild("HumanoidRootPart")
   if root then local delta=root.Position-origins[bot];distances[bot]=math.max(distances[bot]or 0,Vector3.new(delta.X,0,delta.Z).Magnitude)end
  end
  actualMotion=true
  for _,bot in Bots.Actors do if (distances[bot]or 0)<4 or bot.Brain.Moves==0 then actualMotion=false end end
 end
 for _,bot in Bots.Actors do check(testMap.." bot physically travels: "..bot.DisplayName,(distances[bot]or 0)>=4 and bot.Brain.Moves>0,distances[bot])end
 check("Every bot physically moves through the arena", actualMotion)
 check("Bot charges and lands a normal server-validated hit", actualHits > 0, actualHits)
 -- Hold the balloon while the human receives, so every bot must keep roaming
 -- rather than passing only because it moved once during the first serve.
 Round.Receiver=player;Round.Balloon.Active=false
 local travel,last={},{}
 for _,bot in Bots.Actors do travel[bot]=0;last[bot]=bot.Character.HumanoidRootPart.Position end
 local roamUntil=os.clock()+7
 while os.clock()<roamUntil do
  task.wait(.15)
  for _,bot in Bots.Actors do
   local position=bot.Character.HumanoidRootPart.Position;local delta=position-last[bot]
   travel[bot]+=Vector3.new(delta.X,0,delta.Z).Magnitude;last[bot]=position
  end
 end
 for _,bot in Bots.Actors do
  check(testMap.." bot keeps roaming: "..bot.DisplayName,travel[bot]>20 and (bot.Brain.RoamChoices or 0)>=2,{Distance=travel[bot],Goals=bot.Brain.RoamChoices,Reroutes=bot.Brain.Reroutes or 0})
 end
 local packet
 local realRemote = Round.Remote
 Round.Remote = {FireClient = function(_, _, kind, data) if kind == "State" then packet = data end end}
 Round:broadcast();Round.Remote = realRemote
 local botEntries = 0
 for _, entry in ipairs(packet.Entries) do if entry.IsBot and entry.Id < -1000 then botEntries += 1 end end
 check("State exposes training mode and bot identities", packet.Training == true and botEntries == 3)
 -- Even a forged direct reward call cannot turn this practice into saved progression.
 local coins, xp = Data.reward(player, {Training = true, Hits = 100, Perfect = 100, Rally = 100}, true)
 check("Training reward guard returns zero", coins == 0 and xp == 0)
 local first=Round.RoundId
 for n=1,3 do
  local bot=Bots.Actors[1]
  local oldModel=bot.Character
  Round:eliminate(bot,"Bot reset QA")
  -- Split the first two rounds so the deciding round is necessary.
  Round:finish(n==2 and Bots.Actors[2] or player)
  if n<3 then
   check("Bot replaced for round "..(n+1),Round.Phase=="Preparation" and Round.RoundId==first+n
    and bot.Character and bot.Character~=oldModel and bot.Character.Parent and #Round:living()==4)
   Round:startPlay()
  end
 end
 check("Training round reaches results", Round.Phase == "Results")
 for name, value in pairs(saved) do check("Training does not change saved " .. name, profile[name] == value) end
 Round.EndsAt = workspace:GetServerTimeNow() - 1
 local lobbyDeadline = os.clock() + 3
 while not Round.Closed and os.clock() < lobbyDeadline do task.wait(.1) end
 check("Training returns to lobby without automatically requeuing", Round.Closed and not Round.Manager.ByPlayer[player] and not Round.Manager.Ready[player])
 check("Finished training removes NPC models", #Bots.Actors == 0 and workspace:FindFirstChild("DontDropBots") == nil and Round.Closed)
end, debug.traceback)
finish(not success and err or nil)
