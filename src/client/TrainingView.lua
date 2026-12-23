-- The court borrows the normal HUD and modal. Only a session key and an ability
-- ID are temporary. The saved loadout stays in UI.Profile throughout practice.
local CAS=game:GetService("ContextActionService")
local Controls=require(script.Parent.KeybindController)
local UIS=game:GetService("UserInputService")
local GuiService=game:GetService("GuiService")
local Defs=require(game.ReplicatedStorage.DontDrop.AbilityDefinitions)
local Theme=require(script.Parent.UITheme)
local Icons=require(script.Parent.UIIcons)
local colors=Theme.Colors
local offset=UDim2.fromOffset
local Training={}
Training.__index=Training

local function gamepad()
 return UIS:GetLastInputType().Name:match("^Gamepad")~=nil
end

function Training.new(ui,cancelCharge)
 local self=setmetatable({UI=ui,CancelCharge=cancelCharge},Training)
 local anchor=Theme.make("Frame",{Name="TrainingCourt",BackgroundTransparency=1,Visible=false,AnchorPoint=Vector2.new(.5,0)},ui.Gui.Root)
 self.Root=anchor
 local chip=Theme.label(anchor,"Title","TRAINING",offset(0,0),offset(124,42),18,colors.Ink,true)
 chip.BackgroundTransparency=0;chip.TextXAlignment=Enum.TextXAlignment.Center
 Theme.surface(chip,colors.Gold);Theme.shadow(chip,4)
 local function switch()
  if not ui.CourtActive or ui.Results.Visible or (ui.Panel and ui.Panel~="Training") then return end
  cancelCharge()
  ui:open("Training")
 end
 local function reset()
  if not ui.CourtActive or ui.Panel or ui.Results.Visible then return end
  cancelCharge()
  ui.Remote:FireServer("CourtReset",{Court=ui.CourtSession})
 end
 local change=Theme.button(anchor,"Switch","Abilities",offset(135,0),offset(150,42),colors.Blue,switch)
 local resetButton=Theme.button(anchor,"Reset","Reset",offset(296,0),offset(116,42),colors.Panel,reset)
 local function resize()
  local width=ui.Gui.Root.AbsoluteSize.X
  local compact=width<720 or ui.Gui.Root.AbsoluteSize.Y<510
  local touch=UIS.TouchEnabled and not gamepad()
  local pickerKey=gamepad() and "RB" or Controls.label("PracticeAbilities")
  local resetKey=gamepad() and "LB" or Controls.label("PracticeReset")
  change.Text=touch and "Abilities" or "Abilities  ·  "..pickerKey
  resetButton.Text=touch and "Reset" or "Reset  ·  "..resetKey
  local tiny=width<456
  local first=compact and 88 or 124
  local start=tiny and 0 or first+11
  chip.Visible=not tiny
  local second=compact and 114 or 150
  local third=compact and 94 or 116
  local span=start+second+third+11
  chip.Size=offset(first,42)
  change.Position=offset(start,0);change.Size=offset(second,42)
  resetButton.Position=offset(start+second+11,0);resetButton.Size=offset(third,42)
  chip.TextSize=compact and 14 or 18
  change.TextSize=compact and 14 or 17
  resetButton.TextSize=compact and 14 or 17
  anchor.Size=offset(span,42)
  -- Keep the left edge clear of the lock control on narrow phones.
  anchor.Position=width<span+290 and UDim2.new(1,-span/2-12,0,8)or UDim2.new(.5,0,0,compact and 8 or 14)
 end
 ui.Gui.Root:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize)
 UIS.LastInputTypeChanged:Connect(resize)
 self.refreshKeys=resize
 resize()
 local function bind(name,action,...)
  Controls.bind(name,function(_,state)
   if not ui.CourtActive or UIS:GetFocusedTextBox() or GuiService.MenuIsOpen then return Enum.ContextActionResult.Pass end
   if state==Enum.UserInputState.Begin then action() end
   return Enum.ContextActionResult.Sink
  end,...)
 end
 bind("PracticeAbilities",switch,Enum.KeyCode.ButtonR1)
 bind("PracticeReset",reset,Enum.KeyCode.ButtonL1)
 CAS:BindAction("DontDropClosePractice",function(_,state)
  if ui.Panel~="Training" then return Enum.ContextActionResult.Pass end
  if state==Enum.UserInputState.Begin then ui:close() end
  return Enum.ContextActionResult.Sink
 end,false,Enum.KeyCode.ButtonB)
 return self
