local Players=game:GetService("Players")
local player=Players.LocalPlayer
local Progression=require(game.ReplicatedStorage.DontDrop.Progression)
local Styles=require(game.ReplicatedStorage.DontDrop.StyleConfig)
local Theme=require(script.Parent.UITheme)
local Kit=require(script.Parent.UIKit)
local FavoritePrompt=require(script.Parent.FavoritePrompt)
local Career={}
Career.__index=Career
local px,rel=UDim2.fromOffset,UDim2.fromScale
local C=Kit.Colors
local middle=Vector2.new(.5,.5)
local mid,right=Enum.TextXAlignment.Center,Enum.TextXAlignment.Right
local ellipsis=Enum.TextTruncate.AtEnd
local side=136 -- right column of every card: the prize, then the claim button

-- Profile updates redraw these pages, so bars show their value at once.
local function meter(parent,position,size,fraction,color)
 local track=Kit.meter(parent,"Track",{Position=position,Size=size},color)
 track.Fill.Size=rel(math.clamp(fraction,0,1),1)
 return track.Fill
end
-- Only something you can claim looks like a button. The rest is a quiet tag.
local function action(parent,name,value,ready,claimed,y,callback)
 if ready then
  local b=Kit.button(parent,name,value,"primary",nil,callback)
  b.AnchorPoint=middle
  b.Position=UDim2.new(1,-12-side*.5,0,y)
  b.Size=px(side,44)
  return b
 end
 local tag,_,set=Kit.state(parent,name,{AnchorPoint=middle,Position=UDim2.new(1,-12-side*.5,0,y)})
 set(claimed and "Equipped" or "Owned",value)
 tag.BackgroundColor3=C.Mist
 return tag
end
local function prize(parent,coins,y)
 local row=Kit.clear(parent,"Prize",{AnchorPoint=middle,Position=UDim2.new(1,-12-side*.5,0,y),Size=px(side,24)})
 Theme.make("UIListLayout",{FillDirection=Enum.FillDirection.Horizontal,HorizontalAlignment=Enum.HorizontalAlignment.Center,
  VerticalAlignment=Enum.VerticalAlignment.Center,Padding=UDim.new(0,4),SortOrder=Enum.SortOrder.LayoutOrder},row)
 Kit.icon(row,"Coin",24,{LayoutOrder=1})
 Kit.text(row,"Amount","+"..coins,"Number",{LayoutOrder=2,AutomaticSize=Enum.AutomaticSize.X,Size=UDim2.new(0,0,1,0)})
