-- IDs are permanent save keys. Names and presentation tiers can change.
local rows={
 {"Classic","Classic Balloon","Common",0,"EE4156","Air","Smooth","Ruby vinyl with a rolled collar and hand-tied knot."},
 {"Bubblegum","Pastel Balloon","Common",250,"F992B8","Air","Pastel","Twists of apricot, rose and powder blue."},
 {"PolkaDot","Polka Dot Balloon","Common",250,"ED7899","Air","PolkaDot","Candy dots pressed into a berry shell."},
 {"Basketball","Basketball Balloon","Uncommon",450,"E57232","Lightning","Basketball","Raised seams and soft orange leather."},
 {"Smiley","Smiley Balloon","Uncommon",650,"FFCA3B","Golden","Smiley","A cheeky grin on both sides."},
 {"Watermelon","Watermelon Balloon","Uncommon",650,"78C76C","Shadow","Watermelon","Mint-green rind with a pink seeded cap."},
 {"Chrome","Chrome Balloon","Rare",650,"9BB4D5","Air","Metal","Mirror bands catch the light as it turns."},
 {"Cloud","Cloud Balloon","Rare",650,"69B9EE","Air","Cloud","Puffy white clouds and tiny raindrops."},
 {"Crystal","Crystal Balloon","Rare",800,"9088E9","Rainbow","Crystal","Hand-cut facets in amethyst and aqua."},
 {"Racing","Checkered Racing Balloon","Rare",800,"CE3048","Air","Racing","A racing stripe with a checkered finish."},
 {"Galaxy","Galaxy Balloon","Epic",1200,"623AA9","Galaxy","Stars","Two little moons orbit a star-painted sky."},
 {"Lava","Molten Balloon","Epic",1800,"623645","Fire","Lava","Amber magma pulses beneath a basalt crust."},
 {"Frozen","Frozen Balloon","Epic",1300,"82E9FA","Frost","Frozen","Icicles tipped with glimmering snow crystals."},
 {"Cyber","Cyber Balloon","Epic",1400,"444B79","Lightning","Cyber","Circuit traces pulse across a graphite shell."},
 {"BlackHole","Black Hole Balloon","Legendary",2000,"553685","Void","BlackHole","A violet accretion disk turns around a dark core."},
 {"Celestial","Celestial Balloon","Legendary",2000,"485FA9","Butterfly","Celestial","An orbiting halo over a gold crescent moon."},
 {"Golden","Golden Crown Balloon","Legendary",1800,"FBB239","Golden","Crown","A polished crown set with eight rubies."},
 {"Dragon","Dragon Balloon","Legendary",2200,"2D8379","Crimson","Dragon","Jade scales, ivory horns and amber eyes."},
 {"RealityGlitch","Reality Glitch Balloon","Mythic",2800,"7659DE","Rainbow","RealityGlitch","Shifting scan lines drift across torn pixels."},
 {"Eclipse","Eclipse Balloon","Mythic",3000,"E5793F","Fire","Eclipse","A warm, flickering corona around a dark sun."},
 {"LivingStorm","Living Storm Balloon","Mythic",3200,"7363A4","Lightning","LivingStorm","Rolling thunderheads and branching lightning."},
 -- Retired styles still belong to everyone who earned them.
 {"OceanBlue","Ocean Blue","Common",250,"71C9EB","Frost","Smooth","Cool blue, clear skies, smooth sailing."},
 {"LemonPop","Lemon Pop","Common",250,"F9D775","Lightning","Smooth","A bright citrus finish with a little spark."},
 {"Mint","Mint","Common",250,"93DEBB","Air","Smooth","Fresh mint with a pearl-soft shine."},
 {"Iridescent","Iridescent","Mythic",2600,"A4DAE6","Rainbow","Pearl","Pearlescent color that gently shifts in the light."},
 {"Orchid","Orchid","Rare",400,"AD91FF","Galaxy","Smooth","The original violet classic."},
 {"CandyStripe","Candy Stripe","Rare",500,"FF86B7","Air","CandyStripe","Cream candy ribbons on a pink balloon."},
 {"StarParty","Star Party","Rare",650,"AD91FF","Golden","StarParty","The original constellation party pattern."},
}
-- Only the save migration reads these retired grants. New purchases use the
-- two independent item catalogs, each with its own prices and ownership.
local legacyExtras={Bubblegum="Sakura",Mint="Butterfly",Galaxy="Void",Lava="Crimson"}
local Catalog={
 List={},ById={},ScoreById={},LegacyTrailsBySkin={},
 DefaultScore="Riptide",
 Scores={
  {Id="SolarVerdict",Price=650,Name="Solar Verdict",Color=Color3.fromHex("FFAD40"),Description="A solar spear splits a phoenix’s wings in a shower of fire."},
  {Id="GlacierChoir",Price=800,Name="Glacier Choir",Color=Color3.fromHex("70D7FF"),Description="A fan of ice crystals bursts through the floor."},
  {Id="Riptide",Price=0,Name="Riptide",Color=Color3.fromHex("24D8D1"),Description="A turquoise sea serpent rises from a spiral of foam."},
  {Id="Eventide",Price=650,Name="Black Hole",Color=Color3.fromHex("EB4BFF"),Description="Magenta ribbons spiral into a black hole and collapse in a violet flash."},
  {Id="Stormforge",Price=250,Name="Stormforge",Color=Color3.fromHex("AB58FF"),Description="A giant hammer brings a storm of lightning down on the court."},
 },
 FromTrail={
  Air="Riptide",Frost="GlacierChoir",Rainbow="GlacierChoir",Fire="SolarVerdict",
  Golden="SolarVerdict",Crimson="SolarVerdict",Void="Eventide",Shadow="Eventide",
  Galaxy="Eventide",Lightning="Stormforge",Sakura="Stormforge",Butterfly="Stormforge",
 },
 Aliases={Azure="OceanBlue",Sunshine="LemonPop",Pastel="Bubblegum",Molten="Lava",GoldenCrown="Golden",CheckeredRacing="Racing"},
 Trails={"Air","Lightning","Fire","Galaxy","Rainbow","Frost","Shadow","Golden","Void","Crimson","Sakura","Butterfly"},
 Rarities={"Common","Uncommon","Rare","Epic","Legendary","Mythic"},
}
for i,item in ipairs(Catalog.Scores) do
 item.Order=i
 item.Rarity="Score Effect"
 Catalog.ScoreById[item.Id]=item
end
function Catalog.score(id)
 return Catalog.ScoreById[id] or Catalog.ScoreById[Catalog.DefaultScore]
end
for i,r in ipairs(rows)do
 local d={Id=r[1],Name=r[2],Rarity=r[3],Price=r[4],Color=Color3.fromHex(r[5]),Pattern=r[7],Description=r[8],Order=i,Legacy=i>21}
 Catalog.List[i]=d;Catalog.ById[d.Id]=d
 Catalog.LegacyTrailsBySkin[d.Id]={r[6],legacyExtras[d.Id]}
end
function Catalog.resolve(id)if type(id)~="string"then return end;return Catalog.ById[Catalog.Aliases[id]or id]end
return Catalog
