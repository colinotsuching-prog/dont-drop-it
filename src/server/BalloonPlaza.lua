-- Place a complete, usable native plaza immediately. On capable servers,
-- replace only its decorative shell once all Blender surfaces are ready.
local Plaza = {}
local Import = require(script.Parent.ArcadeImport)
local shared = game.ReplicatedStorage.DontDrop
local V, CF, rotate = Vector3.new, CFrame.new, CFrame.Angles
local rgb = Color3.fromRGB
local paint = {
	ink = rgb(36, 58, 122), blue = rgb(45, 129, 226), sky = rgb(102, 202, 255),
	mint = rgb(77, 214, 189), teal = rgb(27, 163, 159), cream = rgb(255, 241, 203),
	white = rgb(255, 253, 246), red = rgb(255, 67, 86), coral = rgb(216, 51, 81),
	gold = rgb(255, 193, 50), yellow = rgb(255, 220, 81), lilac = rgb(151, 113, 246),
}
local quarter = math.pi / 2
local faceFont = Font.fromName("FredokaOne")

local function part(parent, name, frame, size, color, shape, solid)
	local p = Instance.new("Part")
	p.Name, p.Anchored = name, true
	p.Shape = shape or Enum.PartType.Block
	p.Material = Enum.Material.SmoothPlastic
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Size, p.CFrame = size, frame
	p.CanCollide, p.CanTouch, p.CanQuery = solid == true, false, solid == true
	p.Color = color or paint.white
	p.CastShadow = color ~= nil and size.X * size.Y * size.Z > 0.5
	if not color then p.Transparency = 1 end
	p.Parent = parent
	return p
end

local function plate(parent, name, frame, diameter, depth, color, solid)
	local p = part(parent, name, frame * rotate(0, 0, quarter), V(depth, diameter, diameter), color, Enum.PartType.Cylinder, solid)
	p.CastShadow = false
	return p
end

-- Sphere SpecialMeshes let the highlight, balloon and cloud lobes have distinct
-- proportions without relying on an uploaded asset.
local function oval(parent, name, frame, size, color)
	local p = part(parent, name, frame, size, color)
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = p
	return p
end

local function line(parent, name, a, b, width, color)
	return part(parent, name, CFrame.lookAt((a + b) / 2, b), V(width, width, (a - b).Magnitude + width * .25), color)
end

local function capsule(parent, frame, width, height, depth, color)
	part(parent, "Sign", frame, V(width - height, height, depth), color)
	for _, side in ipairs({-1, 1}) do
		local cap = frame * CF(side * (width - height) / 2, 0, 0) * rotate(0, quarter, 0)
		part(parent, "Rounded end", cap, V(depth, height, height), color, Enum.PartType.Cylinder)
	end
end

local function marquee(parent, frame, width, height, title, accent)
	capsule(parent, frame * CF(0, -.2, -.16), width + .5, height + .42, .7, paint.ink)
	capsule(parent, frame, width, height, .65, accent)
	local sign = part(parent, "Lettering", frame * CF(0, 0, .35), V(width - height * .65, height * .78, .05))
	local gui = Instance.new("SurfaceGui")
	gui.Name, gui.Face = "Marquee", Enum.NormalId.Back
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud, gui.LightInfluence, gui.MaxDistance = 32, 0, 180
	gui.Parent = sign
	local label = Instance.new("TextLabel")
	label.Size, label.BackgroundTransparency = UDim2.fromScale(1, 1), 1
	label.Text, label.TextScaled, label.FontFace = title, true, faceFont
	label.TextColor3 = paint.white
	local outline = Instance.new("UIStroke")
	outline.Color, outline.Thickness = paint.ink, height * 1.15
	outline.Parent = label
	label.Parent = gui
end

local function balloon(parent, base, point, anchor, radius, color, tilt)
	local frame = base * CF(point) * rotate(0, 0, tilt)
	local knot = frame * CF(0, -1.19 * radius, 0)
	line(parent, "Tether", base:PointToWorldSpace(anchor), knot.Position, math.max(.065, radius * .026), paint.ink)
	oval(parent, "Balloon", frame, V(2, 2.31, 2) * radius, color)
	oval(parent, "Knot", knot, V(.28, .24, .28) * radius, color)
	local gleam = frame * CF(-.44 * radius, .62 * radius, .704 * radius) * rotate(-.51, -.55, -.53)
	oval(parent, "Gleam", gleam, V(.26, .56, .095) * radius, paint.white).CastShadow = false
end

