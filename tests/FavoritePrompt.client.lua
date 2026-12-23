-- Studio client test. Use simulated replies only. No account prompts or
-- changes to the tester's actual list of favorites.
local RunService=game:GetService("RunService")
assert(RunService:IsStudio() and RunService:IsClient() and game.PlaceId==0)
local player=game:GetService("Players").LocalPlayer
local Prompt=require(player.PlayerScripts.DontDropClient.FavoritePrompt)
local avatar=game:GetService("AvatarEditorService")
assert(avatar.PromptSetFavoriteCompleted and avatar.PromptAllowInventoryReadAccessCompleted)
assert(avatar.PromptSetFavorite and avatar.PromptAllowInventoryReadAccess and avatar.GetFavoriteAsync)
local pass=0
local function scenario(existing,result,favorited,expect,fail)
 local favorite=Instance.new("BindableEvent")
 local permission=Instance.new("BindableEvent")
 local api={PromptSetFavoriteCompleted=favorite.Event,PromptAllowInventoryReadAccessCompleted=permission.Event}
 local calls,reads,shows=0,0,0
 function api:PromptSetFavorite(id,kind,value)
  assert(not existing and id==112 and kind==Enum.AvatarItemType.Asset and value==true)
  shows+=1
  if fail then error("test offline")end
  favorite:Fire(result)
 end
 function api:PromptAllowInventoryReadAccess()
  assert(existing)
  shows+=1
  permission:Fire(result)
 end
 function api:GetFavoriteAsync(id,kind)
  assert(existing and id==112 and kind==Enum.AvatarItemType.Asset)
  reads+=1
  if fail then error("test offline")end
  return favorited
 end
 local granted
 Prompt.run(api,112,existing,function(success)
  calls+=1
  granted=success
 end)
 task.wait()
 favorite:Fire(Enum.AvatarPromptResult.Success)
 permission:Fire(Enum.AvatarPromptResult.Success)
 task.wait()
 favorite:Destroy()
 permission:Destroy()
 assert(granted==expect and shows==1 and calls==1,"Unexpected response for "..tostring(result))
 assert(reads==(existing and result==Enum.AvatarPromptResult.Success and 1 or 0))
 pass+=1
end
local r=Enum.AvatarPromptResult
scenario(false,r.Success,nil,true)
scenario(false,r.Failed,nil,false)
scenario(false,r.PermissionDenied,nil,false)
scenario(false,r.Success,nil,false,true)
scenario(true,r.PermissionDenied,nil,false)
scenario(true,r.Success,false,false)
scenario(true,r.Success,true,true)
scenario(true,r.Success,true,false,true)
return {Passed=pass,SimulatedAccountResponses=true}