end
-- One goal: what to do and how far along on the left, reward and claim on the
-- right. Daily tasks, hard quests and the milestone all use this card.
local function goal(list,q)
 local extra=q.Tall and 18 or 0
 local f=Kit.card(list,q.Name,{Size=UDim2.new(1,0,0,96+extra),LayoutOrder=q.Order,BackgroundColor3=q.Color or C.Paper})
 local room=UDim2.new(1,-16-side-32,0,24)
 Kit.text(f,"Title",q.Title,"Number",{Position=px(16,10),Size=room,TextTruncate=ellipsis})
 local left=16
 if q.Tag then
  Kit.pill(f,"Difficulty",q.Tag,q.TagColor,{Position=px(16,36),Size=px(72,22)})
  left=96
 end
 Kit.text(f,"Detail",q.Detail,"Small",{Position=px(left,37),Size=UDim2.new(1,-left-side-32,0,20+extra),
  TextWrapped=q.Tall==true,TextTruncate=ellipsis,TextColor3=q.Color and C.Ink or nil})
 meter(f,px(18,68+extra),UDim2.new(1,-20-side-32,0,14),q.Fraction,q.Fraction>=1 and C.Go or C.Sky)
 prize(f,q.Coins,22+extra*.5)
 action(f,q.Button or "Claim",q.Label,q.Ready,q.Claimed,62+extra*.5,q.Click)
 return f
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
 local claimed=ui.Profile.FavoriteClaimed
 local page=Kit.clear(ui.Content,"Offer",{AnchorPoint=middle,Position=rel(.5,.5),Size=UDim2.new(1,-8,1,-8)})
 Theme.make("UISizeConstraint",{MaxSize=Vector2.new(720,300)},page)
 local bonus=Kit.card(page,"Bonus",{Size=UDim2.new(claimed and 1 or .4,0,1,0),BackgroundColor3=C.Sun})
 local stack=Kit.clear(bonus,"Stack",{AnchorPoint=middle,Position=rel(.5,.5),Size=UDim2.new(1,-24,0,164)})
 Kit.icon(stack,"Coin",72,{Position=UDim2.new(.5,0,0,36)})
 Kit.text(stack,"Amount",claimed and "CLAIMED" or "+"..Progression.FavoriteCoins.." COINS","Title",{TextXAlignment=mid,
  Position=px(0,80),Size=UDim2.new(1,0,0,36)})
 Kit.text(stack,"Info",(claimed and "Thanks for playing! " or "").."One reward per account","Strong",{TextXAlignment=mid,TextWrapped=true,
  Position=px(0,120),Size=UDim2.new(1,0,0,40)})
 if claimed then return end
 local column=Kit.clear(page,"Actions",{AnchorPoint=Vector2.new(1,.5),Position=rel(1,.5),Size=UDim2.new(.6,-16,0,220)})
 Kit.text(column,"Like","Favorite to claim your coins. Likes are optional.","Strong",{TextWrapped=true,TextXAlignment=mid,Size=UDim2.new(1,0,0,40)})
 local go=Kit.button(column,"Favorite","Favorite on Roblox","primary",{TextSize=20},function()self:startFavorite(false)end)
 go.AnchorPoint=middle;go.Position=UDim2.new(.5,0,0,76);go.Size=UDim2.new(1,-8,0,56)
 local check=Kit.button(column,"Check","Already a favorite? Check","secondary",{TextSize=16},function()self:startFavorite(true)end)
 check.AnchorPoint=middle;check.Position=UDim2.new(.5,0,0,134);check.Size=UDim2.new(1,-8,0,44)
 Kit.text(column,"Access","Checking an existing favorite asks for inventory access. We only check this game.","Small",{TextWrapped=true,
  TextXAlignment=mid,TextYAlignment=Enum.TextYAlignment.Top,Position=px(0,164),Size=UDim2.new(1,0,0,54)})
end

