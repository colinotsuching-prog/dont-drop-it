-- One walk-on queue for the whole lobby. The floor stays flat so running
-- across its rim doesn't trigger a vault or briefly unground a character.
local Lettering = require(game.ReplicatedStorage.DontDrop.Lettering)
local CloudArt = require(game.ReplicatedStorage.DontDrop.CloudArt)
local Court = require(script.Parent.StreetCourt)
local Pad = {}
Pad.__index = Pad

local duration, baseRadius = 20, 9.5
local ringRadius = 10.925
local V, scale, hex = Vector3.new, UDim2.fromScale, Color3.fromHex
local navy, slate, ivory = hex("151D32"), hex("293852"), hex("FFF9F1")
local gold, mint = hex("FFCA65"), hex("81E8D4")
local center = Vector2.new(.5, .5)

local function part(model, name, point, size)
    local p = Instance.new("Part")
    p.Name, p.Size, p.Position = name, size, point
    p.Anchored, p.CastShadow = true, false
    p.CanCollide, p.CanTouch, p.CanQuery = false, false, false
    p.Transparency = 1
    p.Parent = model
    return p
end

local function pill(parent, name, x, y, w, h, tint, corner)
    local frame = Instance.new("Frame")
    frame.Name, frame.AnchorPoint = name, center
    frame.Size, frame.Position = scale(w,h), scale(x,y)
    frame.BackgroundColor3, frame.BorderSizePixel = tint, 0
    local round = Instance.new("UICorner")
    round.CornerRadius, round.Parent = UDim.new(corner or .5,0), frame
    frame.Parent = parent
    return frame
end

local function label(parent, name, x, y, w, h, tint)
    local text = Instance.new("TextLabel")
    text.Name, text.AnchorPoint = name, center
    text.Position, text.Size = scale(x,y), scale(w,h)
    text.BackgroundTransparency, text.TextScaled = 1, true
    text.Text, text.FontFace, text.TextColor3 = "", Lettering.Face, tint
    text.Parent = parent
    return text
end

-- A single shared mark with blue, red and gold balloons gathered at a knot.
-- Use native shapes so the deck doesn't depend on downloaded mesh assets.
local function inlay(deck)
    local art = Instance.new("SurfaceGui")
    art.Name, art.Face = "Inlay", Enum.NormalId.Top
    art.SizingMode, art.CanvasSize = Enum.SurfaceGuiSizingMode.FixedSize, Vector2.new(1024,1024)
    art.LightInfluence, art.MaxDistance = .1, 115
    art.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    art.Parent = deck
    local rim = pill(art,"OuterRing",.5,.5,1,1,gold)
    rim.Rotation = 90 -- Face the lobby spawn on the top surface.
    pill(rim,"Well",.5,.5,.978,.978,navy)
    pill(rim,"Pinstripe",.5,.5,.906,.906,hex("6D7891"))
    pill(rim,"Face",.5,.5,.894,.894,slate)
    for i = 0, 7 do
        local angle = i*math.pi/4
        local tick = pill(rim,"Marker",.5+.467*math.sin(angle),.5-.467*math.cos(angle),.047,.012,ivory)
        tick.Rotation = i*45
    end
    for i = -1, 1 do
        local ribbon = pill(rim,"Ribbon",.5+i*.099,.66,.012,.31,ivory)
        ribbon.Rotation = i*38
    end
    pill(rim,"Tie",.5,.79,.063,.031,gold)
    local function balloon(x, y, size, angle, color)
        local edge = pill(rim,"Balloon",x,y,size,size*1.16,navy)
        edge.Rotation = angle
        pill(edge,"Knot",.5,1,.155,.077,color,.22)
        local face = pill(edge,"Latex",.5,.5,.936,.946,color)
        pill(face,"Shine",.282,.208,.204,.068,ivory).Rotation = -40
        pill(face,"Glint",.16,.337,.059,.053,ivory)
    end
    balloon(.303,.469,.241,-23,hex("79ADE2"))
    balloon(.697,.469,.241,23,hex("EB928D"))
    balloon(.5,.345,.286,0,gold)
    return rim
end

local function sign(self, deck)
    local gui = Instance.new("BillboardGui")
    gui.Name, gui.Size = "Queue", scale(11.6,3.7)
    gui.StudsOffsetWorldSpace = V(0,10.65,-2)
    gui.LightInfluence, gui.MaxDistance = 0, 78
    gui.ZIndexBehavior, gui.Parent = Enum.ZIndexBehavior.Sibling, deck
    local border = pill(gui,"Border",.5,.5,.98,.98,ivory,.24)
    local panel = pill(border,"Panel",.5,.5,.979,.935,ivory,.21)
    CloudArt.banner(panel)
    local title = label(panel,"Title",.5,.287,.88,.37,ivory)
    title.Text = "FREE FOR ALL"
    Lettering.outline(title,.08).Color = hex("282065")
    self.Status = label(panel,"Status",.366,.713,.632,.255,hex("191452"))
    local chip = pill(panel,"Clock",.827,.713,.257,.355,gold)
    self.Time = label(chip,"Remaining",.5,.5,.88,.78,navy)
    self.Chip = chip
