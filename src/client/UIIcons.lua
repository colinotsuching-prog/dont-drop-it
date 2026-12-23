local Loader=require(script.Parent.VisualAssetLoader)
local Theme=require(script.Parent.UITheme)
local Icons={AbilityNames={}}
local fallback={
 Nav_Play="Play",Nav_Inventory="Bag",Nav_Ability="Moves",Nav_Trophy="Wins",Nav_Settings="Set",Nav_Shop="Pip",
 BalloonCoin="G",Equip="OK",Locked="Lock",Play="▶",Balloon="Pop",Trophy="1st",
}
for _,definition in ipairs(require(game.ReplicatedStorage.DontDrop.AbilityDefinitions).List)do
 -- Reuse the published gold pocket watch for the replacement ability.
 local key=definition.Id=="TimeStop" and "Ability_TimeSlow" or "Ability_"..definition.Id
 Icons.AbilityNames[definition.Id]=key
 fallback[key]=definition.Name:gsub("%s+","\n")
end

-- Keep the pivot at the centre for press and focus animation. Callers specify
-- the top left as usual, including when switching to a compact layout.
function Icons.place(label,position,size)
 label.AnchorPoint=Vector2.new(.5,.5)
 label.Position=position+UDim2.new(size.X.Scale*.5,size.X.Offset*.5,size.Y.Scale*.5,size.Y.Offset*.5)
 label.Size=size
end

function Icons.add(parent,name,position,size)
 local label=Theme.make("ImageLabel",{Name=name.."Icon",BackgroundTransparency=1,ScaleType=Enum.ScaleType.Fit,ZIndex=parent.ZIndex+3},parent)
 Icons.place(label,position,size)
 -- These tiny directional marks stay crisp at any HUD scale, including on
 -- clients without image editing. Rotate the parent to point at the balloon.
 if name=="Equip" or name=="Play" then
  local check=name=="Equip"
  label.BackgroundTransparency=0
  label.BackgroundColor3=Theme.Colors.Ink
  Theme.corner(label,64)
  Theme.stroke(label,Theme.Colors.Paper,1,.12)
  local function mark(x,y,width,angle)
   local bar=Theme.make("Frame",{Name="Stroke",AnchorPoint=Vector2.new(.5,.5),
    Position=UDim2.fromScale(x,y),Size=UDim2.fromScale(width,.11),
    BackgroundColor3=check and Theme.Colors.Green or Theme.Colors.Gold,Rotation=angle},label)
   Theme.corner(bar,8)
  end
  if check then
   mark(.35,.57,.30,45)
   mark(.58,.52,.47,-47)
  else
   mark(.52,.39,.39,42)
   mark(.52,.61,.39,-42)
  end
  return label
 end
 -- A blocked EditableImage should leave a readable control. Make this only on
 -- failure, so the normal HUD has no extra labels or per-frame work.
 local function onImage()
  local badge=label:FindFirstChild("Fallback")
  if not label:GetAttribute("DDMissingImage")then
   if badge then badge.Visible=false end
   return
  end
  local key=label:GetAttribute("DDImageName")or name
  if require(script.Parent.StickerFallback).show(label,key)then return end
  if not badge then
   badge=Theme.label(label,"Fallback","",UDim2.fromScale(.04,.04),UDim2.fromScale(.92,.92),14,Theme.Colors.Ink,true)
   badge.TextXAlignment=Enum.TextXAlignment.Center
   badge.TextScaled=true;badge.TextWrapped=true;badge.BackgroundTransparency=0
   Theme.corner(badge,18);Theme.stroke(badge,Theme.Colors.Ink,1.5,.12)
   Theme.make("UITextSizeConstraint",{MinTextSize=7,MaxTextSize=18},badge)
  end
  badge.Text=fallback[key]or key
  badge.BackgroundColor3=key=="BalloonCoin"and Theme.Colors.Gold or key=="Equip"and Theme.Colors.Green or Theme.Colors.Panel
  badge.Visible=true
 end
 label:GetAttributeChangedSignal("DDMissingImage"):Connect(onImage)
 Loader.apply(label,"ImageContent",name=="Coin" and "BalloonCoin" or name)
 return label
end
return Icons
