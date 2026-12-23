local Players=game:GetService("Players")
local player=Players.LocalPlayer
local Progression=require(game.ReplicatedStorage.DontDrop.Progression)
local Styles=require(game.ReplicatedStorage.DontDrop.StyleConfig)
local CloudArt=require(game.ReplicatedStorage.DontDrop.CloudArt)
local Theme=require(script.Parent.UITheme)
local Sky=require(script.Parent.SkyTheme)
local Icons=require(script.Parent.UIIcons)
local FavoritePrompt=require(script.Parent.FavoritePrompt)
local Career={}
Career.__index=Career
local px,rel,hex=UDim2.fromOffset,UDim2.fromScale,Color3.fromHex
local Colors=Theme.Colors
local mint=hex("52EAAC")
local cyan=hex("57DFFF")
local function text(parent,name,value,pos,size,points,color,align)
 local l=Theme.label(parent,name,tostring(value),pos,size,points,color or Sky.Ink,true)
 l.TextScaled=true
 l.TextXAlignment=align or Enum.TextXAlignment.Left
 Theme.make("UITextSizeConstraint",{MinTextSize=9,MaxTextSize=points},l)
 return l
end
local function line(parent,pos,size,fraction,color)
 local track=Theme.make("Frame",{Name="Track",Position=pos,Size=size,BackgroundColor3=hex("0D1639"),BackgroundTransparency=.18},parent)
 Theme.corner(track,20)
 local fill=Theme.make("Frame",{Name="Fill",Size=rel(math.clamp(fraction,0,1),1),BackgroundColor3=color},track)
 Theme.corner(fill,20)
 return fill
end
local function card(parent,name,pos,size,dark)
 local f=Theme.frame(parent,name,pos,size,Colors.White)
 Theme.stroke(f,dark and hex("6084DA") or Sky.Edge,1.5,.08)
 Sky.gradient(f,dark and hex("202259") or Sky.White,dark and hex("263E74") or hex("E6EBFF"),63)
 return f
end
local function button(parent,name,value,pos,size,style,fn)
 local b=Theme.button(parent,name,value,pos,size,Colors.Paper,fn)
 Sky.pill(b,style)
 b.TextScaled=true
 Theme.make("UITextSizeConstraint",{MinTextSize=10,MaxTextSize=19},b)
 return b
end
local function timeText(profile)
 local sec=math.floor(math.max(profile.PlaytimeSeconds or 0,player:GetAttribute("DDPlaytimeSeconds") or 0))
 if sec<3600 then return string.format("%dm %02ds",math.floor(sec/60),sec%60)end
 return string.format("%dh %02dm",math.floor(sec/3600),math.floor(sec/60)%60)
end
local function claim(ui,id,level)
 if not ui.Profile.ProfileLoaded then ui:toast("Waiting for your profile…","gold");return end
 if os.clock()<(ui.NextClaim or 0)then return end
 ui.NextClaim=os.clock()+.25
 ui.Remote:FireServer("Claim",{Id=id,Level=level,Day=ui.Profile.Day})
end

function Career:startFavorite(checkExisting)
 local ui=self.UI
 if self.FavoriteActive or self.FavoritePending or not ui.Profile.ProfileLoaded or ui.Profile.FavoriteClaimed then return end
 local pending={Check=checkExisting}
 self.FavoritePending=pending
 ui:close()
 ui.Remote:FireServer("FavoriteStart",{})
 task.delay(5,function()
  if self.FavoritePending==pending then
   self.FavoritePending=nil
   ui:toast("Bonus unavailable. Try again in the lobby.","gold")
  end
 end)
end

function Career:promptFavorite(request)
 local pending=self.FavoritePending
 if not pending then return end
 self.FavoritePending=nil
 local ui=self.UI
 if ui.Profile.FavoriteClaimed or ui.CourtActive or ui.State.InMatch then return end
 self.FavoriteActive=true
 FavoritePrompt.run(game:GetService("AvatarEditorService"),game.PlaceId,pending.Check,function(success,message)
  self.FavoriteActive=false
  ui.Remote:FireServer("FavoriteResult",{Request=request,Success=success})
  if message then ui:toast(message,"blue") end
 end)
