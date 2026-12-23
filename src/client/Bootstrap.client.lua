local Players=game:GetService("Players")
local loadingPlayer=Players.LocalPlayer
loadingPlayer:SetAttribute("DDClientReady",false);loadingPlayer:SetAttribute("DDBalloonReady",false);loadingPlayer:SetAttribute("DDClientLoadError",nil)
local startupOK,startupError=xpcall(function()
local UIS=game:GetService("UserInputService")
local RunService=game:GetService("RunService")
local shared=game:GetService("ReplicatedStorage"):WaitForChild("DontDrop")
local Controls=require(script.Parent.KeybindController)
local C=require(shared.Config)
local Definitions=require(shared.AbilityDefinitions)
local Rules=require(shared.Rules)
local Styles=require(shared.StyleConfig)
local stream=require(script.Parent.BalloonInterpolator).new()
local UI=require(script.Parent.UI)
local MatchLighting=require(script.Parent.MatchLighting)
local FX=require(script.Parent.Effects)
local Scores=require(script.Parent.ScoreEffects)
local Motion=require(script.Parent.MotionController)
local BalloonVisual=require(script.Parent.BalloonVisual)
local Audio=require(script.Parent.AudioController)
local remote=shared:WaitForChild("Action")
local snapshots=shared:WaitForChild("Snapshot")
local player=Players.LocalPlayer
local camera=workspace.CurrentCamera
UI:init(remote);FX:init();Motion:init();Audio:init()
local styleFX=require(script.Parent.StyleEffects).new(UI,remote)
local function chargePower(elapsed)
 return Rules.power(elapsed*Styles.multiplier(UI.Profile.Style,"Charge"),UI:equipped())
end
Motion.OnMarker=function(_,marker,_,hand)
 if marker=="Contact" then FX:wristSweep(hand) end
end
FX.OnPerfect=function(data)if data.UserId==player.UserId then UI:perfectSave()end end
local ShiftLock=require(script.Parent.ShiftLockController):init(UI,remote)
require(script.Parent.CameraCollisionController):init()
require(script.Parent.TraversalController):init(UI,remote)
local TraversalMotion=require(script.Parent.TraversalMotion)
TraversalMotion:init(remote)
require(script.Parent.BalloonVendorAnimator):init()
local charging=false;local started=0;local cooldown,dashUntil=0,0
local chargeInput=nil
local currentSnapshot=nil
local currentView=nil
local balloon,receiverHighlight,receiverRing,landingMarker
local shake,impactDirection=0,Vector3.yAxis
local impactAt,impactPower=-100,0
local balloonOutline,lastVisibilityCheck,lastSkin=nil,0,nil
local balloonBlocked=false
local function stamp() return workspace:GetServerTimeNow() end
local function actorCharacter(id)
 if not id then return end
 if id < -1000 then
  local folder=workspace:FindFirstChild("DontDropBots")
  if folder then for _,model in ipairs(folder:GetChildren()) do if model:GetAttribute("DDBotId")==id then return model,model:GetAttribute("DDDisplayName") end end end
 end
 local actor=Players:GetPlayerByUserId(id)
 if actor then return actor.Character,actor.DisplayName end
end
UI.Elimination.Resolve=actorCharacter
local function direction()
 -- Launch along the crosshair ray itself. Projecting through the room onto a
 -- nearby ceiling changed the shot pitch relative to the balloon's position.
 return camera:ViewportPointToRay(camera.ViewportSize.X*.5,camera.ViewportSize.Y*.5).Direction
end

-- Never let a delayed input from a prior visit act on a new match.
local function sendInput(kind,payload)
 payload=payload or {}
 payload.Court=UI.CourtSession
 if not UI.CourtSession then payload.MatchId=UI.State.MatchId;payload.RoundId=UI.State.RoundId end
 remote:FireServer(kind,payload)
end
local function begin(input)
 if FX.Stasis then return end
 if UI.Panel or charging or stamp()<(UI.HitUntil or 0) or UIS:GetFocusedTextBox() then return end
 if not UI.CourtActive and (UI.State.Phase~="Playing" or not UI.Alive or UI.State.Receiver~=player.UserId) then return end
 chargeInput=input
 charging=true;started=stamp();UI.Charging=true;sendInput("ChargeBegin",{})
 Motion:play(player.UserId,"Charge")
end
-- Aim is sampled once for the server. Ease only the facing, never the
-- position, into the wind-up while the player can still move and strafe.
local turn
local function faceStrike()
 if not turn then return end
 local root=turn.Root
 if ShiftLock.Active or root.Parent~=player.Character or not root.Parent
  or root.Anchored or root.Parent:GetAttribute("DDTraversing") then
  turn=nil
  return
 end
 local t=math.clamp((stamp()-turn.Started)/C.ContactDelay,0,1)
 root.CFrame=CFrame.new(root.Position)*turn.From:Lerp(turn.To,t*t*(3-2*t))
 if t>=1 then turn=nil end
end
local function release(cancel)
 if not charging then return end
 chargeInput=nil
 charging=false;UI.Charging=false;Motion:stopCharge(player.UserId)
 if FX.Stasis then return end
 if cancel then sendInput("ChargeCancel",{});return end
 local power=chargePower(stamp()-started)
 local root=player.Character and player.Character:FindFirstChild("HumanoidRootPart")
 if currentSnapshot and root then
  local aim=Rules.cameraShotDirection(direction())
  if not ShiftLock.Active and not root.Anchored then
   turn={Root=root,Started=stamp(),From=root.CFrame.Rotation,To=CFrame.lookAt(Vector3.zero,Rules.forward(aim))}
  end
  local seen=currentView or currentSnapshot
  UI.HitUntil=stamp()+C.HitCooldown
  sendInput("Hit",{Direction=aim,Flight=seen.Flight,ViewTime=stream.VisibleTime,CollisionSerial=seen.CollisionSerial})
 else
  sendInput("ChargeCancel")
  return
 end
 Motion:play(player.UserId,"Hit",power)
end
UI.TrainingView=require(script.Parent.TrainingView).new(UI,function()release(true)end)
local function court(data)
 if data.Active then
  if UI.Ready or UI.State.Phase=="Playing" or UI.State.Phase=="Preparation" or UI.State.Phase=="Results" then return end
  cooldown=data.Cooldown or 0
  if UI.CourtSession==data.Session and UI.CourtEquipped==data.Equipped then return end
 else
  if not UI.CourtActive or (data.Session and data.Session~=UI.CourtSession)then return end
  cooldown=0
 end
 if UI.CourtSession~=data.Session or not data.Active then
  Scores.stop()
  dashUntil=0;UI.HitUntil=0;turn=nil
 end
 release(true)
 chargeInput=nil;UI.AbilityState=nil
 stream:reset();currentView=nil;currentSnapshot=nil
 impactAt=-100;shake=0;FX:resetEffects()
 UI.TrainingView:set(data)
end
-- Local-only Studio bridge, paired with the existing server QA bridge. It uses
-- the real input functions so network tests never approximate the render clock.
if RunService:IsStudio() then
 local hook=Instance.new("BindableFunction");hook.Name="DontDropClientQA";hook.Parent=script.Parent
 hook.OnInvoke=function(command)
  if command=="Vault" then require(script.Parent.TraversalController):activate("Vault")
  elseif command=="ChargeBegin" then begin();return charging
  elseif command=="Release" then release();return not charging
  elseif command=="CloseMenus" then UI:close();UI.Menu.Visible=false
  elseif command=="Snapshot" then return {Charging=charging,ViewTime=stream.VisibleTime,View=currentView,Phase=UI.State.Phase,Receiver=UI.State.Receiver,Alive=UI.Alive,Court=UI.CourtSession,Equipped=UI:equipped(),Cooldown=cooldown} end
 end
end
local function canUseAbility()
 if FX.Stasis then return false end
 if (not UI.CourtActive and UI.State.Phase~="Playing") or UI.Panel or UI.Menu.Visible or UI.Results.Visible or UIS:GetFocusedTextBox() then return false end
 if player.Character and player.Character:GetAttribute("DDTraversing") then return false end
 if UI.CourtActive then return true end
 for _,entry in ipairs(UI.State.Entries or {}) do if entry.Id==player.UserId then return entry.Alive==true end end
 return false
end
local function dash()
 if not canUseAbility() or stamp()<dashUntil then return end
 local root=player.Character and player.Character:FindFirstChild("HumanoidRootPart")
 local hum=player.Character and player.Character:FindFirstChildOfClass("Humanoid")
 if not root or not hum then return end
 local v=hum.MoveDirection.Magnitude>.1 and hum.MoveDirection or camera.CFrame.LookVector
 sendInput("Dash",{Direction=Rules.forward(v)});Motion:play(player.UserId,"Dash")
end
local dashHeld
local function endDash(cancel)
 if not dashHeld then return end
 dashHeld=nil
 styleFX:charging(false)
 if cancel or not canUseAbility() or stamp()<dashUntil then sendInput("DashCancel");return end
 dash()
end
local function pressDash(input)
 if dashHeld or not canUseAbility() or stamp()<dashUntil then return end
 if UI.Profile.Style~="Volt" then dash();return end
 dashHeld=input or true
 sendInput("DashBegin")
 styleFX:charging(true)
 local held=dashHeld
 task.delay(7.9,function() if held==dashHeld then endDash(true) end end)
end
local function hasActiveAbility()
 local definition=Definitions.ById[UI:equipped()]
 return definition~=nil and not definition.Passive
end
local function ability() if hasActiveAbility() and canUseAbility() then sendInput("Ability",{Direction=direction()}) end end
Controls.bind("Charge",function(_,state,input)
 if UI.Panel or UI.Results.Visible or (not UI.Alive and not UI.CourtActive) then
  if charging then release(true) end
  return Enum.ContextActionResult.Pass
 end
 if state==Enum.UserInputState.Begin and input.UserInputType==Enum.UserInputType.MouseButton1 then
  -- Selecting a HUD control should never start a swing underneath it.
  local cursor=UIS:GetMouseLocation()
  for _,object in ipairs(player.PlayerGui:GetGuiObjectsAtPosition(cursor.X,cursor.Y))do
   if object:IsA("GuiButton") then return Enum.ContextActionResult.Pass end
  end
 end
 if state==Enum.UserInputState.Begin then begin(input)
 elseif state==Enum.UserInputState.End and chargeInput and input.UserInputType==chargeInput.UserInputType then release()
 elseif state==Enum.UserInputState.Cancel then release(true) end
 return (UI.CourtActive or UI.State.Phase=="Playing") and Enum.ContextActionResult.Sink or Enum.ContextActionResult.Pass
end,Enum.UserInputType.MouseButton1,Enum.KeyCode.ButtonR2)
local function readyToAwaken()
 return UI.Profile.Style=="Phantom" and canUseAbility()
  and (player:GetAttribute("DDPhantomHits") or 0)>=Styles.PhantomHits
end
Controls.bind("Awaken",function(_,state)
 if not readyToAwaken() then return Enum.ContextActionResult.Pass end
 if state==Enum.UserInputState.Begin then sendInput("Awaken") end
 return Enum.ContextActionResult.Sink
end,Enum.KeyCode.ButtonR1)
UI.AwakenButton.Activated:Connect(function()
 if readyToAwaken() then sendInput("Awaken") end
end)
Controls.bind("Dash",function(_,state,input)
 if state==Enum.UserInputState.End or state==Enum.UserInputState.Cancel then endDash(state==Enum.UserInputState.Cancel) end
 if not canUseAbility() then return Enum.ContextActionResult.Pass end
 if state==Enum.UserInputState.Begin then pressDash(input) end
 return Enum.ContextActionResult.Sink
end,Enum.KeyCode.ButtonX)
Controls.bind("Ability",function(_,state)
 if not hasActiveAbility() or not canUseAbility() then return Enum.ContextActionResult.Pass end
 if state==Enum.UserInputState.Begin then ability() end
 return Enum.ContextActionResult.Sink
end,Enum.KeyCode.ButtonY)
UIS.WindowFocusReleased:Connect(function() release(true);endDash(true) end)
UIS.TextBoxFocused:Connect(function() release(true);endDash(true) end)
UI.TouchCharge.InputBegan:Connect(function(input) if input.UserInputType==Enum.UserInputType.Touch or input.UserInputType==Enum.UserInputType.MouseButton1 then begin(input) end end)
UIS.InputEnded:Connect(function(input) if input==chargeInput and (input.UserInputType==Enum.UserInputType.Touch or input.UserInputType==Enum.UserInputType.MouseButton1) then release() end end)
game:GetService("ProximityPromptService").PromptTriggered:Connect(function(prompt,who)
 if who and who~=player then return end
 if UI.Panel or UI.Results.Visible or UIS:GetFocusedTextBox() then return end
 local panel=prompt:GetAttribute("DontDropPanel")
 if not panel or (UI.State.Phase~="Lobby" and UI.State.Phase~="Intermission") then return end
 UI:open(panel)
end)
UI.DashButton.InputBegan:Connect(function(input)
 if input.UserInputType==Enum.UserInputType.Touch or input.UserInputType==Enum.UserInputType.MouseButton1 then pressDash(input) end
end)
UIS.InputEnded:Connect(function(input)
 if input==dashHeld then endDash(false) end
end)
UI.AbilityButton.Activated:Connect(ability)
local function bindCharacter(character)
 local humanoid=character:WaitForChild("Humanoid",10)
 local cam=workspace.CurrentCamera
 if humanoid and cam and player.Character==character and not UI.Elimination.Bar.Visible then
  cam.CameraType=Enum.CameraType.Custom
  cam.CameraSubject=humanoid
 end
end
player.CharacterAdded:Connect(bindCharacter);if player.Character then task.spawn(bindCharacter,player.Character) end
local function makeBalloon()
 balloon=BalloonVisual.create(FX.Folder)
 FX.BalloonTemplate=balloon
 balloon:SetAttribute("Ready",true)
 -- Wait for the actual lobby surfaces and equipped balloon on a cold join.
 -- A packet loss or asset outage must never hold the loading screen forever.
 local function ready() player:SetAttribute("DDBalloonReady",true) end
 task.delay(6,ready)
 task.spawn(function()
  local pending={balloon}
  local world=workspace:FindFirstChild("DontDropWorld")
  local lobby=world and world:FindFirstChild("Lobby")
  local art=lobby and lobby:FindFirstChild("Art")
  if art then table.insert(pending,art) end
  pcall(function()game:GetService("ContentProvider"):PreloadAsync(pending)end)
  ready()
 end)
 balloonOutline=BalloonVisual.createOutline(balloon,FX.Folder)
end
task.spawn(function()
 local ok,err=xpcall(makeBalloon,debug.traceback)
 if not ok then player:SetAttribute("DDClientLoadError",tostring(err):sub(1,1500));warn("DON'T DROP balloon loading failed: "..tostring(err))end
end)
local function marker(name,color)
 local p=Instance.new("Part");p.Name=name;p.Anchored=true;p.CanCollide=false;p.CanTouch=false;p.CanQuery=false;p.CastShadow=false;p.Size=Vector3.new(6,.02,6);p.Transparency=1;p.Parent=FX.Folder
 local gui=Instance.new("SurfaceGui");gui.Name="RingSurface";gui.Face=Enum.NormalId.Top;gui.CanvasSize=Vector2.new(128,128);gui.LightInfluence=0;gui.Parent=p
 local ring=Instance.new("ImageLabel");ring.Name="Ring";ring.BackgroundTransparency=1;ring.Size=UDim2.fromScale(1,1);ring.ImageColor3=color;ring.ImageTransparency=.25;ring.Parent=gui
 require(script.Parent.VisualAssetLoader).apply(ring,"ImageContent","Ring",function()
  local circle=Instance.new("Frame");circle.Name="Outline";circle.BackgroundTransparency=1;circle.Size=UDim2.fromScale(.84,.84);circle.Position=UDim2.fromScale(.08,.08);circle.Parent=ring
  local corner=Instance.new("UICorner");corner.CornerRadius=UDim.new(.5,0);corner.Parent=circle
  local stroke=Instance.new("UIStroke");stroke.Thickness=5;stroke.Parent=circle
  local function sync()stroke.Color=ring.ImageColor3;stroke.Transparency=ring.ImageTransparency end
  ring:GetPropertyChangedSignal("ImageColor3"):Connect(sync)
  ring:GetPropertyChangedSignal("ImageTransparency"):Connect(sync)
  sync()
 end)
 return p
end
receiverRing=marker("Receiver floor ring",Color3.fromRGB(255,204,78));landingMarker=marker("Balloon landing marker",Color3.fromRGB(255,90,112))
receiverHighlight=Instance.new("Highlight");receiverHighlight.FillTransparency=.88;receiverHighlight.OutlineColor=Color3.fromRGB(255,212,89);receiverHighlight.FillColor=receiverHighlight.OutlineColor;receiverHighlight.DepthMode=Enum.HighlightDepthMode.Occluded;receiverHighlight.Parent=FX.Folder
remote.OnClientEvent:Connect(function(kind,data)
 if kind~="State" and type(data)=="table" and data.MatchId then
  if data.MatchId~=UI.State.MatchId or (data.RoundId and data.RoundId~=UI.State.RoundId) then return end
 end
 if kind=="Profile" then UI:updateProfile(data);FX.Settings=data.Settings or {};Audio:setSettings(FX.Settings);ShiftLock:set(data.Settings and data.Settings.ShiftLock,false)
 elseif kind=="StyleResult" then
  if UI.StyleMenu then UI.StyleMenu:result(data)
  elseif data.Status=="Claimed" then UI:toast("+"..tostring(data.Coins or 0).." coins","gold")
  else UI:toast(data.Status or "Check your collection","blue") end
 elseif kind=="Court" then if not data.Active then endDash(true) end;court(data)
 elseif kind=="State" then
  if UI.CourtActive and data.Phase~="Lobby" and data.Phase~="Intermission" then court({Active=false})end
  local changed=data.MatchId~=UI.State.MatchId or (data.MatchId~=nil and data.RoundId~=UI.State.RoundId)
  local wasWatching=UI.Elimination.Bar.Visible
  if changed or (data.Phase=="Results" and UI.State.Phase~="Results") then
   turn=nil
   for _,entry in ipairs(UI.State.Entries or {}) do
    Motion:stopCharge(entry.Id)
    local actor=actorCharacter(entry.Id)
    if actor then TraversalMotion.Active[actor]=nil end
   end
  end
  if changed then
   FX:resetEffects()
   -- Cancel locally. Sending the last round's charge cancellation after
   -- receiving a fresh serve would apply it to the wrong balloon.
   charging=false;UI.Charging=false;started=0
   endDash(true);cooldown=0;dashUntil=0;UI.HitUntil=0;UI.AbilityState=nil
   chargeInput=nil;shake=0;impactAt=-100
   currentSnapshot=nil;currentView=nil;stream:reset()
  end
  -- Closing a reveal restores lobby lighting. Apply the arena after it.
  UI:updateState(data,Scores.transition(FX,data))
  MatchLighting.apply(data)
  if (changed or wasWatching) and not UI.Elimination.Bar.Visible and player.Character then
   task.spawn(bindCharacter,player.Character)
  end
  if UI.CourtActive then return end
  if not UI.Alive or data.Receiver~=player.UserId then release(true) end
  if data.Phase~="Playing" then
   release(true);stream:reset();currentSnapshot=nil;currentView=nil
   if not UI.CourtActive and not (UI.Lab and UI.Lab.Open) then FX:resetEffects();impactAt=-100 end
  end
 elseif kind=="Ready" then if data and UI.CourtActive then court({Active=false})end;UI.Ready=data;UI:refreshNavigation();UI.MapSelection:tick()
 elseif kind=="SpinMessage" then require(script.Parent.LuckyRewards).message(UI,data)
 elseif kind=="Roll" then UI:roll(data)
 elseif kind=="FavoritePrompt" then UI.Career:promptFavorite(data.Request)
 elseif kind=="ArenaNews" then UI.Arena:announce(data)
 elseif kind=="Toast" then UI:toast(data.Text,data.Color)
 elseif kind=="AbilityState" then UI.AbilityState=data
 elseif kind=="Cooldown" then cooldown=data.Until
 elseif kind=="VendorShop" then
  if (UI.State.Phase=="Lobby"or UI.State.Phase=="Intermission")and not UI.Results.Visible and UI.Panel~="Shop"then
   UI.Shop.Category="Balloons";UI.Shop.Filter="All";UI.Shop.Selected=UI.Profile.Skin or "Classic"
   UI:open("Shop")
  end
 elseif kind=="Traversal" then release(true)
 elseif kind=="HitCooldown" then
  if data.Court==UI.CourtSession then UI.HitUntil=data.Until end
 elseif kind=="DashCooldown" then dashUntil=data.Until;UI.DashDuration=data.Duration or C.DashCooldown
 elseif kind=="Results" then UI:results(data)
 elseif kind=="Placements" then UI:placements(data)
 elseif kind=="Eliminated" then
  release(true);chargeInput=nil;turn=nil
  if player.Character then TraversalMotion.Active[player.Character]=nil end
 elseif kind=="Pose" then
  if data.UserId~=player.UserId or (data.Action~="Hit" and data.Action~="Charge") then Motion:play(data.UserId,data.Action,data.Power,data.At) end
 elseif kind=="Effect" then
  if UI.Lab and UI.Lab.Open then return end
  if data.Court and data.Court~=UI.CourtSession then return end
  if data.Kind=="TimeStop" then
   turn=nil
   endDash(true)
   charging=false;started=0;chargeInput=nil;UI.Charging=false
   Motion:stopCharge(player.UserId)
  end
  FX:play(data)
  if data.Kind=="Hit" or data.Kind=="Bounce" then
   impactAt=stamp()
   impactDirection=data.Direction or data.Normal or Vector3.yAxis
   impactPower=data.ChargePower or data.Power or 0
   if data.Kind=="Hit" and data.UserId==player.UserId then shake=math.min(1.2,impactPower)*.12 end
  end
  Motion:effect(data)
 end
end)
snapshots.OnClientEvent:Connect(function(data)
 if data.Court~=UI.CourtSession then return end
 if not data.Court and (not data.MatchId or data.MatchId~=UI.State.MatchId or UI.State.Phase~="Playing") then return end
 if not data.Court and data.RoundId~=UI.State.RoundId then return end
 if currentSnapshot and data.Time<=currentSnapshot.Time then return end
 currentSnapshot=data;stream:push(data,stamp())
end)
RunService.PreSimulation:Connect(function(dt)
 faceStrike()
 Motion.Frozen=FX.Stasis and FX.Stasis.Frozen
 Motion:update(dt,FX.Settings)
end)
local lastMax=false
RunService:BindToRenderStep("DontDropVisuals",Enum.RenderPriority.Camera.Value+4,function(dt)
 if UI.StyleMenu and UI.StyleMenu.Revealing then return end
 local power=charging and chargePower(stamp()-started) or 0
 local preview=UI.Lab and UI.Lab.Open
 local freeze=not preview and FX.Stasis
 UI.TimeStopped=freeze
 if not preview and not freeze then
  FX:updateMovement(dt)
  FX:charge(player.Character,power,charging)
 end
 local maxPower=UI:equipped()=="Overcharge"and 2 or 1
 if power==maxPower and not lastMax then FX:sound("Ready",camera.CFrame.Position,.4) end;lastMax=power==maxPower
 local pos,velocity,active,metadata=stream:sample(stamp(),dt)
 currentView=metadata
 if freeze then
  pos,velocity,active=freeze.Target,Vector3.zero,true
 end
 local visible=(UI.CourtActive or UI.State.Phase=="Playing") and pos and active
 local receiver=UI.CourtActive and player.UserId or UI.State.Receiver
 -- Use live turn state, not the delayed flight sample. Let Time Stop own
 -- the balloon highlight until its gold effect has finished.
 local myTurn=visible and not preview and not FX.TimeView and currentSnapshot and currentSnapshot.Active
  and receiver==player.UserId and (UI.CourtActive or (UI.Alive and not UI.State.Spectating)) or false
 if balloon and balloon:GetAttribute("Ready") then
  local shown=visible and pos or Vector3.new(0,-150,0)
  velocity=velocity or Vector3.zero
  local time=freeze and freeze.Started or stamp()
  if not preview then FX:trackBall(shown,visible,velocity) end
  local skin=currentSnapshot and currentSnapshot.Skin or "Classic"
  if skin~=lastSkin then BalloonVisual.setSkin(balloon,skin);lastSkin=skin end
  BalloonVisual.flight(balloon,shown,velocity,time,impactAt,impactPower,impactDirection,FX.Settings.ReducedMotion)
  if not visible or myTurn or FX.TimeView then
   balloonBlocked=false;lastVisibilityCheck=0
  elseif time-lastVisibilityCheck>.1 then
   lastVisibilityCheck=time
   local world=workspace:FindFirstChild("DontDropWorld")
   local params=RaycastParams.new();params.FilterType=Enum.RaycastFilterType.Include;params.FilterDescendantsInstances=world and {world} or {};params.RespectCanCollide=true
   balloonBlocked=workspace:Raycast(camera.CFrame.Position,shown-camera.CFrame.Position,params)~=nil
  end
  if balloonOutline then BalloonVisual.updateOutline(balloonOutline,myTurn,balloonBlocked) end
 end
 if not freeze then
  FX.Split:update(balloon,pos,visible,currentSnapshot and currentSnapshot.Split,stamp(),stream.RenderTime,FX.Settings.ReducedMotion)
 end
 FX.Split:setTurn(myTurn)
 local character=actorCharacter(receiver);local r=character and character:FindFirstChild("HumanoidRootPart")
 -- A rig can render only one highlight reliably. Keep the ground ring
 -- during Phantom State and give the silhouette exclusive use of the rig.
 local owner=character and Players:GetPlayerFromCharacter(character)
 local aura=owner and styleFX.Active[owner]
 receiverHighlight.Adornee=visible and not (aura and aura.Awake) and character or nil
 receiverRing.Position=visible and r and r.Position-Vector3.new(0,2.9,0) or Vector3.new(0,-150,0)
 landingMarker.Position=visible and pos and Vector3.new(pos.X,.10,pos.Z) or Vector3.new(0,-150,0)
 if visible then
  local danger=pos.Y<6
  landingMarker.RingSurface.Ring.ImageColor3=danger and Color3.fromRGB(255,134,183) or Color3.fromRGB(52,48,79)
  landingMarker.RingSurface.Ring.ImageTransparency=danger and .43+.1*math.sin(stamp()*8) or .78
  local diameter=math.clamp(3.5+pos.Y*.12,3.5,7);landingMarker.Size=Vector3.new(diameter,.02,diameter)
 end
 Audio:update(dt,{Recovering=freeze~=nil,Charging=charging,Power=math.min(1,power),Phase=UI.CourtActive and "Playing" or UI.State.Phase,EndsAt=UI.State.EndsAt,BalloonPosition=visible and pos or nil,ReceiverId=receiver})
 if not FX.Settings.ReducedMotion and FX.Settings.CameraFeedback~=false then
  local target=stamp()<dashUntil-(UI.DashDuration or C.DashCooldown)+.4 and 79 or 70;camera.FieldOfView+=(target-camera.FieldOfView)*math.min(1,dt*8)
  if shake>0 and FX.Settings.CameraFeedback~=false then camera.CFrame*=CFrame.Angles(math.sin(stamp()*75)*shake*.025,math.cos(stamp()*90)*shake*.025,0) end
 else camera.FieldOfView=70 end
 shake=math.max(0,shake-dt)
 UI:update(dt,power,pos,cooldown,dashUntil,currentSnapshot and currentSnapshot.Serving)
end)
if RunService:IsStudio()then task.spawn(function()require(script.Parent.VFXLab):init(UI,FX,Motion)end)end
require(script.Parent.LobbyController):init(UI,remote)
remote:FireServer("Sync",{})
player:SetAttribute("DDClientReady",true)
print("DON'T DROP: client ready")
end,debug.traceback)
if not startupOK then
 loadingPlayer:SetAttribute("DDClientLoadError",tostring(startupError):sub(1,1500))
 warn("DON'T DROP client startup failed: "..tostring(startupError))
end
