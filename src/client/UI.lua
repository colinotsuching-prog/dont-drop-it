local Players=game:GetService("Players")
local TweenService=game:GetService("TweenService")
local UIS=game:GetService("UserInputService")
local C=require(game.ReplicatedStorage.DontDrop.Config)
local Rules=require(game.ReplicatedStorage.DontDrop.Rules)
local Defs=require(game.ReplicatedStorage.DontDrop.AbilityDefinitions)
local Styles=require(game.ReplicatedStorage.DontDrop.StyleConfig)
local UI={State={},Profile={Owned={},Settings={}},Charging=false,Ready=false,Panel=nil,MenuCollapsed=true}
local Theme=require(script.Parent.UITheme)
local Sky=require(script.Parent.SkyTheme)
local Motion=Theme.Motion
local Icons=require(script.Parent.UIIcons)
local GuiService=game:GetService("GuiService")
local Controls=require(script.Parent.KeybindController)
local KeybindView=require(script.Parent.KeybindView)
local colors=Theme.Colors
local create,corner,stroke,frame=Theme.make,Theme.corner,Theme.stroke,Theme.frame
local function label(parent,name,text,pos,size,fontSize,color,font)
 return Theme.label(parent,name,text,pos,size,fontSize,color,font~=nil)
end
local button=Theme.button
local panelArt={["Winter Cup"]="Nav_Trophy",["Favorite bonus"]="BalloonCoin",Career="Nav_Trophy",Levels="MapEmblem",Training="Nav_Ability",Abilities="Nav_Ability",Settings="Nav_Settings",Leaderboard="Nav_Trophy",Quests="Nav_Trophy",Inventory="Nav_Inventory",FindMatch="Nav_Play"}
local function scrollPanel(parent,name,height)
 return create("ScrollingFrame",{Name=name,Size=UDim2.fromScale(1,1),CanvasSize=UDim2.fromOffset(0,height),ScrollBarThickness=5,ScrollBarImageColor3=colors.Purple,BackgroundTransparency=1,BorderSizePixel=0},parent)
end
local function centered(object)object.TextXAlignment=Enum.TextXAlignment.Center;return object end
function UI:layoutToast()
 local screen=workspace.CurrentCamera.ViewportSize
 local compact=self.Compact
 local match=self.State.Phase=="Playing" or self.State.Phase=="Preparation"
 if match then
  -- Keep short match notices in the free space below shift lock.
  local width=math.clamp(screen.X*.5-158,140,compact and 206 or 282)
  self.Toast.AnchorPoint=Vector2.zero
  self.Toast.Position=UDim2.fromOffset(compact and 12 or 24,compact and 60 or 72)
  self.Toast.Size=UDim2.fromOffset(width,compact and 50 or 46)
  self.Toast.TextSize=compact and 13 or 15
 else
  self.Toast.AnchorPoint=Vector2.new(.5,1)
  self.Toast.Position=UDim2.new(.5,0,1,compact and -147 or -218)
  self.Toast.Size=UDim2.fromOffset(math.min(640,screen.X-36),42)
  self.Toast.TextSize=compact and 14 or 18
 end
end
function UI:toast(text,color)
 if self.Panel=="Elimination" or self.Results.Visible then return end
 self.ToastSerial=(self.ToastSerial or 0)+1;local serial=self.ToastSerial
 if not self.State.InMatch and not self.CourtActive then
  local modal=self.Panel~=nil
  self.Toast.AnchorPoint=Vector2.new(.5,1)
  self.Toast.Position=UDim2.new(.5,0,1,modal and -7 or (self.Compact and -146 or -218))
 end
 self.Toast.Text=text;self.Toast.TextColor3=colors.Ink;self.Toast.BackgroundColor3=({red=colors.Red,gold=colors.Gold,blue=colors.Blue,green=colors.Green})[color] or colors.Panel
 self.Toast.Visible=true;self.Toast.TextTransparency=1;self.Toast.BackgroundTransparency=1
 Motion.tween(self.Toast,{TextTransparency=0,BackgroundTransparency=.04},.2,nil,"toast")
 task.delay(3,function()
  if serial~=self.ToastSerial then return end
  local tween=Motion.tween(self.Toast,{TextTransparency=1,BackgroundTransparency=1},.25,nil,"toast")
  tween.Completed:Once(function()if serial==self.ToastSerial then self.Toast.Visible=false end end)
 end)
end
function UI:close()
 if self.Panel=="Vote" and self.State.Phase=="Voting" then return end
 require(script.Parent.LuckyRewards).close(self)
 if self.KeybindView then self.KeybindView:close() end
 if self.Party then self.Party:hide() end
 if self.Elimination then self.Elimination:hide() end
 if self.FindMatch and self.Panel=="FindMatch" then self.FindMatch:hide() end
 if self.StyleMenu then self.StyleMenu:destroy();self.StyleMenu=nil end
 if self.Panel=="Training" then self.Content:ClearAllChildren()end
 self.Panel=nil;self.Modal.Visible=false;self.Results.Visible=false
 if self.MapSelection then self.MapSelection.Root.Visible=false end
 if self.Shop then self.Shop.Root.Visible=false end
 if self.AbilityLab then self.AbilityLab:hide() end
 if self.Lab and self.Lab.Open then self.Lab:close()end
 GuiService.SelectedObject=nil
 self:refreshNavigation()
end
function UI:updateShiftLock(enabled)
 self.ShiftLockToggle.Text=enabled and "LOCK: ON" or "LOCK: OFF"
 if self.Navigation then self.Navigation:setLock(enabled) end
 local toggle=self.Panel=="Settings" and self.Content:FindFirstChild("ToggleShiftLock",true)
 if toggle then
  toggle.Text=enabled and "On" or "Off"
  Sky.pill(toggle,enabled and "green" or "plain")
 end
end
function UI:refreshNavigation()
 if not self.MenuToggle then return end
 local lobby=not self.CourtActive and (self.State.Phase==nil or self.State.Phase=="Lobby" or self.State.Phase=="Intermission")
 self.Menu.Visible=lobby and not self.MenuCollapsed and not self.Panel and not self.Results.Visible;self.MenuToggle.Visible=not self.Navigation and lobby and not self.Panel and not self.Results.Visible
 self.Top.Visible=lobby and not self.Panel and not self.Results.Visible
 self.ShiftLockToggle.Visible=not self.Panel and not self.Results.Visible
 if self.LobbyTip then self.LobbyTip.Visible=lobby and not self.Compact and not self.Panel and not self.Results.Visible end
 self.MenuToggle.Text=self.MenuCollapsed and "MENU" or "CLOSE  ×"
 self.QuickPlay.Visible=lobby and self.MenuCollapsed and not self.Panel and not self.Results.Visible
 self.QuickPlay.Text="FIND MATCH"
 if self.Navigation then self.Navigation:refresh(lobby and not self.Panel and not self.Results.Visible and not self.Menu.Visible);self.QuickPlay.Visible=false end
 if self.Career then self.Career.Root.Visible=lobby and self.MenuCollapsed and not self.Panel and not self.Results.Visible end
 if self.TrainingView then self.TrainingView:refresh()end
 if self.SearchStatus then
  local waiting=self.QueueMode~=nil
  local spectator=not self.State.InMatch and (self.State.Phase=="Playing" or self.State.Phase=="Preparation" or self.State.Phase=="Results")
  self.SearchStatus.Visible=(waiting or spectator) and not self.CourtActive and not self.Panel and not self.Results.Visible and not self.Menu.Visible
  self.SearchStatus.Leave.Visible=waiting
  self.SearchStatus.Open.Size=UDim2.new(1,waiting and -54 or 0,1,0)
  if not waiting then self.SearchStatus.Open.Text="Find match" end
 end
 if self.Lab and self.Lab.Button then self.Lab.Button.Visible=lobby and not self.Panel and not self.Results.Visible and not (UIS.TouchEnabled and self.SearchStatus and self.SearchStatus.Visible) end
 local touch=Players.LocalPlayer.PlayerGui:FindFirstChild("TouchGui")
 if touch and (self.Compact or UIS.TouchEnabled) then touch.Enabled=not (self.Panel or self.Menu.Visible or self.Results.Visible) end
