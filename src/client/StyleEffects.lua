-- Cosmetic client presentation only. Hits, transformations and dash distances
-- come from the server. All short-lived effects share the existing VFX budget.
local Players=game:GetService("Players")
local Run=game:GetService("RunService")
local Styles=require(game.ReplicatedStorage.DontDrop.StyleConfig)
local dashDuration=require(game.ReplicatedStorage.DontDrop.Config).DashDuration
local Controls=require(script.Parent.KeybindController)
local UIS=game:GetService("UserInputService")
local Theme=require(script.Parent.UITheme)
local FX=require(script.Parent.Effects)
local Art=require(script.Parent.VFXCompositions)
local Placement=require(script.Parent.VFXPlacement)
local localPlayer=Players.LocalPlayer
local Aura=require(script.Parent.StyleAura)
local Lightning=require(script.Parent.StyleLightning)
local Effects={}
Effects.__index=Effects
local hex,px,make=Color3.fromHex,UDim2.fromOffset,Theme.make
local white,lime,cyan,gold=hex("FFFFFF"),hex("7FFF57"),hex("45EFFF"),hex("FFE058")
local electric=hex("2686FF")
local up=Vector3.yAxis
local function meter(ui)
 local box=make("Frame",{Name="StyleMeter",BackgroundColor3=hex("0D0A22"),BackgroundTransparency=.1,
  Size=px(252,56),Visible=false,AnchorPoint=Vector2.new(1,0)},ui.Hud)
 Theme.corner(box,11)
 local rim=Theme.stroke(box,white,2,.09)
 local scale=make("UIScale",{},box)
 local function label(name,x,width,align)
  return make("TextLabel",{Name=name,BackgroundTransparency=1,Position=px(x,4),Size=px(width,23),
   Text="",TextColor3=white,TextXAlignment=align,TextSize=16,FontFace=Theme.Fonts.Heading},box)
 end
 local title=label("Technique",12,156,Enum.TextXAlignment.Left)
 local status=label("Progress",158,82,Enum.TextXAlignment.Right)
 local track=make("Frame",{Name="Track",Position=px(12,31),Size=px(228,14),BackgroundColor3=hex("293446")},box)
 Theme.corner(track,4)
 local fill=make("Frame",{Name="DashCharge",BackgroundColor3=white,Size=UDim2.fromScale(0,1)},track)
 Theme.corner(fill,4)
 local gradient=make("UIGradient",{Color=ColorSequence.new(hex("D2EDFF"),white)},fill)
 local arrows=label("Chevrons",175,55,Enum.TextXAlignment.Center)
 arrows.Text="❯❯❯";arrows.TextSize=14
 local activate=make("TextButton",{Name="Awaken",BackgroundTransparency=1,Text="",Visible=false,
  Size=UDim2.fromScale(1,1),ZIndex=5},box)
 ui.AwakenButton=activate
 local segments={}
 for i=1,Styles.PhantomHits do
  local seg=make("Frame",{Name="Segment"..i,BackgroundColor3=lime},track)
  Theme.corner(seg,3);segments[i]=seg
 end
 local function size()
  local screen=ui.Hud.AbsoluteSize
  local compact=screen.Y<510 or screen.X<720
  scale.Scale=math.clamp(math.min(screen.X*.32/252,screen.Y/610),.64,1.12)
  -- The compact header leaves its center free for turn and range hints.
  box.Position=UDim2.new(1,-12,0,screen.X<565 and 108 or compact and 62 or 78)
 end
 size()
 ui.Hud:GetPropertyChangedSignal("AbsoluteSize"):Connect(size)
 return function(stamp,charge)
  local style=localPlayer:GetAttribute("DDStyle") or ui.Profile.Style
  local volt=style=="Volt"
  box.Visible=ui.Dock.Root.Visible and not ui.Panel and (volt or style=="Phantom")
  if not box.Visible then return end
  local reduced=ui.Profile.Settings.ReducedMotion
  local color=volt and white or lime
  rim.Color=color;status.TextColor3=color
  fill.Visible=volt and charge>0;arrows.Visible=volt
  track.BackgroundTransparency=volt and 0 or 1
  local left=localPlayer:GetAttribute("DDPhantomLeft") or 0
  local count=left>0 and Styles.PhantomDuration or Styles.PhantomHits
  local progress=left>0 and left or localPlayer:GetAttribute("DDPhantomHits") or 0
  local width=(228+4)/count
  for i,seg in segments do
   seg.Visible=not volt and i<=count
   if seg.Visible then
    seg.Size=px(width-4,14);seg.Position=px((i-1)*width,0)
    seg.BackgroundColor3=i<=progress and lime:Lerp(white,.2*i/count) or hex("1D443F")
   end
  end
  activate.Visible=not volt and left==0 and progress>=count
  if volt then
   title.Text="THUNDER DASH"
   status.Text=charge>0 and ("%d%%"):format(math.round(100*charge)) or "HOLD"
   fill.Size=UDim2.fromScale(charge,1)
   gradient.Offset=Vector2.new(reduced and 0 or stamp*1.25%2-1,0)
   arrows.Position=px(reduced and 175 or 171+stamp*12%8,26)
  elseif activate.Visible then
   local input=UIS.PreferredInput
   title.Text="AWAKEN NOW"
   status.Text=input==Enum.PreferredInput.Touch and "TAP" or input==Enum.PreferredInput.Gamepad and "RB" or Controls.label("Awaken")
  else
   title.Text=left>0 and "PHANTOM STATE" or "AWAKENING"
   status.Text=("%d/%d HITS"):format(progress,count)
  end
 end
