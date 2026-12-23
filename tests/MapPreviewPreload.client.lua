-- Temporary StarterPlayerScripts test for solo, local Studio Play. It goes
-- through the real practice queue so no fake State packet can open a vote.
if not game:GetService("RunService"):IsStudio() or game.PlaceId~=0 then return end
local player=game:GetService("Players").LocalPlayer
local UI=require(player.PlayerScripts:WaitForChild("DontDropClient"):WaitForChild("UI"))
local names=require(game.ReplicatedStorage.DontDrop.Config).MapNames
local report={Passed=0,Failures={},Scenes={}}
local function check(name,value,detail)
 if value then report.Passed+=1 else table.insert(report.Failures,{Name=name,Detail=tostring(detail)}) end
end
local function await(name,timeout,predicate)
 local stop=os.clock()+timeout
 repeat
  if predicate() then return end
  task.wait(.05)
 until os.clock()>=stop
 error(name.." timed out in "..tostring(UI.State and UI.State.Phase))
end
local delayed
local ok,err=xpcall(function()
 await("Client",90,function()
  return player:GetAttribute("DDClientReady") and player:GetAttribute("DDProfileLoaded")
   and UI.MapSelection and UI.FindMatch and UI.State.Phase=="Lobby"
 end)
 local view=UI.MapSelection
 local shared=game.ReplicatedStorage.DontDrop
 local loader=require(player.PlayerScripts.DontDropClient.VisualAssetLoader)
 local function packed(key)
  local payload=require(shared.VisualTextureData[key])
  check(key.." size matches its decoded pixels",buffer.len(payload.RGBA)==payload.Width*payload.Height*4)
  return payload
 end
 local images=shared:GetAttribute("DDNativeVisuals")~=true
 check("The lobby hides the ballot",not view.Root.Visible and not UI.State.MapChoices)
 UI:open("FindMatch")
 check("The play action shows modes without map previews",UI.FindMatch.Root.Visible and not view.Root.Visible)
 if images then
  await("Rendered mode covers",8,function()
   for _,card in UI.FindMatch.Cards do
    if card.Art:GetAttribute("DDMissingImage")~=false or not card.Art.IsLoaded then return false end
   end
   return true
  end)
  for mode,card in UI.FindMatch.Cards do
   local art=packed("Mode"..mode)
   check("Cover "..mode.." uses full width",art.Width==(mode==5 and 756 or 624) and card.Art.ImageRectSize.X==art.Width)
   check("Cover "..mode.." crop fits",card.Art.ImageRectSize.Y<=art.Height)
  end
  await("Rendered voting images warmed before first vote",15,function()
   for _,name in names do
    local key=view.Cache.stillKey(name)
    if key and not loader.Textures[key] then return false end
   end
   return true
  end)
  for _,name in names do
   local key=view.Cache.stillKey(name)
   if not key then continue end
   local art=packed(key)
   check("High-resolution preview for "..name,art.Width>=928 and art.Height>=576)
  end
 end
 UI:close()
 await("All arena previews warmed in lobby",180,function()
  for _,name in ipairs(names) do if not view.Cache:get(name) then return false end end
  return true
 end)
 check("Finishing preload leaves the lobby usable",not view.Root.Visible and not UI.Panel)
 local worlds={}
 for _,name in ipairs(names) do
  local entry=view.Cache:get(name)
  worlds[name]=entry.World
  local parts=0
  for _,part in ipairs(entry.World:GetDescendants()) do
   if part:IsA("BasePart") then parts+=1 end
  end
  report.Scenes[name]={Parts=parts,Attempts=entry.Attempts,LoadedAt=entry.LoadedAt}
  check("Complete geometry before reveal for "..name,parts==entry.Source:GetAttribute("PartCount"),parts)
 end

 -- Exercise scene recycling offscreen before the server announces the ballot.
 for _,choices in ipairs({{"Gym","Classroom","Living Room"},{"Living Room","Gym","Classroom"},{"Supermarket","Living Room","Gym"}}) do
  view:update({MapChoices=choices,Phase="Lobby"})
  for i,name in ipairs(choices) do
   local card=view.Cards[i]
   check("Reordered scene stays cached for "..name,card.World==worlds[name] and card.World.Parent==card.Preview)
   if name=="Living Room" then
    check("Living Room has a two-pad fallback scene",card.Source:GetAttribute("LoftLauncherCount")==2)
    if images then
     local art=packed("MapLivingRoom")
     check("Two-pad card uses the new Blender render",card.Still.Visible
      and card.Still:GetAttribute("DDImageName")=="MapLivingRoom" and art.Width==960 and art.Height==840)
    end
   end
  end
  check("Reordering does not open a lobby ballot",not view.Root.Visible)
 end
 view:update(UI.State)
 UI:open("FindMatch")
 UI.Remote:FireServer("Queue",{Mode=0})
 await("Practice vote",15,function() return UI.State.Phase=="Voting" and view.Root.Visible end)
 check("The ballot replaces Find Match",not UI.FindMatch.Root.Visible and view.Mode.Visible and #view.Mode.Text>0)
 check("All three map previews appeared",#UI.State.MapChoices==3 and view:isReady())
 check("One other scene is parked",#view.Cache.Parking:GetChildren()==#names-3)
 task.wait(.6)
 for i,card in ipairs(view.Cards) do
  local name=UI.State.MapChoices[i]
  check("Choice "..i.." uses its own preview",card.Map==name and card.World==worlds[name] and card.World.Parent==card.Preview)
  check("Choice "..i.." exposes Vote",card.Play:IsA("TextButton") and card.Play.Visible and card.Play.Active and card.Play.Text=="Vote")
  local topLeft=card.Play.AbsolutePosition-card.Button.AbsolutePosition
  local bottomRight=topLeft+card.Play.AbsoluteSize
  check("Choice "..i.." button fits",topLeft.X>0 and topLeft.Y>0 and bottomRight.X<card.Button.AbsoluteSize.X and bottomRight.Y<card.Button.AbsoluteSize.Y)
 end

 -- Emulate a late 3D template. The vote must still work with just the name
 -- and any available image, then reuse the same scene when loading completes.
 local winner=UI.State.MapChoices[1]
 delayed=view.Cache:get(winner)
 delayed.Ready=false
 view.Cache.Changed()
 local card=view.Cards[1]
 check("Delayed 3D preview does not block voting",view.Root.Visible and not view:isReady()
  and card.Still.Visible==(view.Cache.stillKey(winner)~=nil) and card.Map==winner
  and card.Button.Active and card.Play.Active and card.Play.Text=="Vote")
 UI.Remote:FireServer("Vote",{Map=winner,SelectionId=UI.State.SelectionId,MatchId=UI.State.MatchId})
 delayed.Ready=true
 view.Cache.Changed()
 delayed=nil
 check("Late scene attaches to the correct card",view:isReady() and card.World==worlds[winner])
 await("Vote reveal",15,function() return UI.State.SelectedMap~=nil end)
 check("Practice vote elects the requested arena",UI.State.SelectedMap==winner and UI.State.MyVote==winner)
 check("Winning card locks after reveal",not card.Play.Active and card.Play.Text=="Winner")
 await("Preparation",40,function() return UI.State.Phase=="Preparation" or UI.State.Phase=="Playing" end)
 check("The match uses its elected arena",UI.State.Map==winner)
 check("Ballot closes before gameplay",not view.Root.Visible and not UI.FindMatch.Root.Visible)
 for name,world in pairs(worlds) do
  check("Scene reused for "..name,view.Cache:get(name).World==world and world.Parent==view.Cache.Parking)
 end
end,debug.traceback)
if delayed then delayed.Ready=true;UI.MapSelection.Cache.Changed() end
if not ok then table.insert(report.Failures,{Name="Runtime",Detail=err}) end
workspace:SetAttribute("DontDropMapPreviewQA",game:GetService("HttpService"):JSONEncode(report))