end
function UI:open(kind)
 if self.State.Phase=="Voting" or self.Results.Visible or self.Panel=="Elimination" or self.Panel=="Spectating" then return end
 if kind=="Maps" or kind=="Play" then kind="FindMatch" end
 if self.CourtActive and kind~="Training" then return end
 if kind=="Training" and not self.CourtActive then return end
 if self.Panel==kind then self:close();return end
 if kind=="Party" then
  if self.State.InMatch then return end
  self:close();self.Panel=kind;self.Party:show();self:refreshNavigation();return
 end
 if kind=="WinterShop" then
  if self.State.InMatch then return end
  self:open("Shop")
  if self.Panel=="Shop" then self.Shop:select("Frozen") end
  return
 end
 if kind=="Styles" then
  if self.State.InMatch then return end
  self:close();self.Panel=kind;self.MenuCollapsed=true
  self.StyleMenu=require(script.Parent.StylesMenu).open(self.Gui.Root,self.Profile,function(action,id)
   self.Remote:FireServer(action,{Id=id})
  end,function() self:close() end,function() require(script.Parent.LuckyRewards).open(self,"Style") end)
  self:refreshNavigation()
  return
 end
 if kind=="Roll" or kind=="Abilities" then
  self:close();self.Panel=kind;self.AbilityLab:show();self:refreshNavigation();return
 end
 if kind=="Shop"or kind=="Inventory"then
  self:close();self.Panel=kind;self.Shop:show(kind);self:refreshNavigation();if UIS.PreferredInput==Enum.PreferredInput.Gamepad then GuiService.SelectedObject=self.Shop.Action end;return
 end
 if kind=="FindMatch" then
  if self.State.InMatch or self.Results.Visible then return end
  self:close();self.Panel=kind;self.MenuCollapsed=true
  self.FindMatch:show();self:refreshNavigation();return
 end
 self:close();self.Panel=kind;self.Modal.Visible=true;self.Title.Text=kind=="Training" and "Practice abilities" or kind=="Shop" and "Balloon closet" or kind;self.Title.Text=kind=="Quests" and "DAILY TASKS" or kind=="Levels" and "LEVEL REWARDS" or self.Title.Text:upper();Motion.pop(self.Modal.Panel,UDim2.fromScale(.5,.5))
 self.ResizePanel()
 self:refreshNavigation()
 local art=panelArt[kind]
 self.TitleIcon.Visible=art~=nil
 if art then require(script.Parent.VisualAssetLoader).apply(self.TitleIcon,"ImageContent",art)end
 self.Title.Position=UDim2.fromOffset(art and 88 or 32,self.Compact and 10 or 20)
 for _,o in ipairs(self.Content:GetChildren()) do o:Destroy() end
 self:renderPanel(kind)
 if UIS.PreferredInput==Enum.PreferredInput.Gamepad then
  task.defer(function()if self.Panel==kind then GuiService.SelectedObject=self.Content:FindFirstChildWhichIsA("TextButton",true)or self.Modal.Panel.Close end end)
 end
