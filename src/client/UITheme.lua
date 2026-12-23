local Motion=require(script.Parent.UIMotion)
local Lettering=require(game.ReplicatedStorage.DontDrop.Lettering)
local Theme={Motion=Motion,Lettering=Lettering}
local hex=Color3.fromHex
Theme.Colors={
 Ink=hex("1C1A50"),Text=hex("191452"),Panel=hex("EFF0FF"),Paper=hex("FCFCFF"),
 Soft=hex("E4E7FF"),Muted=hex("504E83"),White=hex("FFFFFF"),Ocean=hex("5143B9"),
 Purple=hex("B9A5FF"),Pink=hex("F5BBD9"),Red=hex("F58D98"),Gold=hex("FFD070"),
 Blue=hex("A4C9FB"),Green=hex("85DBAB"),Orange=hex("F4B879"),Sky=hex("A6D3FF"),Teal=hex("89DADB"),
}
Theme.Fonts={
 Heading=Lettering.Face,
 Body=Lettering.Face,
 Amount=Lettering.Face,
}
function Theme.make(class,props,parent)
 local object=Instance.new(class)
 if object:IsA("GuiObject") then object.BorderSizePixel=0;object.ZIndex=parent and parent:IsA("GuiObject") and parent.ZIndex+2 or 2 end
 for key,value in pairs(props)do object[key]=value end
 object.Parent=parent;return object
end
function Theme.corner(object,radius)
 local corner=object:FindFirstChildOfClass("UICorner") or Theme.make("UICorner",{},object)
 corner.CornerRadius=UDim.new(0,radius or 22);return corner
end
function Theme.stroke(object,color,thickness,transparency)
 local stroke=object:FindFirstChild("UIStroke") or Theme.make("UIStroke",{},object)
 stroke.Color=color or Theme.Colors.Ink;stroke.Thickness=thickness or 1.5;stroke.Transparency=transparency or .36;stroke.ApplyStrokeMode=Enum.ApplyStrokeMode.Border
 return stroke
end
function Theme.shadow(object,depth)
 local shadow=Theme.make("Frame",{Name=object.Name.."Shadow",Size=object.Size,AnchorPoint=object.AnchorPoint,Position=object.Position+UDim2.fromOffset(0,depth or 5),BackgroundColor3=Theme.Colors.Ink,BackgroundTransparency=object:IsA("GuiButton")and .73 or .76,ZIndex=math.max(1,object.ZIndex-1),Visible=object.Visible},object.Parent)
 local edge=Theme.corner(shadow,22)
 local source=object:FindFirstChildOfClass("UICorner")
 if source then
  edge.CornerRadius=source.CornerRadius
  source:GetPropertyChangedSignal("CornerRadius"):Connect(function()edge.CornerRadius=source.CornerRadius end)
 end
 for _,property in ipairs({"Size","AnchorPoint","Position","Visible","Rotation"})do
  object:GetPropertyChangedSignal(property):Connect(function()
   if shadow.Parent then shadow[property]=property=="Position" and object.Position+UDim2.fromOffset(0,depth or 5) or object[property]end
  end)
 end
 local function followScale(scale)
  if not scale:IsA("UIScale") then return end
  local copy=Theme.make("UIScale",{Scale=scale.Scale},shadow)
  scale:GetPropertyChangedSignal("Scale"):Connect(function()if copy.Parent then copy.Scale=scale.Scale end end)
 end
 for _,child in ipairs(object:GetChildren())do followScale(child)end
 object.ChildAdded:Connect(followScale)
 object.Destroying:Once(function()if shadow.Parent then shadow:Destroy()end end)
 return shadow
end
function Theme.surface(object,color)
 object.BackgroundColor3=color or Theme.Colors.Panel
 Theme.corner(object,object:IsA("GuiButton") and 14 or 18)
 Theme.stroke(object)
 -- The power meter uses colour stops to communicate charge strength.
 if object.Name=="Gradient" and not object:FindFirstChildOfClass("UIGradient") then
  Theme.make("UIGradient",{},object)
 end
 return object
end
function Theme.frame(parent,name,position,size,color,shadow)
 local object=Theme.make("Frame",{Name=name,Position=position,Size=size},parent)
 Theme.surface(object,color)
 if shadow then Theme.shadow(object,5)end
 return object
end
function Theme.label(parent,name,text,position,size,fontSize,color,heading)
 local label=Theme.make("TextLabel",{Name=name,Text=text,Position=position,Size=size,BackgroundTransparency=1,
  TextColor3=color or Theme.Colors.Text,TextSize=fontSize or 18,FontFace=heading and Theme.Fonts.Heading or Theme.Fonts.Body,
  TextXAlignment=Enum.TextXAlignment.Left,TextYAlignment=Enum.TextYAlignment.Center},parent)
 if name=="BrandTop" or name=="BrandBottom" or name=="Title" and fontSize and fontSize>=26 then
  Lettering.title(label)
 elseif name=="Caption" or name=="Title" or name=="PerfectSave" then
  Lettering.outline(label,.085)
 end
 return label
end
function Theme.button(parent,name,text,position,size,color,callback)
 local button=Theme.make("TextButton",{Name=name,Text=text,Position=position,Size=size,BackgroundColor3=color or Theme.Colors.Soft,
  TextColor3=Theme.Colors.Text,TextSize=17,FontFace=Theme.Fonts.Heading,AutoButtonColor=false},parent)
 Theme.surface(button,color or Theme.Colors.Soft);if not parent:FindFirstChildOfClass("UIGridLayout") and not parent:FindFirstChildOfClass("UIListLayout") then Theme.shadow(button,3)end;Motion.button(button)
 if name~="Vote" and (text~="" or name=="Purchase") then
  local rim=Lettering.outline(button,.098)
  -- On compact buttons a white center would narrow to a fraction of a pixel.
  local function fit()
   if button:GetAttribute("SkyStyle") then return end
   local large=button.TextSize>=16
   rim.Enabled=large
   button.TextColor3=large and Lettering.White or Lettering.Navy
  end
  button:GetPropertyChangedSignal("TextSize"):Connect(fit)
 end
 if callback then button.Activated:Connect(callback)end
 return button
end
local rarity={
 Common=Theme.Colors.Muted,Uncommon=hex("276949"),Rare=hex("285F91"),
 Epic=hex("69479B"),Legendary=hex("915112"),Mythic=hex("A3325C"),
}
function Theme.rarity(name)
 return rarity[name] or Theme.Colors.Muted
end
return Theme
