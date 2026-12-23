-- Physical fixtures are built into the arena. The per-viewer environment is
-- applied on the client so a different match cannot change the lobby's light.
return {
 Lobby={Ambient=Color3.fromRGB(111,124,150),Outdoor=Color3.fromRGB(159,177,200),
  ClockTime=14.05,Brightness=1.96,Exposure=-.055,Saturation=-.041},
 -- Morning light enters the glazed east wall. The blinds soften the direct sun.
 Classroom={Fixture=Color3.fromRGB(253,252,249),Ambient=Color3.fromRGB(158,150,138),
  Outdoor=Color3.fromRGB(157,153,145),ClockTime=9.55,Exposure=-.13,Saturation=-.095},
 ["Living Room"]={Fixture=Color3.fromRGB(255,248,229),Ambient=Color3.fromRGB(146,136,146),Exposure=-.18,Energy=.4},
 Supermarket={Fixture=Color3.fromRGB(255,236,218),Ambient=Color3.fromRGB(150,145,153),Exposure=-.17,Energy=.63},
 Gym={Fixture=Color3.fromRGB(255,240,222),Ambient=Color3.fromRGB(169,157,163),Exposure=-.04,Energy=.94},
}