end

function Training:refresh()
 local ui=self.UI
 self.Root.Visible=ui.CourtActive==true and not ui.Panel and not ui.Results.Visible
end

function Training:set(data)
 local ui=self.UI
 local first=data.Active and ui.CourtSession~=data.Session
 ui.CourtActive=data.Active==true
 ui.CourtSession=ui.CourtActive and data.Session or nil
 ui.CourtEquipped=ui.CourtActive and data.Equipped or nil
 ui.Gui.Root:SetAttribute("CourtActive",ui.CourtActive)
 ui.Gui.Root:SetAttribute("CourtAbility",ui.CourtEquipped)
 ui.Gui.Root:SetAttribute("CourtSession",ui.CourtSession)
 ui.MenuCollapsed=true
 if first or ui.Panel=="Training" then ui:close()end
 ui.Hud.Visible=ui.CourtActive or ui.State.Phase=="Playing" or ui.State.Phase=="Preparation"
 ui.Hud.MatchTop.Visible=not ui.CourtActive
 ui.DisplayedPower=0
 ui:refreshEquipped()
 ui:refreshNavigation()
 if first then Theme.Motion.pop(self.Root)end
end

function Training:render(content)
 local ui=self.UI
 local session=ui.CourtSession
 local hint=Theme.label(content,"Hint","Try any ability for free. Your saved loadout stays the same.",offset(5,0),UDim2.new(1,-12,0,28),16,colors.Muted)
 hint.TextWrapped=true;hint.TextScaled=true
 Theme.make("UITextSizeConstraint",{MaxTextSize=16,MinTextSize=10},hint)
 local cards=Theme.make("Frame",{Name="CourtAbilities",BackgroundTransparency=1,Position=offset(5,36),Size=UDim2.new(1,-19,0,0)},content)
 local grid=Theme.make("UIGridLayout",{CellPadding=offset(10,10),SortOrder=Enum.SortOrder.LayoutOrder},cards)
 local function layout()
  local width=cards.AbsoluteSize.X/ui.PanelScale.Scale
  local columns=width>=640 and 3 or width>=410 and 2 or 1
  local height=math.ceil(#Defs.List/columns)*113-10
  grid.CellSize=UDim2.new(1/columns,-math.ceil(10*(columns-1)/columns),0,103)
  cards.Size=UDim2.new(1,-19,0,height)
  content.CanvasSize=offset(0,height+48)
 end
 cards:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
 layout()
 for index,d in ipairs(Defs.List)do
  local current=ui.CourtEquipped==d.Id
  local button=Theme.button(cards,d.Id,"",UDim2.new(),UDim2.new(),current and colors.Green or colors.Paper,function()
   if not ui.CourtActive or ui.CourtSession~=session or ui.Panel~="Training" then return end
   if not current then ui.Remote:FireServer("CourtEquip",{Court=session,Id=d.Id}) end
   ui:close()
  end)
  button.LayoutOrder=index
  Theme.corner(button,16);Theme.stroke(button,current and colors.Ink or colors.Soft,current and 3 or 2)
  local icon=Icons.add(button,Icons.AbilityNames[d.Id],offset(8,5),offset(46,46))
  Theme.Motion.art(button,icon,nil,index%2==0 and 7 or -7)
  local title=Theme.label(button,"Ability",d.Name,offset(61,6),UDim2.new(1,-65,0,23),16,colors.Ink,true)
  title.TextScaled=true
  Theme.make("UITextSizeConstraint",{MinTextSize=10,MaxTextSize=16},title)
  local status=current and "IN USE" or d.Passive and "PASSIVE" or d.Cooldown.."s cooldown"
  Theme.label(button,"Status",status,offset(61,28),UDim2.new(1,-65,0,18),12,colors.Muted,true)
  local desc=Theme.label(button,"Description",d.Description,offset(11,50),UDim2.new(1,-22,0,48),12,colors.Ink)
  desc.TextWrapped=true
 end
end

return Training
