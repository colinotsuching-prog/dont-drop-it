-- Only invoked after a tap on one of the two choices in the bonus panel.
-- The service's completion events do not include an asset ID. Keep one
-- request in flight and detach its listener even on an error or timeout.
local FavoritePrompt={}
function FavoritePrompt.run(service,placeId,checkExisting,complete)
 local done=false
 local listener
 local function finish(success,message)
  if done then return end
  done=true
  if listener then listener:Disconnect() end
  complete(success,message)
 end
 if placeId<=0 then
  finish(false,"Open the game in Roblox to favorite it.")
  return
 end
 task.delay(75,function()finish(false,"Favorite request timed out. Try again.")end)
 local asset=Enum.AvatarItemType.Asset
 local function check()
  local ok,found=pcall(function()return service:GetFavoriteAsync(placeId,asset)end)
  if ok and found==true then finish(true)
  elseif ok then finish(false,"Favorite the game first to collect the bonus.")
  else finish(false,"Couldn't check your favorites. Please try again.") end
 end
 local ok=pcall(function()
  if checkExisting then
   -- This separate, opt-in path only reads the status of this place.
   listener=service.PromptAllowInventoryReadAccessCompleted:Once(function(result)
    if result==Enum.AvatarPromptResult.Success then check()
    else finish(false,"Check canceled. No coins claimed.") end
   end)
   service:PromptAllowInventoryReadAccess()
  else
   listener=service.PromptSetFavoriteCompleted:Once(function(result)
    if result==Enum.AvatarPromptResult.Success then finish(true)
    elseif result==Enum.AvatarPromptResult.Failed then
     finish(false,"Couldn't favorite. Already a favorite? Use Check.")
    else finish(false,"Favorite canceled. No coins claimed.") end
   end)
   service:PromptSetFavorite(placeId,asset,true)
  end
 end)
 if not ok then finish(false,"Roblox couldn't open the prompt. Try again.")end
end
return FavoritePrompt