local function court(art, collision, base)
	local floor = plate(collision, "Plaza floor", base * CF(0, -1, 0), 124, 2, paint.mint, true)
	floor:SetAttribute("DropFloor", true)
	plate(art, "Blue edge", base * CF(0, -2.6, 0), 123, 1.3, paint.blue)
	plate(art, "Island base", base * CF(0, -4, 0), 117, 1.8, paint.ink)
	-- A continuous rounded bumper marks a closed perimeter. Separate proxies keep
	-- players inside without placing invisible obstructions in the central plaza.
	local segments, radius = 32, 60
	local length = 2 * radius * math.tan(math.pi / segments)
	for i = 1, segments do
		local rim = base * rotate(0, i * 2 * math.pi / segments, 0) * CF(0, 0, radius)
		part(collision, "Plaza edge", rim * CF(0, 5, 0), V(length + .4, 10, 1.45), nil, nil, true)
		part(art, "Bumper", rim * CF(0, .65, 0), V(length + .28, 1.55, 1.6), i % 4 == 0 and paint.gold or paint.white)
	end

	-- Painted paths and medallion are non-queryable. Their layers are separated
	-- slightly in height so the paint stays stable at oblique camera angles.
	local function paintDisc(name, x, z, size, top, color)
		return plate(art, name, base * CF(x, top - .05, z), size, .1, color)
	end
	for _, target in ipairs({V(-39, 0, -5), V(39, 0, -7), V(0, 0, -48), V(-33, 0, 21), V(0, 0, 29)}) do
		local direction = target.Unit
		local path = base * CFrame.lookAt(target / 2, target)
		local width = target.X == 0 and 15 or 10
		part(art, "Vanilla walkway", path * CF(0, -.042, 0), V(width, .1, target.Magnitude), paint.cream).CastShadow = false
		paintDisc("Station pad", target.X, target.Z, width + 4, .015, paint.cream)
		if target.Magnitude > 24 then
			for step = 21, target.Magnitude - 6, 5 do
				local dot = direction * step
				paintDisc("Trail dot", dot.X, dot.Z, 1.16, .023, paint.gold)
			end
		end
	end
	paintDisc("Court trim", 0, 0, 37, .026, paint.teal)
	paintDisc("Court border", 0, 0, 35.8, .034, paint.white)
	paintDisc("Court ring", 0, 0, 33.8, .042, paint.blue)
	paintDisc("Court paint", 0, 0, 31, .05, paint.sky)
	paintDisc("Balloon outline", 0, -2.2, 15, .058, paint.white)
	paintDisc("Balloon print", 0, -2.2, 13.4, .066, paint.red)
	paintDisc("Balloon shine", -3.1, -5.1, 2.8, .074, paint.white)
	paintDisc("Small shine", -4.6, -2.8, 1, .074, paint.white)
	local last = V(0, .057, 4.85)
	for _, nextPoint in ipairs({V(1, .057, 7.6), V(-.6, .057, 9.8), V(1, .057, 12.3)}) do
		local a, b = base:PointToWorldSpace(last), base:PointToWorldSpace(nextPoint)
		part(art, "Ribbon print", CFrame.lookAt((a + b) / 2, b), V(.46, .025, (a - b).Magnitude + .25), paint.white)
		last = nextPoint
	end
	paintDisc("Printed knot", .14, 5.6, 2, .08, paint.red)
	for i = 0, 27 do
		local a = i * math.pi / 14
		paintDisc("Marquee dot", 16.2 * math.cos(a), 16.2 * math.sin(a), .56, .055, paint.white)
	end
	for _, side in ipairs({-1, 1}) do
		for _, feature in ipairs({{2, -1.48, .88, 1.76, paint.ink}, {3.65, -.5, 1.74, .92, Color3.fromRGB(255, 153, 181)}}) do
			oval(art, "Emblem", base * CF(side*feature[1], .079, feature[2]), V(feature[3], .023, feature[4]), feature[5]).CastShadow = false
		end
	end
	for i = -4, 4 do
		paintDisc("Smile", i*.32, 1.21-.052*i*i, .5, .084, paint.ink)
	end
end

