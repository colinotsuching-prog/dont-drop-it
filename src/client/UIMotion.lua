local TweenService=game:GetService("TweenService")
local Motion={Reduced=function()return false end}
local active=setmetatable({},{__mode="k"})
function Motion.tween(object,goals,duration,style,channel)
 channel=channel or "default"
 active[object]=active[object] or {}
 local previous=active[object][channel];if previous then previous:Cancel() end
 local tween=TweenService:Create(object,TweenInfo.new(Motion.Reduced() and .01 or duration or .2,style or Enum.EasingStyle.Quad,Enum.EasingDirection.Out),goals)
 local channels=active[object]
 channels[channel]=tween
 tween.Completed:Once(function()if channels[channel]==tween then channels[channel]=nil end end)
 tween:Play();return tween
end
local function isPress(input)
 return input.UserInputType==Enum.UserInputType.MouseButton1 or input.UserInputType==Enum.UserInputType.Touch or input.KeyCode==Enum.KeyCode.ButtonA
end
-- The pointer stays on a fixed hit target while the artwork moves independently.
-- Keep focus and pointer state separate when switching input devices.
local function interact(button,zone,animate)
 local over,focused,down=false,false,false
 local function update()animate(over or focused,down)end
 zone.MouseEnter:Connect(function()over=true;update()end)
 zone.MouseLeave:Connect(function()over=false;down=false;update()end)
 button.SelectionGained:Connect(function()focused=true;update()end)
 button.SelectionLost:Connect(function()focused=false;down=false;update()end)
 local function begin(input)
  if isPress(input) and button.Active then down=true;update()end
 end
 local function finish(input)
  if isPress(input) then down=false;update()end
 end
 button.InputBegan:Connect(begin)
 button.InputEnded:Connect(finish)
 if zone~=button then
  zone.InputBegan:Connect(begin)
  zone.InputEnded:Connect(finish)
 end
 button:GetPropertyChangedSignal("Visible"):Connect(function()
  if not button.Visible and (down or over or focused) then over=false;focused=false;down=false;update()end
 end)
end
function Motion.button(button)
 local scale=Instance.new("UIScale");scale.Name="PressScale";scale.Parent=button
 interact(button,button,function(hovered,pressed)
  local factor=pressed and .97 or hovered and 1.016 or 1
  Motion.tween(scale,{Scale=Motion.Reduced() and 1 or factor},pressed and .08 or .16,Enum.EasingStyle.Quad,"press")
 end)
end
function Motion.art(button,art,zone,tilt)
 local scale=Instance.new("UIScale");scale.Name="ArtScale";scale.Parent=art
 local anchor=art.AnchorPoint
 local rotation=art.Rotation
 interact(button,zone or button,function(hovered,pressed)
  local reduced=Motion.Reduced()
  local amount=reduced and 0 or pressed and -.8 or hovered and 1 or 0
  local duration=pressed and .08 or .2
  local easing=pressed and Enum.EasingStyle.Quad or Enum.EasingStyle.Back
  Motion.tween(scale,{Scale=1+.075*amount},duration,easing,"lift")
  Motion.tween(art,{Rotation=rotation+(tilt or -7)*amount,AnchorPoint=anchor+Vector2.new(0,.04*amount)},duration,easing,"lift")
 end)
end
function Motion.pop(object,position)
 position=position or object.Position
 if Motion.Reduced() then object.Position=position;return end
 object.Position=position+UDim2.fromOffset(0,12)
 Motion.tween(object,{Position=position},.28,Enum.EasingStyle.Back,"entrance")
end
function Motion.count(label,target,format)
 local priorTarget=label:GetAttribute("CounterTarget")
 local priorValue=label:GetAttribute("CounterValue") or 0
 if priorTarget==target then return end
 label:SetAttribute("CounterTarget",target)
 local old=label:FindFirstChild("Counter")
 if old then priorValue=old.Value;old:Destroy()end
 local value=Instance.new("NumberValue");value.Name="Counter";value.Value=priorValue;value.Parent=label
 local function update()
  if label.Parent then label:SetAttribute("CounterValue",value.Value);label.Text=format(math.floor(value.Value+.5))end
 end
 value.Changed:Connect(update);update()
 local tween=Motion.tween(value,{Value=target},.65,Enum.EasingStyle.Quart,"count")
 tween.Completed:Once(function()if value.Parent then value:Destroy()end end)
end

return Motion
