local CAS = game:GetService("ContextActionService")
local UIS = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local Keybinds = require(game.ReplicatedStorage.DontDrop.Keybinds)
local Controls = {}
local current = Keybinds.load()
local registered = {}
local aliases = {LeftShift = Enum.KeyCode.RightShift, LeftControl = Enum.KeyCode.RightControl}
local names = {LeftShift = "Shift", LeftControl = "Ctrl"}

function Controls.label(id)
 local key = current[id]
 if names[key] then return names[key] end
 local text = UIS:GetStringForKeyCode(Enum.KeyCode[key])
 return text ~= "" and text or key
end

local function install(id)
 local action = registered[id]
 local code = current[id]
 local inputs = table.clone(action.Fixed)
 table.insert(inputs, Enum.KeyCode[code])
 if aliases[code] then table.insert(inputs, aliases[code]) end
 local priority = id == "ShiftLock" and Enum.ContextActionPriority.High or Enum.ContextActionPriority.Default
 CAS:BindActionAtPriority("DontDrop" .. id, action.Callback, false, priority.Value, table.unpack(inputs))
end

-- Keep mouse and gamepad bindings attached to the original action callbacks.
function Controls.bind(id, callback, ...)
 registered[id] = {
  Fixed = {...},
  Callback = function(name, state, input)
   if state == Enum.UserInputState.Begin and (UIS:GetFocusedTextBox() or GuiService.MenuIsOpen) then
    return Enum.ContextActionResult.Pass
   end
   return callback(name, state, input)
  end,
 }
 install(id)
end

-- Server profiles also arrive for unrelated changes. Don't interrupt a held
-- action (especially a charged hit) unless its own key actually changed.
function Controls.apply(saved)
 local previous = current
 current = Keybinds.load(saved)
 for id in pairs(registered) do
  if current[id] ~= previous[id] then CAS:UnbindAction("DontDrop" .. id) end
 end
 for id in pairs(registered) do
  if current[id] ~= previous[id] then install(id) end
 end
end

return Controls
