-- The profile store remains authoritative. These three ordered stores are
-- disposable indexes fed only by successful profile saves in live servers.
local Players = game:GetService("Players")
local Users = game:GetService("UserService")
local Stores = game:GetService("DataStoreService")
local enabled = game.GameId > 0 and not game:GetService("RunService"):IsStudio()
local Index = {}
local indexes = {}
local fields = {"Wins", "WinStreak", "PlaytimeSeconds"}
local revisionBase = 134217728
local submitted = setmetatable({}, {__mode = "k"})

local function store(key)
	if not indexes[key] then
		indexes[key] = Stores:GetOrderedDataStore("DontDrop_" .. key .. "_v1")
	end
	return indexes[key]
end

-- A current streak can go down, unlike wins and elapsed time. The lower
-- bits give completed matches an order so an old server cannot restore a
-- broken streak if its final write arrives after the next server's save.
local function encode(field, data)
	if field == "WinStreak" then
		return math.min(data.WinStreak, 67108863) * revisionBase + data.StreakRevision
	end
	return data[field]
end

function Index.submit(player, data)
	if not enabled or player.UserId <= 0 then return end
	local written = submitted[player] or {}
	submitted[player] = written
	for _, field in ipairs(fields) do
		local value = encode(field, data)
		if value > 0 and written[field] ~= value and (field ~= "WinStreak" or data.Wins > 0) then
			-- Leave headroom for the next interval. If throttled we retry on
			-- the next successful save. Never issue reads on the joining path.
			local ok = pcall(function()
				if Stores:GetRequestBudgetForRequestType(Enum.DataStoreRequestType.SetIncrementSortedAsync) < 1 then
					return
				end
				store(field):UpdateAsync(tostring(player.UserId), function(previous)
					if previous ~= nil then
						if field == "WinStreak" then
							if previous % revisionBase >= value % revisionBase then return nil end
						elseif previous >= value then return nil end
					end
					return value
				end)
				written[field] = value
			end)
			if not ok then warn("Leaderboard update delayed for " .. field) end
		end
	end
end

-- Called by one low-frequency server task. Offline display names are
-- refreshed in a single request and never stored in player save data.
function Index.read()
	if not enabled then return nil end
	local ok, result = pcall(function()
		if Stores:GetRequestBudgetForRequestType(Enum.DataStoreRequestType.GetSortedAsync) < #fields then return nil end
		local lists, names, ids, pending = {}, {}, {}, {}
		for _, player in ipairs(Players:GetPlayers()) do names[player.UserId] = player.DisplayName end
		for _, field in ipairs(fields) do
			local scale = field == "WinStreak" and revisionBase or 1
			local rows = {}
			local page = store(field):GetSortedAsync(false, 5 + math.min(Players.MaxPlayers, 24), scale):GetCurrentPage()
			for _, item in ipairs(page) do
				local id = tonumber(item.key)
				if id and id > 0 then
					table.insert(rows, {UserId = id, Value = math.floor(item.value / scale)})
					if not names[id] and not pending[id] then
						pending[id] = true
						table.insert(ids, id)
					end
				end
			end
			lists[field] = rows
		end
		if #ids > 0 then
			for _, user in ipairs(Users:GetUserInfosByUserIdsAsync(ids)) do names[user.Id] = user.DisplayName end
		end
		for _, rows in pairs(lists) do
			for _, row in ipairs(rows) do row.Name = names[row.UserId] or "Roblox player" end
		end
		return lists
	end)
	if ok then return result end
	warn("Global rankings unavailable, using this server's players")
	return nil
end

return Index
