local Lighting=game:GetService("Lighting")
local shared=game.ReplicatedStorage.DontDrop
local presets=require(shared.ArenaLighting)
local kitPresets=require(shared.KitLighting)
local MatchLighting={}
local current,latest
-- Every field an arena can leave out. These are the indoor values.
local room={ClockTime=14.05,Latitude=23,Outdoor=Color3.fromRGB(139,149,161),Brightness=2.15,Exposure=-.05,
 Saturation=-.016,Contrast=.018,Tint=Color3.new(1,1,1),SunTint=Color3.new(),Softness=.76,Specular=.17,Diffuse=.31,
 Bloom=.009,BloomThreshold=1.5,BloomSize=18,Rays=.003,
 Air={Density=.11,Offset=.1,Haze=.12,Glare=.08,Color=Color3.fromRGB(220,239,255),Decay=Color3.fromRGB(165,182,208)}}
local function value(key)
 local own=current[key]
 if own==nil then return room[key] end
 return own
end
local function effect(object)
 if not current then return end
 if object.Name=="DontDropBloom" and object:IsA("BloomEffect")then
  object.Intensity=value("Bloom");object.Threshold=value("BloomThreshold");object.Size=value("BloomSize")
 elseif object.Name=="DontDropColor" and object:IsA("ColorCorrectionEffect")then
  object.Saturation=value("Saturation");object.Contrast=value("Contrast");object.TintColor=value("Tint")
 elseif object.Name=="DontDropRays" and object:IsA("SunRaysEffect")then
  object.Intensity=value("Rays")
 elseif object.Name=="DontDropAir" and object:IsA("Atmosphere")then
  for key,v in value("Air")do object[key]=v end
 end
end
Lighting.ChildAdded:Connect(effect)
-- The server marks each room it built from the Blender kit. Only those rooms
-- use the kit preset; the old art keeps the light it was tuned for.
local function arena(name)
 local id=(name or ""):gsub(" ","")
 return shared:GetAttribute("KitRoom_"..id) and kitPresets[id] or presets[name]
end
function MatchLighting.apply(state)
 latest=state
 local inArena=state.Phase=="Preparation" or state.Phase=="Playing"
 local mood=(inArena and arena(state.Map)) or shared:GetAttribute("CourtLobby") and presets.Court or presets.Lobby
 if current==mood then return end
 current=mood
 Lighting.ClockTime=value("ClockTime")
 Lighting.GeographicLatitude=value("Latitude")
 Lighting.OutdoorAmbient=value("Outdoor")
 Lighting.Ambient=mood.Ambient
 Lighting.Brightness=value("Brightness")
 Lighting.ExposureCompensation=value("Exposure")
 Lighting.ColorShift_Top=value("SunTint")
 Lighting.ShadowSoftness=value("Softness")
 Lighting.EnvironmentSpecularScale=value("Specular")
 Lighting.EnvironmentDiffuseScale=value("Diffuse")
 for _,object in Lighting:GetChildren()do effect(object)end
end
shared.AttributeChanged:Connect(function(name)
 if latest and (name=="CourtLobby"or name:sub(1,8)=="KitRoom_")then MatchLighting.apply(latest)end
end)
return MatchLighting