function Career:bindBoard()
 local world=workspace:WaitForChild("DontDropWorld",30)
 local lobby=world and world:WaitForChild("Lobby",30)
 local signage=lobby and lobby:WaitForChild("Signage",30)
 local board=signage and signage:WaitForChild("FavoriteBoard",30)
 if not board then return end
 local face=Theme.make("SurfaceGui",{Name="ClubBonus",Face=Enum.NormalId.Front,CanvasSize=Vector2.new(1260,680),
  SizingMode=Enum.SurfaceGuiSizingMode.FixedSize,LightInfluence=.05,MaxDistance=115,ZIndexBehavior=Enum.ZIndexBehavior.Sibling},board)
 local f=Kit.box(face,"Offer",{Position=px(16,16),Size=px(1228,648),BackgroundColor3=C.Mist})
 Kit.corner(f,56)
 Kit.outline(f,14)
 local band=Kit.box(f,"Header",{Position=px(14,14),Size=px(1200,170),BackgroundColor3=C.Sky})
 Kit.cap(band,"Top",42)
 local texture=Kit.clear(band,"Print",{Size=rel(1/3,1/3)})
 Kit.scale(texture,3)
 Kit.pattern(texture,{Balloons=false})
 Kit.box(f,"HeaderLine",{Position=px(14,184),Size=px(1200,12),BackgroundColor3=C.Ink})
 Kit.text(band,"Heading","LIKE AND FAVORITE","Display",{TextSize=96,TextXAlignment=mid,ZIndex=8})
 Kit.text(f,"Thanks","Favorite this game to claim","Number",{TextSize=60,TextXAlignment=mid,Position=px(54,212),Size=px(1120,76)})
 Kit.balloon(f,"Balloon",170,{Position=px(220,392)}).Rotation=-8
 Kit.icon(f,"Coin",180,{Position=px(430,392)})
 Kit.text(f,"Reward",Progression.FavoriteCoins.." COINS","Display",{TextSize=100,TextColor3=C.Sun,Position=px(540,310),Size=px(640,164)})
 local status=Kit.box(f,"StatusPlate",{Position=px(134,510),Size=px(960,100)})
 Kit.corner(status,50)
 Kit.outline(status,8)
 self.BoardStatus=Kit.text(status,"Status","","Number",{TextSize=56,TextXAlignment=mid})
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
 -- ArcadeNavigation places these two cards and sets their type sizes.
 local level=Kit.card(self.LevelAnchor,"Levels",{Size=rel(1,1)},true)
 level.Activated:Connect(function()ui:open("Levels")end)
 self.Level=Kit.text(level,"Level","LVL 1","Number")
 self.XP=Kit.text(level,"XP","","Small",{TextXAlignment=right})
 self.Fill=meter(level,px(48,28),px(140,8),0,C.Teal)
 self.Rewards=Kit.text(level,"Rewards","","Button",{TextSize=14,TextXAlignment=mid,BackgroundTransparency=0})
 self.DailyAnchor,self.DailyScale=anchor("DailyAnchor",0,.5)
 local daily=Kit.card(self.DailyAnchor,"Daily",{Size=rel(1,1)},true)
 daily.Activated:Connect(function()ui:open("Quests")end)
 self.Daily=daily
 Kit.clear(daily,"Calendar")
 Kit.text(daily,"Heading","Daily Tasks","Heading")
 self.Status=Kit.text(daily,"Status","","Number",{TextSize=14,TextXAlignment=mid})
 local rows=Kit.clear(daily,"Rows",{Size=rel(1,1)})
 self.TaskRows=rows
 for i,taskInfo in ipairs(Progression.Tasks)do
  local title=({Hits="Successful hits",Matches="Play matches",Wins="Win matches"})[taskInfo.Id]
  Kit.text(rows,taskInfo.Id,title,"Strong")
  self.Rows[i]={
   Value=Kit.text(rows,taskInfo.Id.."Progress","","Number",{TextXAlignment=right}),
   Check=Kit.text(rows,taskInfo.Id.."Done","✓","Number",{TextXAlignment=mid}),
   Fill=meter(rows,px(12,68+(i-1)*36),px(216,8),0,C.Go)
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

-- The strip above a list: a short fact on the left, one control on the right.
local function strip(list)
 return Kit.clear(list,"Strip",{Size=UDim2.new(1,0,0,44),LayoutOrder=-2})
end
local function tasks(ui,body)
 local p=ui.Profile
 local ready=0
 for period,q in Progression.LuckyQuests do
  local row=(p.LuckyQuests or {})[period]
  if row and not row.Claimed and row.Wins>=q.Goal then ready+=1 end
 end
 local top=strip(body)
 Kit.text(top,"Schedule","Daily reset at midnight UTC","Strong",{Position=px(4,0),Size=UDim2.new(1,-244,1,0),TextColor3=C.Muted,TextTruncate=ellipsis})
 local lucky=Kit.button(top,"LuckyQuests",ready>0 and "Lucky Spins  ·  Claim "..ready or "Lucky quests & codes",ready>0 and "sun" or "secondary",{TextSize=16},function()
  require(script.Parent.LuckyRewards).open(ui,"Style")
 end)
 lucky.AnchorPoint=middle
 lucky.Position=UDim2.new(1,-116,.5,0)
 lucky.Size=px(232,44)
 local colors={Easy=C.Go,Medium=C.Sun,Hard=C.Grape:Lerp(C.Paper,.45)}
 for i,t in ipairs(Progression.Tasks) do
  local n=math.min(t.Goal,(p.Daily or {})[t.Id] or 0)
  local complete=n>=t.Goal
  local claimed=(p.Claimed or {})[t.Id]
  goal(body,{Name=t.Id,Order=i,Title=t.Description,Tag=t.Difficulty:upper(),TagColor=colors[t.Difficulty],Detail="+"..t.XP.." XP",
   Coins=t.Coins,Fraction=n/t.Goal,Ready=complete and not claimed,Claimed=claimed,
   Label=claimed and "Claimed" or complete and "Claim" or n.." / "..t.Goal,
   Click=function()
    if complete and not claimed then claim(ui,t.Id)end
   end})
 end
end
-- Sits on top while coins are waiting, otherwise below the goals.
local function milestone(ui,body,narrow)
 local p=ui.Profile
 local level=Progression.level(p.XP)
 local earned,due=Styles.milestone(level,p.StyleMilestone)
 goal(body,{Name="Milestone",Order=due>0 and -1 or 1000,Color=C.Sun:Lerp(C.Paper,.65),Tall=true,Button="Redeem",
  Title=Styles.MilestoneCoins.." coins every 5 levels",
  Detail=(due>0 and "Earned through level "..earned or "Next reward at level "..(earned+5))..(narrow and ". " or "\n")
   .."Level rewards also give "..Progression.LuckyPerMilestone.." of each Lucky Spin",
  Coins=due>0 and due or Styles.MilestoneCoins,Fraction=due>0 and 1 or (level%5)/5,Ready=due>0,Claimed=earned>0,
  Label=due>0 and "Claim +"..due or (earned>0 and "Claimed" or "Locked"),
  Click=function()
   if due>0 then ui.Remote:FireServer("ClaimMilestone",{}) end
  end})
end
local function hard(ui,body,narrow)
 local p=ui.Profile
 local top=strip(body)
 Kit.text(top,"Progress","Multiplayer  ·  No daily reset","Strong",{Position=px(4,0),Size=UDim2.new(1,-164,1,0),TextColor3=C.Muted,TextTruncate=ellipsis})
 local _,_,balance=Kit.state(top,"Balance",{AnchorPoint=Vector2.new(1,.5),Position=rel(1,.5)})
 balance("Price",(p.UnlimitedGold and "∞" or tostring(p.Coins or 0)).." coins")
 milestone(ui,body,narrow)
 for i,q in ipairs(Styles.Quests) do
  local n=math.min(q.Goal,(p.HardQuests or {})[q.Id] or 0)
  local complete=n==q.Goal
  local claimed=(p.HardClaimed or {})[q.Id]
  -- Rewards to collect come first, finished quests last.
  goal(body,{Name=q.Id,Order=i+(claimed and 200 or complete and 0 or 100),Title=q.Name,Detail=q.Description,Tall=narrow,
   Coins=q.Coins,Fraction=n/q.Goal,Ready=complete and not claimed,Claimed=claimed,
   Label=claimed and "Claimed" or complete and "Claim" or n.." / "..q.Goal,
   Click=function()
    if complete and not claimed then ui.Remote:FireServer("ClaimHardQuest",{Id=q.Id}) end
   end})
 end
end

local function levels(ui,body,narrow)
 local p=ui.Profile
 local level,done,needed=Progression.level(p.XP)
 local nextLevel=(p.LevelClaimed or 1)+1
 local header=Kit.card(body,"YourLevel",{Size=UDim2.new(1,0,0,88),LayoutOrder=-2,BackgroundColor3=C.Teal})
 Kit.icon(header,"Trophy",48,{Position=UDim2.new(0,40,.5,0)})
 Kit.text(header,"Level","LEVEL "..level,"Title",{Position=px(76,12),Size=UDim2.new(.5,-76,0,32)})
 Kit.text(header,"Progress",done.." / "..needed.." XP","Button",{TextXAlignment=right,Position=UDim2.new(.5,0,0,12),Size=UDim2.new(.5,-20,0,32)})
 meter(header,px(78,54),UDim2.new(1,-98,0,16),done/needed,C.Sun)
 milestone(ui,body,narrow)
 for i=0,4 do
  local target=nextLevel+i
  local bonus=target%5==0
  local ready=level>=target and i==0
  local height=bonus and 80 or 64
  local f=Kit.card(body,"Level"..target,{Size=UDim2.new(1,0,0,height),LayoutOrder=i+1})
  local y=bonus and 10 or 20
  Kit.text(f,"Label","Level "..target,"Number",{Position=px(16,y),Size=px(104,24)})
  Kit.icon(f,"Coin",32,{Position=px(140,y+12)})
  Kit.text(f,"Prize","+"..Progression.reward(target),"Number",{Position=px(164,y),Size=UDim2.new(1,-164-side-24,0,24)})
  if bonus then
   Kit.text(f,"LuckyBonus","+"..Progression.LuckyPerMilestone.." Lucky Style & Ability Spins each","Small",{Position=px(16,44),
    Size=UDim2.new(1,-side-44,0,20),TextTruncate=ellipsis})
  end
  action(f,"Claim",ready and "Claim" or level>=target and "Up next" or "Locked",ready,false,height*.5,function()
   if ready then claim(ui,"Level",target)end
  end)
 end
end

function Career:stats(body)
 local p=self.UI.Profile
 local stats={
  {"Playtime",timeText(p)},{"Wins",p.Wins},{"Successful hits",p.Hits},
  {"Matches",p.Matches},{"Losses",p.Losses},{"Draws",p.Draws},
  {"Win streak",p.WinStreak},{"Best streak",p.BestStreak},{"Best rally",p.BestRally},
  {"Perfect hits",p.Perfect},{"Forfeits",p.Forfeits},{"Total XP",p.XP},
 }
 if self.BonusAvailable then
  local slot=Kit.clear(body,"BonusSlot",{Size=UDim2.new(1,0,0,52),LayoutOrder=-1})
  local b=Kit.button(slot,"FavoriteBonus","Like and favorite   ·   +"..Progression.FavoriteCoins.." coins","sun",{Icon="Coin",IconSize=32},function()
   self.UI:open("Favorite bonus")
  end)
  b.AnchorPoint=middle;b.Position=rel(.5,.5);b.Size=rel(1,1)
 end
 -- The three headline numbers are big and bright; the rest are quiet facts.
 local cols=self.UI.Gui.Root.AbsoluteSize.X<590 and 2 or 3
 local colors={C.Sky,C.Sun,C.Go}
 local line
 for i,row in ipairs(stats) do
  local column=(i-1)%cols
  local top=i<=3
  if column==0 then
   line=Kit.clear(body,"StatRow"..i,{Size=UDim2.new(1,0,0,top and 80 or 64),LayoutOrder=i})
  end
  local f=Kit.card(line,"Stat"..i,{Position=UDim2.new(column/cols,column*8/cols,0,0),Size=UDim2.new(1/cols,-8*(cols-1)/cols,1,0),
   BackgroundColor3=top and colors[i] or C.Paper})
  local left=16
  if top then
   left=68
   if i==3 then Kit.balloon(f,"HitsIcon",42,{Position=UDim2.new(0,36,.5,0)})
   else Kit.icon(f,i==1 and "Play" or "Trophy",48,{Position=UDim2.new(0,36,.5,0)}) end
  end
  local amount=Kit.text(f,"Value",tostring(row[2] or 0),"Number",{TextSize=top and 24 or 20,TextTruncate=ellipsis,
   Position=UDim2.new(0,left,.5,-24),Size=UDim2.new(1,-left-12,0,26)})
  Kit.text(f,"Stat",row[1],"Small",{Position=UDim2.new(0,left,.5,3),Size=UDim2.new(1,-left-12,0,18),
   TextColor3=top and C.Ink or C.Muted,TextTruncate=ellipsis})
  if i==1 then self.Time=amount end
 end
 if (p.Unclassified or 0)>0 then
  Kit.text(body,"History",p.Unclassified.." older results have no loss or draw record.","Small",{Size=UDim2.new(1,0,0,20),LayoutOrder=100})
 end
end
function Career:render(kind)
 local ui=self.UI
 local parent=ui.Content
 local bar=Kit.tabs(parent,"Tabs",{{"CareerTab","Career"},{"QuestsTab","Daily"},{"Hard QuestsTab","Hard Quests"},{"LevelsTab","Levels"}},
  kind.."Tab",function(id)
   local picked=id:gsub("Tab$","")
   if kind~=picked then ui:open(picked)end
  end)
 bar.Position=px(8,4)
 bar.Size=UDim2.new(1,-24,0,44)
 local body=Kit.list(parent,"Body",8)
 body.Position=px(0,52)
 body.Size=UDim2.new(1,0,1,-52)
 local narrow=Kit.size(ui.Gui.Root).X<660
 if kind=="Hard Quests" then hard(ui,body,narrow)
 elseif kind=="Quests" then tasks(ui,body)
 elseif kind=="Levels" then levels(ui,body,narrow)
 else self:stats(body) end
end
return Career