end
function UI:renderPanel(kind)
 local content=self.Content;local profile=self.Profile
 content.CanvasPosition=Vector2.zero
 content.CanvasSize=UDim2.new()
 if kind=="Winter Cup" then
  self.Arena:render()
 elseif kind=="Training" then
  self.TrainingView:render(content)
 elseif kind=="Favorite bonus" then
  self.Career:renderFavorite()
 elseif kind=="Quests" or kind=="Hard Quests" or kind=="Career" or kind=="Levels" then
  self.Career:render(kind)
 elseif kind=="Settings" then
  KeybindView.tabs(self,content)
  local keybinds=self.SettingsTab=="Keybinds"
  local settings=scrollPanel(content,"SettingsList",keybinds and 466 or 812)
  settings.Position=UDim2.fromOffset(0,60)
  settings.Size=UDim2.new(1,0,1,-60)
  if keybinds then KeybindView.show(self,settings);return end
  local pill=Sky.pill
  local function options(prefix,y,values,selected,format,choose)
   local choices={}
   local width=math.floor(420/#values)
   for i,value in ipairs(values)do
    local name=prefix..(type(value)=="string" and value or i)
    local choice=button(settings,name,format(value),UDim2.fromOffset(248+(i-1)*width,y),UDim2.fromOffset(width-10,43),colors.Paper,function()
     choose(value)
     if prefix=="Sensitivity" then
      for index,item in ipairs(choices)do pill(item,index==i and "purple" or "plain")end
     end
    end)
    choices[i]=choice
    local active=type(selected)=="number" and math.abs(selected-value)<.001 or selected==value
    pill(choice,active and "purple" or "plain")
   end
  end
  local function percent(value)return tostring(math.floor(value*100+.5)).."%" end
  local function set(key)return function(value)self.Remote:FireServer("Setting",{Key=key,Value=value})end end
  local rows={{"MusicVolume","Music","Background music",.35},{"SoundVolume","Sound effects","Balloon pops and game cues",.7}}
  for i,row in ipairs(rows)do
   local y=(i-1)*102
   label(settings,row[1].."Name",row[2],UDim2.fromOffset(0,y),UDim2.fromOffset(220,32),23,colors.Ink,true)
   label(settings,row[1].."Hint",row[3],UDim2.fromOffset(0,y+34),UDim2.fromOffset(235,28),14,colors.Muted)
   local value=profile.Settings[row[1]];if type(value)~="number" then value=row[4]end
   settings[row[1].."Hint"].Text=row[3].." · "..math.floor(value*100+.5).."%"
   options(row[1],y+8,{0,.25,.5,.75,1},value,percent,set(row[1]))
  end
  for i,row in ipairs({{"ShiftLock","Shift lock","Keep your avatar facing the camera."},{"CameraFeedback","Camera feedback","A little camera response on powerful hits."},{"ReducedMotion","Reduced motion","Gentler UI motion and camera effects."},{"ReducedFlashes","Reduce flashes","Soften bright flashes and disable temporary lights."},{"Muted","Mute all audio","Keep the party quiet."}})do
   local y=207+(i-1)*82
   label(settings,row[1].."Name",row[2],UDim2.fromOffset(0,y),UDim2.new(1,-135,0,30),22,colors.Ink,true)
   label(settings,row[1].."Hint",row[3],UDim2.fromOffset(0,y+31),UDim2.new(1,-135,0,30),14,colors.Muted)
   local enabled=profile.Settings[row[1]]==true
   local toggle=button(settings,"Toggle"..row[1],enabled and "On" or "Off",UDim2.new(1,-134,0,y+8),UDim2.fromOffset(104,43),colors.Paper,function()
    if row[1]=="ShiftLock" and self.ShiftLockController then self.ShiftLockController:toggle()else self.Remote:FireServer("Setting",{Key=row[1],Value=not enabled})end
   end)
   pill(toggle,enabled and "green" or "plain")
  end
  label(settings,"SensitivityLabel","Camera sensitivity",UDim2.fromOffset(0,627),UDim2.fromOffset(242,35),21,colors.Ink,true)
  options("Sensitivity",627,{.5,1,1.5,2},UIS.MouseDeltaSensitivity,function(v)return tostring(v).."×" end,function(value)
   UIS.MouseDeltaSensitivity=value
  end)
  label(settings,"QualityTitle","VFX quality",UDim2.fromOffset(0,682),UDim2.fromOffset(230,35),21,colors.Ink,true)
  options("Quality",682,{"Low","Medium","High"},profile.Settings.VFXQuality,tostring,set("VFXQuality"))
  label(settings,"IntensityTitle","VFX intensity",UDim2.fromOffset(0,744),UDim2.fromOffset(230,35),21,colors.Ink,true)
  options("Intensity",744,{0,.35,.65,1},profile.Settings.VFXIntensity,percent,set("VFXIntensity"))
 elseif kind=="Leaderboard" then
  label(content,"Hint","THE PLAYERS IN YOUR SERVER",UDim2.fromOffset(0,0),UDim2.new(1,0,0,35),14,colors.Muted)
  local list=Players:GetPlayers();table.sort(list,function(a,b) return (a:GetAttribute("DDWins") or 0)>(b:GetAttribute("DDWins") or 0) end)
  local scroll=create("ScrollingFrame",{Name="Players",Position=UDim2.fromOffset(0,45),Size=UDim2.new(1,0,1,-45),CanvasSize=UDim2.fromOffset(0,#list*62),ScrollBarThickness=3,BackgroundTransparency=1,BorderSizePixel=0},content)
  for i,p in ipairs(list) do
   local row=frame(scroll,p.Name,UDim2.fromOffset(0,(i-1)*62),UDim2.new(1,-6,0,54),colors.Paper)
   stroke(row,Sky.Edge,1.5,.16);Sky.gradient(row,colors.White,colors.Panel)
   label(row,"Name",string.format("%02d   %s",i,p.DisplayName),UDim2.fromOffset(15,0),UDim2.new(.6,0,1,0),18)
   label(row,"Wins",(p:GetAttribute("DDWins") or 0).." WINS",UDim2.new(.65,0,0,0),UDim2.new(.35,0,1,0),15,colors.Ink)
  end
 end
end
function UI:roll(result)
 self.AbilityLab:reveal(result)
end
function UI:updateProfile(profile)
 if self.Arena then self.Arena:profile(self.Profile,profile)end
 self.Profile=profile;self.Profile.Settings=self.Profile.Settings or {};self.Profile.Owned=self.Profile.Owned or {}
 Controls.apply(self.Profile.Settings.Keybinds)
 if self.TrainingView then self.TrainingView.refreshKeys() end
 self.Currency:profile(profile)
 self.Career:update()
 self.AbilityLab:refresh()
 if self.LuckySheet then require(script.Parent.LuckyRewards).update(self) end
 self.Level.Text="Level "..(profile.Level or 1);self.Save.Text=profile.SaveStatus or ""
 if self.StyleMenu then self.StyleMenu:update(profile) end
 if self.Shop then self.Shop:profile(profile)end
 if self.KeybindView then
  self.KeybindView:refresh()
 elseif self.Modal.Visible and self.Panel and self.Panel~="Training" and self.Panel~="Roll" and self.Panel~="Abilities" and self.Panel~="FindMatch" and self.Panel~="Vote" and self.Panel~="Shop"and self.Panel~="Inventory"then
  local oldScroll=self.Content:FindFirstChildWhichIsA("ScrollingFrame");local offset=oldScroll and oldScroll.CanvasPosition
  local focused=GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(self.Content)
  for _,child in ipairs(self.Content:GetChildren())do child:Destroy()end
  self:renderPanel(self.Panel)
  local newScroll=self.Content:FindFirstChildWhichIsA("ScrollingFrame");if offset and newScroll then newScroll.CanvasPosition=offset end
  if focused and UIS.PreferredInput==Enum.PreferredInput.Gamepad then
   GuiService.SelectedObject=self.Content:FindFirstChildWhichIsA("TextButton",true) or self.Modal.Panel.Close
  end
 end
 self:refreshEquipped()
end
function UI:equipped()
 return self.CourtEquipped or self.Profile.Equipped
end
function UI:refreshEquipped()
 local definition=Defs.ById[self:equipped()]
 self.AbilityButton.Active=definition~=nil and not definition.Passive
 self.AbilityButton.Selectable=self.AbilityButton.Active
 self.AbilityButton.AutoButtonColor=false
 self.Dock:setAbility(definition)
end
function UI:roundHeader()
 local state=self.State
 if state.Phase~="Playing" and state.Phase~="Preparation" then return end
 local number,total=state.RoundNumber or 1,state.TotalRounds or 3
 local team=state.Team
 local info=state.Practice and not state.Training and "Practice" or (state.Remaining or 0).." left"
 local round=state.FFA and "Free for all" or "Round "..number.."/"..total
 local room=state.Map or ""
 if team then
  local score=(state.ScoreA or 0).." – "..(state.ScoreB or 0)
  if self.Room.Visible then
   room=room.."\nBlue "..score.." Red"
  else
   round="R"..number.."/"..total.."   "..score
  end
  info=(team=="A" and "Blue" or "Red").." · "..info
 end
 self.Room.Text=room
 self.Remaining.Text=round.."\n"..info
end
function UI:updateState(state,scoreUntil)
 local prior=self.State;self.State=state
 if prior.MatchId and (prior.MatchId~=state.MatchId or prior.RoundId~=state.RoundId) then
  self:close()
  self.Toast.Visible=false;self.Perfect.Visible=false
  self.DisplayedPower=0;self.TurnShownUntil=0
 end
 -- Keep the landing visible under the existing five-second preparation clock.
 if scoreUntil and scoreUntil>os.clock() then
  if self.ScoreUntil~=scoreUntil then
   self.ScoreUntil=scoreUntil
   local results=self.Results.Visible
   self.Results.Visible=false
   task.delay(scoreUntil-os.clock(),function()
    if self.ScoreUntil~=scoreUntil then return end
    self.ScoreUntil=nil
    if self.State.MatchId~=state.MatchId or self.State.RoundId~=state.RoundId or self.State.Phase~=state.Phase then return end
    if results and self.State.Phase=="Results" then self.Results.Visible=true;self:refreshNavigation() end
    self.RoundScreen:update(self.State)
   end)
  end
 else
  self.ScoreUntil=nil
  self.RoundScreen:update(state)
 end
 self.QueueMode=state.QueueMode
 self.Ready=self.QueueMode~=nil
 self.PracticeButton.Text=self.Ready and "VIEW QUEUE" or state.BotsEnabled and "BOT PRACTICE" or "SOLO PRACTICE"
 if self.FindMatch then self.FindMatch:update(state) end
 if self.StyleMenu and state.InMatch then self:close() end
 if self.Panel=="Vote" and state.Phase~="Voting" then self:close() end
 if prior.Phase~=state.Phase then self:layoutToast() end
 self.Alive=false
 for _,entry in ipairs(state.Entries or {})do if entry.Id==Players.LocalPlayer.UserId then self.Alive=entry.Alive==true;break end end
 local out=state.Phase=="Playing" and state.Eliminated==true
 if not out and (self.Panel=="Elimination" or self.Panel=="Spectating") then self:close() end
 if state.Phase~="Results" then self.Results.Visible=false end
 local playing=state.Phase=="Playing" or state.Phase=="Preparation"
 self.Menu.Visible=not playing and state.Phase~="Results";self.Hud.Visible=(playing and (not out or state.Spectating==true)) or self.CourtActive==true
 self.Top.Visible=not playing and state.Phase~="Results"
 self.LobbyTip.Visible=self.Menu.Visible and not self.Compact
 self:refreshNavigation()
 if playing and prior.Phase~=state.Phase and (state.InMatch or self.Panel~="FindMatch") then self:close() end
 self:roundHeader()
 local mine=state.Receiver==Players.LocalPlayer.UserId
 local receiver=state.ReceiverName
 self.Turn.Text=state.Phase=="Preparation" and "GET READY" or (mine and "YOUR TURN!" or (receiver and receiver~="" and "Turn  ·  "..receiver or "NEXT PLAYER"))
 local length=utf8.len(self.Turn.Text) or #self.Turn.Text
 local width=state.Phase=="Preparation" and 140 or mine and 132 or math.clamp(28+length*9,136,236)
 self.Turn.Size=UDim2.fromOffset(width,30)
 self.Turn.TextSize=length>23 and 14 or 18
 self.Turn.TextColor3=colors.Ink;self.Turn.BackgroundColor3=mine and colors.Gold or colors.Panel
 if playing and (prior.Receiver~=state.Receiver or prior.Phase~=state.Phase) then
  self.TurnShownUntil=workspace:GetServerTimeNow()+2.8
  if not Motion.Reduced() then self.Turn.Position=self.TurnBase+UDim2.fromOffset(0,4) end
  Motion.tween(self.Turn,{Position=self.TurnBase},.18,Enum.EasingStyle.Quad,"entrance")
 end
 if out then
  if self.Panel~="Elimination" and self.Panel~="Spectating" then
   self:close();self.Toast.Visible=false;self.Perfect.Visible=false
  end
  self.Panel=state.Spectating and "Spectating" or "Elimination"
  self.Elimination:show(state)
  self:refreshNavigation()
 end
 self.MapSelection:update(state)
 if state.Phase=="Voting" and (self.Panel~="Vote" or state.SelectionId~=prior.SelectionId) then
  self:close()
  self.MenuCollapsed=true;self.Panel="Vote"
  self.MapSelection.Root.Visible=true;self.MapSelection:show()
  self:refreshNavigation()
 end
end
function UI:results(data)
 self:close();self.Results.Visible=true;self.Hud.Visible=false
 self.Toast.Visible=false;self.Perfect.Visible=false
 self:refreshNavigation()
 if UIS:GetLastInputType().Name:match("^Gamepad") then GuiService.SelectedObject=self.Elimination.ResultLeave end
 Motion.pop(self.Results,UDim2.fromScale(.5,.5))
 self.ResultTitle.Text=data.FFA and (data.Won and "FFA WINNER!" or "FREE FOR ALL") or data.Training and "Good game, bots!" or data.Practice and "Nice practice!" or (data.Won and "You won!" or "Nice try!")
 Motion.pop(self.ResultTitle,UDim2.fromOffset(25,25))
 self.ResultWinner.Text=data.FFA and data.WinnerId~=0 and (data.Winner.." wins!") or data.Practice and not data.Training and "Practice complete" or data.Winner
 if data.Side and data.ScoreA and data.ScoreB then
  local win=data.MatchWinnerSide=="A" and "Blue wins" or data.MatchWinnerSide=="B" and "Red wins" or "Draw"
  self.ResultWinner.Text=string.format("%s  ·  Blue  %d   –   %d  Red",win,data.ScoreA,data.ScoreB)
 end
 Motion.count(self.ResultStats,data.Hits or 0,function(v)return v.."\nSuccessful hits"end)
 Motion.count(self.ResultPerfect,data.Perfect or 0,function(v)return v.."\nPerfect hits"end)
 Motion.count(self.ResultRally,data.Rally or 0,function(v)return v.."\nLongest rally"end)
 self.ResultRewards.Text=data.Training and "Bot practice · No progression rewards" or string.format("+%d coins      +%d XP",data.Coins or 0,data.XP or 0)
 self.ResultAvatar.Image="";self.ResultsSerial=(self.ResultsSerial or 0)+1;local serial=self.ResultsSerial
 -- Bot winners, draws and unavailable player thumbnails keep the trophy.
 self.ResultAvatar.Visible=false
 if not self.ResultTrophy then
  self.ResultTrophy=Icons.add(self.Results,"Nav_Trophy",UDim2.fromOffset(280,90),UDim2.fromOffset(130,130))
 end
 self.ResultTrophy.Visible=true
 local winnerId=data.Practice and Players.LocalPlayer.UserId or data.WinnerId
 if winnerId and winnerId>0 then task.spawn(function()
  local ok,url,ready=pcall(Players.GetUserThumbnailAsync,Players,winnerId,Enum.ThumbnailType.HeadShot,Enum.ThumbnailSize.Size180x180)
  if ok and ready and self.ResultsSerial==serial then
   self.ResultAvatar.Image=url
   self.ResultAvatar.Visible=true
   self.ResultTrophy.Visible=false
  end
 end) end
end
function UI:placements(data)
 table.sort(data,function(a,b) if a.Placement==b.Placement then return a.Hits>b.Hits end;return a.Placement<b.Placement end)
 local lines={};for i,entry in ipairs(data) do if i<=3 then table.insert(lines,entry.Placement..". "..entry.Name.."  ·  "..entry.Hits.." hits") end end
 self.Placements.Text=table.concat(lines,"      ")
end
function UI:update(dt,power,balloonPosition,cooldown,dashUntil,serving)
 local stamp=workspace:GetServerTimeNow();local s=self.State
 self.RoundScreen:tick(stamp)
 local left=math.max(0,math.ceil((s.EndsAt or stamp)-stamp));self.Timer.Text=s.FFA and s.Phase=="Playing" and "FFA" or string.format("%d:%02d",math.floor(left/60),left%60)
 self.Countdown.Text=self.Ready and "SEARCHING FOR PLAYERS" or "YOUR NEXT GREAT RALLY STARTS HERE"
 if self.Panel=="FindMatch" then self.FindMatch:tick() end
 if self.SearchStatus.Visible and self.QueueMode~=nil then
  local mode=self.QueueMode
  local elapsed=math.max(0,math.floor(stamp-(s.QueueSince or stamp)))
  local filled=(s.QueueCounts or {})[tostring(mode)] or 0
  local group=mode>0 and ("%dv%d  •  %d/%d"):format(mode,mode,math.min(filled,mode*2),mode*2) or "Practice"
  self.SearchStatus.Open.Text=("%s  •  %s  %d:%02d"):format(group,s.ArenaBusy and "Waiting" or "Finding",math.floor(elapsed/60),elapsed%60)
 end
 self.Elimination:tick(dt)
 self.MapSelection:tick()
 local showTurn=s.Phase=="Preparation" or (s.Phase=="Playing" and stamp<(self.TurnShownUntil or 0))
 self.Turn.Visible=showTurn
 if s.Phase=="Preparation" then self.Turn.Text=left>0 and tostring(left) or "GO!" end
 local maximum=self:equipped()=="Overcharge"and 2 or 1
 local target=math.clamp(power or 0,0,maximum)
 self.DisplayedPower=(self.DisplayedPower or 0)+(target-(self.DisplayedPower or 0))*(1-math.exp(-22*math.min(dt,.1)))
 local shown=math.clamp(self.DisplayedPower/maximum,0,1)
 local active=(self.CourtActive or (s.Phase=="Playing" and self.Alive)) and not self.Panel
 local canHit=active and (self.CourtActive or s.Receiver==Players.LocalPlayer.UserId)
 self.Dock:update(active and not self.Results.Visible,canHit,stamp,dashUntil,cooldown,self.AbilityState)
 self.PowerMeter.Visible=self.Charging and canHit
 self.PowerText.Text=tostring(math.floor(target*100)).."%"
 self.PowerIndicator.Position=UDim2.new(shown,-3,0,-4)
 self.PowerMask.Position=UDim2.fromScale(shown,0);self.PowerMask.Size=UDim2.fromScale(1-shown,1)
 self.PowerHint.Text=target>=maximum-.01 and (maximum==2 and "200% · MAX!"or"Max power!")or target>=1 and "Overcharge · slower"or target>.65 and "Strong hit"or target>.3 and "Medium hit"or "Gentle tap"
 self.OverchargeSplit.Visible=maximum==2
 local pulse=self.Charging and target>=.98 and not self.Profile.Settings.ReducedMotion
 self.PowerGlow.Transparency=pulse and .2+.12*math.sin(stamp*8) or .62
 self.PowerGlow.Thickness=pulse and 4+.6*math.sin(stamp*8) or 3
 self.Currency:update(dt)
 if self.Shop then self.Shop:update(dt)end
 local definition=Defs.ById[self:equipped()]
 local root=Players.LocalPlayer.Character and Players.LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
 if balloonPosition and root and active then
  local delta=balloonPosition-root.Position-Vector3.new(0,1.8,0)
  local distance=delta.Magnitude
  local character=Players.LocalPlayer.Character
  local hitRange=C.HitRange*Styles.multiplier(self.Profile.Style,"Reach")+Rules.reachBonus(character and character:GetAttribute("DDReachStarted"),character and character:GetAttribute("DDReachUntil"),stamp)
  local mine=self.CourtActive or s.Receiver==Players.LocalPlayer.UserId
  self.Range.Visible=mine or self.Charging
  self.Range.Text=distance<=hitRange and (serving and "SERVE  ↑  Straight up" or "In range") or string.format("%d studs away",distance)
  self.Range.TextColor3=colors.Ink
  self.Range.BackgroundColor3=distance<=hitRange and colors.Green or colors.Panel
  if mine and definition and definition.Range and cooldown<=stamp and distance>hitRange then
   local ready=distance<=definition.Range
   self.Range.Text=ready and "Portal in range" or string.format("Portal · %d/%d studs",math.ceil(distance),definition.Range)
   self.Range.BackgroundColor3=ready and colors.Purple or colors.Panel
  end
  self.Crosshair.Visible=(mine or self.Charging)
  local center=workspace.CurrentCamera.ViewportSize*.5-self.Hud.AbsolutePosition
  self.Crosshair.Position=UDim2.fromOffset(center.X-13,center.Y-13)
  -- When contextual controls occupy the lower half of a phone, put the
  -- readout above the reticle and clear of the first traversal button.
  local nearby=UIS.TouchEnabled and self.Compact and self.Gui.Root:FindFirstChild("NearbyTraversal")
  if nearby and (nearby.Vault.Visible or nearby.Slide.Visible) then
   local limit=nearby.AbsolutePosition.Y-self.Hud.AbsolutePosition.Y-34
   self.Range.Position=UDim2.fromOffset(center.X-80,math.min(center.Y-46,limit))
  else
   self.Range.Position=UDim2.new(.5,-80,.5,32)
  end
  local point,onScreen=workspace.CurrentCamera:WorldToViewportPoint(balloonPosition)
  self.Arrow.Visible=not onScreen
  if not onScreen then
   local vp=workspace.CurrentCamera.ViewportSize;local delta=Vector2.new(point.X-vp.X/2,point.Y-vp.Y/2);if point.Z<0 then delta=-delta end
   local angle=math.atan2(delta.Y,delta.X)
   self.Arrow.Rotation=math.deg(angle)
   local x,y=.5+math.cos(angle)*.32,.5+math.sin(angle)*.29
   if self.Turn.Visible and self.Hud.MatchTop.Visible then
    local pos=self.Turn.AbsolutePosition-self.Hud.AbsolutePosition
    local size=self.Turn.AbsoluteSize
    local hud=self.Hud.AbsoluteSize
    if hud.Y>0 and x*hud.X>pos.X-22 and x*hud.X<pos.X+size.X+22 then
     y=math.max(y,(pos.Y+size.Y+24)/hud.Y)
    end
   end
   self.Arrow.Position=UDim2.fromScale(x,y)
  end
 else self.Arrow.Visible=false;self.Crosshair.Visible=false;self.Range.Visible=false end
end
function UI:init(remote)
 self.Remote=remote
 Motion.Reduced=function()return self.Profile.Settings and self.Profile.Settings.ReducedMotion==true end
 local gui=create("ScreenGui",{Name="DontDropUI",ResetOnSpawn=false,IgnoreGuiInset=false,ZIndexBehavior=Enum.ZIndexBehavior.Sibling},Players.LocalPlayer:WaitForChild("PlayerGui"));self.Gui=gui
 self.RoundScreen=require(script.Parent.RoundScreen).new(gui)
 local rootFrame=create("Frame",{Name="Root",Size=UDim2.fromScale(1,1),BackgroundTransparency=1},gui)
 self.Currency=require(script.Parent.CoinCounter).new(self)
 self.Toast=label(rootFrame,"Toast","",UDim2.new(.5,-380,1,-165),UDim2.fromOffset(760,40),20,colors.Text,Enum.Font.FredokaOne);self.Toast.TextXAlignment=Enum.TextXAlignment.Center;self.Toast.Visible=false;self.Toast.TextWrapped=true;self.Toast.ZIndex=40;self.Toast.BackgroundTransparency=.04;self.Toast.BackgroundColor3=colors.Panel;corner(self.Toast,22);self.Toast.TextStrokeTransparency=1
 self.Menu=frame(rootFrame,"MainMenu",UDim2.new(0,24,.5,-222),UDim2.fromOffset(276,518),colors.Panel);stroke(self.Menu,colors.Ink,3)
 self.MenuToggle=button(rootFrame,"MenuToggle","CLOSE  ×",UDim2.fromOffset(24,18),UDim2.fromOffset(110,40),colors.Panel,function() self.MenuCollapsed=not self.MenuCollapsed;self:refreshNavigation() end)
 self.ShiftLockToggle=button(rootFrame,"ShiftLockToggle","LOCK: OFF",UDim2.fromOffset(144,18),UDim2.fromOffset(126,40),colors.Paper)
 self.QuickPlay=button(rootFrame,"QuickPlay","FIND MATCH",UDim2.new(1,-210,1,-62),UDim2.fromOffset(190,44),colors.Blue,function() self:open("FindMatch") end);self.QuickPlay.Visible=false
 label(self.Menu,"BrandTop","DON'T",UDim2.fromOffset(22,12),UDim2.fromOffset(238,56),48,colors.Text,Enum.Font.FredokaOne)
 label(self.Menu,"BrandBottom","DROP IT!",UDim2.fromOffset(22,61),UDim2.fromOffset(238,65),59,colors.Red,Enum.Font.FredokaOne)
 label(self.Menu,"Tagline","ONE BALLOON. EVERYBODY IN.",UDim2.fromOffset(24,131),UDim2.fromOffset(235,22),11,colors.Muted)
 self.Play=button(self.Menu,"Play","FIND MATCH",UDim2.fromOffset(20,168),UDim2.fromOffset(236,52),colors.Green,function() self:open("FindMatch") end)
 local playIcon=Icons.add(self.Play,"Nav_Play",UDim2.new(0,8,.5,-20),UDim2.fromOffset(40,40));Motion.art(self.Play,playIcon)
 for i,name in ipairs({"Abilities","Roll","Inventory","Quests","Settings","Leaderboard"}) do
  local x=20+((i-1)%2)*122;local y=233+math.floor((i-1)/2)*50
  local option=button(self.Menu,name,name,UDim2.fromOffset(x,y),UDim2.fromOffset(114,42),colors.Paper,function() self:open(name) end)
  local art=panelArt[name]
  if art and name~="Leaderboard" then
   local icon=Icons.add(option,art,UDim2.new(0,5,.5,-13),UDim2.fromOffset(26,26));Motion.art(option,icon)
   option.Text="       "..name
  end
 end
 self.PracticeButton=button(self.Menu,"Practice","PRACTICE",UDim2.fromOffset(20,393),UDim2.fromOffset(236,42),colors.Soft,function()
  if self.Ready then self:open("FindMatch") else self.Remote:FireServer("Queue",{Mode=0}) end
 end)
 self.Countdown=label(self.Menu,"Countdown","YOUR NEXT GREAT RALLY STARTS HERE",UDim2.fromOffset(20,448),UDim2.fromOffset(236,33),12,colors.Muted);self.Countdown.TextWrapped=true;self.Countdown.FontFace=Theme.Fonts.Body
 self.Save=label(self.Menu,"SaveStatus","",UDim2.fromOffset(20,483),UDim2.fromOffset(236,22),10,colors.Muted)
 self.LobbyTip=label(rootFrame,"LobbyTip","",UDim2.new(.5,-300,1,-48),UDim2.fromOffset(600,30),14,colors.Text);self.LobbyTip.TextXAlignment=Enum.TextXAlignment.Center;self.LobbyTip.TextStrokeTransparency=.2;self.LobbyTip.TextStrokeColor3=colors.Ink
 self.Hud=create("Frame",{Name="MatchHUD",Size=UDim2.fromScale(1,1),BackgroundTransparency=1,Visible=false},rootFrame)
 local matchTop=frame(self.Hud,"MatchTop",UDim2.new(.5,-230,0,18),UDim2.fromOffset(460,56),colors.Panel)
 self.Remaining=label(matchTop,"Remaining","16 PLAYERS LEFT",UDim2.fromOffset(18,0),UDim2.fromOffset(220,56),16)
 self.Room=label(matchTop,"Room","CLASSROOM",UDim2.fromOffset(220,0),UDim2.fromOffset(140,56),12,colors.Muted)
 self.Timer=label(matchTop,"Timer","3:30",UDim2.fromOffset(368,0),UDim2.fromOffset(88,56),23,colors.Ink,true)
 self.Timer.BackgroundColor3=colors.Blue;self.Timer.BackgroundTransparency=0;corner(self.Timer,20);stroke(self.Timer,colors.Ink,2)
 -- Anchor the turn notice to the timer and reserve only the width of the current name.
 self.TurnBase=UDim2.new(.5,0,1,10)
 self.Turn=centered(label(matchTop,"Turn","",self.TurnBase,UDim2.fromOffset(76,30),18,colors.Ink,true))
 self.Turn.AnchorPoint=Vector2.new(.5,0)
 self.Turn.BackgroundTransparency=0;self.Turn.BackgroundColor3=colors.Panel;self.Turn.Visible=false
 self.Turn.TextTruncate=Enum.TextTruncate.AtEnd
 create("UIPadding",{PaddingLeft=UDim.new(0,14),PaddingRight=UDim.new(0,14)},self.Turn)
 corner(self.Turn,15);stroke(self.Turn,colors.Ink,2)
 local cross=create("Frame",{Name="Crosshair",Position=UDim2.new(.5,-13,.5,-13),Size=UDim2.fromOffset(26,26),BackgroundTransparency=1},self.Hud);self.Crosshair=cross;corner(cross,26);stroke(cross,colors.Text,2)
 for _,xy in ipairs({{-5,12},{27,12},{12,-5},{12,27}}) do frame(cross,"Tick",UDim2.fromOffset(xy[1],xy[2]),UDim2.fromOffset(4,4),colors.Text) end
 self.Range=label(self.Hud,"Range","",UDim2.new(.5,-80,.5,32),UDim2.fromOffset(160,25),12,colors.Muted);self.Range.TextXAlignment=Enum.TextXAlignment.Center;self.Range.BackgroundColor3=colors.Panel;self.Range.BackgroundTransparency=.1;corner(self.Range,14)
 self.Arrow=Icons.add(self.Hud,"Play",UDim2.fromScale(.8,.5),UDim2.fromOffset(40,40));self.Arrow.AnchorPoint=Vector2.new(.5,.5)
 local meter=frame(self.Hud,"PowerMeter",UDim2.new(.5,0,1,-24),UDim2.fromOffset(340,86),colors.Panel,true);meter.AnchorPoint=Vector2.new(.5,1);meter.Visible=false;self.PowerMeter=meter
 self.PowerGlow=stroke(meter,colors.Purple,3,.62)
 self.PowerHint=label(meter,"Hint","Gentle tap",UDim2.fromOffset(18,7),UDim2.fromOffset(235,28),20,colors.Ink,true)
 self.PowerText=label(meter,"Percent","0%",UDim2.fromOffset(262,7),UDim2.fromOffset(60,28),20,colors.Ink,true);self.PowerText.TextXAlignment=Enum.TextXAlignment.Right
 local gradient=frame(meter,"Gradient",UDim2.fromOffset(16,42),UDim2.new(1,-32,0,27),colors.White);corner(gradient,15)
 local railGradient=gradient:FindFirstChildOfClass("UIGradient");railGradient.Rotation=0
 railGradient.Color=ColorSequence.new({ColorSequenceKeypoint.new(0,Color3.fromRGB(102,222,143)),ColorSequenceKeypoint.new(.36,colors.Gold),ColorSequenceKeypoint.new(.68,colors.Orange),ColorSequenceKeypoint.new(1,Color3.fromRGB(249,91,118))})
 self.PowerMask=frame(gradient,"Dim",UDim2.new(),UDim2.fromScale(1,1),colors.Panel);self.PowerMask.BackgroundTransparency=.18;self.PowerMask:FindFirstChildOfClass("UIStroke").Enabled=false
 self.PowerIndicator=frame(gradient,"Indicator",UDim2.new(0,-3,0,-4),UDim2.new(0,6,1,8),colors.White);corner(self.PowerIndicator,3);stroke(self.PowerIndicator,colors.Ink,1,.35)
 self.OverchargeSplit=frame(gradient,"NormalPowerMark",UDim2.new(.5,-1,0,1),UDim2.new(0,2,1,-2),colors.Ink);self.OverchargeSplit.BackgroundTransparency=.25;self.OverchargeSplit.Visible=false
 self.Dock=require(script.Parent.ActionDock).new(self)
 local modal=create("Frame",{Name="Modal",Size=UDim2.fromScale(1,1),BackgroundColor3=colors.Ink,BackgroundTransparency=.46,Visible=false,Active=true,ZIndex=10},rootFrame);self.Modal=modal
 local panel=frame(modal,"Panel",UDim2.new(.5,0,.5,0),UDim2.fromOffset(760,600),colors.Panel);panel.AnchorPoint=Vector2.new(.5,.5);Sky.backdrop(modal);Sky.panel(panel)
 self.PanelScale=create("UIScale",{Scale=1},panel)
 local ribbon=frame(panel,"Ribbon",UDim2.fromOffset(15,9),UDim2.fromOffset(364,62),colors.White)
 corner(ribbon,999);stroke(ribbon,colors.White,2,0)
 Sky.gradient(ribbon,Color3.fromHex("B292FF"),Color3.fromHex("5644E3"))
 ribbon.ZIndex=panel.ZIndex+1
 self.TitleIcon=Icons.add(panel,"Nav_Ability",UDim2.fromOffset(28,16),UDim2.fromOffset(54,54))
 self.Title=label(panel,"Title","ABILITIES",UDim2.fromOffset(88,20),UDim2.fromOffset(540,45),30,colors.Text,Enum.Font.FredokaOne)
 create("UITextSizeConstraint",{MaxTextSize=30,MinTextSize=12},self.Title)
 button(panel,"Close","×",UDim2.new(1,-64,0,20),UDim2.fromOffset(40,40),colors.Pink,function() self:close() end)
 Sky.pill(panel.Close,"close")
 panel.Close.TextSize=38
 self.Content=create("ScrollingFrame",{Name="Content",Position=UDim2.fromOffset(32,88),Size=UDim2.new(1,-64,1,-112),CanvasSize=UDim2.new(),ScrollBarThickness=5,ScrollBarImageColor3=colors.Purple,BackgroundTransparency=1},panel)
 self.Results=frame(rootFrame,"Results",UDim2.new(.5,0,.5,0),UDim2.fromOffset(690,550),colors.Paper);self.Results.AnchorPoint=Vector2.new(.5,.5);self.Results.Visible=false;self.Results.ZIndex=12;Sky.panel(self.Results)
 self.ResultScale=create("UIScale",{Scale=1},self.Results)
 self.ResultTitle=label(self.Results,"Title","YOU WON!",UDim2.fromOffset(25,25),UDim2.fromOffset(640,50),40,colors.Ink,Enum.Font.FredokaOne);self.ResultTitle.TextXAlignment=Enum.TextXAlignment.Center
 self.ResultAvatar=create("ImageLabel",{Name="WinnerAvatar",Image="",Position=UDim2.new(.5,-65,0,90),Size=UDim2.fromOffset(130,130),BackgroundColor3=colors.Purple,BorderSizePixel=0},self.Results);corner(self.ResultAvatar,65)
 self.ResultWinner=label(self.Results,"Winner","",UDim2.fromOffset(25,230),UDim2.fromOffset(640,40),25);self.ResultWinner.TextXAlignment=Enum.TextXAlignment.Center
 self.ResultWinner.TextScaled=true
 local winnerSize=Instance.new("UITextSizeConstraint");winnerSize.MaxTextSize=25;winnerSize.Parent=self.ResultWinner
 self.ResultStats=label(self.Results,"Hits","",UDim2.fromOffset(22,300),UDim2.fromOffset(207,70),20);self.ResultStats.TextXAlignment=Enum.TextXAlignment.Center;Theme.surface(self.ResultStats,colors.Soft);self.ResultStats.BackgroundColor3=colors.Blue;self.ResultStats.BackgroundTransparency=0
 self.ResultPerfect=label(self.Results,"Perfect","",UDim2.fromOffset(242,300),UDim2.fromOffset(207,70),20);self.ResultPerfect.TextXAlignment=Enum.TextXAlignment.Center;Theme.surface(self.ResultPerfect,colors.Soft);self.ResultPerfect.BackgroundColor3=colors.Gold;self.ResultPerfect.BackgroundTransparency=0
 self.ResultRally=label(self.Results,"Rally","",UDim2.fromOffset(462,300),UDim2.fromOffset(207,70),20);self.ResultRally.TextXAlignment=Enum.TextXAlignment.Center;Theme.surface(self.ResultRally,colors.Soft);self.ResultRally.BackgroundColor3=colors.Pink;self.ResultRally.BackgroundTransparency=0
 self.ResultRewards=label(self.Results,"Rewards","",UDim2.fromOffset(25,399),UDim2.fromOffset(640,38),21,colors.Ink,true);self.ResultRewards.TextXAlignment=Enum.TextXAlignment.Center;Theme.surface(self.ResultRewards,colors.Green);self.ResultRewards.BackgroundTransparency=0
 self.Placements=label(self.Results,"Placements","",UDim2.fromOffset(25,438),UDim2.fromOffset(640,28),12,colors.Muted);self.Placements.TextXAlignment=Enum.TextXAlignment.Center;self.Placements.TextTruncate=Enum.TextTruncate.AtEnd
 self.Elimination=require(script.Parent.EliminationView).new(self)
 Sky.panel(self.Menu)
 Sky.pill(self.Play,"green")
 Sky.pill(self.PracticeButton,"purple")
 Sky.pill(self.QuickPlay,"purple")
 for _,name in {"Inventory","Settings","Leaderboard","Quests"} do Sky.pill(self.Menu[name],"plain") end
 Theme.shadow(matchTop,5)
 self.SearchStatus=create("Frame",{Name="SearchStatus",Position=UDim2.new(.5,0,1,-16),AnchorPoint=Vector2.new(.5,1),
  Size=UDim2.fromOffset(286,46),BackgroundColor3=colors.Ink,Visible=false,ZIndex=9},rootFrame)
 corner(self.SearchStatus,14);stroke(self.SearchStatus,colors.Paper,1.5,.3)
 local find=button(self.SearchStatus,"Open","Find match",UDim2.new(),UDim2.new(1,-54,1,0),colors.Ink,function() self:open("FindMatch") end)
 find.TextColor3=colors.White;find.TextSize=15;find.FontFace=Theme.Fonts.Amount
 local leave=button(self.SearchStatus,"Leave","×",UDim2.new(1,-49,0,2),UDim2.fromOffset(46,42),Color3.fromHex("B82B3D"),function()self.Remote:FireServer("Queue",{Mode=-1})end)
 leave.TextColor3=colors.White;leave.TextSize=26
 self.MapSelection=require(script.Parent.MapSelectionView):init(self)
 self.FindMatch=require(script.Parent.FindMatchView).new(self)
 self.Shop=require(script.Parent.CosmeticShop).new(self)
 self.AbilityLab=require(script.Parent.AbilityLab).new(self)
 self.Career=require(script.Parent.CareerView).new(self)
 self.Navigation=require(script.Parent.ArcadeNavigation).new(self)
 self.Party=require(script.Parent.ArenaParty).new(self)
 self.Arena=require(script.Parent.ArenaFeed).new(self)
 require(script.Parent.ArenaNames).start(self)
 self.Perfect=label(rootFrame,"PerfectSave","PERFECT SAVE!",UDim2.new(.5,-170,.55,0),UDim2.fromOffset(340,42),27,colors.Gold,true);self.Perfect.TextXAlignment=Enum.TextXAlignment.Center;self.Perfect.Visible=false;self.Perfect.ZIndex=15
 local function resize()
  local vp=workspace.CurrentCamera.ViewportSize
  local compact=vp.Y<600 or vp.X<900
  self.Compact=compact
  if compact and not self.MobileMenuInitialized then self.MobileMenuInitialized=true;self.MenuCollapsed=true end
  local available=rootFrame.AbsoluteSize
  local fluid=self.Panel=="Winter Cup" or self.Panel=="Favorite bonus" or self.Panel=="Training" or self.Panel=="Career" or self.Panel=="Levels" or self.Panel=="Quests" or self.Panel=="Hard Quests"
  local width=fluid and math.clamp(available.X-22,396,self.Panel=="Winter Cup" and 642 or 760) or 760
  self.PanelScale.Scale=math.clamp((available.X-22)/width,.25,math.clamp((available.Y-28)/600,1,1.36))
  panel.Size=UDim2.fromOffset(width,math.min(self.Panel=="Winter Cup" and 434 or 600,(available.Y-20)/self.PanelScale.Scale))
  ribbon.Size=UDim2.fromOffset(math.min(366,width-104),compact and 51 or 64)
  ribbon.Position=UDim2.fromOffset(15,compact and 6 or 11)
  self.Title.Size=UDim2.fromOffset(math.min(276,width-191),45)
  self.Title.TextScaled=true
  self.Title.Position=UDim2.fromOffset(self.TitleIcon.Visible and 88 or 32,compact and 10 or 20);self.Title.TextSize=compact and 25 or 30
  Icons.place(self.TitleIcon,UDim2.fromOffset(28,compact and 9 or 16),compact and UDim2.fromOffset(44,44)or UDim2.fromOffset(54,54))
  panel.Close.Position=UDim2.new(1,-70,0,compact and 8 or 20);panel.Close.Size=UDim2.fromOffset(48,48)
  self.Content.Position=UDim2.fromOffset(32,compact and 66 or 88);self.Content.Size=UDim2.new(1,-64,1,compact and -80 or -112)
  self.ResultScale.Scale=math.clamp(math.min((available.X-24)/690,(available.Y-20)/550),.25,1.24)
  local resultScale=self.ResultScale.Scale
  self.Placements.TextSize=math.clamp(math.round(12/resultScale),14,23)
  for _,stat in {self.ResultStats,self.ResultPerfect,self.ResultRally,self.ResultRewards} do
   stat.TextSize=math.clamp(math.ceil(12/resultScale),20,24)
  end
  local menuHeight=compact and 310 or 518
  local scale=math.min(1.2,(available.X-30)/276,(available.Y-76)/menuHeight);local menuScale=self.Menu:FindFirstChildOfClass("UIScale") or create("UIScale",{},self.Menu);menuScale.Scale=scale
  self.Menu.Size=UDim2.fromOffset(276,menuHeight);self.Menu.Position=UDim2.fromOffset(compact and 12 or 24,math.max(63,(available.Y-menuHeight*scale)/2))
  self.Menu.BrandTop.Visible=not compact;self.Menu.Tagline.Visible=not compact;self.Save.Visible=not compact;self.Countdown.Visible=not compact
  self.Menu.BrandBottom.Text=compact and "DON'T DROP IT!" or "DROP IT!";self.Menu.BrandBottom.TextSize=compact and 28 or 48;self.Menu.BrandBottom.Position=UDim2.fromOffset(22,compact and 4 or 61)
  self.Play.Position=UDim2.fromOffset(20,compact and 70 or 168);self.Play.Size=UDim2.fromOffset(236,compact and 44 or 52)
  for i,name in ipairs({"Abilities","Roll","Inventory","Quests","Settings","Leaderboard"}) do
   self.Menu[name].Position=UDim2.fromOffset(20+((i-1)%2)*122,(compact and 124 or 233)+math.floor((i-1)/2)*(compact and 44 or 50));self.Menu[name].Size=UDim2.fromOffset(114,compact and 36 or 42);self.Menu[name].TextSize=14
  end
  self.Menu.Practice.Position=UDim2.fromOffset(20,compact and 257 or 393);self.Menu.Practice.Size=UDim2.fromOffset(236,compact and 36 or 42)
  self.LobbyTip.Visible=not compact and self.MenuToggle.Visible and not self.Panel and not self.Results.Visible
  self.Dock:resize(available)
  self.Career:resize(available)
  self.Arena:resize(available)
  self.Elimination:resize(available)
  self:layoutToast()
  self.MapSelection:resize(self.MapSelection.Root.AbsoluteSize)
  self.FindMatch:resize()
  self.SearchStatus.Size=UDim2.fromOffset(math.min(286,available.X-22),46)
  self.SearchStatus.Position=UDim2.new(.5,0,1,UIS.TouchEnabled and -26 or -16)
  if self.Navigation then self.Navigation:resize();self:roundHeader() end
  if self.Shop then self.Shop:resize()end
  if self.AbilityLab then self.AbilityLab:resize() end
  self:refreshNavigation()
 end
 self.ResizePanel=resize
 workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(resize);rootFrame:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize);UIS:GetPropertyChangedSignal("TouchEnabled"):Connect(resize);resize()
 game:GetService("ContextActionService"):BindAction("DontDropMenu",function(_,state)if state==Enum.UserInputState.Begin and not self.Results.Visible and self.Panel~="Elimination" and self.Panel~="Spectating" then if self.Panel then self:close()elseif self.CourtActive then self.TrainingView.CancelCharge();self:open("Training")
 elseif self.Navigation.Root.Visible and UIS.PreferredInput==Enum.PreferredInput.Gamepad then GuiService.SelectedObject=self.Navigation.Primary
 else self:open("Inventory")end end;return Enum.ContextActionResult.Sink end,false,Enum.KeyCode.ButtonSelect)
 return self
end
function UI:perfectSave()
 self.PerfectSerial=(self.PerfectSerial or 0)+1;local serial=self.PerfectSerial
 self.Perfect.Visible=true;self.Perfect.TextTransparency=0;Motion.pop(self.Perfect,UDim2.new(.5,-170,.55,0))
 task.delay(.6,function()if serial~=self.PerfectSerial then return end;local t=Motion.tween(self.Perfect,{TextTransparency=1},.2);t.Completed:Once(function()if serial==self.PerfectSerial then self.Perfect.Visible=false end end)end)
end
return UI
