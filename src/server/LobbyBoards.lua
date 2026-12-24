local Players = game:GetService("Players")
local Run = game:GetService("RunService")
local Boards = {Connections = {}, PlayerConnections = {}, Generation = 0}

local specs = {
	{Part="StreakDisplay", Title="WIN STREAK", Key="WinStreak", Angle=201},
	{Part="LeaderboardDisplay", Title="WINS", Key="Wins", Angle=180},
	{Part="PlaytimeDisplay", Title="PLAYTIME", Key="PlaytimeSeconds", Angle=159},
}
local rgb = Color3.fromRGB
local ink, paper, muted = rgb(44,48,72), rgb(255,252,241), rgb(218,224,237)
local medals = {rgb(255,212,70), rgb(217,230,249), rgb(247,165,110)}
local Lettering = require(game.ReplicatedStorage.DontDrop.Lettering)
local function roundRect(parent, name, x, y, w, h, color, radius)
	local frame = Instance.new("Frame")
	frame.Name = name
	frame.Position, frame.Size = UDim2.fromOffset(x, y), UDim2.fromOffset(w, h)
	frame.BackgroundColor3, frame.BorderSizePixel = color, 0
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius)
	corner.Parent, frame.Parent = frame, parent
	return frame
end

local function text(parent, name, value, x, y, w, h, size, color, align)
	local label = Instance.new("TextLabel")
	label.Name, label.Text = name, value
	label.Position, label.Size = UDim2.fromOffset(x, y), UDim2.fromOffset(w, h)
	label.BackgroundTransparency, label.TextColor3, label.TextSize = 1, color, size
	label.FontFace = Lettering.Face
	label.TextXAlignment = align or Enum.TextXAlignment.Center
	label.TextTruncate = Enum.TextTruncate.AtEnd
	label.Parent = parent
	return label
end
local function fit(label, minSize, maxSize)
	label.TextScaled = true
	label.TextWrapped = false
	local constraint = Instance.new("UITextSizeConstraint")
	constraint.MinTextSize, constraint.MaxTextSize, constraint.Parent = minSize, maxSize, label
end

local function display(folder, origin, spec, roomScale, frame)
	local panel = Instance.new("Part")
	panel.Name = spec.Part
	panel.Size = Vector3.new(11.25,12.12,.05)*roomScale
	local t = math.rad(spec.Angle)
	panel.CFrame = frame or CFrame.new(origin)*CFrame.Angles(0,-t,0)*CFrame.new(Vector3.new(0,8,-32.64)*roomScale)
	panel.Anchored, panel.Transparency, panel.CastShadow = true, 1, false
	panel.CanCollide, panel.CanTouch, panel.CanQuery = false, false, false
	panel.Parent = folder
	local gui = Instance.new("SurfaceGui")
	gui.Name, gui.Face = "LiveBoard", Enum.NormalId.Back
	gui.SizingMode, gui.CanvasSize = Enum.SurfaceGuiSizingMode.FixedSize, Vector2.new(624,672)
	gui.LightInfluence, gui.AlwaysOnTop, gui.MaxDistance = 0,false,360
	gui.Parent = panel
	local heading = text(gui, "Heading", spec.Title, 32, 9, 560, 88, 66, ink)
	fit(heading, 44, 66)
	Lettering.title(heading)
	local status = text(gui, "Scope", "THIS SERVER", 30, 586, 564, 55, 29, muted)
	local rows = {}
	for i=1,5 do
		local color = medals[i]
		local row = roundRect(gui, "Row"..i, 29, 127+(i-1)*91, 566, 78, ink, 18)
		row.BackgroundTransparency = .18
		local medal = roundRect(row, "Medal", 9, 9, 60, 60, color or rgb(85,94,121), 30)
		text(medal, "Rank", tostring(i), 0, 0, 60, 58, 38, color and ink or paper)
		local title = text(row, "Player", "—", 84, 9, 295, 60, 34, paper, Enum.TextXAlignment.Left)
		local value = text(row, "Value", "", 393, 9, 157, 60, 38, color or paper, Enum.TextXAlignment.Right)
		fit(title, 24, 34)
		fit(value, 19, 38)
		rows[i] = {Title=title, Value=value, Frame=row, Medal=medal}
	end
	return {Key=spec.Key, Panel=panel, Rows=rows, Status=status}
