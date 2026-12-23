-- Rating six is always the unmodified game. Names are also stable save IDs.
local Styles={
 Default="Kairo",SpinCost=100,MilestoneCoins=100,VoltTime=1.5,VoltSlow=.8,VoltCooldown=1.8,
 SlotCount=4,FreeSlotLevel=15,SlotPrice=99,
 UniverseId=10782406070,Passes={[2]=2128815248,[3]=2129365263,[4]=2132627112},
 PhantomHits=6,PhantomDuration=4,
 List={},ById={},Quests={},QuestById={},
}
-- Thousandths of a percent, per tier. Adding a character divides that
-- tier's share without changing anyone else's chances.
Styles.Tiers={
 {Name="Common",Weight=62495},{Name="Rare",Weight=35000},
 {Name="Epic",Weight=2000},{Name="Legendary",Weight=495},{Name="Mythic",Weight=10},
}
local pool={}
local total=0
for _,tier in ipairs(Styles.Tiers) do
 total+=tier.Weight
 tier.Members={}
 pool[tier.Name]=tier.Members
end
assert(total==100000)
function Styles.draw(rng)
 local ticket=rng:NextNumber()*total
 for i,tier in ipairs(Styles.Tiers) do
  if ticket<tier.Weight or i==#Styles.Tiers then
   return tier.Members[math.floor(rng:NextNumber()*#tier.Members)%#tier.Members+1]
  end
  ticket-=tier.Weight
 end
end
local function style(id,rarity,color,reach,speed,power,charge,special)
 if rarity~="Mythic" then assert(reach+speed+power+charge==24 and math.max(reach,speed,power,charge)<10,id) end
 local d={Id=id,Name=id,Rarity=rarity,Color=Color3.fromHex(color),
  Reach=reach,Speed=speed,Power=power,Charge=charge,Special=special}
 table.insert(pool[rarity],id)
 if id=="Volt" then d.Dash=10 end
 table.insert(Styles.List,d)
 Styles.ById[id]=d
end
style("Kairo","Common","F2F5FF",6,6,6,6)
style("Flint","Common","FF883A",7,4,8,5)
style("Zen","Common","AEF586",7,7,3,7)
style("Aero","Rare","37F2CF",4,8,5,7)
style("Echo","Rare","BB77FF",8,4,4,8)
style("Mako","Rare","4DAFFF",8,8,4,4)
style("Dash","Epic","FFFFFF",4,9,4,7)
style("Rook","Epic","FF3758",5,5,9,5)
style("Atlas","Legendary","1EE890",9,4,6,5)
style("Nova","Legendary","FFBD35",4,5,8,7)
style("Volt","Mythic","22F7FF",5,6,3,9,"Thunder Dash")
style("Phantom","Mythic","74FF4A",4,8,6,5,"Phantom State")
Styles.Awakened={Reach=4,Speed=10,Power=11,Charge=5}
local steps={Reach=.04,Speed=.03,Power=.04,Charge=.05}
function Styles.multiplier(id,stat,awake)
 local d=if id=="Phantom" and awake then Styles.Awakened else Styles.ById[id] or Styles.ById.Kairo
 return 1+(d[stat]-6)*steps[stat]
end
function Styles.milestone(level,claimed)
 local earned=level-level%5
 local due=math.max(0,earned-(claimed or 0))/5
 return earned,due*Styles.MilestoneCoins
end
local function quest(id,name,goal,coins,description)
 local q={Id=id,Name=name,Goal=goal,Coins=math.min(coins,100),Description=description}
 table.insert(Styles.Quests,q)
 Styles.QuestById[id]=q
end
quest("Wins","Unstoppable",10,50,"Win 10 matches")
quest("Saves","Clutch Master",25,75,"Return 25 falling balloons within 2 studs of the floor")
quest("Charged","Powerhouse",50,50,"Land 50 fully charged hits")
quest("Rally","Never Drop It",20,75,"Hit the balloon 20 times in one rally")
quest("Comebacks","Comeback King",5,75,"Win 5 matches after trailing by a round")
quest("Assists","Team Player",50,75,"Set up 50 teammate scores in the same rally")
quest("Matches","Veteran",100,100,"Finish 100 matches")
return Styles