end

-- Four quarter-circle Beziers trace an actual impact plane from any angle.
local function ring(R,frame,color,radius,duration,thickness)
 local p=R:anchor(frame.Position)
 if not p then return end
 p.CFrame=frame
 local nodes,arcs={},{}
 for i=1,4 do
  local node=Instance.new("Attachment")
  node.CFrame=CFrame.Angles(0,0,i*math.pi*.5)
  node.Parent=p;nodes[i]=node
 end
 for i,node in nodes do
  arcs[i]=make("Beam",{Attachment0=node,Attachment1=nodes[i%4+1],Color=ColorSequence.new(color),
   LightEmission=.8,Width0=0,Width1=0,Segments=8,FaceCamera=true},p)
 end
 R:job(duration,function(t)
  local r=radius*(1-.89*(1-t)^3)
  local alpha=NumberSequence.new(R:transparency(.12+.88*t^1.7))
  local width=thickness*(1-t)^.62
  for i,arc in arcs do
   local node=nodes[i]
   node.Position=-node.CFrame.UpVector*r
   arc.CurveSize0=r*.552285;arc.CurveSize1=r*.552285
   arc.Width0=width;arc.Width1=width;arc.Transparency=alpha
  end
 end,function()R:release(p)end)
end

local function speedLines(R,p,d,color)
 local frame=Art.frame(p,d)
 for i=1,5 do
  local v=frame.RightVector*math.cos(i*2.4)+frame.UpVector*math.sin(i*2.4)
  local tip=p+v*(1+i%2*.65)+d*1.3
  R:beam(tip,tip-d*(4+i*.8),color,.13,.22+i*.017,.08,"FluxRibbon")
 end
end

local function hit(R,id,char,p,d,color,awake)
 local cf=Art.frame(p,d)
 if id=="Kairo" or FX.Settings.ReducedMotion then
  ring(R,cf,color,2.8,.27,.095)
 elseif id=="Flint" then
  R:emit("Spark",p,color,14,19,.24,.54,up,{Acceleration=-up*21,Spread=Vector2.new(75,75),Velocity=true})
  R:wave("PressureCrown",cf,color,.4,1.18)
  FX:sound("HitBass",p,.56,.43)
 elseif id=="Zen" then
  R:emit("AuraFlipbook",p,color,1,0,2.7,.44,d)
  ring(R,cf,color,2.6,.49,.17)
 elseif id=="Aero" or id=="Mako" then
  local water=id=="Mako"
  for i=1,2 do
   R:orbit(p,color:Lerp(white,i*.14),water and .55 or 2.25,.51,
    {Axis=d,Height=water and -6 or -3.6,Turns=water and .48 or 1.3,Phase=i*math.pi,EndRadius=water and 1.7 or .43,
     Texture=water and "FluxRibbon" or "Wind",Width=water and .86 or .56})
  end
  if water then R:emit("Frost",p,color,8,9,.22,.56,d,{Acceleration=-up*19,Spread=Vector2.new(60,60)}) end
 elseif id=="Echo" then
  for i=1,3 do
   ring(R,cf+d*((i-1)*.8),color:Lerp(white,i*.1),1.4+i*.86,.28+i*.1,.15)
  end
 elseif id=="Dash" then
  speedLines(R,p,d,color)
  if char then R:afterimages(char,d,color,char:GetPivot().Position-d*.6) end
 elseif id=="Rook" then
  Art.spokes(R,cf,color,5.4,7,false)
  R:emit("RiftBloom",p,color,1,0,5,.32,d)
 elseif id=="Atlas" then
  ring(R,cf,color,4.6,.46,.19)
  ring(R,Art.frame(p,up),color,3.6,.38,.12)
  R:wave("PressureCrown",cf,color,.37,.96)
 elseif id=="Nova" then
  Art.spokes(R,cf,gold,5.5,8,false)
  R:emit("FireFlipbook",p,hex("FF762B"),2,2,3.3,.44,up)
  R:orbit(p,gold,.55,.39,{Axis=d,Turns=.82,EndRadius=2.4,Width=.62})
  R:light(p,color)
 elseif id=="Volt" then
  ring(R,cf,cyan,2.5,.22,.09)
  for _,side in {-1,1} do
   R:discharge(p,p+cf.RightVector*3.8*side+up*side,side<0 and cyan or electric,.11)
  end
 elseif id=="Phantom" then
  R:emit("InkPlume",p,color,1,0,awake and 5.1 or 2.6,.43,d,{Smoke=true,Opacity=.43,Light=.25})
  if awake then
   Art.spokes(R,cf,color,5.3,6,false)
   Art.burst(R,p,d,color,5.1,.36)
   ring(R,cf,color,3.8,.36,.15)
  end
 end
