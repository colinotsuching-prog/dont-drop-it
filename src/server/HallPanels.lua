-- The hall meshes supply the lacquered pads and framed displays. All markings
-- share their position with the sensors read by the server's match queue.
local Players = game:GetService("Players")
local Lettering = require(game.ReplicatedStorage.DontDrop.Lettering)
local HallPanels = {}

local lanes = require(script.Parent.ClubLayout).TeamPads
local sides = {"A", "B"}
local direction = {A = -1, B = 1}
local hex = Color3.fromHex
local team = {A = hex("79ADE2"), B = hex("EB928D")}
local colorName = {A = "BLUE", B = "RED"}
local ivory, muted, slate = hex("FFF9F1"), hex("9299AC"), hex("555D72")
local glass, charcoal = hex("2A3044"), hex("121725")
local offset, scale = UDim2.fromOffset, UDim2.fromScale
local center = Vector2.new(.5, .5)
local V = Vector3.new
local resolution = 48

local function sensor(parent, name, size, frame)
    local p = Instance.new("Part")
    p.Name, p.Size, p.CFrame = name, size, frame
    p.Anchored, p.Transparency, p.CastShadow = true, 1, false
    p.CanCollide, p.CanQuery, p.CanTouch = false, false, false
    p.Parent = parent
    return p
end

local function canvas(p, name, face, distance)
    local gui = Instance.new("SurfaceGui")
    gui.Name, gui.Face = name, face
    -- Preserve the authored pixel layout when the lobby scales around the floor.
    local height = face == Enum.NormalId.Top and p.Size.Z or p.Size.Y
    gui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
    gui.CanvasSize = Vector2.new(p.Size.X, height) * resolution
    gui.LightInfluence, gui.AlwaysOnTop, gui.MaxDistance = 0, false, distance
    gui.Parent = p
    return gui
end

local function round(item, radius)
    local c = Instance.new("UICorner")
    c.CornerRadius = radius and UDim.new(0, radius) or UDim.new(.5, 0)
    c.Parent = item
end

local function block(parent, name, pos, size, color, alpha, radius)
    local frame = Instance.new("Frame")
    frame.Name, frame.AnchorPoint, frame.Position, frame.Size = name, center, pos, size
    frame.BackgroundColor3, frame.BackgroundTransparency, frame.BorderSizePixel = color, alpha or 0, 0
    if radius ~= 0 then round(frame, radius) end
    frame.Parent = parent
    return frame
end

local function line(item, tint, thickness, alpha)
    local border = Instance.new("UIStroke")
    border.Color, border.Thickness, border.Transparency = tint, thickness, alpha or 0
    border.Parent = item
    return border
end

local function label(parent, name, value, x, y, w, h, fontSize, color)
    local text = Instance.new("TextLabel")
    text.Name, text.AnchorPoint, text.Position, text.Size = name, center, offset(x, y), offset(w, h)
    text.Text, text.FontFace, text.TextColor3 = value, Lettering.Face, color
    text.BackgroundTransparency, text.BorderSizePixel = 1, 0
    text.TextSize, text.TextTruncate = fontSize, Enum.TextTruncate.AtEnd
    text.Parent = parent
    if name=="Mode" or name=="Versus" then Lettering.title(text) end
    return text
end

-- Only displayed until the Blender inlay loads, or on clients where dynamic
-- meshes are disabled. The face keeps its proportions on every deck size.
local function nativeBadge(gui, tint, diameter, side, bank)
    local disc = block(gui,"NativeBadge",scale(.5,.5),scale(1,1),tint)
    local rim = block(disc,"Rim",scale(.5,.5),UDim2.new(1,-14,1,-14),ivory)
    block(rim,"Face",scale(.5,.5),UDim2.new(1,-6,1,-6),hex(side=="A" and "2B5F9C" or "A44250"))
    local badge = block(disc,"Mark",scale(.5,.5),offset(220,354),ivory,1,0)
    local fit = Instance.new("UIScale")
    fit.Scale = diameter * .7 / 354
    fit.Parent = badge
    -- Each balloon faces its scoreboard, including on the opposite wall.
    badge.Rotation = 101 + 90 * direction[bank]
    local balloon = block(badge, "Balloon", offset(110,126), offset(206,237), ivory)
    local shine = block(balloon, "Shine", offset(54,44), offset(55,15), tint)
    shine.Rotation = -36
    block(balloon, "Pin", offset(31,73), offset(15,15), tint)
    block(badge, "Knot", offset(110,255), offset(28,16), ivory, 5)
    local px,py = 110,260
    for i=1,12 do
        local x,y = 110 + math.sin(i*math.pi/6)*16, 260+i*7.4
        local dx,dy = x-px,y-py
        local tail = block(badge,"Ribbon",offset((px+x)/2,(py+y)/2),
            offset(math.sqrt(dx*dx+dy*dy)+7,8-i*.2),ivory)
        tail.Rotation = math.deg(math.atan2(dy,dx))
        px,py = x,y
    end
