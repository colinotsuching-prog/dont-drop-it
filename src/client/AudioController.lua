-- Custom IDs come only from verified uploads in Assets.Audio. The bundled Roblox
-- sounds below provide immediate feedback while the original WAV pack is uploaded.
local SoundService=game:GetService("SoundService")
local Players=game:GetService("Players")
local Debris=game:GetService("Debris")
local Assets=require(game.ReplicatedStorage.DontDrop.Assets)
local Audio={Settings={},Last={},Clock=0}
local files={HitBass="action_jump_land.mp3",Perfect="volume_slider.ogg",Purchase="volume_slider.ogg",Hit="action_jump_land.mp3",Bounce="action_jump_land.mp3",Dash="action_falling.ogg",
 Ready="volume_slider.ogg",Click="volume_slider.ogg",Charge="volume_slider.ogg",Danger="volume_slider.ogg",
 Countdown="volume_slider.ogg",Victory="volume_slider.ogg",Elimination="action_get_up.mp3",
 Landing="action_jump_land.mp3",Footstep="action_footsteps_plastic.mp3",Music="volume_slider.ogg"}
local function level(value,default)
 return type(value)=="number" and value==value and math.clamp(value,0,1) or default
end
function Audio:setSettings(settings)
 self.Settings=settings or {}
 if not self.SFX then return end
 self.SFX.Volume=self.Settings.Muted and 0 or level(self.Settings.SoundVolume,.7)
 self.Music.Volume=self.Settings.Muted and 0 or level(self.Settings.MusicVolume,.35)
end
function Audio:play(kind,position,power,pitch)
 if not self.Initialized then self:init() end
 if self.Settings.Muted then return end
 power=math.clamp(power or .4,0,1)
 local now=os.clock();local minimum=kind=="Bounce" and .07 or kind=="Click" and .035 or 0
 if now-(self.Last[kind] or -10)<minimum then return end
 self.Last[kind]=now
 local key=kind=="Hit" and (power<.3 and "HitSoft" or power<.72 and "HitMedium" or "HitStrong") or kind
 local id=Assets.Audio[key] or Assets.Audio[kind]
 local sound=Instance.new("Sound");sound.Name="DontDrop"..kind
 sound.SoundId=id or "rbxasset://sounds/"..(files[kind] or "volume_slider.ogg")
 sound.SoundGroup=kind=="Music" and self.Music or self.SFX
 sound.Volume=kind=="Click" and .16 or kind=="Music" and .1 or kind=="Danger" and (.08+power*.14) or (.15+power*.23)
 sound.PlaybackSpeed=pitch or (kind=="HitBass" and .55 or kind=="Perfect" and 2.2 or kind=="Purchase" and 1.7 or kind=="Hit" and (1.8-power*.65) or kind=="Bounce" and 1.7 or kind=="Click" and 1.5 or 1)
 sound.RollOffMinDistance=10;sound.RollOffMaxDistance=70
 local anchor
 if position then
  anchor=Instance.new("Part");anchor.Name="DontDropAudio";anchor.Size=Vector3.one;anchor.Transparency=1
  anchor.Anchored=true;anchor.CanCollide=false;anchor.CanTouch=false;anchor.CanQuery=false;anchor.Parent=workspace
  anchor.Position=position;sound.Parent=anchor
 else sound.Parent=SoundService end
 sound:Play();Debris:AddItem(anchor or sound,5)
 return sound
end
function Audio:click() self:play("Click",nil,.15) end
function Audio:victory(position)
 if Assets.Audio.Victory then self:play("Victory",position,.8);return end
 for i,semitone in ipairs({0,4,7,12}) do
  task.delay((i-1)*.12,function() self:play("Victory",position,.35,1.25*2^(semitone/12)) end)
 end
