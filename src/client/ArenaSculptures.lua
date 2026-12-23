-- Client-only, decorative Blender geometry. One bake per design, one draw
-- surface per instance. WorldPivot always stays at its mounting point.
local Assets = game:GetService("AssetService")
local Encoding = game:GetService("EncodingService")
local designs = require(script.Parent.ArenaSculpturesData)

local Sculptures = {}
local V = Vector3.new
local frame = CFrame.new
local spin = CFrame.Angles
local mounted = {Emblem = true, Wreath = true}
local options = {CollisionFidelity = Enum.CollisionFidelity.Box, RenderFidelity = Enum.RenderFidelity.Automatic}

local function decorate(part)
    part.Anchored = true
    part.CanCollide = false
    part.CanQuery = false
    part.CanTouch = false
    part.Material = Enum.Material.SmoothPlastic
end

local function bake(mesh, row)
    local bytes = Encoding:Base64Decode(buffer.fromstring(row.bytes))
    local points = table.create(row.count)
    local normals = table.create(row.count)
    local colors = {}
    for i, hex in ipairs(row.colors) do
        local color = mesh:AddColor(Color3.fromHex(hex), 1)
        colors[i] = {color, color, color}
    end
    for i = 1, row.count do
        local offset = (i - 1) * 6
        local pos = V(buffer.readi16(bytes, offset), buffer.readi16(bytes, offset + 2), buffer.readi16(bytes, offset + 4))
        points[i] = mesh:AddVertex(pos / 16384)
    end
    local function normal(i)
        if not normals[i] then normals[i] = mesh:AddNormal() end
        return normals[i]
    end
    local first = row.count * 6
    for j = first, buffer.len(bytes) - 1, 7 do
        local a = buffer.readu16(bytes, j) + 1
        local b = buffer.readu16(bytes, j + 2) + 1
        local c = buffer.readu16(bytes, j + 4) + 1
        local shade = buffer.readu8(bytes, j + 6)
        local face = mesh:AddTriangle(points[a], points[b], points[c])
        if shade >= 128 then
            local hard = mesh:AddNormal()
            mesh:SetFaceNormals(face, {hard, hard, hard})
        else
            mesh:SetFaceNormals(face, {normal(a), normal(b), normal(c)})
        end
        mesh:SetFaceColors(face, colors[shade % 128 + 1])
        if (j - first + 7) % (7 * 512) == 0 then task.wait() end
    end
    local status, content = Assets:CreateDataModelContentAsync(Content.fromObject(mesh))
    assert(status == Enum.CreateContentResult.Success, tostring(status))
    return content
end

local function build(kind)
    local mesh = Assets:CreateEditableMesh()
    if not mesh then return nil end
    local ok, content = pcall(bake, mesh, designs[kind])
    mesh:Destroy()
    if not ok then error(content, 0) end
    local part = Assets:CreateMeshPartAsync(content, options)
    decorate(part)
    part.Name = kind .. "Sculpture"
    part.Color = Color3.new(1, 1, 1)
    part.Reflectance = kind == "Emblem" and .075 or .015
    part.CastShadow = not mounted[kind]
    return part
end

-- Minimal silhouettes on devices without editable content or sufficient budget.
local function fallback(model, kind, height)
    local pivot = model:GetPivot()
    local function piece(shape, pos, size, color, angle)
        local p = Instance.new("Part")
        decorate(p)
        p.Name = "Trim"
        p.Shape = shape
        p.CastShadow = false
        p.Size = size * height
        p.CFrame = pivot * frame(pos * height) * spin(0, 0, angle or 0)
        p.Color = Color3.fromHex(color)
        p.Parent = model
    end
    local ball, block = Enum.PartType.Ball, Enum.PartType.Block
    if kind == "Emblem" then
        for i = -1, 1 do
            piece(block, V(i*.47,.36,-.04), V(.47,.056,.06), "FFC850", i*.25)
            piece(block, V(i*.144,.268,-.084), V(.024,.438,.025), "FFDB84", -i*.81)
            local pos = V(i*.311, i == 0 and .746 or .599, i == 0 and -.249 or -.146)
            piece(ball, pos, V(.415,.5,.277), ({"FFB538","F6405B","189BFF"})[i+2], -i*.31)
            piece(ball, pos+V(.055,.102,-.122), V(.061,.065,.031), "FFFDE9")
        end
    elseif kind == "Tree" then
        piece(Enum.PartType.Cylinder, V(0,.076,0), V(.152,.197,.197), "F6FCFF", math.pi/2)
        for i = 0, 4 do
            local width = .627 - .101*i
            piece(ball, V(0,.244+.127*i,0), V(width,.249,width), i%2 == 1 and "087353" or "0F9664")
            for j = 1, 3 do
                local a = j*2*math.pi/3+i
                piece(ball, V(width*.49*math.sin(a),.231+.127*i,width*.49*math.cos(a)),
                    V(.047,.047,.047), j%2==0 and "E6324B" or "FFDE87")
            end
        end
        piece(block, V(0,.923,0), V(.11,.11,.098), "FFCD42", math.pi/4)
    elseif kind == "Wreath" then
        for i = 1, 10 do
            local a = i*math.pi/5
            local pos = V(.359*math.sin(a),.504+.359*math.cos(a),-.093)
            piece(ball, pos, V(.285,.281,.182), i%2==0 and "087353" or "0F9664")
            if i%2==0 then piece(ball, pos+V(0,0,-.087), V(.084,.084,.084), "FFDE87") end
        end
        for i = -1, 1, 2 do
            piece(ball, V(i*.084,.138,-.198), V(.207,.122,.091), "F7345C", i*.222)
        end
    else
        for i = -1, 1 do
            local h = i == -1 and 1 or .56
            local p = V(-.344*i,h*.5,i == 0 and -.298 or .102)
            piece(block,p,V(.577,h,.601),({"145BCC","0F9664","FC395A"})[i+2])
            piece(block,p,V(.115,h+.006,.613),"FFBF43")
            piece(block,p,V(.591,.123,.613),"FFBF43")
        end
    end
end

local templates, queue = {}, {}
local running = false

local function attach(model, kind, height, template)
    if not model.Parent then return end
    if not template then
        model:SetAttribute("SculptureFormat", "Native")
        fallback(model, kind, height)
        return
    end
    local part = template:Clone()
    part.Size = part.Size * (height / part.Size.Y)
    local depth = mounted[kind] and -.5 * part.Size.Z or 0
    part.CFrame = model:GetPivot() * frame(0, height * .5, depth)
    part.Parent = model
    model:SetAttribute("SculptureFormat", "Blender")
end

-- Queue repeated requests together so duplicate wreaths never compete for
-- mesh allocation or block the lobby controller while conversion yields.
local function drain()
    local index = 1
    while index <= #queue do
        local model, kind, height = table.unpack(queue[index])
        index += 1
        if model.Parent then
            if templates[kind] == nil then
                local ok, template = pcall(build, kind)
                templates[kind] = ok and template or false
                if not ok then model:SetAttribute("FallbackReason", tostring(template)) end
            end
            attach(model, kind, height, templates[kind])
        end
    end
    table.clear(queue)
    running = false
end

function Sculptures.place(parent, kind, baseCFrame, height)
    assert(designs[kind] and height > 0, "Missing sculpture design or height")
    local model = Instance.new("Model")
    model.Name = kind
    model.WorldPivot = baseCFrame
    model.Parent = parent
    table.insert(queue, {model, kind, height})
    if not running then
        running = true
        task.defer(drain)
    end
    return model
end

return Sculptures
