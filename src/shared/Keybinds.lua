-- The profile only stores physical key names. Keep movement, camera, chat,
-- hotbar and menu keys free. Both sides of Shift and Ctrl are equivalent.
local Keybinds = {}
Keybinds.Actions = {
 { Id = "Dash", Name = "Dash", Default = "Q" },
 { Id = "Ability", Name = "Use ability", Default = "E" },
 { Id = "Vault", Name = "Vault", Default = "F" },
 { Id = "Slide", Name = "Slide", Default = "C" },
 { Id = "Charge", Name = "Hit (alternate key)", Default = "H" },
 { Id = "ShiftLock", Name = "Shift lock", Default = "LeftShift" },
 { Id = "PracticeAbilities", Name = "Practice abilities", Default = "R" },
 { Id = "PracticeReset", Name = "Reset practice", Default = "T" },
 { Id = "Awaken", Name = "Phantom awakening", Default = "G" },
}
local defaults = {}
for _, action in ipairs(Keybinds.Actions) do defaults[action.Id] = action.Default end

local function allowed(key)
 return type(key) == "string" and (key == "LeftShift" or key == "LeftControl"
  or (#key == 1 and key:match("^[BCEFGHJKLMNPQRTUVXYZ]$") ~= nil))
end

-- Return a fresh, complete set even for old or damaged profiles. Process the
-- whole set at once so valid reassignments can use another action's default.
function Keybinds.load(saved)
 local result, used = {}, {}
 for _, action in ipairs(Keybinds.Actions) do
  local key = type(saved) == "table" and saved[action.Id] or nil
  if action.Id=="Awaken" and key==nil then
   -- Migrate old profiles even if G was assigned to another action.
   for _,choice in {"G","V","B","Z","X","J","K","M","U"} do
    if not used[choice] then key=choice;break end
   end
  end
  if not allowed(key) or used[key] then return table.clone(defaults) end
  result[action.Id], used[key] = key, true
 end
 return result
end

-- Validate a single requested change against the authoritative set. Never
-- save a client-supplied dictionary or silently displace another binding.
function Keybinds.change(current, request)
 if request == "Reset" then return table.clone(defaults) end
 if type(request) ~= "table" or type(request.Action) ~= "string"
  or not defaults[request.Action] or not allowed(request.Key) then
  return nil, "That key is reserved. Try another letter, Shift or Ctrl."
 end
 local result = Keybinds.load(current)
 for _, action in ipairs(Keybinds.Actions) do
  if action.Id ~= request.Action and result[action.Id] == request.Key then
   return nil, "Already used by " .. action.Name .. ". Choose a different key."
  end
 end
 result[request.Action] = request.Key
 return result
end

return Keybinds
