local Lighting=game:GetService("Lighting")
local presets=require(game.ReplicatedStorage.DontDrop.ArenaLighting)
local MatchLighting={}
local current
local function correction(effect)
 if current and effect.Name=="DontDropBloom" and effect:IsA("BloomEffect") then
  effect.Intensity=current==presets.Lobby and .115 or .009
  effect.Threshold=current==presets.Lobby and 1.07 or 1.5
 end
 if current and effect.Name=="DontDropColor" and effect:IsA("ColorCorrectionEffect") then
  effect.Saturation=current.Saturation or -.016
 end
end
Lighting.ChildAdded:Connect(correction)
function MatchLighting.apply(state)
 local inArena=state.Phase=="Preparation" or state.Phase=="Playing"
 local mood=(inArena and presets[state.Map]) or presets.Lobby
 if current==mood then return end
 current=mood
 Lighting.ClockTime=mood.ClockTime or presets.Lobby.ClockTime
 Lighting.OutdoorAmbient=mood.Outdoor or Color3.fromRGB(139,149,161)
 Lighting.Ambient=mood.Ambient
 Lighting.Brightness=mood.Brightness or 2.15
 Lighting.ExposureCompensation=mood.Exposure or -.05
 Lighting.EnvironmentSpecularScale=mood==presets.Lobby and .46 or .17
 Lighting.EnvironmentDiffuseScale=mood==presets.Lobby and .38 or .31
 local bloom=Lighting:FindFirstChild("DontDropBloom")
 if bloom then correction(bloom)end
 local effect=Lighting:FindFirstChild("DontDropColor")
 if effect then correction(effect) end
end
return MatchLighting