end

function Career:renderFavorite()
 local ui=self.UI
 ui.Title.Text="LIKE AND FAVORITE"
 local parent=ui.Content
 local center=Enum.TextXAlignment.Center
 local claimed=ui.Profile.FavoriteClaimed
 local banner=Theme.frame(parent,"Bonus",UDim2.new(0,5,0,6),UDim2.new(1,-12,.29,0),Sky.White)
 CloudArt.banner(banner)
 Theme.stroke(banner,Sky.White,3,0)
 local amount=text(banner,"Amount",claimed and "CLAIMED" or "+"..Progression.FavoriteCoins.." COINS",UDim2.fromScale(.04,.06),rel(.92,.49),38,Colors.Gold,center)
 Theme.Lettering.outline(amount,.08).Color=Sky.Ink
 amount.TextColor3=Colors.Gold
 text(banner,"Info","One reward per account",rel(.04,.55),rel(.92,.35),19,Sky.Ink,center)
 text(parent,"Like",claimed and "Thanks for playing!" or "Favorite to claim your coins. Likes are optional.",rel(.01,.325),rel(.98,.095),18,Sky.Ink,center)
 if claimed then return end
 button(parent,"Favorite","Favorite on Roblox",rel(.075,.45),rel(.85,.185),"purple",function()self:startFavorite(false)end)
 button(parent,"Check","Already a favorite? Check",rel(.075,.69),rel(.85,.155),"plain",function()self:startFavorite(true)end)
 local note=text(parent,"Access","Checking an existing favorite asks for inventory access. We only check this game.",rel(.04,.855),rel(.92,.14),16,Sky.Muted,center)
 note.TextWrapped=true
end

function Career:bindBoard()
 local world=workspace:WaitForChild("DontDropWorld",30)
 local lobby=world and world:WaitForChild("Lobby",30)
 local signage=lobby and lobby:WaitForChild("Signage",30)
 local board=signage and signage:WaitForChild("FavoriteBoard",30)
 if not board then return end
 local face=Theme.make("SurfaceGui",{Name="ClubBonus",Face=Enum.NormalId.Front,CanvasSize=Vector2.new(1260,680),
  SizingMode=Enum.SurfaceGuiSizingMode.FixedSize,LightInfluence=.05,MaxDistance=115,ZIndexBehavior=Enum.ZIndexBehavior.Sibling},board)
 local f=Theme.frame(face,"Offer",px(24,24),px(1212,632),Sky.White)
 CloudArt.banner(f)
 Theme.stroke(f,Sky.White,9,0);Theme.corner(f,53)
 local center=Enum.TextXAlignment.Center
 local heading=text(f,"Heading","LIKE AND FAVORITE",px(54,38),px(1104,131),114,Sky.White,center)
 Theme.Lettering.outline(heading,.074).Color=Sky.Ink
 text(f,"Thanks","Favorite this game to claim",px(54,180),px(1104,74),61,Sky.Ink,center)
 Icons.add(f,"Coin",px(207,276),px(187,187))
 local reward=text(f,"Reward",Progression.FavoriteCoins.." COINS",px(420,279),px(642,165),116,Colors.Gold,center)
 Theme.Lettering.outline(reward,.074).Color=Sky.Ink
 reward.TextColor3=Colors.Gold
 self.BoardStatus=text(f,"Status","",px(55,503),px(1102,81),65,Sky.Ink,center)
 self.Prompt=board:WaitForChild("Interaction"):WaitForChild("FavoriteBonus")
 self.Prompt.Triggered:Connect(function()
  if self.Root.Visible and self.BonusAvailable then self.UI:open("Favorite bonus") end
 end)
 self.Root:GetPropertyChangedSignal("Visible"):Connect(function()
  self.Prompt.Enabled=self.Root.Visible and self.BonusAvailable
 end)
 self:update()
end

