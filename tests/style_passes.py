"""Exercise real access and menu functions without sending a purchase prompt."""
from pathlib import Path
import tempfile
import subprocess

root = Path(__file__).resolve().parents[1]
access = (root / "src/server/StyleAccess.lua").read_text()
menu = (root / "src/client/StylesMenu.lua").read_text()
config = (root / "src/shared/StyleConfig.lua").read_text().split("-- Thousandths")[0]
test = '''
local Config=Styles
assert(Config.SlotCount==4 and Config.SlotPrice==99 and Config.FreeSlotLevel==15)
local expected={[2]=2128815248,[3]=2129365263,[4]=2132627112}
local seen={}
for i=2,4 do
 local id=Config.Passes[i]
 assert(id==expected[i] and not seen[id],"Wrong Roblox listing for slot "..i)
 seen[id]=true
end
local owned,prices,done={},{}
local queries,prompts=0,{}
local Market={PromptGamePassPurchaseFinished={Connect=function(_,cb)done=cb end}}
local Players={}
local player={Parent=Players,UserId=83,attrs={}}
function player:IsA(name)return name=="Player" end
function player:GetAttribute(k)return self.attrs[k] end
function player:SetAttribute(k,v)self.attrs[k]=v end
local function typeof(v)return v==player and "Instance" or type(v) end
local game={GameId=Config.UniverseId}
local delayed=nil
function Market:UserOwnsGamePassAsync(user,id)
 assert(user==player.UserId)
 queries+=1
 if delayed then return delayed(id) end
 return owned[id]==true
end
function Market:GetProductInfoAsync(id,info)
 assert(info=="GamePass")
 if prices[id]=="error" then error("offline") end
 return {IsForSale=prices[id]~=false,PriceInRobux=prices[id]}
end
function Market:PromptGamePassPurchase(who,id) assert(who==player);table.insert(prompts,id) end
local task={wait=function()end,delay=function()end}
local Owners={isOwner=function(p)return p.UserId==2552259454 end}
local Enum={InfoType={GamePass="GamePass"}}
local Progression={level=function(xp)return xp end}
local Menu={}
Menu.__index=Menu
local Access=(function()
'''
test += access[access.index("local Access={}"):]+ "\nend)()\n"
test += menu[menu.index("local function available"):menu.index("function Menu:choose")]
test += menu[menu.index("local function quote"):menu.index("function Menu:spin(")]
test += '''
local passed=0
local function check(ok,msg)assert(ok,msg);passed+=1 end
local m=setmetatable({Prices={},Profile={XP=1},notice=function()end,update=function()end},Menu)
local p2,p3,p4=Config.Passes[2],Config.Passes[3],Config.Passes[4]
prices[p2],prices[p3],prices[p4]=99,99,99
m.Slot=2
m.Prices[2]=99
m:act()
check(#prompts==0,"pending ownership")
check(Access.load(player),"load guest")
check(queries==3,"one check per pass")
done(player,2130032263,true)
check(queries==3 and not Access.allowed(player,2,1),"Old Style Slot 1 pass is ignored")
for i=2,4 do
 check(not Access.verify(player,i,14),"unpaid "..i)
 check(not Access.allowed(player,i,14),"locked "..i)
 m.Slot=i
 m.Prices[i]=quote(i)
 m:act()
 check(prompts[#prompts]==Config.Passes[i],"correct pass "..i)
 done(player,Config.Passes[i],false)
 check(not Access.allowed(player,i,14),"cancelled "..i)
end
check(Access.verify(player,2,15) and not Access.verify(player,3,15),"free at 15")
check(Access.verify(player,1,1) and not Access.verify(player,5,15),"slot boundaries")
check(available({XP=15},2) and not available({XP=14},2),"client level gate")
local count=#prompts
prices[p4]=false;m:act()
check(#prompts==count and m.Prices[4]==false,"off sale")
prices[p4]="error";m:act()
check(#prompts==count,"lookup failed")
prices[p4]=105;m:act()
check(#prompts==count,"above agreed price")
prices[p4]=69;m:act()
check(#prompts==count and m.Prices[4]==69,"reconfirm updated price")
m:act()
check(#prompts==count+1 and prompts[#prompts]==p4,"accept current discount")
local polls=0
delayed=function(id)
 assert(id==p3)
 polls+=1
 if polls==1 then error("timeout") end
 return polls>=3
end
done(player,p3,true)
check(polls==3 and Access.allowed(player,3,1) and available(m.Profile,3),"delayed purchase")
check(not Access.allowed(player,4,1) and not Access.allowed(player,2,1),"other slots stay locked")
delayed=nil
owned[p3]=true
player.attrs={}
check(Access.load(player) and Access.verify(player,3,1),"rejoin")
owned[p3]=false
check(not Access.verify(player,3,1) and not available(m.Profile,3),"revoked")
owned[p2]=true
done(player,9999999,true)
check(not Access.allowed(player,2,1),"unrelated purchase")
done(player,p2,true)
check(Access.verify(player,2,1),"permanent early access")
game.GameId=0
check(not Access.verify(player,2,1) and not quote(2),"wrong universe")
check(Access.verify(player,2,15),"free level access survives offline")
print(passed.." pass checks successful, all purchases simulated")
'''
with tempfile.NamedTemporaryFile(suffix=".luau", mode="w") as script:
    script.write(config+test)
    script.flush()
    subprocess.run([str(root.parent / "tools/bin/luau"), script.name], check=True)
