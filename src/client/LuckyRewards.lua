-- Both menus share this balance button and the same quest / code sheet.
local P=require(game.ReplicatedStorage.DontDrop.Progression)
local Theme=require(script.Parent.UITheme)
local make=Theme.make
local px,rel,hex=UDim2.fromOffset,UDim2.fromScale,Color3.fromHex
local white,violet,ice,mint=hex("FFFFFF"),hex("DC99FF"),hex("8FE4FF"),hex("8BF8BF")
local bg,muted=hex("171435"),hex("C3BDE5")
local heavy=Font.fromName("Montserrat",Enum.FontWeight.ExtraBold)
local display=Font.fromName("Montserrat",Enum.FontWeight.Heavy,Enum.FontStyle.Italic)
local Lucky={}
local function fill(node,a,b,angle)
 node.BackgroundColor3=white
 return make("UIGradient",{Rotation=angle or 90,Color=ColorSequence.new(a,b)},node)
end
local function label(parent,name,value,x,y,w,h,color,size)
 local l=make("TextLabel",{Name=name,Position=px(x,y),Size=px(w,h),Text=value,TextScaled=true,
  BackgroundTransparency=1,TextColor3=color,FontFace=heavy,TextXAlignment=Enum.TextXAlignment.Left},parent)
 make("UITextSizeConstraint",{MaxTextSize=size or 18,MinTextSize=9},l)
 return l
end
local function button(parent,name,value,x,y,w,h,color,callback)
 local b=make("TextButton",{Name=name,Position=px(x,y),Size=px(w,h),BackgroundColor3=color,
  Text=value,TextColor3=bg,TextScaled=true,FontFace=heavy,AutoButtonColor=true},parent)
 Theme.corner(b,10)
 make("UITextSizeConstraint",{MinTextSize=9,MaxTextSize=18},b)
 make("UIPadding",{PaddingRight=UDim.new(.05,0),PaddingLeft=UDim.new(.05,0)},b)
 b.Activated:Connect(callback)
 return b
end
function Lucky.button(parent,kind,onSpin,onInfo)
 local group=make("Frame",{Name="Lucky"..kind,BackgroundTransparency=1},parent)
 local spin=button(group,"LuckySpin","",0,0,1,1,white,onSpin)
 spin.Size=rel(.803,1)
 fill(spin,hex("6923CA"),hex("D32DF4"),75)
 Theme.stroke(spin,hex("E690FF"),2,0)
 local title=label(spin,"Balance","",0,0,1,1,white,26)
 title.Size=rel(1,1);title.TextXAlignment=Enum.TextXAlignment.Center
 title.FontFace=display;title.TextStrokeTransparency=.3;title.TextStrokeColor3=bg
 local plus=button(group,"GetLuckySpins","+",0,0,1,1,bg,onInfo)
 plus.Position=rel(.835,0);plus.Size=rel(.165,1)
 plus.TextColor3=violet
 plus:FindFirstChildOfClass("UITextSizeConstraint").MaxTextSize=34
 Theme.stroke(plus,hex("BE5BFF"),2,0)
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
 view.Style.Text="STYLE    "..(p.LuckyStyleSpins or 0)
 view.Ability.Text="ABILITY    "..(p.LuckyAbilitySpins or 0)
 for period,q in P.LuckyQuests do
  local row=view[period]
  local state=(p.LuckyQuests or {})[period] or {}
  local wins=math.min(q.Goal,state.Wins or 0)
  local ready=wins==q.Goal and not state.Claimed
  row.Track.Size=rel(wins/q.Goal,1)
  row.Claim.Text=state.Claimed and "Claimed" or ready and "Claim" or wins.." / "..q.Goal
  row.Claim.BackgroundColor3=ready and mint or hex("393659")
  row.Claim.TextColor3=ready and bg or state.Claimed and mint or white
  row.Claim.Active=ready;row.Claim.Selectable=ready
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
 view.Status.TextColor3=result.Success and mint or hex("FFC49B")
 if result.Success and result.Action=="RedeemLuckyCode" then view.Code.Text="" end