end

local function update(self, phase, count, seconds)
    if self.Phase == phase and self.Count == count and self.Seconds == seconds then return end
    self.Phase, self.Count, self.Seconds = phase, count, seconds
    self.Model:SetAttribute("Phase",phase)
    self.Model:SetAttribute("Count",count)
    self.Model:SetAttribute("Countdown",seconds)
    self.Prompt.Enabled = phase == "Playing"
    local accent = phase == "Queue" and mint or gold
    self.Rim.BackgroundColor3, self.Chip.BackgroundColor3 = accent, accent
    if phase == "Idle" then
        self.Status.Text, self.Time.Text = "Step on to join", duration.."s"
    elseif phase == "Queue" then
        self.Status.Text = count == 1 and "1 joined · Need 1 more" or count.." players queued"
        self.Time.Text = seconds.."s"
    elseif phase == "Playing" then
        self.Status.Text, self.Time.Text = "Match in progress", "Spectate"
    elseif phase == "Results" then
        self.Status.Text, self.Time.Text = "Match complete", "Results"
    else
        self.Status.Text, self.Time.Text = "Match in progress", phase == "Voting" and "Voting" or "Starting"
    end
end

function Pad.new(lobby, origin)
    local self = setmetatable({},Pad)
    local roomScale = lobby:GetScale()
    local radius = baseRadius * roomScale
    self.Radius = radius
    self.Center = origin + V(0,.13,-5*roomScale)
    local model = Instance.new("Model")
    model.Name = "FreeForAllPad"
    model:SetAttribute("Radius",radius)
    self.Model = model
    local base = part(model,"Base",self.Center-V(0,.07,0),V(.14,2*radius+.16,2*radius+.16))
    base.Shape, base.Orientation = Enum.PartType.Cylinder, V(0,0,90)
    base.Material, base.Color, base.Transparency = Enum.Material.SmoothPlastic, navy, 0
    local deck = part(model,"Deck",self.Center,V(2*radius,.05,2*radius))
    self.Rim = inlay(deck)
    sign(self,deck)
    -- The built ring is sized for this exact sensor radius. If the lobby is
    -- ever rescaled, keep the plain deck so the painted join line stays true.
    if math.abs(radius-ringRadius) < .05 and Court.ready("FfaRing") then
        base.Transparency = 1
        deck.Inlay.Enabled = false
        Court.build("FfaRing",CFrame.new(self.Center.X,origin.Y,self.Center.Z),model)
    end
    local prompt = Instance.new("ProximityPrompt")
    prompt.Name, prompt.ObjectText, prompt.ActionText = "SpectateFFA", "Free for all", "Spectate"
    prompt.RequiresLineOfSight, prompt.MaxActivationDistance = false, radius + 1
    prompt.Enabled = false
    prompt.Parent = part(model,"Watch",self.Center+V(0,2.5,0),V(.2,.2,.2))
    self.Prompt = prompt
    update(self,"Idle",0,-1)
    model.Parent = lobby
    return self
end

local function position(player)
    local character = player.Parent and player.Character
    local root = character and character:FindFirstChild("HumanoidRootPart")
    local hum = character and character:FindFirstChildOfClass("Humanoid")
    if not root or root.Anchored or not hum or hum.Health <= 0 or hum.Sit then return end
    if character:IsDescendantOf(workspace) and hum.FloorMaterial == Enum.Material.Air then return end
    return root.Position
end

function Pad:contains(player)
    local pos = position(player)
    if not pos or not self.Model.Parent then return false end
    local d = pos-self.Center
    return d.Y >= 1 and d.Y <= 4.25 and d.X*d.X+d.Z*d.Z <= self.Radius*self.Radius
end

function Pad:canSpectate(player)
    local prompt, pos = self.Prompt, position(player)
    if not pos or not self.Model.Parent or not prompt.Enabled or not prompt.Parent then return false end
    return (pos-prompt.Parent.Position).Magnitude <= prompt.MaxActivationDistance
end

function Pad:scan(players, stamp, eligible, session)
    if session then
        self.Deadline = nil
        update(self,session.Phase,0,-1)
        return
    end
    -- Resample at the deadline too. Joining or leaving doesn't restart the
    -- clock for everyone else and there is no team or seat allocation.
    local roster = {}
    for _, player in ipairs(players) do
        if eligible(player) and self:contains(player) then table.insert(roster,player) end
    end
    if #roster == 0 then
        self.Deadline = nil
        update(self,"Idle",0,-1)
        return
    end
    self.Deadline = self.Deadline or stamp + duration
    if stamp >= self.Deadline then
        if #roster >= 2 then
            self.Deadline = nil
            update(self,"Voting",0,-1)
            return {Players=roster, Sides={}, Mode=0, FFA=true}
        end
        -- Never start an uncontested game. Keep the solo player in queue.
        self.Deadline = stamp + duration
    end
    update(self,"Queue",#roster,math.ceil(self.Deadline-stamp))
end

return Pad
