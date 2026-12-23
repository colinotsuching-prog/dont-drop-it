-- The lobby signs and player menus share the same resolution-independent clouds.
local CloudArt = {}
local scale, hex = UDim2.fromScale, Color3.fromHex

-- Overlapping opaque shapes keep the silhouette free of seams.
function CloudArt.cloud(parent, x, y, w, h, color, z)
    local cloud = Instance.new("Frame")
    cloud.Name, cloud.ZIndex = "Cloud", z
    cloud.Position, cloud.Size = scale(x,y), scale(w,h)
    cloud.BackgroundTransparency = 1
    for _,shape in {{0,.57,1,.43},{.09,.28,.36,.715},{.29,0,.425,1},{.6,.33,.31,.665}} do
        local puff = Instance.new("Frame")
        puff.Name, puff.BorderSizePixel = "Puff", 0
        puff.Position, puff.Size = scale(shape[1],shape[2]), scale(shape[3],shape[4])
        puff.BackgroundColor3 = color
        local corner = Instance.new("UICorner")
        corner.CornerRadius, corner.Parent = UDim.new(.5,0), puff
        puff.Parent = cloud
    end
    cloud.Parent = parent
end

function CloudArt.banner(frame)
    frame.BackgroundColor3 = hex("FFFFFF")
    local sky = frame:FindFirstChildOfClass("UIGradient") or Instance.new("UIGradient")
    sky.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0,hex("7695F4")),
        ColorSequenceKeypoint.new(.53,hex("AFDAFF")),
        ColorSequenceKeypoint.new(1,hex("E3E5FF")),
    })
    sky.Rotation, sky.Parent = 90, frame
    CloudArt.cloud(frame,.012,.46,.22,.32,hex("D4EBFF"),0)
    CloudArt.cloud(frame,.735,.37,.25,.31,hex("D4EBFF"),0)
    CloudArt.cloud(frame,.037,.635,.29,.29,hex("F4F8FF"),0)
    CloudArt.cloud(frame,.64,.54,.328,.38,hex("F4F8FF"),0)
end

return CloudArt
