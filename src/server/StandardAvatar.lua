-- Every player uses the same R15 body silhouette; clothing and accessories remain theirs.
local Players=game:GetService("Players")
local Height=require(script.Parent.AvatarHeight)
local Avatar={Loading={},Connections={},Attempts={}}
function Avatar.description(source)
 local description=source and source:Clone() or Instance.new("HumanoidDescription")
 for _,property in ipairs({"Head","Torso","LeftArm","RightArm","LeftLeg","RightLeg"}) do description[property]=0 end
 description.BodyTypeScale=0;description.ProportionScale=0
 description.HeightScale=1;description.WidthScale=1;description.DepthScale=1;description.HeadScale=1
 description.UseAvatarSettings=false
 return description
end
function Avatar.spawn(player)
 if Avatar.Loading[player] or player.Parent~=Players then return end
 Avatar.Loading[player]=true
 Avatar.Attempts[player]=(Avatar.Attempts[player]or 0)+1
 player:SetAttribute("DDAvatarReady",false);player:SetAttribute("DDAvatarError",nil)
 local ok,err=xpcall(function()
  -- This spawn API guarantees R15 when no StarterCharacter overrides it.
  player:LoadCharacterWithAvatarRulesAsync({AvatarRules={AvatarBodyRules={ScaleMode=Enum.AvatarSettingsScaleMode.CustomScale,CustomWorldHeight=NumberRange.new(5.6,5.6)}}})
  local character=player.Character;if not character or player.Parent~=Players then return end
  local humanoid=character:WaitForChild("Humanoid",20)
  assert(humanoid,"Avatar humanoid did not load")
  local source=humanoid:GetAppliedDescription();local description=Avatar.description(source);source:Destroy()
  humanoid.AutomaticScalingEnabled=true
  humanoid:ApplyDescriptionResetAsync(description);description:Destroy()
  if player.Character~=character then return end
  assert(humanoid.RigType==Enum.HumanoidRigType.R15,"Standard avatar must use an R15 rig")
  Height.normalize(character)
  character:SetAttribute("DDStandardAvatar",true)
  humanoid.JumpPower=0;humanoid.JumpHeight=0;humanoid.AutoJumpEnabled=false;humanoid:SetStateEnabled(Enum.HumanoidStateType.Jumping,false)
  player:SetAttribute("DDAvatarReady",true);Avatar.Attempts[player]=nil
 end,debug.traceback)
 Avatar.Loading[player]=nil
 if not ok and player.Parent==Players then
  if (Avatar.Attempts[player]or 0)<3 then
   warn("Standard avatar spawn will retry: "..tostring(err))
   task.delay(3,function()if player.Parent==Players then Avatar.spawn(player)end end)
  else
   player:SetAttribute("DDAvatarError",tostring(err):sub(1,1500))
   warn("Standard avatar could not load: "..tostring(err))
  end
 end
end
function Avatar.init()
 Players.CharacterAutoLoads=false
 local function joined(player)
  Avatar.Connections[player]=player.CharacterAdded:Connect(function(character)
   local humanoid=character:WaitForChild("Humanoid")
   humanoid.Died:Once(function()
    task.delay(Players.RespawnTime,function()if player.Parent==Players and player.Character==character then Avatar.spawn(player)end end)
   end)
  end)
  task.spawn(Avatar.spawn,player)
 end
 Players.PlayerAdded:Connect(joined)
 Players.PlayerRemoving:Connect(function(player)
  if Avatar.Connections[player] then Avatar.Connections[player]:Disconnect();Avatar.Connections[player]=nil end
  Avatar.Loading[player]=nil;Avatar.Attempts[player]=nil
 end)
 for _,player in ipairs(Players:GetPlayers())do joined(player)end
end
return Avatar
