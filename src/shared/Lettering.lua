-- Rounded display type for 2D controls and world signage. Use the same face
-- without an outline for small values, instructions and player names.
local Lettering={
 Face=Font.fromName("FredokaOne"),
 Navy=Color3.fromHex("14233D"),
 White=Color3.fromHex("FFFEFF"),
}

-- ScaledSize measures a text stroke in ems, even with TextScaled or UIScale.
local function ink(label,width,color)
 local rim=label:FindFirstChild("LetterOutline") or Instance.new("UIStroke")
 rim.Name="LetterOutline"
 rim.ApplyStrokeMode=Enum.ApplyStrokeMode.Contextual
 rim.StrokeSizingMode=Enum.StrokeSizingMode.ScaledSize
 rim.LineJoinMode=Enum.LineJoinMode.Round
 rim.Color=color
 rim.Thickness=width
 rim.Parent=label
 return rim
end

function Lettering.outline(label,width)
 label.FontFace=Lettering.Face
 label.TextColor3=Lettering.White
 label.TextStrokeTransparency=1
 return ink(label,width or .098,Lettering.Navy)
end

-- On large unboxed titles the extra inner stroke thickens the rounded face.
-- Keep the text layers aligned even when constraints arrive after creation.
function Lettering.title(label)
 local rim=Lettering.outline(label,.127)
 local shadow=Instance.new("TextLabel")
 shadow.Name=label.Name.."Depth"
 shadow.BackgroundTransparency=1
 shadow.TextColor3=Color3.fromHex("081326")
 shadow.TextTransparency=.52
 local under=ink(shadow,.137,shadow.TextColor3)
 under.Transparency=.60
 local fill=Instance.new("TextLabel")
 fill.Name=label.Name.."Fill"
 fill.BackgroundTransparency=1
 fill.TextColor3=Lettering.White
 ink(fill,.022,Lettering.White)

 local function position()
  local dy=math.clamp(math.round(label.TextSize*.058),1,5)
  shadow.Position=label.Position+UDim2.fromOffset(0,dy)
  fill.Position=label.Position
 end
 local function order()
  shadow.ZIndex=label.ZIndex-1
  fill.ZIndex=label.ZIndex+1
 end
 for _,key in {"Text","FontFace","TextScaled","TextSize","TextXAlignment","TextYAlignment","TextWrapped",
  "TextTruncate","Size","AnchorPoint","Visible","Rotation","AutoLocalize"} do
  local function sync()
   shadow[key]=label[key]
   fill[key]=label[key]
   if key=="TextSize" then position() end
  end
  sync()
  label:GetPropertyChangedSignal(key):Connect(sync)
 end
 order()
 label:GetPropertyChangedSignal("Position"):Connect(position)
 label:GetPropertyChangedSignal("ZIndex"):Connect(order)
 local function mirror(constraint)
  if not constraint:IsA("UITextSizeConstraint") then return end
  local back,front=constraint:Clone(),constraint:Clone()
  back.Parent=shadow
  front.Parent=fill
  for _,key in {"MinTextSize","MaxTextSize"} do
   constraint:GetPropertyChangedSignal(key):Connect(function()
    back[key]=constraint[key]
    front[key]=constraint[key]
   end)
  end
  constraint.Destroying:Once(function()back:Destroy();front:Destroy()end)
 end
 label.ChildAdded:Connect(mirror)
 for _,child in label:GetChildren() do mirror(child) end
 shadow.Parent=label.Parent
 fill.Parent=label.Parent
 label.Destroying:Once(function()shadow:Destroy();fill:Destroy()end)
 return rim
end
return Lettering