local function kiosk(art, collision, frame, isVendor)
	local stripe = isVendor and paint.red or paint.blue
	local trim = isVendor and paint.coral or paint.ink
	local function box(name, x, y, z, w, h, d, color)
		return part(art, name, frame * CF(x, y, z), V(w, h, d), color)
	end
	-- The front is open. Pip stands in front of the counter, at the existing E prompt.
	box("Back", 0, 4.6, -2.7, 14, 9.2, .55, trim)
	box("Display recess", 0, 5.8, -2.34, 12.6, 6.3, .22, stripe)
	box("Counter", 0, 1.38, -.55, 14, 2.76, 4.4, stripe)
	box("Trim", 0, .41, -.48, 14.2, .38, 4.55, trim)
	box("Counter top", 0, 2.94, -.55, 14.46, .48, 4.8, paint.white)
	part(collision, "Kiosk back", frame * CF(0, 4.6, -2.7), V(14, 9.2, .55), nil, nil, true)
	part(collision, "Kiosk counter", frame * CF(0, 1.59, -.55), V(14.46, 3.18, 4.8), nil, nil, true)
	for _, side in ipairs({-1, 1}) do
		local x = side * 6.53
		box("Canopy post", x, 5.78, 1.14, .68, 5.7, .68, paint.white)
		part(collision, "Canopy post", frame * CF(x, 5.78, 1.14), V(.68, 5.7, .68), nil, nil, true)
	end
	for index = -4, 4 do
		local color = index % 2 == 0 and stripe or paint.white
		local x = index * 1.8
		part(art, "Striped awning", frame * CF(x, 9.18, .2) * rotate(.21, 0, 0), V(1.8, .58, 7.4), color)
		part(art, "Scallop", frame * CF(x, 8.31, 3.68) * rotate(0, quarter, 0), V(.46, 1.8, 1.8), color, Enum.PartType.Cylinder)
	end
	part(collision, "Canopy", frame * CF(0, 9.18, .2) * rotate(.21, 0, 0), V(16.2, .58, 7.4), nil, nil, true)
	marquee(art, frame * CF(0, 11.16, 1.8), 15.4, 3.94, isVendor and "BALLOONS" or "ABILITIES", isVendor and paint.gold or paint.lilac)
	part(collision, "Kiosk sign", frame * CF(0, 11.16, 1.8), V(15.4, 4.3, .86), nil, nil, true)
	if isVendor then
		for _, side in ipairs({-1, 1}) do
			balloon(art, frame, V(side * 4.75, 5.85, -.5), V(side * 4.1, 3, -.5), 1.39, side < 0 and paint.gold or paint.sky, -.16 * side)
			balloon(art, frame, V(side * 2.48, 6.58, -.8), V(side * 3, 3, -.5), 1.22, side < 0 and paint.lilac or paint.mint, .11 * side)
		end
	else
		-- Three sculpted lightning badges in the ability booth.
		for i = -1, 1 do
			local badge = frame * CF(i * 4, i == 0 and 5.88 or 5.39, -.7)
			local scale = i == 0 and 1 or .76
			local diameter = 4.7 * scale
			part(art, "Ability badge", badge * rotate(0, quarter, 0), V(.52, diameter, diameter), i == 0 and paint.lilac or paint.ink, Enum.PartType.Cylinder)
			for _, side in ipairs({-1, 1}) do
				part(art, "Bolt", badge * CF(0, side * .74 * scale, .32) * rotate(0, 0, -.45), V(.66, 2.05, .35) * scale, paint.yellow)
			end
			part(art, "Bolt", badge * CF(0, 0, .32), V(1.56, .55, .35) * scale, paint.yellow)
		end
	end
end

local function questBoard(art, collision, frame)
	part(art, "Quest stand", frame * CF(0, 1.15, 0), V(2.1, 2.3, 1.55), paint.ink)
	part(art, "Clipboard", frame * CF(0, 5.4, 0), V(8, 7.5, .8), paint.gold)
	part(art, "Quest sheet", frame * CF(0, 5.28, .45), V(7.14, 6.42, .16), paint.white)
	for i = 1, 3 do
		local row = frame * CF(0, 8.65 - i * 1.66, .6)
		part(art, "Task", row * CF(.9, 0, 0), V(3.8, .48, .16), paint.sky)
		part(art, "Check", row * CF(-2.55, -.1, 0) * rotate(0, 0, -.74), V(.77, .36, .15), paint.teal)
		part(art, "Check", row * CF(-1.94, .11, 0) * rotate(0, 0, .87), V(1.23, .36, .15), paint.teal)
	end
	marquee(art, frame * CF(0, 9.45, .6), 11.5, 3.43, "QUESTS", paint.teal)
	part(collision, "Quest board", frame * CF(0, 5.5, .2), V(8.1, 11, 1.6), nil, nil, true)
end

