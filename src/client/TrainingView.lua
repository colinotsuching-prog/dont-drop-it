-- The court borrows the normal HUD and modal. Only a session key and an ability
-- ID are temporary. The saved loadout stays in UI.Profile throughout practice.
local CAS=game:GetService("ContextActionService")
local Controls=require(script.Parent.KeybindController)
local UIS=game:GetService("UserInputService")
local GuiService=game:GetService("GuiService")
local Defs=require(game.ReplicatedStorage.DontDrop.AbilityDefinitions)
local Theme=require(script.Parent.UITheme)
local Kit=require(script.Parent.UIKit)
local Icons=require(script.Parent.UIIcons)
local C=Kit.Colors
local offset=UDim2.fromOffset
local Training={}
Training.__index=Training

local function gamepad()
 return UIS:GetLastInputType().Name:match("^Gamepad")~=nil
end

-- A button with its shortcut beside the words.
local function hinted(parent,name,text,style,callback)
 local button=Kit.button(parent,name,"",style,{TextSize=16},callback)
 Kit.say(button,text)
 local cap,key=Kit.pill(Kit.Parts[button].Content,"KeyCap","",C.Paper,{LayoutOrder=3})
 Theme.corner(cap,8)
 return button,function(value)
  cap.Visible=value~=nil
  if value then key.Text=value;cap.Size=offset(math.max(24,#value*9+12),24) end
 end
end

function Training.new(ui,cancelCharge)
 local self=setmetatable({UI=ui,CancelCharge=cancelCharge},Training)
 local anchor=Kit.clear(ui.Gui.Root,"TrainingCourt",{Visible=false,AnchorPoint=Vector2.new(.5,0)})
 self.Root=anchor
 local chip,title=Kit.pill(anchor,"Title","TRAINING",C.Sun)
 Kit.corner(chip)
 Kit.outline(chip)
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
 local change,changeKey=hinted(anchor,"Switch","Abilities","sky",switch)
 local resetButton,resetKey=hinted(anchor,"Reset","Reset","secondary",reset)
 local function resize()
  local size=Kit.size(ui.Gui.Root)
  local view=Kit.screen(size)
  local compact=view.Compact
  local touch=UIS.TouchEnabled and not gamepad()
  changeKey(not touch and (gamepad() and "RB" or Controls.label("PracticeAbilities")) or nil)
  resetKey(not touch and (gamepad() and "LB" or Controls.label("PracticeReset")) or nil)
  local tiny=view.W<456
  local gap=Kit.Space.S
  local first=compact and 100 or 128
  local start=tiny and 0 or first+gap
  chip.Visible=not tiny
  local second=touch and 112 or 152
  local third=touch and 88 or 128
  local span=start+second+gap+third
  title.TextSize=compact and 16 or 18
  chip.Size=offset(first,44)
  Kit.place(change,start,0,second,44)
  Kit.place(resetButton,start+second+gap,0,third,44)
  anchor.Size=offset(span,44)
  Kit.scale(anchor,view.Scale)
  -- Keep the left edge clear of the lock control on narrow phones.
  anchor.Position=view.W<span+290 and UDim2.new(1,-(span/2+view.Margin)*view.Scale,0,view.Margin*view.Scale)
   or UDim2.new(.5,0,0,view.Margin*view.Scale)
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
 Kit.text(content,"Hint","Try any ability for free. Your saved loadout stays the same.","Strong",{TextColor3=C.Muted,
  Position=offset(4,0),Size=UDim2.new(1,-20,0,36),TextWrapped=true})
 local cards=Kit.clear(content,"CourtAbilities",{Position=offset(4,44),Size=UDim2.new(1,-20,0,0)})
 local gap,tall=Kit.Space.M,152
 local grid=Theme.make("UIGridLayout",{CellPadding=offset(gap,gap),SortOrder=Enum.SortOrder.LayoutOrder},cards)
 local function layout()
  local width=cards.AbsoluteSize.X/ui.PanelScale.Scale
  local columns=width>=640 and 3 or width>=410 and 2 or 1
  local height=math.ceil(#Defs.List/columns)*(tall+gap)-gap
  grid.CellSize=UDim2.new(1/columns,-math.ceil(gap*(columns-1)/columns),0,tall)
  cards.Size=UDim2.new(1,-20,0,height)
  content.CanvasSize=offset(0,height+56)
 end
 cards:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
 layout()
 for index,d in ipairs(Defs.List)do
  local current=ui.CourtEquipped==d.Id
  local button=Kit.card(cards,d.Id,{LayoutOrder=index,BackgroundColor3=current and C.Go:Lerp(C.Paper,.7) or C.Paper},true)
  button.Activated:Connect(function()
   if not ui.CourtActive or ui.CourtSession~=session or ui.Panel~="Training" then return end
   if not current then ui.Remote:FireServer("CourtEquip",{Court=session,Id=d.Id}) end
   ui:close()
  end)
  local icon=Kit.icon(button,Icons.AbilityNames[d.Id],48,{Position=offset(36,36)})
  Theme.Motion.art(button,icon,nil,index%2==0 and 7 or -7)
  Kit.text(button,"Ability",d.Name,"Number",{Position=offset(68,12),Size=UDim2.new(1,-80,0,20),TextTruncate=Enum.TextTruncate.AtEnd})
  local tag,_,set=Kit.state(button,"Status",{Position=offset(68,34),Size=offset(0,26)})
  set(current and "Equipped" or "Owned",current and "IN USE" or d.Passive and "PASSIVE" or d.Cooldown.."s cooldown")
  tag.ZIndex=icon.ZIndex
  Kit.text(button,"Description",d.Description,"Body",{TextSize=14,Position=offset(12,68),Size=UDim2.new(1,-24,0,76),
   TextWrapped=true,TextYAlignment=Enum.TextYAlignment.Top})
 end
end

return Training
