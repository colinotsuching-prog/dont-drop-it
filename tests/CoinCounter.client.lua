-- Studio test using an isolated HUD. No RemoteEvents, profile or store writes.
if game.PlaceId~=0 or not game:GetService("RunService"):IsStudio() then return end
local p=game.Players.LocalPlayer
local c=p.PlayerScripts:WaitForChild("DontDropClient")
local Counter=require(c:WaitForChild("CoinCounter"))
local Theme=require(c.UITheme)
local Navigation=require(c.ArcadeNavigation)
local UI=require(c.UI)
local gui=Instance.new("ScreenGui")
gui.Name="CoinHUDTest";gui.DisplayOrder=-50;gui.Parent=p.PlayerGui
local report={Checks=0,Layouts=0}
local function check(value,why)
 assert(value,why)
 report.Checks+=1
end
local function instance(name,class,parent)
 local control=Instance.new(class or "Frame")
 control.Name=name;control.Parent=parent or gui.Root
 return control
end
local ok,err=xpcall(function()
 local root=instance("Root","Frame",gui)
 root.BackgroundTransparency=1
 local ui={Gui=gui,State={Phase="Lobby"}}
 for _,key in {"Results","Menu","Hud"}do ui[key]=instance(key);ui[key].Visible=false end
 for _,key in {"ShiftLockToggle","MenuToggle","Timer","Remaining","Room","PowerText","PowerHint"} do
  ui[key]=instance(key,"TextButton")
  ui[key].Visible=key:find("Toggle")~=nil
 end
 local top=instance("MatchTop","Frame",ui.Hud)
 instance("UIScale","UIScale",top)
 ui.PowerMeter=instance("PowerMeter","Frame",ui.Hud)
 instance("Gradient","Frame",ui.PowerMeter)
 ui.Currency=Counter.new(ui)
 local ctr=ui.Currency
 local nav=Navigation.new(ui)
 local bound=instance("Balance","TextLabel")
 bound.Visible=false
 ctr:bind(bound)
 ctr:profile({Coins=40000000,ProfileLoaded=false})
 check(bound.Text=="—","Loading balance")
 ctr:profile({Coins=40000000})
 check(ui.Coins.Text=="40,000,000" and ui.Coins.Text==bound.Text,"First balance")
 ctr:profile({Coins=39999000})
 ctr:update(.6)
 check(ui.Coins.Text=="39,999,000" and bound.Text==ui.Coins.Text,"Spend balance")
 ctr:profile({Coins=100000000})
 ctr:update(.6)
 check(ui.Coins.Text=="100,000,000" and bound.Text==ui.Coins.Text,"Reward balance")
 if not Theme.Motion.Reduced()then check(#ctr.Particles>0 and #ctr.Particles<=3,"Reward sprites budget")end
 for _,dims in {{320,640},{375,812},{640,280},{744,380},{768,1024},{1280,720},{1920,1080}} do
  root.Size=UDim2.fromOffset(dims[1],dims[2])
  ui.Compact=dims[1]<900 or dims[2]<600
  ui.ShiftLockToggle.Size=UDim2.fromOffset(ui.Compact and 102 or 126,40)
  ui.ShiftLockToggle.Position=UDim2.fromOffset(ui.Compact and 132 or 144,8)
  nav:resize()
  task.wait()
  check(ui.Top.AbsolutePosition.X>=ui.ShiftLockToggle.AbsolutePosition.X+ui.ShiftLockToggle.AbsoluteSize.X,"Coin and lock overlap "..dims[1])
  check(ui.Top.AbsolutePosition.X+ui.Top.AbsoluteSize.X<=root.AbsolutePosition.X+root.AbsoluteSize.X,"Top overflow "..dims[1])
  check(ui.Coins.TextFits,"Clipped balance "..dims[1])
  check(nav.Root.AbsolutePosition.Y+nav.Root.AbsoluteSize.Y<=root.AbsolutePosition.Y+root.AbsoluteSize.Y,"Nav overflow "..dims[2])
  -- Exercise the game row between the lock and balance on the same seven screens.
  ui.State.Phase="Playing";ui.MenuToggle.Visible=false
  ui.ShiftLockToggle.Position=UDim2.fromOffset(ui.Compact and 12 or 24,8)
  ui.Timer.Text="10:00"
  ui.State={Phase="Playing",RoundNumber=3,Team="A",Remaining=10,Map="Supermarket",ScoreA=1,ScoreB=1}
  for _,v in {ui.Timer,ui.Remaining,ui.Room} do v.Parent=top;v.Visible=true end
  ui.Hud.Visible=true
  nav:resize()
  UI.roundHeader(ui)
  task.wait()
  check(ui.Remaining.Text:find("3/3") and (ui.Room.Visible and ui.Room.Text or ui.Remaining.Text):find("1 – 1"),"Round score missing")
  local a=top.AbsolutePosition.X
  local b=a+top.AbsoluteSize.X
  check(a>=ui.ShiftLockToggle.AbsolutePosition.X+ui.ShiftLockToggle.AbsoluteSize.X,"Match lock overlap "..dims[1])
  check(b<=(ui.Top.Visible and ui.Top.AbsolutePosition.X or root.AbsolutePosition.X+root.AbsoluteSize.X),"Match overflow "..dims[1])
  check(ui.Timer.TextFits and ui.Remaining.TextFits and ui.Remaining.TextSize>=13,"Clipped timer/team "..dims[1])
  check(not ui.Room.Visible or ui.Room.TextFits,"Clipped map name "..dims[1])
  ui.State.Phase="Lobby";ui.MenuToggle.Visible=true;ui.Hud.Visible=false
  report.Layouts+=1
 end
 ctr:profile({Coins=1,UnlimitedGold=true})
 check(ui.Coins.Text=="∞" and bound.Text=="∞","Owner balance")
 task.wait(.7)
 for _,sprite in ctr.Particles do check(not sprite.Visible,"Reward sprites did not return to pool")end
 local coin=ctr.Coin
 check(coin:GetAttribute("DDImageName")=="BalloonCoin","Wrong sprite")
 check(coin.ImageContent~=Content.none or coin:FindFirstChild("Sticker"),"Missing coin")
 report.Native=coin:GetAttribute("DDMissingImage")
end,debug.traceback)
gui:Destroy()
report.Passed=ok
report.Error=err
workspace:SetAttribute("DDCoinCounterQA",game.HttpService:JSONEncode(report))
return report