end

-- These ribbons follow the actual root, including curved mounts. Stop
-- sampling before the next teleport and let the charged filaments decay.
local function electricTrail(root,charge)
 local duration=dashDuration+(dashDuration+.073)*charge
 for _,side in {-1,1} do
  local function attachment(y)
   return make("Attachment",{Name="VoltWake",Position=Vector3.new(side*.83,y+side*.46,0)},root)
  end
  local a,b=attachment(-.38),attachment(.38)
  local trail=make("Trail",{Name="ThunderDash",Attachment0=a,Attachment1=b,FaceCamera=true,
   LightInfluence=0,LightEmission=1,Lifetime=.24+charge*.12,MinLength=.08,MaxLength=20,
   Color=ColorSequence.new(white,cyan),WidthScale=NumberSequence.new(1,.04),
   Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,.05),NumberSequenceKeypoint.new(.58,.38),
    NumberSequenceKeypoint.new(1,1)})},root)
  local wake=trail:Clone()
  wake.Name="ElectricFilaments"
  wake.Texture="rbxasset://textures/particles/sparkles_main.dds"
  wake.TextureMode=Enum.TextureMode.Wrap;wake.TextureLength=2.5
  wake.WidthScale=NumberSequence.new(2.5,.1);wake.Parent=root
  trail.WidthScale=NumberSequence.new(.21,.01)
  task.delay(duration,function()
   trail.Enabled=false;wake.Enabled=false
  end)
  for _,item in {trail,wake,a,b} do game:GetService("Debris"):AddItem(item,duration+.45) end
 end
end
local function thunder(R,char,p,d,charge)
 local floor=Placement.floorFrame(p,FX.Folder,char)
 local r=3+charge*2.5
 ring(R,Art.frame(floor.Position,floor.UpVector),cyan,r,.43,.2)
 for i=1,4 do
  local v=floor.RightVector*math.cos(i*2.4)+floor.LookVector*math.sin(i*2.4)
  R:discharge(floor.Position,floor.Position+v*r,i%2==0 and electric or cyan,.085+.075*charge)
 end
 if not FX.Settings.ReducedMotion then speedLines(R,p,d,cyan) end
 local root=char and char:FindFirstChild("HumanoidRootPart")
 if not root then return end
 if not FX.Settings.ReducedMotion then electricTrail(root,charge) end
 R:afterimages(char,d,cyan)
 -- Sample the real stopping point so a short dash into a wall never
 -- leaves an apparent exit on the other side of it.
 local last=p
 local t=0
 R:job(.35+.31*charge,function(_,dt)
  if not root.Parent then return false end
  t+=dt
  local nextPoint=root.Position
  local distance=(nextPoint-last).Magnitude
  if distance>58 then return false end
  if distance>2 and not FX.Settings.ReducedMotion then
   R:discharge(last,nextPoint,cyan,.19)
   if not FX.Settings.LowEffects then R:discharge(last+up*.65,nextPoint+up*.28,white,.095) end
   last=nextPoint
  end
  if t>.22 and not root.Anchored and root.AssemblyLinearVelocity.Magnitude<50 then return false end
 end,function()
  if not root.Parent or (root.Position-p).Magnitude>76 then return end
  R:emit("Spark",root.Position,white,8,11,.16,.46,up,{Spread=Vector2.new(90,90)})
  R:emit("ArcFork",root.Position,cyan,2,3,2.5,.32,d)
 end)
