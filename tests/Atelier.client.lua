-- Temporary Studio-only bridge for black-box tests of the loaded UI.
if not game:GetService("RunService"):IsStudio() or game.PlaceId~=0 then return end
local player=game.Players.LocalPlayer
local f=player.PlayerScripts:WaitForChild("DontDropClient")
local ui=require(f:WaitForChild("UI"))
repeat task.wait() until ui.AbilityLab and ui.Profile.ProfileLoaded
local b=Instance.new("BindableFunction")
b.Name="DDAtelierQA"
b.OnInvoke=function(name,id)
 local lab=ui.AbilityLab
 if name=="Menu" then ui:open(id)
 elseif name=="Close" then ui:close()
 elseif name=="Pick" then lab:select(id)
 elseif name=="Try" then lab:practice()
 elseif name=="Unlock" then lab:roll()
 elseif name=="Equip" then lab:equip()
 elseif name=="ShowTier" then lab:reveal({Id=id})
 elseif name=="Scroll" then ui.Shop.Grid.CanvasPosition=Vector2.new(0,id)
 elseif name=="Bounds" then
  local problems={}
  local panel=ui.Panel=="Shop" and ui.Shop.Panel or lab.Paper
  local v=ui.Gui.Root.AbsoluteSize
  for _,o in panel:GetChildren() do
   if o:IsA("GuiObject") and o.Visible then
    local a=o.AbsolutePosition-ui.Gui.Root.AbsolutePosition
    local z=a+o.AbsoluteSize
    if a.X< -1 or a.Y< -1 or z.X>v.X+1 or z.Y>v.Y+1 or o.AbsoluteSize.Y<=0 then table.insert(problems,o.Name) end
   end
  end
  return {Size=tostring(v),Panel=tostring(panel.AbsoluteSize),Problems=problems}
 end
 return {Coins=ui.Profile.Coins,Unlimited=ui.Profile.UnlimitedGold,Panel=ui.Panel,Selection=lab.Selected,Equipped=ui.Profile.Equipped,
  Trial=ui.CourtEquipped,Last=lab.Last,Policy=lab.Policy.Text,Roll=lab.Roll.Text,Odds=lab.Odds.Text,Owned=ui.Profile.Owned,Profile=ui.Profile.ProfileLoaded}
end
b.Parent=player.PlayerGui
