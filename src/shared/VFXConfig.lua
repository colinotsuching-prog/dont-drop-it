local hex=Color3.fromHex
return {
 -- Brand colours for everyday effects. Ink rims keep a shape readable in full sun.
 Palette={Red=hex("FF3B4E"),Sun=hex("FFC531"),Teal=hex("12B5A6"),Sky=hex("5DB4FF"),Go=hex("4FE08A"),
  Grape=hex("8A5CFF"),Ink=hex("17233F"),Paper=hex("FFFFFF"),Dust=hex("D3BE9B"),String=hex("FFF8EC")},
 -- Charge and hit share these steps, so the ring shows which hit is coming.
 Power={Medium=.3,Strong=.85},
 CourtTrail={Width=1.15,Life=.24,MaxLength=9,Color=hex("FF3B4E")},
 -- Shapes are pooled two-tone rings and spikes. Scraps are pooled latex pieces.
 Quality={Low={Shapes=7,Scraps=4,Particles=.3,Anchors=28,Meshes=5,Afterimages=0,Lights=0,Distance=75},Medium={Shapes=12,Scraps=12,Particles=.6,Anchors=52,Meshes=10,Afterimages=2,Lights=1,Distance=115},High={Shapes=18,Scraps=24,Particles=1,Anchors=80,Meshes=18,Afterimages=3,Lights=2,Distance=160}},
 Hit={Normal={Duration=.3,Count=5,Scale=.8},Medium={Duration=.4,Count=9,Scale=1.1},Maximum={Duration=.55,Count=14,Scale=1.35}},
 Trails={
  Air={Name="Celestial Orbit",Texture="Wind",Particle="TrailAir",Fallback="Star",Color=Color3.fromHex("B6E3FF"),Width=.25,Life=.25,Rate=.21,Size=.68,Note="Crescents turn through a wake of stardust."},
  Lightning={Name="Electric Storm",Texture="Lightning",Particle="TrailLightning",Fallback="Spark",Color=Color3.fromHex("70C5FF"),Width=.3,Life=.16,Rate=.11,Size=1.35,Note="Forked blue arcs dance along the flight path."},
  Fire={Name="Solar Flare",Texture="Streak",Particle="TrailFire",Fallback="FireFlipbook",Color=Color3.fromHex("FF995A"),Width=.48,Life=.3,Rate=.115,Size=.86,Note="Solar sparks rise from a twisting flame."},
  Galaxy={Name="Galaxy Trail",Texture="Wisp",Particle="TrailGalaxy",Fallback="Star",Color=Color3.fromHex("B191FF"),Width=.59,Life=.39,Rate=.145,Size=1.37,Note="Violet nebulae scatter tiny stars behind the balloon."},
  Rainbow={Name="Rainbow Prism",Texture="Wind",Particle="TrailRainbow",Fallback="Star",Color=Color3.fromHex("FFA8DB"),Width=.48,Life=.3,Rate=.21,Size=.75,Note="A crystal fan splits the wake into ribbons of color."},
  Frost={Name="Frostbite",Texture="Wind",Particle="TrailFrost",Fallback="Frost",Color=Color3.fromHex("ACF6FF"),Width=.35,Life=.26,Rate=.15,Size=.64,Note="Snow crystals settle out of a cool, pale mist."},
  Shadow={Name="Shadow Mist",Texture="Wisp",Particle="TrailShadow",Fallback="SmokeFlipbook",Color=Color3.fromHex("9684BD"),Width=.47,Life=.35,Rate=.13,Size=1.38,Note="Dark silk curls into wisps of violet smoke."},
  Golden={Name="Golden Sparks",Texture="Streak",Particle="TrailGolden",Fallback="Star",Color=Color3.fromHex("FFE18A"),Width=.33,Life=.28,Rate=.115,Size=.79,Note="Tiny golden flares leave a glittering fan."},
  Void={Name="Cosmic Void",Texture="Wisp",Particle="TrailVoid",Fallback="VortexFlipbook",Color=Color3.fromHex("AA7CF7"),Width=.39,Life=.35,Rate=.2,Size=1.14,Note="Dark cores pull loose sparks into their orbit."},
  Crimson={Name="Crimson Energy",Texture="Streak",Particle="TrailCrimson",Fallback="Spark",Color=Color3.fromHex("FF3D62"),Width=.38,Life=.26,Rate=.13,Size=.92,Note="Twin scarlet strands twist into a braid."},
  Sakura={Name="Sakura Petals",Texture="Wind",Particle="TrailSakura",Fallback="Confetti",Color=Color3.fromHex("FF9BC6"),Width=.24,Life=.24,Rate=.12,Size=.48,Note="Cherry petals tumble down in a soft crosswind."},
  Butterfly={Name="Butterfly Aura",Texture="Wind",Particle="TrailButterfly",Fallback="Star",Color=Color3.fromHex("8CF6D2"),Width=.27,Life=.22,Rate=.18,Size=.79,Note="Iridescent wings flutter up on either side."},
 }
}
