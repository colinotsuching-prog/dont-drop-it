local results={};local function check(name,value)results[#results+1]={Name=name,Passed=not not value}end
require(game.ServerScriptService.DontDropServer.CosmeticQA).run(check)
local source=game.ServerScriptService.DontDropServer.DataService:Clone();source.Name='GoldSandbox';source.Parent=game.ServerScriptService.DontDropServer
local D=require(source);local packets={};D.Remote={FireClient=function(_,p,kind,packet)packets[p.UserId]=packet end}
local function player(id)return {UserId=id,Parent=true,SetAttribute=function()end}end
local owner=player(2552259454);local regular=player(70000001);D.load(owner);D.load(regular)
local a,b=D.Profiles[owner].Data,D.Profiles[regular].Data;a.Coins=0;b.Coins=0
check('Verified owner receives unlimited packet',packets[owner.UserId].UnlimitedGold==true)
check('Ordinary tester receives finite packet',packets[regular.UserId].UnlimitedGold==false)
check('Owner buys at zero gold',D.purchase(owner,'Golden').Status=='Purchased'and a.Coins==0)
check('Owner equips owned purchase',D.equipSkin(owner,'Golden'))
local roll=D.roll(owner);check('Owner rolls at zero gold',roll and a.Owned[roll.Id]and a.Coins==0)
b.UnlimitedGold=true;D.setting(regular,'UnlimitedGold',true)
check('Profile spoof cannot grant owner privilege',D.purchase(regular,'Golden').Status=='Insufficient'and not b.Cosmetics.Golden)
check('Regular zero-gold roll rejected',D.roll(regular)==nil)
local clean=D.sanitize({UnlimitedGold=true,Coins=math.huge});check('Non-finite gold and privilege never restored',clean.UnlimitedGold==nil and clean.Coins<math.huge)
check('Owner profile remains JSON serializable',pcall(function()game:GetService('HttpService'):JSONEncode(a)end))
local rules=require(game.ReplicatedStorage.DontDrop.Rules);local expected={Common=7000,Rare=2200,Epic=600,Legendary=170,Mythic=30};local counts={}
for i=0,9999 do local r=rules.rarity((i+.5)/100);counts[r]=(counts[r]or 0)+1 end
for k,v in expected do check(k..' exact rarity distribution',counts[k]==v)end
source:Destroy();workspace:SetAttribute('DontDropEconomyQA',game:GetService('HttpService'):JSONEncode({Checks=results,Distribution=counts}))
