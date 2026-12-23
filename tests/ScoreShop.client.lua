-- Run with a local Studio profile in the lobby. Never buy or equip anything.
assert(game.PlaceId==0 and game:GetService("RunService"):IsStudio())
local player=game.Players.LocalPlayer
local q=player.PlayerScripts:WaitForChild("DontDropClient"):WaitForChild("DontDropVFXLabQA",30)
local catalog=require(game.ReplicatedStorage.DontDrop.CosmeticCatalog)
local root=player.PlayerGui:WaitForChild("DontDropUI"):WaitForChild("Root")
local function snapshot() return q:Invoke("ShopSnapshot") end
local function scenes()
 local total=0
 for _,v in ipairs(root:GetDescendants()) do
  if v:IsA("ViewportFrame") and v.Name=="ScoreGeometry" then
   assert(v.CurrentCamera and v:FindFirstChildWhichIsA("BasePart",true),"Missing score geometry")
   total+=1
  end
 end
 return total
end
local function checkShop()
 q:Invoke("CloseMenu")
 q:Invoke("Menu","Inventory")
 local before=snapshot()
 local function unchanged(state)
  assert(state.Coins==before.Coins and state.Skin==before.Skin and state.ScoreEffect==before.ScoreEffect,
   "Preview changed balance or equipment")
 end
 local function checkBalloons()
  local state=snapshot()
  unchanged(state)
  assert(state.Panel=="Inventory" and state.Category=="Balloons" and state.Selected==before.Skin and state.Action=="EQUIPPED")
  assert(not state.ScoreHero and scenes()==0,"Score preview leaked into balloon tab")
  assert(#state.Cards==#before.Cards,"Preview changed balloon inventory")
  for i,card in ipairs(state.Cards) do
   assert(catalog.resolve(card.Id) and not catalog.ScoreById[card.Id],"Mixed cosmetic categories")
   assert(card.Id==before.Cards[i].Id and card.Text==before.Cards[i].Text,"Balloon ownership changed")
  end
 end
 checkBalloons()
 q:Invoke("Category","Score Effects")
 local initial=snapshot()
 assert(initial.Selected==before.ScoreEffect and #initial.Cards==5 and #catalog.Scores==5)
 local owned,locked=0,0
 for _,score in ipairs(catalog.Scores) do
  q:Invoke("SelectCosmetic",score.Id)
  task.wait(.13)
  local state=snapshot()
  unchanged(state)
  assert(state.Category=="Score Effects","Effect preview redirected to balloon tab")
  assert(state.Selected==score.Id and state.ScoreHero and #state.Cards==5 and scenes()==6,score.Id)
  local card=state.Cards[score.Order]
  assert(card.Id==score.Id and card.Sprite and not catalog.resolve(card.Id),score.Id)
  assert(card.Text==initial.Cards[score.Order].Text,"Preview changed ownership of "..score.Id)
  if score.Id==before.ScoreEffect then
   assert(card.Text=="Equipped" and state.Action=="EQUIPPED",score.Id)
   owned+=1
  elseif card.Text=="Owned" then
   assert(state.Action=="EQUIP",score.Id)
   owned+=1
  else
   local price=catalog.ScoreById[score.Id].Price
   assert(score.Id~=catalog.DefaultScore and price>0 and card.Text==tostring(price).." coins",score.Id)
   assert(state.Action=="BUY EFFECT","Expected an independent purchase for "..score.Id)
   locked+=1
  end
 end
 q:Invoke("Category","Balloons")
 checkBalloons()
 q:Invoke("CloseMenu")
 task.wait(.1)
 q:Invoke("Menu","Inventory")
 checkBalloons()
 q:Invoke("Category","Score Effects")
 local after=snapshot()
 unchanged(after)
 assert(scenes()==6 and after.Selected==before.ScoreEffect and after.Action=="EQUIPPED")
 for i,card in ipairs(initial.Cards) do
  assert(after.Cards[i].Id==card.Id and after.Cards[i].Text==card.Text,"Effect ownership changed on reopen")
 end
 return {Cards=#after.Cards,Owned=owned,Locked=locked,Viewport=after.Viewport}
end
local ok,result=xpcall(checkShop,debug.traceback)
q:Invoke("CloseMenu")
task.wait(.1)
assert(ok,result)
assert(scenes()==0,"Leaked previews on close")
workspace:SetAttribute("DDScoreShopQA",game.HttpService:JSONEncode(result))
return result