end

local function chargeArc(R,char,root,q,step)
 local left=step%2==0
 local side=left and "Left" or "Right"
 local arm=char:FindFirstChild(side.."Hand") or char:FindFirstChild(side.." Arm")
 local leg=char:FindFirstChild(side.."Foot") or char:FindFirstChild(side.." Leg")
 local outward=root.CFrame.RightVector*(left and -1 or 1)
 local color=left and cyan or electric
 for i,part in {arm or root,leg or root} do
  local from=part.Position
  local to=from+outward*(.4+.47*q)+up*(.65+q)
  R:discharge(from,to,i==1 and color or cyan,.043+.11*q)
  R:emit("Spark",from,color,1+3*q,3+4*q,.09+.09*q,.2,up)
 end
 if q>.5 and arm and leg then R:discharge(arm.Position,leg.Position,color,.075) end
end

-- A local occluded silhouette and separately rendered eyes leave clothing,
-- body colors, attachments and accessories untouched, even through a respawn.
local function specter(char,head,root)
 local folder=Instance.new("Folder")
 folder.Name="PhantomState";folder.Parent=FX.Folder
 make("Highlight",{Adornee=char,FillColor=Color3.new(),FillTransparency=0,OutlineColor=lime,
  OutlineTransparency=.26,DepthMode=Enum.HighlightDepthMode.Occluded},folder)
 local eyes={}
 for _,sign in {-1,1} do
  local eye=make("Part",{Name="SpectralEye",Anchored=true,CanTouch=false,CanCollide=false,
   CanQuery=false,CastShadow=false,Material=Enum.Material.Neon,Color=lime,Shape=Enum.PartType.Ball,
   Size=Vector3.new(.25,.092,.1),Transparency=1},folder)
  eyes[sign]=eye
 end
 return {Folder=folder,Head=head,Root=root,Eyes=eyes}
end
local function drawEyes(state)
 local head=state.Head
 local s=head.Size
 for sign,eye in state.Eyes do
  eye.CFrame=head.CFrame*CFrame.new(sign*s.X*.17,s.Y*.06,-s.Z*.515)*CFrame.Angles(0,0,sign*.4)
  eye.Transparency=head.LocalTransparencyModifier
 end
end

local function wake(R,p)
 -- A descending breath and minor-chord chime use the same sound group
 -- and mute/volume controls as all the other in-game audio.
 local breath=FX:sound("Dash",p,.88,.78)
 if breath then
  R:job(.72,function(t)
   if not breath.Parent then return false end
   breath.PlaybackSpeed=.78-.41*t;breath.Volume=.36*(1-t)
  end)
 end
 for i,pitch in {.59,.89,1.41} do
  task.delay((i-1)*.084,function()FX:sound("Perfect",p,.67,pitch)end)
 end
 if R:factor(p)<=0 then return end
 ring(R,Art.frame(p-up*2,up),lime,5,.56,.17)
 if not FX.Settings.ReducedMotion then
  for i=1,3 do
   R:orbit(p-up*2,lime,2.4,.57,{Axis=up,Height=-5,Phase=2.095*i,Turns=1.16,EndRadius=.62,Width=.57})
  end
 end
 R:emit("FireFlipbook",p,lime,3,2.5,4.4,.66,up,{Light=.64})
end

function Effects:receive(data)
 local row=Styles.ById[data.Style]
 local char=data.Player and data.Player.Character
 local p=data.Position
 if not row or not p then return end
 local d=data.Direction
 if not d or not (d.Magnitude>.01) then d=-Vector3.zAxis else d=d.Unit end
 local R=FX.Runtime
 if data.Kind=="Cancel" and data.Player==localPlayer then self.Start=nil end
 if data.Kind=="Awaken" then
  if char then wake(R,char:GetPivot().Position) end
  return
 end
 if R:factor(p)<=0 then return end
 if data.Kind=="Hit" then
  hit(R,row.Id,char,p,d,row.Color,data.Awake)
 elseif data.Kind=="Dash" then
  if row.Id=="Volt" then
   thunder(R,char,p,d,data.Charge or 0)
  elseif row.Id=="Dash" or data.Awake then
   if not FX.Settings.ReducedMotion then speedLines(R,p,d,row.Color) end
   R:afterimages(char,d,row.Color)
  elseif row.Id=="Mako" then
   for _,side in {-1,1} do
    R:orbit(p,cyan,1.4,.39,{Axis=d,Height=-6,Phase=side*1.57,Turns=.49,Width=.61})
   end
  end
 end
