local UIS = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local Keybinds = require(game.ReplicatedStorage.DontDrop.Keybinds)
local Controls = require(script.Parent.KeybindController)
local Theme = require(script.Parent.UITheme)
local Sky = require(script.Parent.SkyTheme)
-- tests/keybinds.py runs this file with a small Theme and no design kit. The
-- three helpers below are the only place that knows about the difference.
local Kit = script.Parent.UIKit and require(script.Parent.UIKit)
local colors = Kit and Kit.Colors or Theme.Colors
local offset = UDim2.fromOffset
local View = {}
local instructions = "Select a key, then press a replacement."
local modifiers = {RightShift = "LeftShift", RightControl = "LeftControl"}

local function makeButton(parent, name, text, position, size, callback)
 if not Kit then return Theme.button(parent, name, text, position, size, nil, callback) end
 local button = Kit.button(parent, name, "", "secondary", {TextSize = 17}, callback)
 Kit.say(button, text)
 button.AnchorPoint = Vector2.new(.5, .5)
 button.Position = position + UDim2.fromOffset(size.X.Offset * .5, size.Y.Offset * .5)
 button.Size = size
 return button
end
local function say(button, text)
 if Kit then Kit.say(button, text) else button.Text = text end
end
local function paint(button, active)
 if Kit then Kit.setStyle(button, active and "sky" or "secondary")
 else Sky.pill(button, active and "purple" or "plain") end
end

-- Keep the section tabs within reach while settings scroll on short screens.
function View.tabs(ui, content)
 for i, name in ipairs({"General", "Keybinds"}) do
  local active = (ui.SettingsTab or "General") == name
  local tab = makeButton(content, name .. "Tab", name, offset((i-1)*144, 0), offset(136, 44), function()
   if active then return end
   if ui.KeybindView then ui.KeybindView:close() end
   ui.SettingsTab = name
   content:ClearAllChildren()
   ui:renderPanel("Settings")
   if UIS:GetLastInputType().Name:match("^Gamepad") then GuiService.SelectedObject = content[name .. "Tab"] end
  end)
  paint(tab, active)
 end
end

function View.show(ui, list)
 local buttons, listeners = {}, {}
 local capture, pending
 local view = {}
 local hint = Theme.label(list, "KeyHint", instructions, offset(8, 4), UDim2.new(1, -176, 0, 48), 17, colors.Muted)
 if Kit then Kit.voice(hint, "Strong", 17, colors.Muted) end
 hint.TextWrapped = true
 local function status(text, warning)
  hint.Text = text
  hint.TextColor3 = warning and Color3.fromHex("C4122F") or colors.Muted
 end
 local function cancel()
  if not capture then return end
  for _, connection in ipairs(listeners) do connection:Disconnect() end
  table.clear(listeners)
  local button = buttons[capture]
  say(button, Controls.label(capture))
  paint(button)
  capture = nil
  status(instructions)
 end
 function view:close()
  cancel()
  ui.KeybindView = nil
 end
 function view:refresh()
  for id, button in pairs(buttons) do
   if capture ~= id then say(button, Controls.label(id)) end
  end
  if pending then
   -- Profile changes unrelated to the keyboard can arrive before the reply.
   for id, expected in pairs(pending) do
    if not ui.Profile.Settings.Keybinds or ui.Profile.Settings.Keybinds[id] ~= expected then return end
   end
   pending = nil
   status("Keybinds updated. " .. instructions)
  end
 end
 local function submit(request)
  local updated, reason = Keybinds.change(ui.Profile.Settings.Keybinds, request)
  if not updated then status(reason, true); return end
  cancel()
  pending = updated
  status("Applying keybinds…")
  ui.Remote:FireServer("Setting", {Key = "Keybinds", Value = request})
  task.delay(5, function()
   if ui.KeybindView == view and pending == updated then
    pending = nil
    status("Couldn't confirm that change. Try again.", true)
   end
  end)
 end
 local function ready()
  if pending then return false end
  if not ui.Profile.ProfileLoaded then
   status("Your profile isn't ready. Try again in a moment.", true)
   return false
  end
  return true
 end
 local function listen(action)
  local previous = capture
  cancel()
  if action.Id == previous or not ready() then return end
  if not UIS.KeyboardEnabled then
   status("Connect a keyboard to change these keys.")
   return
  end
  capture = action.Id
  say(buttons[capture], "Cancel")
  paint(buttons[capture], true)
  status("Press a key for " .. action.Name .. " or Backspace to cancel.")
  table.insert(listeners, UIS.WindowFocusReleased:Connect(cancel))
  table.insert(listeners, UIS.TextBoxFocused:Connect(cancel))
  table.insert(listeners, GuiService.MenuOpened:Connect(cancel))
  table.insert(listeners, UIS.InputBegan:Connect(function(input, processed)
   if not capture or input.UserInputType ~= Enum.UserInputType.Keyboard then return end
   local key = input.KeyCode.Name
   if key == "Escape" or key == "Backspace" or UIS:GetFocusedTextBox() or GuiService.MenuIsOpen
    or ui.Panel ~= "Settings" or not ui.Modal.Visible then cancel(); return end
   if processed then return end
   submit({Action = capture, Key = modifiers[key] or key})
  end))
 end
 makeButton(list, "ResetKeybinds", "Reset keys", UDim2.new(1, -156, 0, 6), offset(136, 44), function()
  if ready() then submit("Reset") end
 end)
 for i, action in ipairs(Keybinds.Actions) do
  local x, y = ((i-1) % 2) * .5, 60 + math.floor((i-1) / 2) * 72
  local position, size = UDim2.new(x, 4, 0, y), UDim2.new(.5, -20, 0, 64)
  local row = Kit and Kit.card(list, action.Id .. "Row", {Position = position, Size = size})
   or Theme.frame(list, action.Id .. "Row", position, size, colors.Paper)
  local name = Theme.label(row, "Action", action.Name, offset(16, 0), UDim2.new(1, -132, 1, 0), 18, colors.Ink, true)
  if Kit then name.TextTruncate = Enum.TextTruncate.AtEnd end
  buttons[action.Id] = makeButton(row, "Bind" .. action.Id, Controls.label(action.Id), UDim2.new(1, -108, 0, 10), offset(96, 44), function()
   listen(action)
  end)
 end
 local tips = Theme.label(list, "Shortcuts", "Left click to hit. Hold to charge, then release. Space also vaults.",
  offset(8, 424), UDim2.new(1, -20, 0, 36), 17, colors.Muted)
 if Kit then Kit.voice(tips, "Strong", 17, colors.Muted) end
 ui.KeybindView = view
end

return View