-- Anchor each card independently, leaving the center of the court visible.
function Career.new(ui)
 local self=setmetatable({UI=ui,Rows={}},Career)
 local root=Theme.make("Frame",{Name="CareerRail",BackgroundTransparency=1,Size=rel(1,1),Visible=false},ui.Gui.Root)
 self.Root=root
 local function anchor(name,x,y)
  local frame=Theme.make("Frame",{Name=name,BackgroundTransparency=1,AnchorPoint=Vector2.new(x,y)},root)
  return frame,Theme.make("UIScale",{},frame)
 end
 self.LevelAnchor,self.LevelScale=anchor("LevelAnchor",1,0)
 self.LevelAnchor.Size=px(288,56)
 local level=Theme.button(self.LevelAnchor,"Levels","",px(0,0),rel(1,1),Sky.White,function()ui:open("Levels")end)
 Theme.corner(level,9)
 Sky.gradient(level,hex("1D2E55"),hex("080F27"),68)
 Theme.stroke(level,hex("87DEFF"),1.5,.05)
 Icons.add(level,"Nav_Trophy",px(5,5),px(46,46))
 self.Level=text(level,"Level","LVL 1",px(57,5),px(83,23),19,Sky.White)
 self.XP=text(level,"XP","",px(141,6),px(129,21),15,hex("4AFBFF"),Enum.TextXAlignment.Right)
 self.Fill=line(level,px(56,33),px(214,10),0,Sky.White)
 Sky.gradient(self.Fill,hex("03D3EF"),hex("32FFF0"),0)
 Theme.stroke(self.Fill.Parent,hex("3873A6"),1,.35)
 self.Rewards=text(level,"Rewards","",px(-6,-6),px(32,22),14,hex("0B193B"),Enum.TextXAlignment.Center)
 self.Rewards.BackgroundColor3=mint
 self.Rewards.BackgroundTransparency=0
 Theme.corner(self.Rewards,11)
 self.DailyAnchor,self.DailyScale=anchor("DailyAnchor",0,.5)
 local daily=Theme.button(self.DailyAnchor,"Daily","",px(0,0),rel(1,1),Sky.White,function()ui:open("Quests")end)
 self.Daily=daily
 Theme.corner(daily,10)
 Sky.gradient(daily,hex("233960"),hex("090F26"),75)
 Theme.stroke(daily,hex("87DEFF"),1.5,.09)
 local calendar=Theme.make("Frame",{Name="Calendar",Position=px(16,12),Size=px(21,21),Rotation=8,BackgroundTransparency=1},daily)
 Theme.corner(calendar,3)
 Theme.stroke(calendar,Sky.White,2,0)
 for i=0,2 do
  Theme.make("Frame",{Position=px(3+i*6,-4),Size=px(2,8),BackgroundColor3=Sky.White},calendar)
  for j=0,1 do Theme.make("Frame",{Position=px(3+i*6,7+j*6),Size=px(4,3),BackgroundColor3=Sky.White},calendar)end
 end
 text(daily,"Heading","Daily Tasks",px(49,8),px(122,27),21,Sky.White)
 self.Status=text(daily,"Status","",px(169,8),px(61,27),14,mint,Enum.TextXAlignment.Right)
 local rows=Theme.make("Frame",{Name="Rows",Size=rel(1,1),BackgroundTransparency=1},daily)
 self.TaskRows=rows
 for i,taskInfo in ipairs(Progression.Tasks)do
  local y=43+(i-1)*47
  local title=({Hits="Successful hits",Matches="Play matches",Wins="Win matches"})[taskInfo.Id]
  text(rows,taskInfo.Id,title,px(16,y),px(139,22),16,Sky.White)
  self.Rows[i]={
   Value=text(rows,taskInfo.Id.."Progress","",px(153,y),px(54,22),15,Sky.White,Enum.TextXAlignment.Right),
   Check=text(rows,taskInfo.Id.."Done","✓",px(209,y),px(26,24),22,hex("49FB79"),Enum.TextXAlignment.Center),
   Fill=line(rows,px(16,y+25),px(191,10),0,hex("17E6EB"))
  }
 end
 player:GetAttributeChangedSignal("DDPlaytimeSeconds"):Connect(function()
  if self.Time and self.Time.Parent and ui.Panel=="Career" then self.Time.Text=timeText(ui.Profile)end
 end)
 self:update()
 task.defer(function()self:bindBoard()end)
 return self
