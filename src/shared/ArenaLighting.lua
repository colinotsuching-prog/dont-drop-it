-- Physical fixtures are built into the arena. The per-viewer environment is
-- applied on the client so a different match cannot change the lobby's light.
return {
 -- The indoor club.
 Lobby={Ambient=Color3.fromRGB(111,124,150),Outdoor=Color3.fromRGB(159,177,200),
  ClockTime=14.05,Brightness=1.96,Exposure=-.055,Saturation=-.041,Specular=.46,Diffuse=.38,Bloom=.115,BloomThreshold=1.07},
 -- The outdoor court, used once the server sets CourtLobby.
 -- Late sun over the court: one strong warm key from the low west side,
 -- cool shade opposite it. ClockTime and Latitude aim the sun along
 -- direction_to_sun in docs/rebuild/old/district_sample.json.
 Court={Ambient=Color3.fromRGB(58,62,88),Outdoor=Color3.fromRGB(96,106,146),
  ClockTime=15.95,Latitude=46,Brightness=2.45,Exposure=-.06,Saturation=-.1,Contrast=.12,
  Tint=Color3.fromRGB(255,247,236),SunTint=Color3.fromRGB(255,190,120),Softness=.12,
  Specular=.75,Diffuse=.42,Bloom=.2,BloomThreshold=1.3,BloomSize=22,Rays=.075,
  Air={Density=.36,Offset=.05,Haze=1.9,Glare=.42,Color=Color3.fromRGB(226,200,190),Decay=Color3.fromRGB(150,112,128)}},
 -- Morning light enters the glazed east wall. The blinds soften the direct sun.
 Classroom={Fixture=Color3.fromRGB(253,252,249),Ambient=Color3.fromRGB(158,150,138),
  Outdoor=Color3.fromRGB(157,153,145),ClockTime=9.55,Exposure=-.13,Saturation=-.095},
 ["Living Room"]={Fixture=Color3.fromRGB(255,248,229),Ambient=Color3.fromRGB(146,136,146),Exposure=-.18,Energy=.4},
 Supermarket={Fixture=Color3.fromRGB(255,236,218),Ambient=Color3.fromRGB(150,145,153),Exposure=-.17,Energy=.63},
 Gym={Fixture=Color3.fromRGB(255,240,222),Ambient=Color3.fromRGB(169,157,163),Exposure=-.04,Energy=.94},
}
