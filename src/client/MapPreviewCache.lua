-- Warm the four arena previews while the player uses the lobby. A scene is
-- reusable across ballots; opening the chooser never starts its asset fetch.
local ContentProvider=game:GetService("ContentProvider")
local Config=require(game.ReplicatedStorage.DontDrop.Config)
local Loader=require(script.Parent.VisualAssetLoader)
local Preload=require(script.Parent.LobbyPreload)
local Cache={};Cache.__index=Cache
local warming=false
local allowed={};for _,name in ipairs(Config.MapNames)do allowed[name:gsub(" ","")]=name end
function Cache.stillKey(name)
 if name then return "Map"..name:gsub(" ","") end
end
function Cache.new(parent,changed)
 local parking=Instance.new("Folder");parking.Name="PreparedMapScenes";parking.Parent=parent
 local self=setmetatable({Entries={},Parking=parking,Changed=changed},Cache)
 local shared=game.ReplicatedStorage.DontDrop
 -- The 3D templates and the authored stills arrive independently. Start the
 -- stills in the lobby too, one at a time, without delaying the ready signal.
 task.defer(function()
  if not game:IsLoaded() then game.Loaded:Wait() end
  for _,name in ipairs(Config.MapNames) do
   if not parking.Parent then return end
   local key=Cache.stillKey(name)
   if key then Loader.texture(key) end
   task.wait()
  end
 end)
 local function bind(folder)
  if self.Folder==folder then return end
  self.Folder=folder
  folder.ChildAdded:Connect(function(model)self:prepare(model)end)
  folder.ChildRemoved:Connect(function(model)
   local entry=self.Entries[model.Name]
   if entry and entry.Source==model then
    self.Entries[model.Name]=nil
    if entry.World then entry.World:Destroy()end
    self.Changed()
   end
  end)
  for _,model in ipairs(folder:GetChildren())do self:prepare(model)end
 end
 shared.ChildAdded:Connect(function(folder)if folder.Name=="MapPreviews"then bind(folder)end end)
 local folder=shared:FindFirstChild("MapPreviews");if folder then bind(folder)end
 return self
end
function Cache:get(name)
 local entry=name and self.Entries[name:gsub(" ","")]
 return entry and entry.Ready and entry.Source.Parent and entry or nil
end
function Cache:prepare(model)
 local name=allowed[model.Name];if not name or not model:IsA("Model")then return end
 local existing=self.Entries[model.Name]
 if existing and existing.Source==model then return end
 if existing and existing.World then existing.World:Destroy()end
 local entry={Source=model,Ready=false,Attempts=0};self.Entries[model.Name]=entry
 local function current()return model.Parent==self.Folder and self.Entries[model.Name]==entry end
 local function attempt()
  entry.Attempts+=1
  local world
  -- The lobby's own art goes first, then one map at a time. A vote can't open
  -- sooner than this in practice, and its cards show stills until a scene is in.
  local patience=os.clock()+60
  while current()and(Preload.busy()or warming)and os.clock()<patience do task.wait(.25)end
  if not current()then return end
  warming=true
  local ok,err=xpcall(function()
   -- Ready attributes can replicate before descendants. Verify both before cloning.
   local deadline=os.clock()+30
   while current()do
    local expected=model:GetAttribute("PartCount");local count=0
    for _,part in ipairs(model:GetDescendants())do if part:IsA("BasePart")then count+=1 end end
    if model:GetAttribute("Ready")==true and expected and expected>0 and count>=expected then break end
    if os.clock()>deadline then error("Preview geometry is still arriving: "..name)end
    task.wait(.1)
   end
   if not current()then return end
   world=Instance.new("WorldModel");world.Name="Scene"
   local clone=model:Clone();clone.Parent=world
   local failed=false
   ContentProvider:PreloadAsync(clone:GetDescendants(),function(_,status)
    if status~=Enum.AssetFetchStatus.Success then failed=true end
   end)
   if not current()then return end
   if failed then error("Preview content is unavailable: "..name)end
   world.Parent=self.Parking;entry.World=world;entry.Ready=true;entry.Error=nil
   entry.LoadedAt=os.clock()
  end,debug.traceback)
  warming=false
  if not entry.Ready and world then world:Destroy()end
  if not current()then return end
  if not ok then
   entry.Error=tostring(err)
   task.delay(math.min(10,entry.Attempts*2),function()if current()then attempt()end end)
  end
  self.Changed()
 end
 task.defer(attempt)
end
return Cache
