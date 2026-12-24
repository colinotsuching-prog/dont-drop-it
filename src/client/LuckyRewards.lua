-- Both menus share this balance button and the same quest / code sheet.
local P=require(game.ReplicatedStorage.DontDrop.Progression)
local Theme=require(script.Parent.UITheme)
local Kit=require(script.Parent.UIKit)
local C=Kit.Colors
local make=Theme.make
local px,rel,hex=UDim2.fromOffset,UDim2.fromScale,Color3.fromHex
local Rarity=require(script.Parent.SkyTheme).Rarities
local middle=Vector2.new(.5,.5)
local center=Enum.TextXAlignment.Center
local good,bad=hex("136432"),hex("A52745")
local Lucky={}
local function box(object,x,y,w,h)
 object.Position=px(math.round(x),math.round(y))
 object.Size=px(math.round(w),math.round(h))
end
-- A spin button with its balance, and a plus that opens this sheet.
function Lucky.button(parent,kind,onSpin,onInfo)
 local group=Kit.clear(parent,"Lucky"..kind)
 local spin=Kit.button(group,"LuckySpin","","sun",{Mark="Star",IconSize=24},onSpin)
 spin.AnchorPoint=middle
 spin.Position,spin.Size=UDim2.new(.5,-26,.5,0),UDim2.new(1,-52,1,0)
 local title=Kit.Parts[spin].Label
 title.Visible=true
 local plus=Kit.button(group,"GetLuckySpins","+","secondary",{TextSize=24},onInfo)
 plus.AnchorPoint=middle
 plus.Position,plus.Size=UDim2.new(1,-22,.5,0),UDim2.new(0,44,1,0)
 return group,title
end

function Lucky.close(ui)
 local view=ui.LuckySheet
 if view then
  ui.LuckySheet=nil
  view.Root:Destroy()
 end
end
function Lucky.update(ui)
 local view=ui.LuckySheet
 if not view then return end
 local p=ui.Profile
 view.Style.Text="Style  "..(p.LuckyStyleSpins or 0)
 view.Ability.Text="Ability  "..(p.LuckyAbilitySpins or 0)
 for period,q in P.LuckyQuests do
  local row=view[period]
  local state=(p.LuckyQuests or {})[period] or {}
  local wins=math.min(q.Goal,state.Wins or 0)
  local ready=wins==q.Goal and not state.Claimed
  row.Track.Size=rel(wins/q.Goal,1)
  row.Track.BackgroundColor3=wins==q.Goal and C.Go or row.Color
  -- Only a finished quest shows a button. Until then the count sits there.
  Kit.setEnabled(row.Claim,ready)
  row.Claim.Visible=ready
  row.Tag.Visible=not ready
  row.SetTag(state.Claimed and "Equipped" or "Owned",state.Claimed and "Claimed" or wins.." / "..q.Goal)
  row.Tag.BackgroundColor3=C.Mist
 end
end
-- Both entry points share the server's per-player rate limit.
function Lucky.submitCode(ui,box)
 if not box.Text:find("%S") or #box.Text>48 then
  Lucky.message(ui,{Action="RedeemLuckyCode",Text="Enter a valid code"})
  return
 end
 if os.clock()<(ui.NextCodeAt or 0) then return end
 ui.NextCodeAt=os.clock()+1.05
 ui.Remote:FireServer("RedeemLuckyCode",{Code=box.Text})
end
function Lucky.message(ui,result)
 if result.Action=="RedeemLuckyCode" and not ui.LuckySheet and ui.Shop and ui.Shop:codeResult(result) then return end
 if not ui.LuckySheet then ui:toast(result.Text,result.Success and "green" or "gold");return end
 local view=ui.LuckySheet
 view.Status.Text=result.Text
 view.Status.TextColor3=result.Success and good or bad
 if result.Success and result.Action=="RedeemLuckyCode" then view.Code.Text="" end
