-- The ReplicatedFirst loading screen remains visible until these steps finish.
local Players=game:GetService("Players")
Players.CharacterAutoLoads=false
local shared=game:GetService("ReplicatedStorage"):WaitForChild("DontDrop")
shared:SetAttribute("DDServerReady",false);shared:SetAttribute("DDServerError",nil)
shared:SetAttribute("DDServerStage","Preparing the lobby");shared:SetAttribute("DDServerProgress",.05)
local ok,err=xpcall(function()
-- DataModel-generated meshes are session-scoped. Never reuse a saved opaque reference.
local cache=game.ServerStorage:FindFirstChild("DontDropArt");if cache then cache:ClearAllChildren() end
-- Viewport templates share the same session-scoped mesh content as arena art.
local previews=shared:FindFirstChild("MapPreviews");if previews then previews:Destroy() end
require(script.Parent.PublishedArt).balloons()
local remote=Instance.new("RemoteEvent");remote.Name="Action";remote.Parent=shared
local snapshot=Instance.new("UnreliableRemoteEvent");snapshot.Name="Snapshot";snapshot.Parent=shared
require(script.Parent.RoundManager):init(remote,snapshot)
shared:SetAttribute("DDServerStage","Preparing your avatar");shared:SetAttribute("DDServerProgress",.95)
require(script.Parent.StandardAvatar).init()
require(script.Parent.ArenaParty).start()
require(script.Parent.WinterCircuit).start(require(script.Parent.RoundManager))
shared:SetAttribute("DDServerProgress",1);shared:SetAttribute("DDServerStage","Ready");shared:SetAttribute("DDServerReady",true)
print("DON'T DROP: server ready; lobby and original arenas ready")
end,debug.traceback)
if not ok then
 shared:SetAttribute("DDServerError",tostring(err):sub(1,1500))
 shared:SetAttribute("DDServerStage","Unable to start this server")
 warn("DON'T DROP startup failed: "..tostring(err))
end