end
function Career:resize(size)
 local small=size.X<560 or size.Y<470
 local margin=small and 10 or math.clamp(math.round(size.X*.023),16,40)
 local short=size.Y<515 or size.X<600
 local scale=short and .68 or math.clamp(math.min(size.X/1460,size.Y/830),.77,1.05)
 self.LevelScale.Scale=scale
 self.LevelAnchor.Position=UDim2.new(1,-margin,0,small and 50 or 70)
 self.DailyScale.Scale=scale
 self.DailyAnchor.Size=px(244,short and 65 or 218)
 self.DailyAnchor.Position=short and px(margin,small and 99 or 114) or UDim2.new(0,margin,.335,0)
 if self.Daily:FindFirstChild("Reset") then self.Daily.Reset.Position=px(16,short and 36 or 184)end
 self.TaskRows.Visible=not short
end
function Career:update()
 local p=self.UI.Profile
 local level,done,goal=Progression.level(p.XP)
 self.Level.Text="LVL "..level
 self.XP.Text=done.." / "..goal.." XP"
 self.Fill.Size=rel(done/goal,1)
 local ready=math.max(0,level-(p.LevelClaimed or 1))
 self.Rewards.Visible=ready>0
 self.Rewards.Text="+"..ready
 self.BonusAvailable=p.ProfileLoaded==true and not p.FavoriteClaimed
 if self.Prompt then
  self.Prompt.Enabled=self.BonusAvailable and self.Root.Visible
  self.BoardStatus.Text=p.FavoriteClaimed and "BONUS CLAIMED" or "One reward per account"
 end
 local complete,remaining=0,0
 for i,t in ipairs(Progression.Tasks) do
  local n=math.min((p.Daily or {})[t.Id] or 0,t.Goal)
  local got=(p.Claimed or {})[t.Id]
  if n>=t.Goal then complete+=1;if not got then remaining+=1 end end
  local row=self.Rows[i]
  row.Value.Text=n.." / "..t.Goal
  row.Check.Visible=n>=t.Goal
  row.Fill.Size=rel(n/t.Goal,1)
 end
 self.Status.Text=remaining>0 and "CLAIM "..remaining or complete.." / "..#Progression.Tasks
end

local function tasks(ui,body)
 local p=ui.Profile
 local ready=0
 for period,q in Progression.LuckyQuests do
  local row=(p.LuckyQuests or {})[period]
  if row and not row.Claimed and row.Wins>=q.Goal then ready+=1 end
 end
 text(body,"Schedule","Daily reset at midnight UTC",px(6,2),UDim2.new(.53,-9,0,31),16,Sky.Muted)
 button(body,"LuckyQuests",ready>0 and "Lucky Spins  ·  Claim "..ready or "Lucky quests & codes",UDim2.new(.54,0,0,1),UDim2.new(.46,-13,0,32),ready>0 and "green" or "plain",function()
  require(script.Parent.LuckyRewards).open(ui,"Style")
 end)
 for i,t in ipairs(Progression.Tasks) do
  local f=card(body,t.Id,UDim2.fromOffset(4,42+(i-1)*117),UDim2.new(1,-16,0,103),false)
  local n=math.min(t.Goal,(p.Daily or {})[t.Id] or 0)
  local complete=n>=t.Goal
  local claimed=(p.Claimed or {})[t.Id]
  text(f,"Objective",t.Description,px(16,7),UDim2.new(.68,-20,0,34),23)
  local tierColor=({Easy="207759",Medium="365BA5",Hard="914192"})[t.Difficulty]
  text(f,"Difficulty",t.Difficulty:upper(),UDim2.new(.69,0,0,5),UDim2.new(.31,-14,0,19),14,hex(tierColor),Enum.TextXAlignment.Center)
  text(f,"Prize","+"..t.Coins.." coins   ·   +"..t.XP.." XP",px(16,41),UDim2.new(.68,-22,0,24),17,Sky.Purple)
  line(f,px(16,78),UDim2.new(.68,-26,0,10),n/t.Goal,complete and mint or cyan)
  local b=button(f,"Claim",claimed and "Claimed" or complete and "Claim" or n.." / "..t.Goal,UDim2.new(.69,0,.5,-15),UDim2.new(.31,-14,0,42),complete and not claimed and "green" or "plain",function()
   if complete and not claimed then claim(ui,t.Id)end
  end)
  b.Active=complete and not claimed;b.Selectable=b.Active
 end
 return 402
