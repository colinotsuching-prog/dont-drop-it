-- Server-owned map ballots. Only these choices can receive votes or win a round.
local MapSelection = {}
local random = Random.new()
function MapSelection.draw(names, rng)
 local pool, seen = {}, {}
 for _, name in ipairs(names) do
  if type(name) == "string" and not seen[name] then seen[name] = true;pool[#pool + 1] = name end
 end
 rng = rng or random
 for i = #pool, 2, -1 do
  local j = rng:NextInteger(1, i)
  pool[i], pool[j] = pool[j], pool[i]
 end
 local choices = {}
 for i = 1, math.min(3, #pool) do choices[i] = pool[i] end
 return choices
end
function MapSelection.offered(choices, name)
 if type(name) ~= "string" then return false end
 for _, choice in ipairs(choices) do if choice == name then return true end end
 return false
end
function MapSelection.tally(choices, votes, eligible)
 local counts = {}
 for _, name in ipairs(choices) do counts[name] = 0 end
 for player, name in pairs(votes) do
  if counts[name] ~= nil and (not eligible or eligible[player]) then counts[name] += 1 end
 end
 return counts
end
function MapSelection.choose(choices, votes, eligible, rng)
 local counts = MapSelection.tally(choices, votes, eligible)
 local highest, tied = -1, {}
 for _, name in ipairs(choices) do
  local count = counts[name]
  if count > highest then highest, tied = count, {name}
  elseif count == highest then tied[#tied + 1] = name end
 end
 if #tied == 0 then return end
 return tied[(rng or random):NextInteger(1, #tied)]
end
return MapSelection
