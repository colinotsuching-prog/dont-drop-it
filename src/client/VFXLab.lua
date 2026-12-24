-- Studio-only replay stage. Nothing here sends combat or economy remotes.
local Run=game:GetService("RunService")
local Players=game:GetService("Players")
local UIS=game:GetService("UserInputService")
local Theme=require(script.Parent.UITheme)
local Kit=require(script.Parent.UIKit)
local Visual=require(script.Parent.BalloonVisual)
local Court=require(script.Parent.CourtMotion)
local Definitions=require(game.ReplicatedStorage.DontDrop.AbilityDefinitions)
local Split=require(script.Parent.BalloonSplitController)
local Scores=require(script.Parent.ScoreEffects)
local ScoreStage=require(script.Parent.ScoreStage)
local GameConfig=require(game.ReplicatedStorage.DontDrop.Config)
local K=Kit.Colors
local Rules=require(game.ReplicatedStorage.DontDrop.Rules)
local Look={Panel=K.Mist,Ink=K.Ink,Muted=K.Muted,White=K.Paper,Paper=K.Paper,Soft=K.Track,
 Purple=K.Grape,Pink=K.Red,Blue=K.Go,Sky=K.Sky,Gold=K.Sun}
local Lab={Open=false,Clock=0,Id=-880077,Origin=Vector3.new(0,6,-1500),Effect="Normal hit",Intensity=1,Angle=1,Clean=false}
local movement={"Normal hit","Medium hit","Maximum hit","Perfect save","PowerHit","MidairHit","Charge","Balloon pop","Enhanced bounce",
 "Idle","Walk","Run","Sprint","Jump","Landing","Dash","Slide","Vault","Ability","Stumble","Victory","Defeat"}
