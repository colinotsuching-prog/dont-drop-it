-- Run in Studio Play with the Styles menu closed. No server actions are sent.
local p=game.Players.LocalPlayer
assert(game:GetService("RunService"):IsStudio() and p)
local root=Instance.new("ScreenGui")
root.Name="StylesLayoutCheck"
root.Parent=p.PlayerGui
local cfg=require(game.ReplicatedStorage.DontDrop.StyleConfig)
local Menu=require(p.PlayerScripts.DontDropClient.StylesMenu)
local m
local checks=0
local function separated(a,b)
 local dx,dy=math.abs(a.AbsolutePosition.X+a.AbsoluteSize.X*.5-b.AbsolutePosition.X-b.AbsoluteSize.X*.5),math.abs(a.AbsolutePosition.Y+a.AbsoluteSize.Y*.5-b.AbsolutePosition.Y-b.AbsoluteSize.Y*.5)
 assert(dx >= (a.AbsoluteSize.X+b.AbsoluteSize.X)*.5 or dy >= (a.AbsoluteSize.Y+b.AbsoluteSize.Y)*.5,a.Name.." overlaps "..b.Name)
 checks+=1
end
local ok,err=xpcall(function()
 local profile={StyleSlot=1,Style="Kairo",StyleSlots={["1"]="Kairo"},Settings={ReducedMotion=true}}
 m=Menu.open(root,profile,function() error("unexpected action") end,function()end)
 for _,style in ipairs(cfg.List) do
  m:select(style)
  task.wait(.035)
  assert(m.Title.Text==style.Name:upper() and m.Rarity.Text==style.Rarity:upper())
  assert(#m.Special==(style.Id=="Phantom" and 2 or 0))
  for _,key in ipairs({"Reach","Power","Speed","Charge"}) do
   local card=m.Bars[key]
   assert(math.abs(card.Track.Fill.Size.X.Scale-style[key]/10)<.001)
   separated(card,m.Nameplate.Tier)
   separated(card,m.View)
  end
  for i=1,3 do separated(m.Rows[i].Button,m.Rows[i+1].Button) end
  separated(m.Details,m.Balance)
 end
end,debug.traceback)
if m then m:destroy() end
root:Destroy()
assert(ok,err)
assert(not p.PlayerGui:FindFirstChild("StyleLighting"))
return {styles=#cfg.List,bounds=checks,cleanup=true}