end
function Lucky.open(ui,kind)
 if ui.LuckySheet or ui.State.InMatch or ui.CourtActive then return end
 local root=make("TextButton",{Name="LuckyRewards",Text="",AutoButtonColor=false,BackgroundColor3=hex("06051A"),
  BackgroundTransparency=.27,Size=rel(1,1),Active=true,ZIndex=50},ui.Gui.Root)
 local view={Root=root};ui.LuckySheet=view
 local sheet=make("Frame",{Name="Rewards",Size=px(552,458),Position=rel(.5,.5),AnchorPoint=Vector2.new(.5,.5),Active=true},root)
 Theme.corner(sheet,22);Theme.stroke(sheet,hex("AF82FC"),2,0)
 fill(sheet,hex("302256"),hex("12122D"),63)
 local scale=make("UIScale",{},sheet)
 local function fit()
  local s=root.AbsoluteSize
  scale.Scale=math.max(.25,math.min(1.15,(s.X-20)/552,(s.Y-18)/458))
 end
 root:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit);fit()
 root.Activated:Connect(function()Lucky.close(ui)end)
 label(sheet,"Heading","LUCKY SPINS",24,12,289,38,white,31).FontFace=display
 view.Style=label(sheet,"Style","",258,15,108,33,violet,16)
 view.Ability=label(sheet,"Ability","",373,15,117,33,ice,16)
 button(sheet,"Close","×",492,13,40,36,hex("D9CCFF"),function()Lucky.close(ui)end)
 local odds={}
 for _,tier in P.LuckyTiers do table.insert(odds,tier.Name.." "..tier.Weight.."%") end
 label(sheet,"Odds",table.concat(odds,"    ·    "),24,57,504,24,white,17)
 label(sheet,"Guarantee",kind=="Ability" and "Rare or higher. All rolls can repeat."
  or "Rare or higher. A style spin replaces the selected slot.",24,84,505,21,muted,15)
 for i,period in {"Daily","Weekly"} do
  local q=P.LuckyQuests[period]
  local color=period=="Daily" and violet or ice
  local panel=make("Frame",{Name=period,Position=px(20,118+(i-1)*86),Size=px(512,78),BackgroundColor3=hex("100F2B")},sheet)
  Theme.corner(panel,13)
  label(panel,"Quest",period:upper().."   /   Win "..q.Goal.." multiplayer matches",15,6,366,24,white,17)
  label(panel,"Reward","+"..q.Amount.." Lucky "..q.Currency.." Spins",15,31,355,23,color,17)
  local track=make("Frame",{Position=px(15,61),Size=px(348,6),BackgroundColor3=hex("37334F")},panel)
  Theme.corner(track,6)
  local line=make("Frame",{BackgroundColor3=color},track);Theme.corner(line,6)
  local claim=button(panel,"Claim","",380,18,116,42,white,function()
   local state=(ui.Profile.LuckyQuests or {})[period]
   if state and state.Wins>=q.Goal and not state.Claimed then
    ui.Remote:FireServer("ClaimLuckyQuest",{Period=period,Stamp=state.Stamp})
   end
  end)
  view[period]={Track=line,Claim=claim}
 end
 label(sheet,"Level","Every 5 levels   /   +"..P.LuckyPerMilestone.." of each Lucky Spin",25,294,362,37,mint,16)
 button(sheet,"Levels","Levels  ›",400,293,116,38,mint,function()
  Lucky.close(ui)
  if ui.Panel~="Levels" then ui:open("Levels") end
 end)
 local code=make("TextBox",{Name="Code",Text="",PlaceholderText="Enter a reward code",ClearTextOnFocus=false,FontFace=heavy,
  TextSize=17,TextColor3=white,PlaceholderColor3=muted,BackgroundColor3=hex("0D0C25"),Size=px(362,46),Position=px(21,345)},sheet)
 Theme.corner(code,10);Theme.stroke(code,hex("696192"),1,.1)
 view.Code=code
 local function submit()
  if ui.LuckySheet==view then Lucky.submitCode(ui,code) end
 end
 code.FocusLost:Connect(function(enter) if enter then submit() end end)
 button(sheet,"Redeem","Redeem",398,345,134,46,violet,submit)
 view.Status=label(sheet,"Status","Daily reset at midnight UTC   ·   Weekly reset on Monday",23,405,506,30,muted,15)
 view.Status.TextXAlignment=Enum.TextXAlignment.Center
 Lucky.update(ui)
end
return Lucky