end
local function milestone(ui,body,y)
 local p=ui.Profile
 local level=Progression.level(p.XP)
 local earned,due=Styles.milestone(level,p.StyleMilestone)
 local f=card(body,"Milestone",px(4,y),UDim2.new(1,-16,0,95),true)
 text(f,"Label",Styles.MilestoneCoins.." coins every 5 levels",px(15,6),UDim2.new(.68,-22,0,31),22,Sky.White)
 text(f,"Details",due>0 and "Earned through level "..earned or "Next reward at level "..(earned+5),px(15,34),UDim2.new(.68,-22,0,18),15,cyan)
 text(f,"SpinBonus","Level rewards also give "..Progression.LuckyPerMilestone.." of each Lucky Spin",px(15,53),UDim2.new(.68,-22,0,17),14,mint)
 line(f,px(15,76),UDim2.new(.68,-27,0,9),due>0 and 1 or (level%5)/5,due>0 and mint or cyan)
 local b=button(f,"Redeem",due>0 and "Claim +"..due or (earned>0 and "Claimed" or "Locked"),UDim2.new(.68,0,.5,-21),UDim2.new(.32,-14,0,42),due>0 and "green" or "plain",function()
  if due>0 then ui.Remote:FireServer("ClaimMilestone",{}) end
 end)
 b.Active=due>0;b.Selectable=b.Active
end
local function hard(ui,body)
 local p=ui.Profile
 text(body,"Progress","Multiplayer  ·  No daily reset",px(6,2),UDim2.new(.60,-9,0,30),17,Sky.Muted)
 text(body,"Balance",(p.UnlimitedGold and "∞" or tostring(p.Coins or 0)).." coins",UDim2.new(.60,0,0,2),UDim2.new(.4,-18,0,30),18,Color3.new(),Enum.TextXAlignment.Right)
 milestone(ui,body,41)
 for i,q in ipairs(Styles.Quests) do
  local n=math.min(q.Goal,(p.HardQuests or {})[q.Id] or 0)
  local complete=n==q.Goal
  local claimed=(p.HardClaimed or {})[q.Id]
  local f=card(body,q.Id,px(4,148+(i-1)*119),UDim2.new(1,-16,0,107),false)
  text(f,"Name",q.Name,px(16,6),UDim2.new(.66,-18,0,33),23)
  text(f,"Description",q.Description,px(16,40),UDim2.new(.66,-20,0,36),16,Sky.Muted).TextWrapped=true
  text(f,"Prize","+"..q.Coins.." coins",UDim2.new(.68,0,0,9),UDim2.new(.32,-14,0,23),16,Sky.Purple,Enum.TextXAlignment.Center)
  line(f,px(16,84),UDim2.new(.66,-24,0,10),n/q.Goal,complete and mint or cyan)
  local b=button(f,"Claim",claimed and "Claimed" or complete and "Claim" or n.." / "..q.Goal,UDim2.new(.68,0,0,43),UDim2.new(.32,-14,0,42),complete and not claimed and "green" or "plain",function()
   if complete and not claimed then ui.Remote:FireServer("ClaimHardQuest",{Id=q.Id}) end
  end)
  b.Active=complete and not claimed;b.Selectable=b.Active
 end
 return 148+#Styles.Quests*119
end