end

local function billboard(parent,width,height,y)
    local gui = Instance.new("BillboardGui")
    gui.Name, gui.AlwaysOnTop, gui.LightInfluence = "Team",false,0
    gui.MaxDistance = 38
    gui.Size = UDim2.fromScale(width,height)
    gui.StudsOffsetWorldSpace = V(0,y,0)
    gui.Parent = parent
    return gui
end

-- Mirror the marks on the opposite bank so they line up with the two
-- portrait columns when viewed from the aisle.
local function addCircle(part, index, lane, bank)
    local side = sides[index]
    local tint = team[side]
    local diameter = lane.CircleRadius * 2
    local z = direction[bank] * direction[side] * lane.CircleOffset
    local face = sensor(part,"Circle"..index,V(diameter,.02,diameter),part.CFrame*CFrame.new(0,.033,z))
    face:SetAttribute("Side",side)
    face:SetAttribute("Capacity",part:GetAttribute("Mode"))
    local gui = canvas(face,"Inlay",Enum.NormalId.Top,110)
    nativeBadge(gui,tint,diameter*resolution,side,bank)
    local light = block(gui,"Light",scale(.5,.5),UDim2.new(1,-10,1,-10),tint,1)
    light.ZIndex = 3
    line(light,ivory,5,1)
    part:SetAttribute("Circle"..index.."Count",0)

    local placard = billboard(face,3.9,1.22,6.35)
    local chip = block(placard,"Badge",scale(.5,.5),scale(.93,.88),charcoal,.04,10)
    line(chip,tint,2)
    local name = label(chip,"Side",colorName[side],0,0,0,0,16,tint)
    name.TextScaled = true
    name.Size, name.Position = scale(.42,.49),scale(.29,.5)
    local count = label(chip,"Count","",0,0,0,0,20,ivory)
    count.TextScaled = true
    count.Size, count.Position = scale(.36,.65),scale(.736,.5)
    return count
end

local function makePad(folder, origin, mode, bank)
    local lane = lanes[mode]
    local part = sensor(folder, bank..mode, V(lane.PadWidth,.04,lane.Depth),
        CFrame.new(origin + V(direction[bank]*lane.Offset,lane.Height+.056,lane.Center)))
    part:SetAttribute("Mode",mode)
    part:SetAttribute("Capacity",mode)
    part:SetAttribute("Count",0)
    part:SetAttribute("Countdown",-1)
    local gui = canvas(part,"Deck",Enum.NormalId.Top,110)
    local size = UDim2.new(1,-34,1,-34)
    line(block(gui,"Glow",scale(.5,.5),size,ivory,1,30),ivory,19,1)
    line(block(gui,"Wash",scale(.5,.5),size,muted,1,30),ivory,4,.8)
    local counts = {}
    for i,side in ipairs(sides) do
        for seat=1,mode do part:SetAttribute(side..seat,0) end
        counts[side] = addCircle(part,i,lane,bank)
    end
    local placard = billboard(part,5.2,1.1,7.82)
    local status = label(placard,"Countdown","",0,0,0,0,16,ivory)
    status.TextScaled = true
    status.Size,status.Position = scale(.95,.8),scale(.5,.5)
    line(status,charcoal,2)
    part:AddTag("DDTeamPad")
    return {Part=part,Counts=counts,Status=status}
end

local function wall(boards, origin, side, name, y, z, w, h)
    local at = origin + V(direction[side] * 21.10, y, z)
    local p = sensor(boards, name, V(w, h, .04), CFrame.lookAt(at, at - V(direction[side], 0, 0)))
    local gui = canvas(p, "Display", Enum.NormalId.Front, 160)
    local frame = block(gui, "LightStrip", scale(.5,.5), UDim2.new(1,-24,1,-24), charcoal, .09, 25)
    line(frame, ivory, 4)
    return gui
end

local function portrait(parent, side, slot, x, y, diameter)
    local base = block(parent, side .. slot, offset(x, y), offset(diameter, diameter), glass)
    local rim = line(base, slate, 6)
    local silhouette = block(base, "Empty", scale(.5,.5), scale(1,1), charcoal, 1, 0)
    block(silhouette, "Head", scale(.5,.375), scale(.32,.36), muted)
    block(silhouette, "Shoulders", scale(.5,.69), scale(.56,.235), muted)
    local image = Instance.new("ImageLabel")
    image.Name, image.AnchorPoint, image.Position, image.Size = "Headshot", center, scale(.5,.5), scale(.96,.96)
    image.BackgroundTransparency, image.BorderSizePixel = 1, 0
    round(image)
    image.Parent = base
    local caption = label(parent, side .. slot .. "Name", "", x, 241, diameter + 10, 30, 22, ivory)
    return {Base = base, Rim = rim, Empty = silhouette, Image = image, Caption = caption}