end

local function format(key, score)
	if key ~= "PlaytimeSeconds" then return tostring(score) end
	if score < 60 then return tostring(score).."s" end
	if score < 3600 then return string.format("%dm %02ds", math.floor(score/60), score%60) end
	return string.format("%dh %02dm", math.floor(score/3600), math.floor(score/60)%60)
end

function Boards.updatePlayers(excluded)
	if not Boards.Displays then return end
	for key, board in pairs(Boards.Displays) do
		local current, scores = {}, {}
		if excluded then current[excluded.UserId] = true end
		for _, player in ipairs(Players:GetPlayers()) do
			if player ~= excluded and player:GetAttribute("DDProfileLoaded") == true then
				current[player.UserId] = true
				table.insert(scores, {UserId=player.UserId, Name=player.DisplayName, Value=player:GetAttribute("DD"..key) or 0})
			end
		end
		if Boards.Global then
			for _, entry in ipairs(Boards.Global[key]) do
				if not current[entry.UserId] then table.insert(scores, entry) end
			end
		end
		table.sort(scores, function(a,b)
			return a.Value > b.Value or (a.Value == b.Value and a.UserId < b.UserId)
		end)
		board.Status.Text = Boards.Global and "GLOBAL" or "THIS SERVER"
		for i, row in ipairs(board.Rows) do
			local entry = scores[i]
			row.Title.Text = entry and entry.Name or "—"
			row.Value.Text = entry and format(key, entry.Value) or ""
			row.Frame:SetAttribute("UserId", entry and entry.UserId or nil)
			row.Frame:SetAttribute("Score", entry and entry.Value or nil)
		end
	end
end

local function removePlayer(player)
	for _,connection in ipairs(Boards.PlayerConnections[player] or {}) do connection:Disconnect() end
	Boards.PlayerConnections[player] = nil
end

-- frames is optional: a CFrame for each display, by part name.
function Boards.init(model, origin, frames)
	for _,connection in ipairs(Boards.Connections) do connection:Disconnect() end
	for player in pairs(Boards.PlayerConnections) do removePlayer(player) end
	Boards.Generation += 1
	local generation = Boards.Generation
	Boards.Connections, Boards.Displays, Boards.Global = {}, {}, nil
	local old = model:FindFirstChild("Leaderboards")
	if old then old:Destroy() end
	local folder = Instance.new("Folder")
	folder.Name, folder.Parent = "Leaderboards", model
	local roomScale = model:GetScale()
	for _,spec in ipairs(specs) do Boards.Displays[spec.Key] = display(folder, origin, spec, roomScale, frames and frames[spec.Part]) end
	Boards.Leaderboard = Boards.Displays.Wins
	if not Run:IsRunning() then return end
	local queued = false
	local function refresh()
		if queued then return end
		queued = true
		task.defer(function()
			queued = false
			if generation == Boards.Generation and folder.Parent then Boards.updatePlayers() end
		end)
	end
	local function added(player)
		removePlayer(player)
		local connections = {}
		for _,attribute in ipairs({"DDProfileLoaded","DDWins","DDWinStreak","DDPlaytimeSeconds"}) do
			table.insert(connections,player:GetAttributeChangedSignal(attribute):Connect(refresh))
		end
		Boards.PlayerConnections[player] = connections
		refresh()
	end
	table.insert(Boards.Connections,Players.PlayerAdded:Connect(added))
	table.insert(Boards.Connections,Players.PlayerRemoving:Connect(function(player)
		removePlayer(player)
		Boards.updatePlayers(player)
	end))
	for _,player in ipairs(Players:GetPlayers()) do added(player) end
	Boards.updatePlayers()
	if game.GameId > 0 and not Run:IsStudio() then
		task.spawn(function()
			local index = require(script.Parent.LeaderboardIndex)
			while generation == Boards.Generation and folder.Parent do
				local scores = index.read()
				if generation ~= Boards.Generation or not folder.Parent then return end
				Boards.Global = scores
				Boards.updatePlayers()
				task.wait(90)
			end
		end)
	end
end

return Boards
