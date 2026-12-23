-- Visual interpolation only. All transactions and balances come from the server.
local Balance={}
Balance.__index=Balance

local function grouped(amount)
 local digits=tostring(math.floor(amount+.5))
 local groups=digits:reverse():gsub("(%d%d%d)","%1,")
 return (groups:reverse():gsub("^,",""))
end

function Balance.new()
 return setmetatable({Text="—",Target=nil,Shown=0,Elapsed=0},Balance)
end

function Balance:profile(data,reduced)
 if data.ProfileLoaded==false or data.UnlimitedGold or type(data.Coins)~="number" then
  self.Target=nil
  self.Text=data.ProfileLoaded~=false and data.UnlimitedGold and "∞" or "—"
  return nil
 end
 local amount=data.Coins
 local previous=self.Target
 self.Target=amount
 if not previous or reduced then
  self.Shown=amount
  self.Text=grouped(amount)
 elseif previous~=amount then
  self.From=self.Shown
  self.Elapsed=0
  return amount-previous
 end
 return nil
end

function Balance:step(dt,reduced)
 if not self.Target or self.Target==self.Shown then return end
 self.Elapsed+=dt
 local progress=reduced and 1 or math.min(self.Elapsed/.48,1)
 self.Shown=progress==1 and self.Target or self.Target+(self.From-self.Target)*(1-progress)^3
 self.Text=grouped(self.Shown)
end

return Balance