end

local function makeBoard(folder, origin, mode, side)
    local lane = lanes[mode]
    local key = side .. mode
    local header = wall(folder, origin, side, key .. "Mode", 12, lane.Center, 8, 3)
    label(header, "Mode", mode .. "V" .. mode, 192, 72, 310, 113, 94, ivory)
    local gui = wall(folder, origin, side, key .. "Board", 5.8, lane.Center, lane.Width, 7.6)
    local w = resolution * lane.Width
    local span = w / 2 - 94
    local step = span / mode
    local board = {Cells = {}, Counts = {}}
    label(gui, "Versus", "VS", w / 2, 140, 140, 98, 74, ivory)
    board.Status = label(gui, "Status", "", w / 2, 296, 146, 52, 24, muted)
    for _, teamId in ipairs(sides) do
        local x = teamId == "A" and 30 or w - 30 - span
        local seats = {}
        for index = 1, mode do
            seats[index] = portrait(gui, teamId, index, x + step * (index - .5), 134, math.min(step - 18, 168))
        end
        board.Cells[teamId] = seats
        board.Counts[teamId] = label(gui, teamId .. "Count", "", x + span / 2, 296, 128, 66, 49, team[teamId])
    end
    return board
end

local function showSeat(cell, side, id)
    if cell.Id == id then return end
    cell.Id = id
    local occupied = id ~= 0
    local player = occupied and Players:GetPlayerByUserId(id)
    cell.Rim.Color = occupied and team[side] or slate
    cell.Base.BackgroundColor3 = occupied and glass:Lerp(team[side], .25) or glass
    cell.Empty.Visible = id <= 0
    cell.Caption.Text = player and player.DisplayName or ""
    -- Keep the update synchronous so a late avatar fetch cannot overwrite a
    -- new occupant. Studio's local players can also have negative user IDs.
    cell.Image.Image = id > 0 and ("rbxthumb://type=AvatarHeadShot&id=%d&w=180&h=180"):format(id) or ""
end

local function station(pads, boards, origin, mode, bank)
    local pad = makePad(pads,origin,mode,bank)
    local panel = makeBoard(boards,origin,mode,bank)
    local part = pad.Part
    local function refresh()
        local active = pads:GetAttribute("ActiveStation") == part.Name
        local locked = pads:GetAttribute("Busy")
        local remaining = part:GetAttribute("Countdown")
        local total = 0
        for i,side in ipairs(sides) do
            local count = part:GetAttribute("Circle"..i.."Count")
            for index=1,mode do
                showSeat(panel.Cells[side][index],side,part:GetAttribute(side..index))
            end
            local value = count.."/"..mode
            pad.Counts[side].Text = value
            panel.Counts[side].Text = value
            total += count
        end
        pad.Status.Text = if active then "In match" elseif locked then "Busy"
            elseif remaining > 0 then "Starts in "..remaining
            elseif remaining == 0 then "Ready" else ""
        local status, color = "STEP ON", ivory
        if active then status, color = "LIVE", hex("85F2C0")
        elseif locked then status, color = "IN USE", muted
        elseif remaining >= 0 then status, color = remaining > 0 and "IN "..remaining or "READY", team.A
        elseif total > 0 then status, color = "WAITING", ivory end
        panel.Status.Text, panel.Status.TextColor3 = status, color
    end
    for _,attribute in ipairs({"Circle1Count","Circle2Count","Countdown"}) do
        part:GetAttributeChangedSignal(attribute):Connect(refresh)
    end
    pads:GetAttributeChangedSignal("ActiveStation"):Connect(refresh)
    pads:GetAttributeChangedSignal("Busy"):Connect(refresh)
    refresh()
end

function HallPanels.build(lobby, origin)
    local pads, boards = Instance.new("Folder"), Instance.new("Folder")
    pads.Name, boards.Name = "MatchPads", "MatchBoards"
    pads:SetAttribute("ActiveMode",0)
    pads:SetAttribute("ActiveStation","")
    pads:SetAttribute("Busy",false)
    for mode=1,3 do
        for _,bank in ipairs(sides) do station(pads,boards,origin,mode,bank) end
    end
    pads.Parent, boards.Parent = lobby, lobby
    return pads
end

return HallPanels
