-- Edit mode. args: tag, {assetIds}. Loads the uploaded packs and builds ServerStorage.DDKit from
-- the pack JSON, which holds each part's centre inside its asset.
local tag,ids=...
local Http=game:GetService("HttpService")
local data=Http:JSONDecode(Http:GetAsync("http://localhost:8791/art/rebuild/pack/"..tag..".json",true))
local V=Vector3.new
local glow={bulb_warm={"E3B277",1},window_warm={"B97A3C",1},glow_violet={"B25CFF",1},glow_teal={"2FE6D0",1},glow_gold={"FFC94A",1},lvg_flame={"FF8A1F",1},glow_cool={"BFE9FF",1}}
-- These shells face one way on purpose; a second side would hide the galaxy.
local oneSided={starwater=true,balloon_dream=true}
local source={}
for _,id in ids do
 for _,root in game:GetObjects("rbxassetid://"..id)do
  local list=root:GetDescendants();table.insert(list,root)
  for _,d in list do if d:IsA("MeshPart")then source[d.Name]=d end end
 end
end
local function find(key)
 if source[key]then return source[key]end
 for name,p in source do if name:sub(1,#key)==key and not name:sub(#key+1):match("^[%w]")then return p end end
end
local kit=game.ServerStorage:FindFirstChild("DDKit") or Instance.new("Folder")
kit.Name="DDKit"
local missing,worst,bare,count={},0,{},0
for _,asset in data.assets do
 local model=Instance.new("Model");model.Name=asset.name
 for _,row in asset.parts do
  local from=find(row.key)
  if not from then table.insert(missing,row.key);continue end
  local p=from:Clone()
  for _,c in p:GetChildren()do if not c:IsA("SurfaceAppearance")then c:Destroy()end end
  local want=V(row.size[1],row.size[2],row.size[3]) -- the pack JSON is already in Roblox axes
  local over=(from.Size-want):Max(Vector3.zero).Magnitude -- larger than listed would be a real scale fault
  worst=math.max(worst,over)
  p.Name=row.material
  -- Roblox's GLB import turns every mesh 180 degrees about Y; turn it back. A mesh with loose
  -- points is trimmed on import, so its own size and small offset are the true ones.
  p.CFrame=CFrame.new(row.center[1],row.center[2],row.center[3])*CFrame.Angles(0,math.pi,0)*from.CFrame
  p.Anchored=true;p.CanCollide=false;p.CanTouch=false;p.CanQuery=false
  p.CollisionFidelity=Enum.CollisionFidelity.Box
  p.RenderFidelity=Enum.RenderFidelity.Automatic
  p.Color=Color3.new(1,1,1);p.Material=Enum.Material.SmoothPlastic
  local skin=p:FindFirstChildOfClass("SurfaceAppearance")
  local light=glow[row.material]
  if light or(row.material=="glass_window"and tag~="district")then
   if skin then skin:Destroy()end
   if light then p.Material=Enum.Material.Neon;p.Color=Color3.fromHex(light[1]);p.CastShadow=false
   else p.Transparency=.78;p.Reflectance=.12;p.Color=Color3.fromHex("DDF3FF");p.CastShadow=false end
  elseif skin then
   if row.alpha then skin.AlphaMode=Enum.AlphaMode.Transparency;p.DoubleSided=true end
   if oneSided[row.material]then p.DoubleSided=false;p.CastShadow=false end
  else table.insert(bare,row.key)end
  p.Parent=model;count+=1
 end
 model.WorldPivot=CFrame.identity
 local old=kit:FindFirstChild(asset.name);if old then old:Destroy()end
 model.Parent=kit
 task.wait()
end
kit.Parent=game.ServerStorage
return ("parts %d, missing %d %s, worst oversize %.3f, no texture %d %s"):format(count,#missing,table.concat(missing,","):sub(1,400),worst,#bare,table.concat(bare,","):sub(1,400))
