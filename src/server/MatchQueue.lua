-- In-server queues. A player has one ticket, and changing modes goes to
-- the back of the new line. No client supplies a roster or a team.
local Queue={}
Queue.__index=Queue
local MaxMode=5

function Queue.new()
 return setmetatable({Tickets={},Serial=0},Queue)
end

function Queue.valid(mode)
 return type(mode)=="number" and mode>=-1 and mode<=MaxMode and mode%1==0
end

function Queue:set(player,mode,stamp)
 if not Queue.valid(mode) then return false end
 local old=self.Tickets[player]
 if mode==-1 then
  self.Tickets[player]=nil
  return old~=nil
 end
 if old and old.Mode==mode then return false end
 self.Serial+=1
 self.Tickets[player]={Mode=mode,Order=self.Serial,Since=stamp}
 return true
end

function Queue:counts()
 local counts={}
 for i=0,MaxMode do counts[tostring(i)]=0 end
 for _,ticket in pairs(self.Tickets) do
  counts[tostring(ticket.Mode)]+=1
 end
 return counts
end

-- Prefer the mode that collected its last required player first. A short
-- line for a larger mode never blocks a different mode with full teams.
function Queue:next(eligible)
 local ordered={}
 for player,ticket in pairs(self.Tickets) do
  if eligible(player) then table.insert(ordered,player) end
 end
 table.sort(ordered,function(a,b)return self.Tickets[a].Order<self.Tickets[b].Order end)
 local groups={}
 for _,p in ipairs(ordered) do
  local mode=self.Tickets[p].Mode
  local group=groups[mode]
  if not group then
   group={Mode=mode,Players={},Sides={},Tickets={},Source="Menu"}
   groups[mode]=group
  end
  table.insert(group.Players,p)
  group.Tickets[p]=self.Tickets[p]
  if mode>0 then group.Sides[p]=#group.Players%2==1 and "A" or "B" end
  if #group.Players==math.max(1,mode*2) then return group end
 end
end

return Queue
