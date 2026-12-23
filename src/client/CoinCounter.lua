local Theme=require(script.Parent.UITheme)
local Icons=require(script.Parent.UIIcons)
local Balance=require(script.Parent.CoinBalance)
local Motion,Colors=Theme.Motion,Theme.Colors
local Counter={}
Counter.__index=Counter

-- A single balance drives the HUD and every menu. No extra update loops.
function Counter:bind(label)
 if self.Labels[label] then return end
 self.Labels[label]=true
 label.FontFace=Theme.Fonts.Amount
 label.TextColor3=Color3.new(0,0,0)
 label.TextScaled=true
 Theme.make("UITextSizeConstraint",{MinTextSize=9,MaxTextSize=label.TextSize},label)
 label.Text=self.Balance.Text
end

function Counter.new(ui)
 local self=setmetatable({
  Balance=Balance.new(),Labels=setmetatable({},{__mode="k"}),Particles={},
 },Counter)
 local top=Theme.frame(ui.Gui.Root,"Top",UDim2.new(1,-18,0,16),UDim2.fromOffset(156,46),Colors.Ink)
 top.AnchorPoint=Vector2.new(1,0)
 require(script.Parent.SkyTheme).pill(top,"plain")
 Theme.shadow(top,3)
 self.Top=top
 self.Coin=Icons.add(top,"Coin",UDim2.fromOffset(3,0),UDim2.fromOffset(46,46))
 self.Amount=Theme.label(top,"Coins","—",UDim2.fromOffset(52,0),UDim2.new(1,-65,1,0),22,Colors.Ink)
 self.Amount.TextXAlignment=Enum.TextXAlignment.Center
 self:bind(self.Amount)
 self.AmountLimit=self.Amount:FindFirstChildOfClass("UITextSizeConstraint")
 ui.Top,ui.Coins=top,self.Amount
 ui.Level=Theme.label(top,"Level","",UDim2.new(),UDim2.new())
 ui.Level.Visible=false
 return self
end

function Counter:resize(size)
 local small=size.X<560 or size.Y<470
 local height=small and 32 or 40
 local width=small and 110 or 138
 self.Top.Size=UDim2.fromOffset(width,height)
 self.Top.Position=UDim2.new(1,small and -10 or -math.clamp(math.round(size.X*.023),16,40),0,small and 8 or 14)
 Icons.place(self.Coin,UDim2.fromOffset(3,0),UDim2.fromOffset(height,height))
 self.Amount.Position=UDim2.fromOffset(height+5,0)
 self.Amount.Size=UDim2.new(1,-height-16,1,0)
 self.AmountLimit.MaxTextSize=small and 18 or 22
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
