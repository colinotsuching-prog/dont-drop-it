-- Free, account-bound rewards only. No purchases, conversions or trading.
local shared=game.ReplicatedStorage.DontDrop
local progression=require(shared.Progression)
local owners=require(script.Parent.OwnerPrivileges)
local spins={}
local random=Random.new()
local fields={
 normal={style="NormalStyleSpins",ability="NormalAbilitySpins"},
 lucky={style="LuckyStyleSpins",ability="LuckyAbilitySpins"},
}
-- Use a new uppercase code for each promotion. Never reuse a redeemed name.
local codes={
 DONTDROPITRELEASE={Currency="Both",Amount=15},
 -- ["EXAMPLESTYLE"]={Currency="Style",Amount=2},
 -- ["EXAMPLEABILITY"]={Currency="Ability",Amount=3},
}

local function pool(list)
 local groups={}
 local total=0
 for _,tier in progression.LuckyTiers do
  assert(tier.Name~="Common" and tier.Weight>0)
  groups[tier.Name]={}
  total+=tier.Weight
 end
 for _,item in list do
  local tier=groups[item.Rarity]
  if tier then table.insert(tier,item.Id) end
 end
 assert(total==100)
 for _,group in groups do assert(#group>0) end
 return groups
end
local styles=pool(require(shared.StyleConfig).List)
local abilities=pool(require(shared.AbilityDefinitions).List)

-- Lucky draws first select a tier, then any member of that tier.
-- The second argument remains unused for older callers passing a collection.
function spins.draw(kind,_owned,rng)
 rng=rng or random
 local groups=if kind=="Style" then styles else abilities
 local roll=rng:NextInteger(1,100)
 for _,tier in progression.LuckyTiers do
  roll-=tier.Weight
  if roll<=0 then
   local choices=groups[tier.Name]
   return choices[rng:NextInteger(1,#choices)]
  end
 end
 error("Missing lucky tier")
end

local function stamp(period,now)
 -- Day zero was Thursday. Offset by three so weeks start Monday at midnight UTC.
 local day=math.floor(now/86400)
 return tostring(if period=="Daily" then day else math.floor((day+3)/7))
end
function spins.refresh(d,now)
 now=now or os.time()
 local changed=false
 for period in progression.LuckyQuests do
  local key=stamp(period,now)
  local row=d.LuckyQuests[period]
  if not row or row.Stamp~=key then
   d.LuckyQuests[period]={Stamp=key,Wins=0,Claimed=false}
   changed=true
  end
 end
 return changed
end

function spins.load(d,raw,count)
 raw=type(raw)=="table" and raw or {}
 for _,keys in fields do
  for _,key in keys do d[key]=count(raw[key]) end
 end
 d.ClaimedSpinCodes={}
 if type(raw.ClaimedSpinCodes)=="table" then
  for code,claimed in raw.ClaimedSpinCodes do
   if type(code)=="string" and #code<=48 and claimed==true then d.ClaimedSpinCodes[code]=true end
  end
 end
 d.LuckyQuests={}
 spins.refresh(d)
 if type(raw.LuckyQuests)=="table" then
  for period,row in d.LuckyQuests do
   local saved=raw.LuckyQuests[period]
   if type(saved)=="table" and saved.Stamp==row.Stamp then
    row.Wins=math.min(count(saved.Wins),progression.LuckyQuests[period].Goal)
    row.Claimed=saved.Claimed==true
   end
  end
 end
end
function spins.won(d)
 for period,row in d.LuckyQuests do
  row.Wins=math.min(row.Wins+1,progression.LuckyQuests[period].Goal)
 end
end

local function add(d,reward)
 local key=fields.lucky[string.lower(reward.Currency)]
 local n=reward.Amount
 assert((key or reward.Currency=="Both") and type(n)=="number" and n%1==0 and n>0 and n<=10000,"Invalid spin reward")
 if reward.Currency=="Both" then
  if math.max(d.LuckyStyleSpins,d.LuckyAbilitySpins)>2147483647-n then return false,"Balance limit reached" end
  d.LuckyStyleSpins,d.LuckyAbilitySpins=d.LuckyStyleSpins+n,d.LuckyAbilitySpins+n
  return true,"+"..n.." Lucky Style Spins and +"..n.." Lucky Ability Spins"
 end
 d[key]+=n
 return true,"+"..n.." Lucky "..reward.Currency.." Spins"
end
function spins.quest(d,period,expected)
 local q=progression.LuckyQuests[period]
 local row=d.LuckyQuests[period]
 if not q or not row or row.Stamp~=expected then return false,"Quest refreshed" end
 if row.Claimed then return false,"Already claimed" end
 if row.Wins<q.Goal then return false,"Finish the quest first" end
 row.Claimed=true
 return add(d,q)
end
function spins.redeem(d,code,catalog)
 if type(code)~="string" or #code>48 then return false,"Invalid code" end
 code=code:upper():match("^%s*([A-Z0-9_%-]+)%s*$")
 local reward=(catalog or codes)[code]
 if not reward or (reward.Expires and os.time()>=reward.Expires) then return false,"Invalid or expired code" end
 if d.ClaimedSpinCodes[code] then return false,"Code already used" end
 -- No yields between the duplicate check, both credits and the claim marker.
 local ok,message=add(d,reward)
 if ok then d.ClaimedSpinCodes[code]=true end
 return ok,message
end

-- The only manual grant is an owner-only chat command. No client remote
-- accepts a target, amount, catalog or owner flag.
local usage="/givespins Username lucky|normal style|ability 3"
function spins.grant(data,sender,message,players)
 if not owners.isOwner(sender) then return false,"Owner only" end
 local name,mode,kind,amount=message:lower():match("^/givespins%s+@?([%w_]+)%s+(%a+)%s+(%a+)%s+(%d+)%s*$")
 local key=fields[mode] and fields[mode][kind]
 local n=tonumber(amount)
 if not key or not n or n<1 or n>10000 then return false,usage end
 local target
 for _,p in players do
  if (name=="me" and p==sender) or (name~="me" and p.Name:lower()==name) then target=p;break end
 end
 if not target then return false,"Use an exact username in this server" end
 if not data.canSpend(target) then return false,"Player data unavailable" end
 local d=data.Profiles[target].Data
 if d[key]+n>2147483647 then return false,"Balance limit reached" end
 d[key]+=n
 data.push(target)
 local label="+"..n.." "..mode.." "..kind.." spins"
 if sender~=target then data.Remote:FireClient(target,"Toast",{Text=label,Color="green"}) end
 return true,target.Name.."  "..label
end

function spins.bind(data)
 local players=game:GetService("Players")
 local command=Instance.new("TextChatCommand")
 command.Name="DDGiveSpins"
 command.PrimaryAlias="/givespins"
 command.AutocompleteVisible=false
 command.Triggered:Connect(function(source,message)
  local sender=source and players:GetPlayerByUserId(source.UserId)
  if not sender or not owners.isOwner(sender) then return end
  local ok,messageOut=spins.grant(data,sender,message,players:GetPlayers())
  data.Remote:FireClient(sender,"Toast",{Text=messageOut,Color=ok and "green" or "gold"})
 end)
 command.Parent=game:GetService("TextChatService")
end
return spins
