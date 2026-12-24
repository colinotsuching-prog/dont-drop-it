-- Loads the lobby in the order a player sees it. The loading balloon waits for
-- the near half; the rest and the match maps follow once the player is in.
local ContentProvider=game:GetService("ContentProvider")
local player=game:GetService("Players").LocalPlayer
local shared=game.ReplicatedStorage.DontDrop
local Preload={}
local near,batch,limit=60,24,20
-- Meshes only: game scripts may not read a SurfaceAppearance's maps (that needs
-- plugin rights and throws), and PreloadAsync skips them. settle() covers pictures.
-- True until the lobby pass is over, so map previews don't compete.
function Preload.busy()return player:GetAttribute("DDLobbyLoaded")~=true end
-- The loading screen waits for the server anyway, so its time never uses up the limit.
local function serverReady()
 while shared:GetAttribute("DDServerReady")~=true do task.wait(.1)end
end
local function lobbyArt(deadline)
 while os.clock()<deadline do
  local world=workspace:FindFirstChild("DontDropWorld")
  local lobby=world and world:FindFirstChild("Lobby")
  local art=lobby and lobby:FindFirstChild("Art")
  if art then
   -- The folder can arrive before its models do.
   local want=art:GetAttribute("PartCount")or 0
   local count=0
   for _,d in art:GetDescendants()do if d:IsA("MeshPart")then count+=1 end end
   if count>=want*.98 then return lobby end
  end
  task.wait(.1)
 end
end
-- One entry for each piece that brings in a new mesh, nearest first.
local function queue(lobby)
 local spawn=lobby:FindFirstChild("LobbySpawn")
 local eye=spawn and spawn.Position or lobby:GetPivot().Position
 local parts={}
 for _,d in lobby:GetDescendants()do
  if d:IsA("MeshPart")then
   local away=(d.CFrame:PointToObjectSpace(eye):Abs()-d.Size*.5):Max(Vector3.zero).Magnitude
   table.insert(parts,{Part=d,Away=away})
  end
 end
 table.sort(parts,function(a,b)return a.Away<b.Away end)
 local seen,first,rest={},{},{}
 local function fresh(id)
  if id==""or seen[id]then return false end
  seen[id]=true;return true
 end
 for _,item in parts do
  local list=item.Away<=near and first or rest
  if fresh(item.Part.MeshId)then table.insert(list,item.Part)end
 end
 return first,rest
end
local function fetch(list,progress)
 local done=0
 for from=1,#list,batch do
  local slice=table.move(list,from,math.min(from+batch-1,#list),1,{})
  pcall(ContentProvider.PreloadAsync,ContentProvider,slice)
  done+=#slice
  if progress then progress(done/#list)end
 end
end
-- Surface textures are asked for by the renderer, not PreloadAsync. Give that
-- queue a moment to empty, but never wait on it for long.
local function settle()
 local stop,quiet=os.clock()+6,0
 while os.clock()<stop and quiet<3 do
  task.wait(.1)
  quiet=ContentProvider.RequestQueueSize<=2 and quiet+1 or 0
 end
end
-- extra: pieces that must be there first (the balloon). ready() runs once, when
-- the near half is in or the limit is up, counted from server ready; an asset outage can't hold the screen.
function Preload.start(extra,ready)
 local called=false
 local function finish()
  if called then return end
  called=true;player:SetAttribute("DDArtProgress",1);ready()
 end
 player:SetAttribute("DDLobbyLoaded",false);player:SetAttribute("DDArtProgress",0)
 task.spawn(function()serverReady();task.wait(limit);finish()end)
 task.spawn(function()
  local ok,err=pcall(function()
   pcall(ContentProvider.PreloadAsync,ContentProvider,extra)
   serverReady()
   local lobby=lobbyArt(os.clock()+limit)
   if not lobby then return end
   local first,rest=queue(lobby)
   fetch(first,function(value)if not called then player:SetAttribute("DDArtProgress",value)end end)
   settle()
   finish()
   fetch(rest)
  end)
  if not ok then warn("Lobby preload stopped: "..tostring(err))end
  finish()
  player:SetAttribute("DDLobbyLoaded",true)
 end)
end
return Preload