end

function Effects:charging(value)
 self.Start=value and workspace:GetServerTimeNow() or nil
end

local function charge(self,player,t)
 local start=player:GetAttribute("DDVoltStart")
 if not start and player==localPlayer and self.Start and t-self.Start<.55 then start=self.Start end
 return start and math.clamp((t-start)/Styles.VoltTime,0,1) or 0
end

function Effects:update(t)
 local R=FX.Runtime
 for _,player in Players:GetPlayers() do
  local char=player.Character
  local root=char and char:FindFirstChild("HumanoidRootPart")
  local head=char and char:FindFirstChild("Head")
  local awake=(player:GetAttribute("DDPhantomLeft") or 0)>0
  local q=charge(self,player,t)
  local near=root and head and (awake or q>0) and R:factor(root.Position)>0
  local state=self.Active[player]
  if state and (not near or state.Head~=head or state.Awake~=awake) then self:clear(player);state=nil end
  if not near then continue end
  if not state then
   state=awake and specter(char,head,root) or {Head=head,Root=root}
   if awake then
    state.Light=Aura.new(char,state.Folder,FX.Settings.LowEffects)
   elseif not FX.Settings.LowEffects and not FX.Settings.ReducedMotion and not FX.Settings.ReducedFlashes then
    state.Folder=make("Folder",{Name="ThunderCharge"},FX.Folder)
    state.Bolts=Lightning(state.Folder,false,char)
   end
   state.Awake=awake;state.Step=0;state.NextFX=0;state.Ghost=0
   self.Active[player]=state
  end
  state.Strength=FX.Settings.VFXIntensity or 1
  state.Charge=q
  if t<state.NextFX then continue end
  state.Step+=1
  if awake then
   local moving=root.AssemblyLinearVelocity.Magnitude>5
   local p=root.Position
   local pos=p+root.CFrame.RightVector*(state.Step%2==0 and 1 or -1)-up*.65
   if not FX.Settings.ReducedMotion then
    R:emit("FireFlipbook",pos,lime,1,3,2.6,.46,up,{Light=.46,Rotation=0,Opacity=.62})
    if moving then
     R:emit("Wisp",p-up*1.2,lime,1,3,1.65,.51,up,{Smoke=true,Light=.17,Opacity=.52})
     if t>state.Ghost then
      state.Ghost=t+.16
      R:afterimages(char,root.CFrame.LookVector,lime,p)
     end
    end
   end
   state.NextFX=t+.11
  else
   if not FX.Settings.ReducedMotion then chargeArc(R,char,root,q,state.Step) end
   state.NextFX=t+.2-.12*q
  end
 end
end

function Effects:clear(player)
 local state=self.Active[player]
 if state and state.Folder then state.Folder:Destroy() end
 self.Active[player]=nil
end

function Effects.new(ui,remote)
 local self=setmetatable({Active={},Links={}},Effects)
 local draw=meter(ui)
 local nextUpdate=0
 self.Links={
  remote.OnClientEvent:Connect(function(kind,data)
   if kind=="StyleFX" then self:receive(data) end
  end),
  Players.PlayerRemoving:Connect(function(player) self:clear(player) end),
  Run.RenderStepped:Connect(function()
   local t=workspace:GetServerTimeNow()
   draw(t,charge(self,localPlayer,t))
   if FX.Stasis then return end
   if t>=nextUpdate then
    nextUpdate=t+.05
    self:update(t)
   end
   for _,state in self.Active do
    if state.Head.Parent and state.Root.Parent then
     if state.Awake then drawEyes(state) end
     if state.Bolts then state.Bolts(state.Root.CFrame,t,state.Charge*state.Strength) end
     if state.Light then
      local still=FX.Settings.ReducedMotion or FX.Settings.ReducedFlashes
      state.Light(workspace.CurrentCamera,still and 0 or t,state.Strength)
     end
    end
   end
  end),
  ui.Hud.Destroying:Connect(function()
   for _,connection in self.Links do connection:Disconnect() end
   for player in self.Active do self:clear(player) end
  end),
 }
 return self
end

return Effects
