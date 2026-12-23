-- Studio only. The mock buyer exists on this client only and no prompt opens.
local run=game:GetService("RunService")
assert(run:IsStudio() and run:IsClient() and run:IsRunning())
local p=game.Players.LocalPlayer
local cfg=require(game.ReplicatedStorage.DontDrop.StyleConfig)
local Menu=require(p.PlayerScripts.DontDropClient.StylesMenu)
local root=Instance.new("ScreenGui")
root.Name="PassTest"
root.Parent=p.PlayerGui
local previous={}
local details={}
local profile={XP=0,Style="Kairo",StyleSlots={["1"]="Kairo"},StyleSlot=1}
local m
for i=2,4 do
 local key="DDStyleSlot"..i
 previous[i]=p:GetAttribute(key)
 p:SetAttribute(key,false)
end
local ok,err=xpcall(function()
 m=Menu.open(root,profile,function()error("Unexpected transaction")end,function()end)
 local deadline=os.clock()+10
 for i=2,4 do
  m:choose(i)
  while m.Prices[i]==nil and os.clock()<deadline do task.wait() end
  assert(m.Prices[i]~=nil and not m.Lucky.Visible,"Invalid offer")
  local price=m.Prices[i]
  assert(m.Cost.Text==(price and price.." ROBUX" or "OFF SALE"),m.Cost.Text)
  if i==2 then assert(m.Info.Text:find("Free at level 15")) end
  table.insert(details,{slot=i,id=cfg.Passes[i],cost=m.Cost.Text,label=m.Rows[i].Status.Text})
  p:SetAttribute("DDStyleSlot"..i,true)
  task.wait()
  assert(m.Rows[i].Name.Text=="EMPTY SLOT" and m.Lucky.Visible,"Missing refresh")
  p:SetAttribute("DDStyleSlot"..i,false)
 end
 m:choose(2)
 profile.XP=19600
 m:update(profile)
 assert(m.Lucky.Visible and m.Rows[2].Name.Text=="EMPTY SLOT","Level 15 access")
 assert(m.Rows[3].Name.Text=="SLOT 3" and m.Rows[4].Name.Text=="SLOT 4","Paid slots unaffected")
end,debug.traceback)
if m then m:destroy() end
root:Destroy()
for i=2,4 do p:SetAttribute("DDStyleSlot"..i,previous[i]) end
assert(ok,err)
return game:GetService("HttpService"):JSONEncode(details)
