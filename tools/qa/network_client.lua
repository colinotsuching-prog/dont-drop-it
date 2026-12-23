-- Run via execute_luau in Client immediately after the server's Prepare command.
-- Uses the actual charge/release functions and rendered geometry, through the
-- local-only Studio bridge. Does not approximate the player's render timestamp.
local player=game.Players.LocalPlayer
local remote=game.ReplicatedStorage.DontDrop.Action
local controller=player.PlayerScripts.DontDropClient.DontDropClientQA
local root=player.Character.HumanoidRootPart
local body=workspace.DontDropLocalEffects.Balloon.BalloonBody
local start=os.clock()
local hitAt,miss,releaseAt,distance,age,viewTime
local response=remote.OnClientEvent:Connect(function(kind,data)
 if kind=="Effect" and data.Kind=="Hit" and data.UserId==player.UserId then hitAt=os.clock()
 elseif kind=="Toast" and data.Text:find("MISSED") then miss=data.Text end
end)
controller:Invoke("CloseMenus")
local charged=false
while os.clock()-start<8 do
 game:GetService("RunService").RenderStepped:Wait()
 local state=controller:Invoke("Snapshot")
 local d=(body.Position-(root.Position+Vector3.new(0,1.8,0))).Magnitude
 if not charged and os.clock()-start>.7 and d<7 then charged=controller:Invoke("ChargeBegin") end
 if os.clock()-start>1.5 and not releaseAt and charged and state.Charging and d>=7 and d<=10 and state.View then
  distance=d;viewTime=state.ViewTime;age=workspace:GetServerTimeNow()-viewTime;releaseAt=os.clock()
  controller:Invoke("Release")
 end
 if releaseAt and (hitAt or miss or os.clock()-releaseAt>2) then break end
end
response:Disconnect()
return {visibleDistance=distance,viewAge=age,hit=hitAt~=nil,miss=miss,released=releaseAt~=nil,responseMs=hitAt and (hitAt-releaseAt)*1000}
