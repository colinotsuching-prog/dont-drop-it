-- Local Store UI with a fake Remote. No redemption is sent to the server.
assert(game:GetService("RunService"):IsStudio())
local player=game.Players.LocalPlayer
local scripts=player.PlayerScripts.DontDropClient
local shopModule=require(scripts.CosmeticShop)
local lucky=require(scripts.LuckyRewards)
local screen=Instance.new("ScreenGui")
screen.Name="CodesTest"
screen.Parent=player.PlayerGui
local root=Instance.new("Frame")
root.Name="Root"
root.Parent=screen
root.BackgroundTransparency=1
root.Size=UDim2.fromOffset(1280,670)
local call
local ui={
 Gui=screen,
 Currency={bind=function(_,label)Instance.new("UITextSizeConstraint").Parent=label end},
 Profile={LuckyStyleSpins=7,LuckyAbilitySpins=11},
 Remote={FireServer=function(_,action,body) call={action,body.Code} end},
}
local function check()
 local shop=shopModule.new(ui)
 ui.Shop=shop
 shop.Root.Visible=true
 shop:category("Codes")
 assert(shop.CodePane.Visible and shop.CodeSky.Visible and not shop.Action.Visible and not shop.Grid.Visible)
 for _,size in {{1280,670},{749,330},{388,704},{310,514}} do
  root.Size=UDim2.fromOffset(size[1],size[2])
  task.wait()
  shop:resize()
  local tab=shop.Tabs.Codes
  local previous=shop.Tabs["Score Effects"]
  assert(previous.AbsolutePosition.X+previous.AbsoluteSize.X<tab.AbsolutePosition.X)
  assert(tab.AbsolutePosition.X+tab.AbsoluteSize.X<=shop.Panel.AbsolutePosition.X+shop.Panel.AbsoluteSize.X)
  assert(shop.CodePane.AbsolutePosition.Y>tab.AbsolutePosition.Y+tab.AbsoluteSize.Y)
  assert(shop.CodeInput.AbsoluteSize.Y>=30 and shop.CodePane.Redeem.AbsoluteSize.Y>=30)
 end
 assert(shop.StyleTicket.Amount.Text=="7" and shop.AbilityTicket.Amount.Text=="11")
 local box=shop.CodeInput
 box.Text="  "
 lucky.submitCode(ui,box)
 assert(not call and shop.CodeStatus.Text=="Enter a valid code")
 box.Text="dontdropitrelease"
 lucky.submitCode(ui,box)
 assert(call[1]=="RedeemLuckyCode" and call[2]==box.Text)
 ui.Profile={LuckyStyleSpins=22,LuckyAbilitySpins=26}
 shop:profile(ui.Profile)
 lucky.message(ui,{Action=call[1],Success=true,Text="Received both"})
 assert(box.Text=="" and shop.CodeStatus.Text=="Received both")
 assert(shop.StyleTicket.Amount.Text=="22" and shop.AbilityTicket.Amount.Text=="26")
 shop:category("Balloons")
 assert(shop.Hero.Visible and shop.Grid.Visible and not shop.CodePane.Visible)
 return "Store codes passed on four screen sizes"
end
local ok,result=xpcall(check,debug.traceback)
screen:Destroy()
assert(ok,result)
return result
