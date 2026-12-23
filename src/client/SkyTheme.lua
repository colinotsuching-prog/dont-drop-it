-- Native controls keep text, strokes and artwork independent at every UI scale.
local Theme=require(script.Parent.UITheme)
local make=Theme.make
local hex=Color3.fromHex
local Sky={
 Ink=hex("191452"),Muted=hex("4C4986"),Purple=hex("6746E8"),White=hex("FFFFFF"),
 Edge=hex("AAAFE7"),Paper=hex("F4F5FF"),
 Rarities={Common="8188C2",Uncommon="3AB66A",Rare="4088F0",Epic="9454EE",Legendary="ECA025",Mythic="F35BB1"},
}
local function layer(parent,name,z,pos,size,color)
 return make("Frame",{Name=name,ZIndex=z,Position=pos,Size=size,BackgroundColor3=color},parent)
end

function Sky.gradient(obj,top,bottom,angle)
 local g=obj:FindFirstChildOfClass("UIGradient") or make("UIGradient",{},obj)
 g.Color=ColorSequence.new(top,bottom)
 g.Rotation=angle or 90
 return g
end

local cloud=require(game.ReplicatedStorage.DontDrop.CloudArt).cloud
local function lowClouds(parent)
 cloud(parent,.55,.846,.32,.135,hex("D6DCFF"),0)
 cloud(parent,.74,.81,.249,.17,hex("D6DCFF"),0)
 cloud(parent,.825,.891,.162,.095,hex("E9EDFF"),1)
 cloud(parent,.31,.924,.34,.054,hex("D6DCFF"),0)
end

function Sky.backdrop(frame)
 if frame:FindFirstChild("SkyBackdrop") then return end
 frame.BackgroundTransparency=1
 local sky=layer(frame,"SkyBackdrop",-8,UDim2.fromOffset(-120,-120),UDim2.new(1,240,1,240),Sky.White)
 local g=Sky.gradient(sky,hex("2F5CAB"),hex("E9D9FF"))
 g.Color=ColorSequence.new({
  ColorSequenceKeypoint.new(0,hex("2752A4")),ColorSequenceKeypoint.new(.42,hex("779CEB")),
  ColorSequenceKeypoint.new(.8,hex("CCCEFF")),ColorSequenceKeypoint.new(1,hex("F2DAFF")),
 })
 cloud(frame,.008,.003,.16,.095,hex("BAC8FF"),-4)
 cloud(frame,.66,.002,.15,.077,hex("CBD6FF"),-4)
 cloud(frame,.80,.095,.19,.12,hex("ABBDF7"),-4)
 cloud(frame,.009,.48,.21,.17,hex("CED8FF"),-4)
 cloud(frame,.741,.74,.25,.17,hex("D7DEFF"),-4)
end

function Sky.panel(frame)
 if frame:GetAttribute("SkyPanel") then return end
 frame:SetAttribute("SkyPanel",true)
 frame.BackgroundColor3=Sky.White;frame.BackgroundTransparency=0
 Sky.gradient(frame,hex("E1E6FF"),hex("F9F9FF"),78).Color=ColorSequence.new({
  ColorSequenceKeypoint.new(0,hex("D8E0FF")),ColorSequenceKeypoint.new(.5,hex("F8F9FF")),
  ColorSequenceKeypoint.new(1,hex("E1E6FF")),
 })
 Theme.corner(frame,28)
 Theme.stroke(frame,Sky.White,3,.05)
 local shadow=frame.Parent:FindFirstChild(frame.Name.."Shadow") or Theme.shadow(frame,5)
 shadow.BackgroundColor3=hex("4748B6");shadow.BackgroundTransparency=.54
 lowClouds(frame)
end

-- A transparent centre leaves native TextButton letters untinted. The gradient
-- is confined to the top rim and lower lip, even on selected/disabled controls.
local styles={
 purple={"634BED","5039CB","BA84FF","488FFF"},
 plain={"EEF0FF","A6ACE5","FFFFFF","D8DEFE"},
 close={"FAFAFF","929ADA","FFFFFF","CCD2F9"},
 green={"2AB75A","118345","A9EE66","64DF79"},
 gold={"FFC551","D48524","FFF29B","EB8C35"},
}
function Sky.pill(obj,style)
 style=style or "plain"
 local swatch=assert(styles[style],"Unknown sky button style")
 obj:SetAttribute("SkyStyle",style)
 obj.BackgroundTransparency=0
 obj.BackgroundColor3=hex(swatch[1])
 Theme.corner(obj,999)
 Theme.stroke(obj,hex(swatch[2]),style=="plain" and 1.5 or 2,0)
 local gloss=obj:FindFirstChild("Gloss")
 if not gloss then
  gloss=layer(obj,"Gloss",0,UDim2.new(),UDim2.fromScale(1,1),Sky.White)
  Theme.corner(gloss,999)
 end
 local g=Sky.gradient(gloss,hex(swatch[3]),hex(swatch[4]))
 g.Transparency=NumberSequence.new({
  NumberSequenceKeypoint.new(0,0),NumberSequenceKeypoint.new(.32,.96),
  NumberSequenceKeypoint.new(.64,1),NumberSequenceKeypoint.new(1,.08),
 })
 if obj:IsA("TextButton") then
  local rim=obj:FindFirstChild("LetterOutline")
  if rim then
   rim.Enabled=style=="green" or style=="gold"
   rim.Color=style=="green" and hex("14643A") or hex("85551F")
   rim.Thickness=.075
  end
  obj.TextColor3=style=="plain" and Sky.Ink or style=="close" and hex("605EBC") or Sky.White
 end
 return obj
end

function Sky.star(parent,x,y,size)
 local mark=layer(parent,"Spark",3,UDim2.fromScale(x,y),UDim2.fromScale(size,size),Sky.White)
 mark.AnchorPoint=Vector2.new(.5,.5)
 mark.BackgroundTransparency=1
 make("UIAspectRatioConstraint",{AspectRatio=1},mark)
 for _,dims in {{.40,.40,45},{.16,.83,0},{.74,.15,0}} do
  local blade=layer(mark,"Ray",1,UDim2.fromScale(.5,.5),UDim2.fromScale(dims[1],dims[2]),hex("FFE587"))
  blade.AnchorPoint=Vector2.new(.5,.5);blade.Rotation=dims[3];Theme.corner(blade,3)
 end
 return mark
end

function Sky.preview(parent,mini)
 parent.BackgroundColor3=Sky.White
 Sky.gradient(parent,hex(mini and "84B9FF" or "4389EC"),hex("C3E8FF"))
 cloud(parent,.003,.59,.30,.19,hex("E2F2FF"),1)
 cloud(parent,.70,.74,.29,.17,hex("DAEDFF"),1)
 if not mini then
  cloud(parent,.83,.26,.16,.1,hex("ABD7FF"),1)
  Sky.star(parent,.88,.095,.15);Sky.star(parent,.93,.14,.095)
  Sky.star(parent,.084,.10,.068)
 end
 Sky.star(parent,.14,.14,.15)
end

return Sky
