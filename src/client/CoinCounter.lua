local Theme=require(script.Parent.UITheme)
local Kit=require(script.Parent.UIKit)
local Icons=require(script.Parent.UIIcons)
local Balance=require(script.Parent.CoinBalance)
local Motion=Theme.Motion
local px=UDim2.fromOffset
local Counter={}
Counter.__index=Counter

-- A single balance drives the HUD and every menu. No extra update loops.
function Counter:bind(label)
 if self.Labels[label] then return end
 self.Labels[label]=true
 label.FontFace=Theme.Fonts.Amount
 label.TextColor3=Kit.Colors.Ink
 label.TextScaled=true
 Theme.make("UITextSizeConstraint",{MinTextSize=math.min(14,label.TextSize),MaxTextSize=label.TextSize},label)
 label.Text=self.Balance.Text
end

function Counter.new(ui)
 local self=setmetatable({
  Balance=Balance.new(),Labels=setmetatable({},{__mode="k"}),Particles={},
 },Counter)
 -- White chip, coin on the left. ArcadeNavigation sets the final size on the
 -- shared lobby grid.
 local top=Kit.box(ui.Gui.Root,"Top",{AnchorPoint=Vector2.new(1,0),Position=UDim2.new(1,-16,0,16),Size=px(200,48)})
 Kit.corner(top)
 Kit.outline(top)
 self.Top=top
 self.Coin=Icons.add(top,"Coin",px(8,8),px(32,32))
 self.Amount=Kit.text(top,"Coins","","Number",{Position=px(44,0),Size=UDim2.new(1,-56,1,0),TextSize=20,
  TextXAlignment=Enum.TextXAlignment.Center})
 self:bind(self.Amount)
 self.AmountLimit=self.Amount:FindFirstChildOfClass("UITextSizeConstraint")
 ui.Top,ui.Coins=top,self.Amount
 ui.Level=Kit.text(top,"Level","","Small",{Size=UDim2.new()})
 ui.Level.Visible=false
 return self
end

function Counter:resize(size)
 local view=Kit.screen(size)
 local height=view.Compact and 44 or 48
 self.Top.Size=px(view.Compact and 148 or 200,height)
 self.Top.Position=UDim2.new(1,-view.Margin,0,view.Margin)
 Icons.place(self.Coin,px(8,(height-32)*.5),px(32,32))
 self.Amount.Position=px(44,0)
 self.Amount.Size=UDim2.new(1,-56,1,0)
 self.AmountLimit.MaxTextSize=20
end

function Counter:write()
 local text=self.Balance.Text
 if text==self.LastText then return end
 self.LastText=text
 for label in self.Labels do
  if label.Parent then label.Text=text end
 end
end

function Counter:profile(profile)
 local reduced=Motion.Reduced()
 local difference=self.Balance:profile(profile,reduced)
 if not self.Balance.Target or reduced then
  self.Pending=nil
 elseif difference then
  -- If a reward arrives under the victory sheet, play it on returning to the lobby.
  if difference>0 then self.Pending=true end
 end
 self:write()
end

function Counter:collect()
 -- Pool a maximum of three sprites. Devices using scanline art only need one.
 local count=self.Coin:GetAttribute("DDMissingImage") and 1 or 3
 for i=1,count do
  local sprite=self.Particles[i]
  if not sprite then
   sprite=Icons.add(self.Top,"Coin",UDim2.new(),UDim2.fromOffset(18,18))
   sprite.Name="Reward"..i
   sprite.ZIndex=self.Coin.ZIndex-1
   self.Particles[i]=sprite
  end
  local x=({-10,14,34})[i]
  sprite.Position=self.Coin.Position+UDim2.fromOffset(x,48+10*i)
  sprite.Size=UDim2.fromOffset(17,17)
  sprite.Rotation=-25+i*17
  sprite.Visible=true
  local tween=Motion.tween(sprite,{Position=self.Coin.Position,Size=UDim2.fromOffset(8,8),Rotation=0},.33+i*.075,Enum.EasingStyle.Sine,"reward")
  tween.Completed:Once(function(state)
   if state==Enum.PlaybackState.Completed then sprite.Visible=false end
  end)
 end
end

function Counter:update(dt)
 local reduced=Motion.Reduced()
 if self.Pending and (self.Top.Visible or reduced) then
  self.Pending=nil
  if not reduced then self:collect()end
 end
 if self.Balance.Target and self.Balance.Target~=self.Balance.Shown then
  self.Balance:step(dt,reduced)
  self:write()
 end
end

return Counter
