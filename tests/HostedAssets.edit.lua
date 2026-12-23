-- Run in Studio Edit to check which references ContentProvider can fetch
-- in the open place. Never starts a game server or changes stored content.
assert(game:GetService("RunService"):IsStudio() and not game:GetService("RunService"):IsRunning())
local list,seen,fetched={},{},{}
local stats={ok=0,failed={},Parts=0,Images=0}
local assets=require(game.ReplicatedStorage.DontDrop.VisualAssets)
for _,bank in {assets.Textures,assets.Icons} do
 for _,id in bank do
  local label=Instance.new("ImageLabel")
  label.Image=id
  table.insert(list,label)
  seen[id]=true
  stats.Images+=1
 end
end
for _,part in game.ServerStorage.DontDropSources:GetDescendants() do
 if part:IsA("MeshPart") then
  table.insert(list,part)
  seen[part.MeshId]=true
  stats.Parts+=1
 end
end
for i=1,#list,45 do
 game:GetService("ContentProvider"):PreloadAsync({table.unpack(list,i,math.min(#list,i+44))},function(id,status)
  if status==Enum.AssetFetchStatus.Success then fetched[id]=true
  else stats.failed[id]=status.Name end
 end)
end
for id in seen do
 if fetched[id] then stats.ok+=1
 else stats.failed[id]=stats.failed[id] or "No result" end
end
for _,p in list do if p:IsA("ImageLabel") then p:Destroy() end end
stats.Passed=not next(stats.failed) and stats.Images==46 and stats.Parts==394
return game.HttpService:JSONEncode(stats)
