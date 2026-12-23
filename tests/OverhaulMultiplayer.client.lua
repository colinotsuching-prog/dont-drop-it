-- Temporary LocalScript in StarterPlayerScripts. The server creates the channel
-- only in a local StudioTestService session explicitly launched with VFXTest.
local run=game:GetService("RunService")
if not run:IsStudio() or game.PlaceId~=0 then return end
local channel=game.ReplicatedStorage:WaitForChild("OverhaulMultiplayerQA",60)
if not channel then return end
local ok,err=xpcall(function()
 local me=game.Players.LocalPlayer
 local root=me:WaitForChild("PlayerScripts"):WaitForChild("DontDropClient",60)
 local lab=root:WaitForChild("DontDropVFXLabQA",60)
 local action=game.ReplicatedStorage.DontDrop:WaitForChild("Action",30)
 local counts={SuperHit=0,LongArms=0,QuickDash=0}
 local seen={}
 local peak={Active=0,Jobs=0,Meshes=0,Lights=0,Ghosts=0}
 local function sample()
  local stats=lab:Invoke("Status").Stats
  for key,high in peak do peak[key]=math.max(high,stats[key]) end
  return stats
 end
 local before,started
 local events=action.OnClientEvent:Connect(function(kind,data)
  if kind=="State" and data.Phase=="Playing" and not before then before=sample()
  elseif kind=="Effect" and counts[data.Kind] then
   counts[data.Kind]+=1
   seen[data.Kind]=data.UserId
   started=started or os.clock()
   sample()
  end
 end)
 lab:Invoke("Quality","High")
 channel:FireServer("Ready")
 repeat run.Heartbeat:Wait() until started
 assert(before,"Missing initial playing state")
 repeat sample();run.Heartbeat:Wait() until os.clock()-started>.86
 events:Disconnect()
 local after=sample()
 channel:FireServer("Report",{Player=me.Name,Seen=seen,Counts=counts,Peak=peak,Emitted=after.Emitted-before.Emitted,Dropped=after.Dropped-before.Dropped,Stats=after})
end,debug.traceback)
if not ok then channel:FireServer("Error",err) end