local function leaderboard(art, collision, frame)
	-- The live SurfaceGui in LobbyBoards sits just in front of this housing.
	part(art, "Scoreboard", frame * CF(0, 7, -.8), V(28, 11.7, 1.4), paint.ink)
	part(art, "Frame", frame * CF(0, 7, -.17), V(27.2, 11, .3), paint.gold)
	part(collision, "Scoreboard", frame * CF(0, 6.65, -.76), V(28, 13.3, 1.56), nil, nil, true)
	for _, side in ipairs({-1, 1}) do
		part(art, "Scoreboard foot", frame * CF(side * 9, .64, -.7), V(4, 1.35, 3), paint.ink)
		local anchor = V(13 * side, 11.6, -.8)
		balloon(art, frame, V(19.5 * side, 16.3, -.6), anchor, 2.85, side < 0 and paint.yellow or paint.sky, -.33 * side)
		balloon(art, frame, V(16.9 * side, 21.5, -1.3), anchor, 3.86, paint.red, -.18 * side)
	end
	marquee(art, frame * CF(0, 15.46, -.45), 31, 6.05, "DON'T DROP IT!", paint.blue)
	part(collision, "Title sign", frame * CF(0, 15.46, -.5), V(31, 6.4, 1), nil, nil, true)
end

local function skyline(art, base)
	for i = 1, 11 do
		local cloud = base * rotate(0, i * 2 * math.pi / 11, 0) * CF(0, -2 + (i * 7) % 16, -96 - i % 3 * 22)
		for j = -1, 1 do
			local size = j == 0 and V(24, 18, 18) or V(23, 12, 14)
			oval(art, "Cloud", cloud * CF(j * 14, j == 0 and 3 or 0, 0), size, paint.white).CastShadow = false
		end
	end
	for _, spec in ipairs({{-63, 32, -91, paint.gold}, {80, 24, -76, paint.lilac}, {24, 30, 97, paint.red}}) do
		local frame = base * CF(spec[1], spec[2], spec[3]) * rotate(0, math.atan2(-spec[1], -spec[3]), 0)
		balloon(art, frame, Vector3.zero, V(.6, -13, 0), 6.1, spec[4], -.12)
	end
end

local function bench(art, collision, frame)
	local seat = part(collision, "Bench seat", frame * CF(0, 1.76, 0), V(9, .56, 2.45), paint.yellow, nil, true)
	seat:AddTag("DDTraversal")
	seat:SetAttribute("SlideUnder", false)
	for _, side in ipairs({-1, 1}) do
		part(art, "Bench foot", frame * CF(3.25 * side, .74, 0), V(.85, 1.48, 1.98), paint.blue)
	end
end

local function finishPlaza(model, art, collision, origin)
	if (shared:GetAttribute("DDNativeVisuals") or shared:GetAttribute("DDNativeMeshes")) or not model.Parent then return end
	local ok, surfaces = pcall(Import.build, "BalloonPlaza", origin)
	if not ok then
		warn("Keeping native plaza. "..tostring(surfaces))
		return
	end
	if not model.Parent then surfaces:Destroy(); return end
	-- Preserve lettering, the vendor, collision proxies and live displays.
	for _, part in ipairs(art:GetChildren()) do
		if part.Name ~= "Lettering" then part:Destroy() end
	end
	for _, part in ipairs(collision:GetChildren()) do part.Transparency = 1 end
	surfaces.Parent = art
	model:SetAttribute("BlenderPlaza", true)
end

function Plaza.build(origin, parent)
	local model = Instance.new("Model")
	model.Name = "Lobby"
	local art, collision = Instance.new("Folder"), Instance.new("Folder")
	art.Name, art.Parent = "Art", model
	collision.Name, collision.Parent = "Collision", model
	local base = CF(origin)
	court(art, collision, base)
	leaderboard(art, collision, base * CF(0, 0, -51.28))
	kiosk(art, collision, base * CF(-41, 0, -6.3) * rotate(0, math.rad(60), 0), false)
	kiosk(art, collision, base * CF(41, 0, -8.3) * rotate(0, math.rad(-60), 0), true)
	questBoard(art, collision, base * CF(-33, 0, 22) * rotate(0, math.rad(110), 0))
	for _, side in ipairs({-1, 1}) do
		bench(art, collision, base * CF(side * 24, 0, -29) * rotate(0, math.rad(-35 * side), 0))
	end
	skyline(art, base)
	model.Parent = parent
	if game:GetService("RunService"):IsRunning() then
		task.defer(finishPlaza, model, art, collision, origin)
	end
	return model, collision
end

return Plaza