function Lab:init(ui,fx,motion)
 if not Run:IsStudio()then return end
 self.UI=ui;self.FX=fx;self.Motion=motion;ui.Lab=self
 self.Button=Theme.button(ui.Gui.Root,"VFXLabButton","VFX LAB",UDim2.new(0,16,1,-60),UDim2.fromOffset(108,42),Look.Purple,function()self:open()end)
 ui.Navigation:attachLab(self.Button)
 UIS.InputBegan:Connect(function(input,processed)
  if processed then return end
  if input.KeyCode==Enum.KeyCode.F8 then
   if self.Open then self:close() else self:open() end
  elseif self.Open and self.ScoreIndex then
   if input.KeyCode==Enum.KeyCode.C then self:setClean(not self.Clean)
   elseif input.UserInputType==Enum.UserInputType.Touch and self.Clean then self:setClean(false)
   elseif input.KeyCode==Enum.KeyCode.R then self:play(self.Effect)
   elseif input.KeyCode==Enum.KeyCode.V then self:setAngle(self.Angle%#ScoreStage.Angles+1) end
  end
 end)
 self.Root=Theme.make("Frame",{Name="VFXLabControls",Size=UDim2.fromOffset(270,550),Position=UDim2.fromOffset(14,15),BackgroundColor3=Look.Panel,Visible=false,ZIndex=50},ui.Gui.Root);Kit.corner(self.Root,Kit.Radius.Panel);Kit.outline(self.Root,Kit.Line.Panel)
 self.Scale=Theme.make("UIScale",{Scale=1},self.Root)
 self.Title=Theme.label(self.Root,"Title","VFX STUDIO",UDim2.fromOffset(16,12),UDim2.fromOffset(235,35),26,Look.Ink,true)
 self.Hint=Theme.label(self.Root,"Hint","Local previews · F8 closes",UDim2.fromOffset(16,46),UDim2.fromOffset(198,25),13,Look.Muted,false)
 self.CameraButton=Theme.button(self.Root,"Angle","",UDim2.fromOffset(16,48),UDim2.new(.55,-20,0,30),Look.Sky,function()
  self:setAngle(self.Angle%#ScoreStage.Angles+1)
 end)
 self.CameraButton.TextSize=13
 self.CleanButton=Theme.button(self.Root,"Clean",UIS.TouchEnabled and "Hide UI" or "C · Hide UI",UDim2.new(.55,4,0,48),UDim2.new(.45,-20,0,30),Look.Soft,function()self:setClean(true)end)
 self.CleanButton.TextSize=13
 self.CameraButton.Visible=false
 self.CleanButton.Visible=false
 self:setAngle(1)
 self.List=Theme.make("ScrollingFrame",{Name="Effects",BackgroundTransparency=1,Position=UDim2.fromOffset(12,87),Size=UDim2.new(1,-24,1,-244),CanvasSize=UDim2.fromOffset(0,(#movement+#Definitions.List)*46),ScrollBarThickness=4},self.Root)
 local choices=table.clone(movement);for _,d in Definitions.List do choices[#choices+1]=d.Id end
 self.List.CanvasSize=UDim2.fromOffset(0,(#Scores.Names+#choices)*46)
 self.Choices=choices
 self.ScoreButtons={}
 for i,name in Scores.Names do
  local b=Theme.button(self.List,"Score"..i,"Score  ·  "..name,UDim2.fromOffset(4,(i-1)*46),UDim2.new(1,-12,0,40),Look.Soft,function()self:play(name)end)
  b.TextSize=14
  self.ScoreButtons[i]=b
 end
 for i,name in choices do Theme.button(self.List,"Effect"..i,name,UDim2.fromOffset(4,(i-1+#Scores.Names)*46),UDim2.new(1,-12,0,40),Look.Paper,function()self:play(name)end).TextSize=14 end
 self.Replay=Theme.button(self.Root,"Replay","REPLAY",UDim2.new(0,16,1,-147),UDim2.fromOffset(110,42),Look.Blue,function()self:play(self.Effect)end)
 self.Auto=Theme.button(self.Root,"Auto","LOOP: OFF",UDim2.new(0,137,1,-147),UDim2.fromOffset(118,42),Look.Soft,function()self:setLoop(not self.Looping)end)
 self.Quality=Theme.button(self.Root,"Quality","QUALITY: HIGH",UDim2.new(0,16,1,-98),UDim2.fromOffset(239,38),Look.Soft,function()local list={"Low","Medium","High"};self.QualityIndex=(self.QualityIndex or 3)%3+1;self.FX.Settings.LowEffects=false;self.FX.Settings.VFXQuality=list[self.QualityIndex];self.Quality.Text="QUALITY: "..list[self.QualityIndex]:upper()end);self.Quality.TextSize=13
 self.Strength=Theme.button(self.Root,"Intensity","INTENSITY: 100%",UDim2.new(0,16,1,-53),UDim2.fromOffset(165,38),Look.Soft,function()local list={.35,.65,1};self.StrengthIndex=(self.StrengthIndex or 3)%3+1;self.Intensity=list[self.StrengthIndex];self.FX.Settings.VFXIntensity=self.Intensity;self.Strength.Text="INTENSITY: "..math.floor(self.Intensity*100).."%"end);self.Strength.TextSize=12
 self.CloseButton=Theme.button(self.Root,"Close","×",UDim2.new(1,-62,1,-53),UDim2.fromOffset(44,38),Look.Pink,function()self:close()end)
 self.Metrics=Theme.label(ui.Gui.Root,"VFXMetrics","",UDim2.new(.5,-140,1,-58),UDim2.fromOffset(500,38),14,Look.White,false);self.Metrics.Visible=false;self.Metrics.ZIndex=52
 local hook=Instance.new("BindableFunction");hook.Name="DontDropVFXLabQA";hook.Parent=script.Parent
 hook.OnInvoke=function(command,value)
  if command=="Open"then self:open()elseif command=="Play"then self:play(value)elseif command=="Close"then self:close()
  elseif command=="Angle" then self:setAngle(value)
  elseif command=="Clean" then self:setClean(value)
  elseif command=="Loop" then self:setLoop(value)
  elseif command=="Mythic" and game:GetService("RunService"):IsStudio() then
   local menu=self.UI.StyleMenu
   if menu and not menu.Busy and (value=="Phantom" or value=="Volt") then
    task.spawn(function()menu:result({Action="SpinStyle",Id=value,Status="Unlocked"})end)
   end
  elseif command=="Menu"then self.UI:open(value)
  elseif command=="Category"then self.UI.Shop:category(value)
  elseif command=="CloseMenu"then self.UI:close()
  elseif command=="SelectCosmetic"then self.UI.Shop:select(value)
  elseif command=="Purchase"then self.UI.Shop:act()
  elseif command=="Filter"then self.UI.Shop.Filter=value;self.UI.Shop:rebuild()
  elseif command=="Quality"then self.FX.Settings.VFXQuality=value;self.FX.Settings.LowEffects=false;self.QualityIndex=table.find({"Low","Medium","High"},value);self.Quality.Text="QUALITY: "..value:upper()
  elseif command=="ShopSnapshot"then
   local shop=self.UI.Shop;local rows={};for _,c in shop.Cards do rows[#rows+1]={Id=c.Item.Id,Position=tostring(c.Button.AbsolutePosition),Size=tostring(c.Button.AbsoluteSize),Model=(c.World and c.World:FindFirstChildOfClass("Model")~=nil or false),Sprite=c.Button:FindFirstChild("Artwork")~=nil,Text=c.Info.Text}end
   return {Panel=self.UI.Panel,Selected=shop.Selected,Action=shop.Action.Text,Coins=self.UI.Profile.Coins,Skin=self.UI.Profile.Skin,ScoreEffect=self.UI.Profile.ScoreEffect,Category=shop.Category,ScoreHero=shop.ScoreView~=nil,Cards=rows,Hero=shop.Model~=nil,Viewport=tostring(workspace.CurrentCamera.ViewportSize)}
  end
  local action=self.Motion.Actions[self.Id] or self.Motion.Charges[self.Id]
  local clip=action and Court.Clips[action.Name]
  local marker=self.Marker or ""
  if clip and marker=="" then
   local t=workspace:GetServerTimeNow()-action.Started
   if clip.Loop then t=t%clip.Duration end
   local latest=-1
   for label,stamp in pairs(clip.Markers) do
    if stamp<=t and stamp>latest then latest=stamp;marker=label end
   end
  end
  return {Action=action and action.Name or "None",Marker=marker,ContactAt=self.ContactAt,
   Scores=Scores.Names,ScoreIndex=self.ScoreIndex,Angle=self.Angle,Clean=self.Clean,Loop=self.Looping,
   Bounced=self.Bounced,Popped=self.Popped,ImpactPower=self.ImpactPower,Open=self.Open,Ready=self.Balloon~=nil and self.Character~=nil,Effect=self.Effect,Choices=self.Choices,Stats=self.FX.Runtime:stats(),Failures=require(script.Parent.VisualAssetLoader).Failures}
 end
 Run:BindToRenderStep("DontDropVFXLab",Enum.RenderPriority.Camera.Value+20,function(dt)self:update(dt)end)
 return self
end
function Lab:setAngle(index)
 if not ScoreStage.Angles[index] then return end
 self.Angle=index
 self.AngleAt=os.clock()
 self.CameraButton.Text=(UIS.TouchEnabled and "" or "V · ")..ScoreStage.Angles[index]
end
function Lab:setClean(enabled)
 if not self.Open then return end
 self.Clean=enabled==true
 self.Root.Visible=not self.Clean
 self.Metrics.Visible=not self.Clean
end
function Lab:setLoop(enabled)
 self.Looping=enabled==true
 self.Auto.Text=self.Looping and "LOOP: ON" or "LOOP: OFF"
end
function Lab:open()
 if self.Open then return end
 if self.UI.State.Phase=="Playing"or self.UI.State.Phase=="Preparation"then self.UI:toast("Open the VFX lab from the lobby.");return end
 self.UI:close();self.Open=true;self.UI.Panel="VFXLab";self.UI:refreshNavigation();self.Root.Visible=true;self.Metrics.Visible=true;self.Button.Visible=false
 local camera=workspace.CurrentCamera;self.Camera={Type=camera.CameraType,CF=camera.CFrame,Focus=camera.Focus,Subject=camera.CameraSubject,FOV=camera.FieldOfView};self.SavedSettings=table.clone(self.FX.Settings);self.FX.Settings=table.clone(self.FX.Settings)
 local quality=self.FX.Settings.LowEffects and "Low" or self.FX.Settings.VFXQuality or "High"
 self.QualityIndex=table.find({"Low","Medium","High"},quality) or 3
 self.Quality.Text="QUALITY: "..quality:upper()
 self.Intensity=self.FX.Settings.VFXIntensity or 1
 self.StrengthIndex=table.find({.35,.65,1},self.Intensity) or 3
 self.Strength.Text="INTENSITY: "..math.round(self.Intensity*100).."%"
 camera.CameraType=Enum.CameraType.Scriptable
 local stage=Instance.new("Model");stage.Name="DontDropVFXPreviewStage";stage.Parent=workspace;self.Stage=stage
 self.SplitPreview=Split.new(stage)
 local floor=Instance.new("Part");floor.Name="Preview floor";floor.Size=Vector3.new(240,.4,240);floor.Position=self.Origin-Vector3.new(0,3.2,0);floor.Color=Color3.fromRGB(44,53,81);floor.Material=Enum.Material.SmoothPlastic;floor.Anchored=true;floor.CanCollide=false;floor.CanTouch=false;floor.CanQuery=true;floor.Parent=stage
 -- A low-contrast measured floor makes range, speed and hand contact easy to read.
 local grid=Instance.new("SurfaceGui")
 grid.Face=Enum.NormalId.Top;grid.SizingMode=Enum.SurfaceGuiSizingMode.FixedSize
 grid.CanvasSize=Vector2.new(1920,1920);grid.LightInfluence=.35;grid.Parent=floor
 for i=1,59 do
  for _,axis in {"X","Y"} do
   local line=Instance.new("Frame")
   line.BorderSizePixel=0;line.BackgroundColor3=Color3.fromHex("92A8DC")
   line.BackgroundTransparency=i%5==0 and .72 or .87
   line.Size=axis=="X" and UDim2.new(1,0,0,1) or UDim2.new(0,1,1,0)
   line.Position=axis=="X" and UDim2.fromScale(0,i/60) or UDim2.fromScale(i/60,0)
   line.Parent=grid
  end
 end
 if table.find(Scores.Names,self.Effect) then self:play(self.Effect) end
 task.spawn(function()
  local character=Players.LocalPlayer.Character or Players.LocalPlayer.CharacterAdded:Wait()
  local root=character:WaitForChild("HumanoidRootPart",10)
  local humanoid=character:WaitForChild("Humanoid",10)
  local readyUntil=os.clock()+15
  while character.Parent and not character:GetAttribute("DDStandardAvatar") and os.clock()<readyUntil do
   if not self.Open or self.Stage~=stage then return end
   task.wait(.1)
  end
  if not self.Open or self.Stage~=stage then return end
  if not root or not humanoid or not character:GetAttribute("DDStandardAvatar") then self.UI:toast("Character preview is not ready. Reopen the VFX lab.");return end
  local archivable=character.Archivable;character.Archivable=true;local clone=character:Clone();character.Archivable=archivable
  for _,o in clone:GetDescendants()do if o:IsA("LuaSourceContainer")then o:Destroy()elseif o:IsA("BasePart")then o.CanCollide=false;o.CanTouch=false;o.CanQuery=false end end
  clone.HumanoidRootPart.Anchored=true;clone:PivotTo(CFrame.lookAt(self.Origin,self.Origin+Vector3.new(0,0,-1)));clone.Parent=stage
  if not self.Open then clone:Destroy();return end
  self.Character=clone;self.Motion:bind({UserId=self.Id},clone);local balloon=Visual.create(nil,self.UI.Profile.Skin);if not self.Open or self.Stage~=stage then balloon:Destroy();return end;balloon.Parent=stage;self.Balloon=balloon;self.Balloon.WorldPivot=CFrame.identity;balloon:SetAttribute("Ready",true)
  if not self.ScoreIndex then self:play(self.Effect) end
 end)
end
local V=Vector3.new
local forward=V(0,0,-1)
local hits={["Normal hit"]=.15,["Medium hit"]=.55,["Maximum hit"]=1,["Perfect save"]=.65,PowerHit=1,MidairHit=.65}
local armed={BalloonSplit=true,WallBounce=true,SuperHit=true,ChaosHit=true,Curveball=true}
local lifetime={GravityFlip=1.4,BalloonFreeze=1.2,BlackHole=1.8,TimeStop=Definitions.ById.TimeStop.Duration,LongArms=GameConfig.ReachDuration}
local pace={Walk=6,Run=10,Sprint=14}
local function actorPosition(p,name,t)
 if name=="Dash" or name=="QuickDash" then return p+forward*6*(1-(1-math.min(t/.34,1))^2) end
 if name=="Teleport" then return p+forward*6 end
 if name=="Slide" then return p+forward*math.min(t/.72,1)*5-Vector3.yAxis*math.sin(math.pi*math.min(t/.72,1)) end
 if name=="Vault" or name=="DoubleJump" or name=="Jump" or name=="MidairHit" then
  local alpha=math.min(t/.66,1)
  return p+V(0,math.sin(math.pi*alpha)*2,(name=="Vault" or name=="DoubleJump") and -alpha*4 or 0)
 end
 if pace[name] then return p+forward*(math.min(t,1.55)-.775)*pace[name] end
 return p
end

function Lab:play(name)
 name=name or self.Effect
 self.Effect=name
 if not self.Open then return end
 local index=table.find(Scores.Names,name)
 if self.ScoreIndex then
  Scores.stop()
  if not index then self:setClean(false) end
 end
 self.ScoreIndex=index
 self.CameraButton.Visible=index~=nil
 self.CleanButton.Visible=index~=nil
 self.Hint.Visible=index==nil
 for i,b in self.ScoreButtons do b.BackgroundColor3=i==index and Look.Gold or Look.Soft end
 self.FX:resetEffects()
 self.SplitPreview:clear()
 self.SplitState,self.ImpactAt,self.ImpactPower=nil,nil,nil
 self.Marker,self.ContactAt,self.Popped,self.Bounced,self.Swing=nil,nil,false,false,nil
 self.LoopAt=nil
 -- A separate court stays out of shot of the motion rig. Scores can be
 -- replayed even while the avatar is loading and share the live timeline.
 if index then
  if not self.ScoreCourt then
   self.ScoreCourt=ScoreStage.new(self.Stage,self.Origin+V(0,-3,-300))
   self.AngleAt=os.clock()
  end
  self.Motion:unbind(self.Id)
  self.FX:trackBall(self.Origin,false)
  self.PlayAt=os.clock()
  self.LoopAt=Scores.Duration+.28
  Scores.play(self.FX,{Index=index,Point=self.ScoreCourt.Point,Radius=38.48,Height=32,Preview=true})
  return
 end
 if not self.Character or not self.Balloon then return end
 self.PlayAt=os.clock()
 self.LoopAt=2.25
 self.NextWind=.24
 self.Balloon.Parent=self.Stage
 local ch,p=self.Character,self.Origin
 self.Motion:unbind(self.Id)
 ch:SetAttribute("DDTraversing",nil)
 ch:SetAttribute("DDReachStarted",nil)
 ch:SetAttribute("DDReachUntil",nil)
 self.Motion:bind({UserId=self.Id},ch)
 local start=actorPosition(p,name,0)
 ch:PivotTo(CFrame.lookAt(start,start+forward))
 local target=p+V(.85,1.2,-3.4)
 if name=="QuickDash" or name=="Teleport" or name=="LongArms" then target+=forward*6 end
 if name=="MidairHit" then target+=Vector3.yAxis*2 end
 self.Target=target
 self.ImpactDirection=V(.02,.52,-1).Unit
 local now=workspace:GetServerTimeNow()
 local data={Kind=name,Position=start,Direction=forward,UserId=self.Id,Character=ch,Target=target,Origin=p,Power=.8,Duration=.66}
 self.FX:trackBall(target,true)
 if hits[name] then
  self.Swing={Power=hits[name],Start=name=="MidairHit" and .2 or 0,Perfect=name=="Perfect save"}
  if name=="MidairHit" then self.Motion:play(self.Id,"Jump")
  else self.Motion:play(self.Id,"Hit",hits[name]);self.Swing.Started=true end
 elseif name=="Balloon pop" or name=="Enhanced bounce" then
  self.Motion:play(self.Id,"Idle")
 elseif name=="Charge" or name=="Overcharge" then
  self.Motion:play(self.Id,"Charge")
  self.Swing={Power=name=="Overcharge" and 2 or 1,Ability=name=="Overcharge" and name or nil,Start=GameConfig.ChargeTime}
  self.LoopAt=GameConfig.ChargeTime+2.25
 else
  if name=="LongArms" then self.LoopAt=lifetime[name]+.65;ch:SetAttribute("DDReachStarted",now);ch:SetAttribute("DDReachUntil",now+lifetime[name]) end
  if armed[name] then
   self.Swing={Power=name=="SuperHit" and 1 or .8,Ability=name,Start=.6-GameConfig.ContactDelay}
   self.LoopAt=name=="BalloonSplit" and GameConfig.SplitDuration+1 or 2.75
   data.Until=now+5
  elseif lifetime[name] then data.Until=now+lifetime[name] end
  if name=="TimeStop" then
   data.Started=now
   data.PreviewBalloon=self.Balloon
   self.LoopAt=lifetime.TimeStop+1
  elseif name=="Portal" then
   self.FX:play({Kind="PortalLink",UserId=self.Id,Character=ch,Position=target+forward*6,Target=target,Direction=-forward})
  elseif name=="Defeat" then data.Kind="Elimination"
  elseif name=="Stumble" then data.Kind="Landing"
  elseif name=="Jump" then data.Position=p-Vector3.yAxis*2.65 end
  self.Motion:play(self.Id,name,.8)
  if name=="Idle" then self.LoopAt=4.2 end
  if name=="DoubleJump" then
   local vault=table.clone(data);vault.Kind="Vault";self.FX:play(vault)
  end
  if name~="Idle" and name~="Walk" and name~="Run" and name~="Ability" and name~="Slide" then self.FX:play(data) end
 end
end

function Lab:stepSwing(t,now)
 local swing=self.Swing
 if not swing or self.ImpactAt then return end
 if t<swing.Start then
  if self.Effect=="Overcharge" or self.Effect=="Charge" then self.FX:charge(self.Character,swing.Power*t/swing.Start,true) end
  return
 end
 if not swing.Started then
  swing.Started=true
  self.FX:charge(self.Character,0,false)
  self.Motion:play(self.Id,"Hit",swing.Power)
  return
 end
 -- The motion layer evaluates in PreSimulation. Wait until the real hand
 -- has reached the Blender contact key, even on a low-frame-rate preview.
 local action=self.Motion.Actions[self.Id]
 if not action or not action.ContactAt then return end
 self.ContactAt=action.ContactAt
 self.Marker="Contact"
 self.ImpactAt=now
 self.ImpactPower=swing.Power
 local hand=self.Character:FindFirstChild("RightHand")
 if hand then self.Target=hand.Position+forward*1.52 end
 local data={Kind="Hit",Character=self.Character,UserId=self.Id,Position=self.Target,Direction=self.ImpactDirection,
  Power=math.min(1,swing.Power),ChargePower=swing.Power,Ability=swing.Ability,Perfect=swing.Perfect,At=action.ContactAt}
 self.Motion:effect(data)
 self.FX:trackBall(self.Target,true)
 self.FX:play(data)
 if swing.Perfect then self.UI:perfectSave() end
 if swing.Ability=="BalloonSplit" then
  local stamp=workspace:GetServerTimeNow()
  self.SplitState={Id=tostring(stamp),Started=stamp,Until=stamp+GameConfig.SplitDuration,Right=Vector3.xAxis,
   Origin=self.Target,Velocity=forward*18+V(0,9,0),FloorY=self.Origin.Y-3,Preview=true}
 end
end

local function arc(t,power,name)
 local u=math.min(t/1.75,1)
 local depth=(1-(1-u)^2)*(5+math.min(1.3,power)*4)
 local side=0
 if name=="Curveball" then side=math.sin(u*math.pi*.8)*5
 elseif name=="ChaosHit" then side=math.asin(math.sin(math.min(.8125,u)*8*math.pi))*2.18-math.max(0,u-.8125)*33
 elseif name=="WallBounce" then depth=5-math.abs(depth-5) end
 local y=math.sin(u*math.pi)*(2.8+math.min(power,1.35)*2)
 if name=="BalloonSplit" then y+=math.sin(t*4)*.3 end
 return V(side,y,-depth)
end

function Lab:stepBall(dt,t,now)
 local name=self.Effect
 local position=self.Target
 local velocity=Vector3.zero
 local launch
 if self.ImpactAt then
  local age=now-self.ImpactAt
  local offset=arc(age,self.ImpactPower,name)
  position+=offset
  velocity=(arc(age+.005,self.ImpactPower,name)-offset)*200
  -- The preview arc is slower than a rally. Give the trail the real shot speed.
  if velocity.Magnitude>.1 then launch=velocity.Unit*Rules.speed(self.ImpactPower)*math.exp(-GameConfig.Drag*age) end
  if name=="WallBounce" and velocity.Z>0 and not self.Bounced then
   self.Bounced=true
   self.FX:play({Kind="Bounce",Position=position,Normal=-forward,Contact=position+forward*1.5,Enhanced=true,Power=1})
  end
 elseif name=="Balloon pop" then
  local u=math.min(1,t/.56)
  position+=V(0,2-3.32*u*u,0)
  velocity=V(0,-11.85*u,0)
  if u>=1 and not self.Popped then
   self.Popped=true;self.Marker="Pop"
   self.FX:play({Kind="BalloonLanding",Position=position,Balloon=self.Balloon})
   self.Balloon.Parent=nil
  end
 elseif name=="Enhanced bounce" then
  local u=math.min(t,1.15)
  position+=forward*(4.2-12*math.abs(u-.35))
  velocity=forward*(u<.35 and 12 or u<1.15 and -12 or 0)
  if t>=.35 and not self.Bounced then
   self.Bounced=true;self.Marker="Bounce"
   self.FX:play({Kind="Bounce",Position=position,Normal=-forward,Contact=position+forward*1.5,Enhanced=true,Power=1})
  end
 elseif name=="GravityFlip" then position+=Vector3.yAxis*math.min(4,t*3)
 elseif name=="TimeStop" then position+=forward*math.max(0,t-lifetime.TimeStop)*5
 elseif name=="BlackHole" then position+=forward*math.max(0,4-t*4)
 elseif name=="Portal" and t<.15 then position+=forward*6 end
 local visible=not self.Popped and not pace[name] and name~="Dash" and name~="Slide" and name~="Vault" and name~="DoubleJump"
 self.FX:trackBall(position,visible,launch)
 if visible then
  Visual.flight(self.Balloon,position,velocity,self.FX.Stasis and self.FX.Stasis.Started or now,self.ImpactAt,self.ImpactPower,self.ImpactDirection,self.FX.Settings.ReducedMotion)
 elseif self.Balloon.Parent then self.Balloon.Parent=nil end
 self.SplitPreview:update(self.Balloon,position,visible,self.SplitState,workspace:GetServerTimeNow(),nil,self.FX.Settings.ReducedMotion)
end

function Lab:layout(vp)
 local portrait=vp.Y>vp.X and self.ScoreIndex~=nil
 if self.LayoutSize==vp and self.Portrait==portrait and self.LayoutClean==self.Clean then return portrait end
 self.LayoutSize,self.Portrait,self.LayoutClean=vp,portrait,self.Clean
 local compact=portrait or vp.Y<500
 local factor=compact and math.clamp((vp.Y-20)/392,.72,.92) or 1
 self.Scale.Scale=factor
 self.Root.AnchorPoint=portrait and Vector2.new(.5,1) or Vector2.zero
 self.Root.Position=portrait and UDim2.new(.5,0,1,-9) or UDim2.fromOffset(14,10)
 self.Root.Size=UDim2.fromOffset(portrait and (vp.X-24)/factor or 270,portrait and 280 or math.min(550,(vp.Y-20)/factor))
 self.Title.Visible=not compact
 self.Hint.Position=UDim2.fromOffset(16,compact and 15 or 46)
 self.CameraButton.Position=UDim2.fromOffset(16,compact and 12 or 48)
 self.CameraButton.Size=UDim2.new(.55,compact and -50 or -20,0,32)
 self.CleanButton.Position=UDim2.new(.55,compact and -22 or 4,0,compact and 12 or 48)
 self.CleanButton.Size=UDim2.new(.45,compact and -40 or -20,0,32)
 self.CloseButton.Position=compact and UDim2.new(1,-52,0,12) or UDim2.new(1,-62,1,-53)
 self.CloseButton.Size=UDim2.fromOffset(compact and 38 or 44,compact and 32 or 38)
 self.List.Position=UDim2.fromOffset(12,compact and 54 or 87)
 self.List.Size=UDim2.new(1,-24,1,compact and -162 or -244)
 self.Replay.Position=UDim2.new(0,16,1,compact and -99 or -147)
 self.Replay.Size=UDim2.new(.5,-20,0,42)
 self.Auto.Position=UDim2.new(.5,4,1,compact and -99 or -147)
 self.Auto.Size=UDim2.new(.5,-20,0,42)
 self.Quality.Position=UDim2.new(0,16,1,compact and -50 or -98)
 self.Quality.Size=compact and UDim2.new(.5,-20,0,38) or UDim2.new(1,-32,0,38)
 self.Strength.Position=compact and UDim2.new(.5,4,1,-50) or UDim2.new(0,16,1,-53)
 self.Strength.Size=compact and UDim2.new(.5,-20,0,38) or UDim2.new(1,-86,0,38)
 self.Strength.TextSize=compact and 11 or 12
 self.Quality.TextSize=compact and 11 or 13
 self.Metrics.Visible=not self.Clean and not portrait and vp.X>610
 self.Metrics.Position=UDim2.new(0,self.Root.AbsoluteSize.X+30,1,-48)
 self.Metrics.Size=UDim2.new(1,-self.Root.AbsoluteSize.X-50,0,36)
 return portrait
end

function Lab:update(dt)
 if not self.Open then return end
 local now=os.clock()
 local elapsed=now-(self.PlayAt or now)
 local camera=workspace.CurrentCamera;camera.CameraType=Enum.CameraType.Scriptable
 local vp=self.UI.Gui.Root.AbsoluteSize
 local portrait=self:layout(vp)
 if self.ScoreIndex then
  local left=self.Root.Visible and not portrait and (self.Root.AbsolutePosition.X+self.Root.AbsoluteSize.X) or 0
  local bottom=self.Root.Visible and portrait and self.Root.AbsoluteSize.Y+16 or 0
  self.ScoreCourt:frame(camera,self.Angle,now-self.AngleAt,left,bottom)
  self.Metrics.Text=self.Effect.."  ·  "..ScoreStage.Angles[self.Angle]..(UIS.TouchEnabled and "  ·  Tap to restore UI" or "  ·  R replay   V view   C controls   F8 exit")
  if self.Looping and elapsed>self.LoopAt then self:play(self.Effect) end
  return
 end
 camera.FieldOfView=vp.X<800 and 55 or 47
 local focus=self.Origin+V(0,.68,-3.6)
 if self.Effect=="BalloonSplit" then
  focus=self.Origin+V(0,.55,-6)
  camera.CFrame=CFrame.lookAt(focus+V(6,6,26),focus)*CFrame.new(-3,0,0)
 else
 if pace[self.Effect] then focus=self.Origin end
 camera.CFrame=CFrame.lookAt(focus+V(15.2,5,-5.5),focus)*CFrame.new(-2.5,0,0)
 end
 camera.Focus=CFrame.new(focus)
 if self.Character and self.Balloon then
  local p=actorPosition(self.Origin,self.Effect,elapsed)
  self.Character:PivotTo(CFrame.lookAt(p,p+forward))
  if self.Effect=="Sprint" and elapsed>=self.NextWind and elapsed<1.55 then
   self.NextWind=elapsed+.24
   self.FX:play({Kind="Sprint",Position=p,Direction=forward,Character=self.Character,UserId=self.Id})
  end
  self:stepSwing(elapsed,now)
  self:stepBall(dt,elapsed,now)
 end
 local stats=self.FX.Runtime:stats();self.Metrics.Text=self.Effect.."  ·  "..stats.Active.." emitters  ·  "..stats.Shapes.." shapes  ·  "..stats.Scraps.." scraps  ·  "..stats.Meshes.." meshes  ·  "..stats.Lights.." lights"
 if self.Looping and self.LoopAt and elapsed>self.LoopAt then self:play(self.Effect)end
end
function Lab:close()
 if not self.Open then return end
 if self.ScoreIndex then Scores.stop() end
 self.ScoreCourt,self.ScoreIndex,self.LoopAt=nil,nil,nil
 self.Clean=false
 self.LayoutSize=nil
 self.FX:resetEffects()
 if self.Balloon and not self.Balloon.Parent then self.Balloon:Destroy() end
 self.Marker,self.ContactAt,self.Swing,self.ImpactAt,self.ImpactPower=nil,nil,nil,nil,nil
 self.Bounced,self.Popped=false,false
 self.Open=false;self.Root.Visible=false;self.Metrics.Visible=false;self.Button.Visible=not self.UI.CourtActive;self.Motion:unbind(self.Id);self.Character=nil;self.Balloon=nil
 if self.SplitPreview then self.SplitPreview:clear();self.SplitPreview=nil end;self.SplitState=nil
 if self.Stage then self.Stage:Destroy();self.Stage=nil end
 local c=workspace.CurrentCamera;if self.Camera then c.CameraType=self.Camera.Type;c.CameraSubject=self.Camera.Subject;c.CFrame=self.Camera.CF;c.Focus=self.Camera.Focus;c.FieldOfView=self.Camera.FOV end
 if self.SavedSettings then self.FX.Settings=self.SavedSettings end
 self.UI.Panel=nil;self.UI:refreshNavigation()
end
return Lab