local function levels(ui,body)
 local p=ui.Profile
 local level,done,goal=Progression.level(p.XP)
 local nextLevel=(p.LevelClaimed or 1)+1
 local header=card(body,"YourLevel",px(5,5),UDim2.new(1,-17,0,90),true)
 text(header,"Level","LEVEL "..level,px(18,10),UDim2.new(.5,-18,0,37),27,Sky.White)
 text(header,"Progress",done.." / "..goal.." XP",UDim2.new(.5,0,0,12),UDim2.new(.5,-18,0,35),19,cyan,Enum.TextXAlignment.Right)
 line(header,px(18,58),UDim2.new(1,-36,0,14),done/goal,cyan)
 milestone(ui,body,107)
 for i=0,4 do
  local target=nextLevel+i
  local f=card(body,"Level"..target,px(5,214+i*78),UDim2.new(1,-17,0,68),false)
  local bonus=target%5==0
  text(f,"Label","Level "..target,px(13,bonus and 2 or 9),UDim2.new(.29,-10,0,bonus and 34 or 50),21)
  if bonus then text(f,"LuckyBonus","+"..Progression.LuckyPerMilestone.." Lucky Style & Ability Spins each",px(13,40),UDim2.new(.65,-18,0,21),15,Sky.Purple) end
  Icons.add(f,"Coin",UDim2.new(.30,0,.5,bonus and -32 or -18),px(36,36))
  text(f,"Prize","+"..Progression.reward(target),UDim2.new(.30,37,0,bonus and 1 or 9),UDim2.new(.33,-38,0,bonus and 34 or 50),20,Sky.Purple)
  local ready=level>=target and i==0
  local b=button(f,"Claim",ready and "Claim" or level>=target and "Up next" or "Locked",UDim2.new(.65,0,0,12),UDim2.new(.35,-12,0,44),ready and "green" or "plain",function()
   if ready then claim(ui,"Level",target)end
  end)
  b.Active=ready;b.Selectable=ready
 end
 return 612
end

function Career:stats(body)
 local p=self.UI.Profile
 local stats={
  {"Playtime",timeText(p)},{"Wins",p.Wins},{"Successful hits",p.Hits},
  {"Matches",p.Matches},{"Losses",p.Losses},{"Draws",p.Draws},
  {"Win streak",p.WinStreak},{"Best streak",p.BestStreak},{"Best rally",p.BestRally},
  {"Perfect hits",p.Perfect},{"Forfeits",p.Forfeits},{"Total XP",p.XP},
 }
 local cols=self.UI.Gui.Root.AbsoluteSize.X<590 and 2 or 3
 local height=math.ceil(#stats/cols)*89+12
 for i,row in ipairs(stats) do
  local f=card(body,"Stat"..i,UDim2.new(((i-1)%cols)/cols,5,0,4+math.floor((i-1)/cols)*89),UDim2.new(1/cols,-15,0,78),i<=3)
  text(f,"Stat",row[1],px(13,6),UDim2.new(1,-24,0,23),16,i<=3 and cyan or Sky.Muted)
  local amount=text(f,"Value",row[2] or 0,px(13,27),UDim2.new(1,-24,0,43),28,i<=3 and Sky.White or Sky.Ink)
  if i==1 then self.Time=amount end
 end
 if (p.Unclassified or 0)>0 then
  text(body,"History",p.Unclassified.." older results have no loss or draw record.",px(6,height),UDim2.new(1,-12,0,32),15,Sky.Muted)
  height+=36
 end
 if self.BonusAvailable then
  button(body,"FavoriteBonus","Like and favorite   ·   +"..Progression.FavoriteCoins.." coins",px(5,height),UDim2.new(1,-18,0,44),"gold",function()self.UI:open("Favorite bonus")end)
  height+=58
 end
 return height
end
function Career:render(kind)
 local ui=self.UI
 local parent=ui.Content
 for i,tab in ipairs({{"Career","Career"},{"Quests","Daily"},{"Hard Quests","Hard Quests"},{"Levels","Levels"}}) do
  button(parent,tab[1].."Tab",tab[2],UDim2.new((i-1)/4,5,0,5),UDim2.new(.25,-12,0,44),kind==tab[1] and "purple" or "plain",function()
   if kind~=tab[1] then ui:open(tab[1])end
  end)
 end
 local body=Theme.make("ScrollingFrame",{Name="Body",Position=px(0,62),Size=UDim2.new(1,0,1,-62),BorderSizePixel=0,BackgroundTransparency=1,
  ScrollBarImageColor3=Sky.Purple,ScrollBarThickness=5,ScrollingDirection=Enum.ScrollingDirection.Y},parent)
 local h=kind=="Hard Quests" and hard(ui,body) or kind=="Quests" and tasks(ui,body) or kind=="Levels" and levels(ui,body) or self:stats(body)
 body.CanvasSize=px(0,h)
end
return Career