end
function Audio:update(dt,state)
 self.Clock+=math.min(dt,.1);state=state or {}
 local now=os.clock()
 if state.Charging and not self.WasCharging then self:play("Charge",nil,.12,.8) end
 self.WasCharging=state.Charging
 local power=state.Power or 0
 if state.Charging and power>.1 and now-(self.ChargeTick or 0)>.38-power*.17 then
  self.ChargeTick=now;self:play("Charge",nil,.04,.9+power*.7)
 end
 local remaining=state.EndsAt and math.ceil(state.EndsAt-workspace:GetServerTimeNow())
 if (state.Phase=="Preparation" or state.Phase=="Intermission") and remaining and remaining>=1 and remaining<=5 and remaining~=self.Countdown then
  self.Countdown=remaining;self:play("Countdown",nil,.25,remaining==1 and 1.8 or 1.2)
 elseif state.Phase~="Preparation" and state.Phase~="Intermission" then self.Countdown=nil end
 local balloon=state.BalloonPosition
 if state.Phase=="Playing" and balloon and not state.Recovering and state.ReceiverId==Players.LocalPlayer.UserId and balloon.Y<7 then
  local danger=math.clamp((7-balloon.Y)/5,0,1)
  if now-(self.DangerAt or 0)>.8-danger*.56 then self.DangerAt=now;self:play("Danger",nil,danger,1.1+danger*.55) end
 end
 local character=Players.LocalPlayer.Character
 local humanoid=character and character:FindFirstChildOfClass("Humanoid")
 local root=character and character:FindFirstChild("HumanoidRootPart")
 if humanoid and root then
  local airborne=humanoid.FloorMaterial==Enum.Material.Air
  if airborne then self.AirTime=(self.AirTime or 0)+dt
  elseif (self.AirTime or 0)>.2 then
   if not character:GetAttribute("DDTraversing") then self:play("Landing",root.Position,math.clamp(self.AirTime*.35,0,.7),.9) end
   self.AirTime=0
  end
  -- Route Roblox's existing footstep/character sounds through the same volume
  -- group instead of layering a second, unsynchronized footstep loop over them.
  if now-(self.ScanAt or 0)>.5 then
   self.ScanAt=now
   for _,sound in ipairs(root:GetChildren()) do if sound:IsA("Sound") then sound.SoundGroup=self.SFX end end
  end
 else self.AirTime=0 end
 if Assets.Audio.Music then
  if not self.MusicLoop then
   local loop=Instance.new("Sound");loop.Name="DontDropAmbience";loop.SoundId=Assets.Audio.Music
   loop.SoundGroup=self.Music;loop.Volume=.45;loop.Looped=true;loop.Parent=SoundService;loop:Play();self.MusicLoop=loop
  end
 elseif (state.Phase=="Lobby" or state.Phase=="Intermission") and now>=(self.NextMusic or 0) then
  -- A sparse original four-note motif using the installed UI tone, kept quiet.
  self.NextMusic=now+12
  for i,note in ipairs({0,7,4,2}) do task.delay((i-1)*.32,function()
   if self.LastPhase=="Lobby" or self.LastPhase=="Intermission" then self:play("Music",nil,.1,.65*2^(note/12)) end
  end) end
 end
 self.LastPhase=state.Phase
end
function Audio:init()
 if self.Initialized then return self end
 self.Initialized=true
 self.SFX=Instance.new("SoundGroup");self.SFX.Name="DontDropSFX";self.SFX.Parent=SoundService
 self.Music=Instance.new("SoundGroup");self.Music.Name="DontDropMusic";self.Music.Parent=SoundService
 self:setSettings(self.Settings)
 local gui=Players.LocalPlayer:WaitForChild("PlayerGui")
 local function bind(button)
  if button:IsA("GuiButton") and not button:GetAttribute("DDAudioBound") then
   button:SetAttribute("DDAudioBound",true);button.Activated:Connect(function() self:click() end)
  end
 end
 gui.DescendantAdded:Connect(bind);for _,button in ipairs(gui:GetDescendants()) do bind(button) end
 return self
end
return Audio