end
function Lucky.open(ui,kind)
 if ui.LuckySheet or ui.State.InMatch or ui.CourtActive then return end
 local root=make("TextButton",{Name="LuckyRewards",Text="",AutoButtonColor=false,BackgroundTransparency=1,
  Size=rel(1,1),Active=true,ZIndex=50},ui.Gui.Root)
 local view={Root=root};ui.LuckySheet=view
 Kit.backdrop(root)
 local sheet=Kit.panel(root,"Rewards",{Title="LUCKY SPINS",Color=C.Grape,OnClose=function()Lucky.close(ui)end,
  Art=function(header) return Kit.mark(header,"Star",32,{ZIndex=6},C.Sun) end})
 local panel=sheet.Root
 root.Activated:Connect(function()Lucky.close(ui)end)
 local style,styleText=Kit.pill(panel,"Style","",C.Paper)
 local ability,abilityText=Kit.pill(panel,"Ability","",C.Paper)
 view.Style,view.Ability=styleText,abilityText
 for _,text in {styleText,abilityText} do text.TextSize=16 end

 -- What a lucky spin can give, before any way to earn one.
 local facts=Kit.card(panel,"Facts")
 Kit.text(facts,"Heading","Lucky odds","Number",{Position=px(16,8),Size=UDim2.new(1,-32,0,22)})
 local odds=Kit.clear(facts,"Odds",{Position=px(16,32),Size=UDim2.new(1,-32,0,40)})
 for i,tier in P.LuckyTiers do
  local cell=Kit.clear(odds,tier.Name,{Position=rel((i-1)%2*.5,math.floor((i-1)/2)*.5),Size=rel(.5,.5)})
  local dot=Kit.box(cell,"Dot",{AnchorPoint=middle,Position=UDim2.new(0,7,.5,0),Size=px(14,14),BackgroundColor3=hex(Rarity[tier.Name])})
  Theme.corner(dot,7)
  Kit.outline(dot,2)
  Kit.text(cell,"Chance",tier.Name.." "..tier.Weight.."%","Strong",{TextSize=14,Position=px(20,0),Size=UDim2.new(1,-20,1,0)})
 end
 Kit.text(facts,"Guarantee",kind=="Ability" and "Rare or higher. All rolls can repeat."
  or "Rare or higher. A style spin replaces the selected slot.","Small",{Position=px(16,74),Size=UDim2.new(1,-32,1,-80),
  TextWrapped=true,TextYAlignment=Enum.TextYAlignment.Top})

 local quests={}
 for i,period in {"Daily","Weekly"} do
  local q=P.LuckyQuests[period]
  local card=Kit.card(panel,period)
  local color=period=="Daily" and C.Grape or C.TeamBlue
  local copy=Kit.clear(card,"Copy",{AnchorPoint=Vector2.new(0,.5),Position=rel(0,.5),Size=UDim2.new(1,-136,0,64)})
  Kit.text(copy,"Reward","+"..q.Amount.." Lucky "..q.Currency.." Spins","Number",{Position=px(16,0),Size=UDim2.new(1,-16,0,22),
   TextTruncate=Enum.TextTruncate.AtEnd})
  Kit.text(copy,"Quest",period..": win "..q.Goal.." multiplayer matches","Small",{Position=px(16,23),Size=UDim2.new(1,-16,0,18),
   TextTruncate=Enum.TextTruncate.AtEnd})
  local track=Kit.meter(copy,"Track",{Position=px(18,48),Size=UDim2.new(1,-20,0,12)},color)
  local claim=Kit.button(card,"Claim","Claim","primary",nil,function()
   local state=(ui.Profile.LuckyQuests or {})[period]
   if state and state.Wins>=q.Goal and not state.Claimed then
    ui.Remote:FireServer("ClaimLuckyQuest",{Period=period,Stamp=state.Stamp})
   end
  end)
  claim.AnchorPoint=middle
  local tag,_,set=Kit.state(card,"Progress",{AnchorPoint=middle})
  quests[i]={Card=card,Copy=copy,Claim=claim,Tag=tag}
  view[period]={Track=track.Fill,Claim=claim,Tag=tag,SetTag=set,Color=color}
 end
 local level=Kit.card(panel,"Level",{BackgroundColor3=C.Sun:Lerp(C.Paper,.65)})
 Kit.text(level,"Label","Every 5 levels: +"..P.LuckyPerMilestone.." of each Lucky Spin","Strong",{TextSize=14,TextWrapped=true,
  Position=px(16,0),Size=UDim2.new(1,-152,1,0)})
 local levels=Kit.button(level,"Levels","Levels","secondary",{TextSize=16},function()
  Lucky.close(ui)
  if ui.Panel~="Levels" then ui:open("Levels") end
 end)
 levels.AnchorPoint=middle
 levels.Position,levels.Size=UDim2.new(1,-66,.5,0),px(108,44)

 local code=make("TextBox",{Name="Code",Text="",PlaceholderText="Enter a reward code",ClearTextOnFocus=false,FontFace=Kit.Fonts.Display,
  TextSize=16,TextColor3=C.Ink,PlaceholderColor3=C.Muted,BackgroundColor3=C.Paper},panel)
 Kit.corner(code)
 local rim=Kit.outline(code)
 code.Focused:Connect(function() rim.Color=C.TeamBlue end)
 view.Code=code
 local function submit()
  if ui.LuckySheet==view then Lucky.submitCode(ui,code) end
 end
 code.FocusLost:Connect(function(enter)
  rim.Color=C.Ink
  if enter then submit() end
 end)
 local redeem=Kit.button(panel,"Redeem","Redeem","sky",nil,submit)
 view.Status=Kit.text(panel,"Status","Daily reset at midnight UTC. Weekly reset on Monday.","Small",{TextWrapped=true,TextXAlignment=center})

 -- Ways to earn on the left; odds and codes on the right.
 local function layout()
  local size=Kit.size(root)
  if size.X<1 or size.Y<1 then return end
  local screen=Kit.screen(size)
  local compact,gap=screen.Compact,screen.Gap
  local w=math.floor(math.min(screen.W-(compact and 16 or 48),840))
  local h=math.floor(math.min(screen.H-(compact and 16 or 48),compact and 400 or 456))
  Kit.scale(panel,screen.Scale)
  local x,y,bw,bh=sheet:layout(w,h,compact)
  local pw=compact and 96 or 120
  local edge=w-4-screen.Pad-sheet.CloseSize-gap-pw
  for i,tag in {ability,style} do
   box(tag,edge-(i-1)*(pw+8),4+(sheet.Band-32)*.5,pw,32)
   Theme.corner(tag,16)
  end
  -- Small phones give the quests more room and a slimmer claim button.
  local slim=w<700
  local act=slim and 88 or 108
  local left=math.floor((bw-screen.Pad)*(slim and .6 or .56))
  local right=bw-screen.Pad-left
  local foot=compact and 52 or 64
  local each=math.floor((bh-foot-gap*2)/2)
  for i,quest in quests do
   box(quest.Card,x,y+(i-1)*(each+gap),left,each)
   quest.Copy.Size=UDim2.new(1,-act-24,0,64)
   quest.Claim.Position,quest.Claim.Size=UDim2.new(1,-12-act*.5,.5,0),px(act,44)
   quest.Tag.Position=quest.Claim.Position
  end
  box(level,x,y+bh-foot,left,foot)
  local rx=x+left+screen.Pad
  local note,bar=36,compact and 44 or 48
  box(view.Status,rx,y+bh-note,right,note)
  local cy=y+bh-note-4-bar
  box(code,rx,cy,right-112,bar)
  Kit.place(redeem,rx+right-104,cy,104,bar)
  box(facts,rx,y,right,cy-gap-y)
 end
 root:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
 layout()
 Lucky.update(ui)
end
return Lucky
