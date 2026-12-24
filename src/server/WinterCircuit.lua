-- A visit-only trail through the rotunda. No save keys, currencies, queue
-- entries or rewards in matches. Clients request a run, never a pickup.
local Players=game:GetService("Players")
local Run=game:GetService("RunService")
local World=require(script.Parent.World)
local Circuit={}
local route={
 {"Training doors",-23,3,2},
 {"West tree",-14,3,-19},
 {"Match arch",0,3,-24},
 {"Ability Lab",18,3,-15},
 {"Balloon stand",20,3,10},
}
local function available(round,p)
 if not p.Parent or round.ByPlayer[p] or p:GetAttribute("DDTraining") then return end
 local ch=p.Character
 local hum=ch and ch:FindFirstChildOfClass("Humanoid")
 local root=ch and ch:FindFirstChild("HumanoidRootPart")
 if root and hum and hum.Health>0 and (root.Position-World.LobbyOrigin).Magnitude<165 then return root end
end
local function checkpoint(index)
 local places=World.Places and World.Places.Circuit
 if places then return places[index][1],places[index][2] end
 local row=route[index]
 return row[1],World.LobbyOrigin+Vector3.new(row[2],row[3],row[4])*World.Lobby:GetScale()
end
local function total()return World.Places and #World.Places.Circuit or #route end
function Circuit.start(round)
 local remote=Instance.new("RemoteEvent")
 remote.Name="WinterCircuit"
 local runs,requests={},{}
 local function update(p,row)
  local name
  name,row.At=checkpoint(row.Index)
  remote:FireClient(p,"Target",row.Index,total(),row.Start,row.At,name)
 end
 local function stop(p,reason)
  runs[p]=nil
  if p.Parent then remote:FireClient(p,"Stop",reason) end
 end
 remote.OnServerEvent:Connect(function(p,action)
  local now=workspace:GetServerTimeNow()
  if action=="Stop" and runs[p] then stop(p);return end
  if action~="Start" or runs[p] or now<(requests[p] or 0) then return end
  requests[p]=now+.55
  if not available(round,p) then stop(p,"Return to the lobby to start.");return end
  local row={Index=1,Start=now}
  runs[p]=row
  update(p,row)
 end)
 Players.PlayerRemoving:Connect(function(p)runs[p]=nil;requests[p]=nil end)
 local elapsed=0
 Run.Heartbeat:Connect(function(dt)
  if not next(runs) then return end
  elapsed+=dt
  if elapsed<.08 then return end
  elapsed=0
  local now=workspace:GetServerTimeNow()
  for p,row in runs do
   local root=available(round,p)
   if not root or now-row.Start>300 then
    stop(p,"Run ended. Try again from the lobby.")
   elseif (root.Position-row.At).Magnitude<5.25 then
    if row.Index<total() then
     row.Index+=1;update(p,row)
    else
     runs[p]=nil
     local time=now-row.Start
     local best=p:GetAttribute("DDWinterBest")
     if not best or time<best then p:SetAttribute("DDWinterBest",time)end
     remote:FireClient(p,"Finish",time,best)
    end
   end
  end
 end)
 remote.Parent=game.ReplicatedStorage.DontDrop
end
return Circuit
