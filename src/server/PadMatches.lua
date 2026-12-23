-- Each physical station owns its two teams. Only grounded characters in
-- the circular floor markings can queue. No client chooses the roster.
local Pads = {}
Pads.__index = Pads
local countdown = 3
local sides = {"A","B"}

local function set(object,key,value)
 if object:GetAttribute(key)~=value then object:SetAttribute(key,value) end
end

local function occupant(slot,player)
 if slot.Player==player then return end
 slot.Player=player
 local part=slot.Part
 local delta=player and 1 or -1
 set(part,slot.Key,player and player.UserId or 0)
 set(part,slot.Counter,part:GetAttribute(slot.Counter)+delta)
 set(part,"Count",part:GetAttribute("Count")+delta)
end

function Pads.new(folder)
 local self=setmetatable({Folder=folder,Groups={},Stations={},Slots={}},Pads)
 -- Stable order for stations that finish on precisely the same scan.
 for mode=1,3 do
  for _,bank in ipairs({"A","B"}) do
   local key=bank..mode
   local part=folder:FindFirstChild(key)
   if not part or part:GetAttribute("Mode")~=mode or part:GetAttribute("Capacity")~=mode then continue end
   local radius=part:GetAttribute("CircleRadius")
   if not radius or radius<=0 or radius>=part:GetAttribute("CircleOffset") then continue end
   local group={Key=key,Mode=mode,Part=part,Radius2=radius*radius}
   self.Groups[key]=group
   table.insert(self.Stations,group)
   for circleIndex,side in ipairs(sides) do
    local mark=part["Circle"..circleIndex]
    assert(mark:GetAttribute("Side")==side,"Circle side mismatch on "..key)
    for index=1,mode do
     local slot={Part=part,Station=key,Mode=mode,Side=side,Key=side..index,
      Counter="Circle"..circleIndex.."Count",Circle=mark}
     group[(index-1)*2+circleIndex]=slot
     table.insert(self.Slots,slot)
    end
   end
  end
 end
 self:reset()
 return self
end

local function cancel(group)
 group.Deadline=nil
 set(group.Part,"Countdown",-1)
end

function Pads:reset(busy)
 self.ReadyStation=nil
 set(self.Folder,"ActiveMode",0)
 set(self.Folder,"ActiveStation","")
 set(self.Folder,"Busy",busy==true)
 for _,group in ipairs(self.Stations) do
  cancel(group)
  for _,slot in ipairs(group) do
   slot.Player=nil
   set(group.Part,slot.Key,0)
  end
  set(group.Part,"Circle1Count",0)
  set(group.Part,"Circle2Count",0)
  set(group.Part,"Count",0)
 end
end

function Pads:release(player)
 for _,slot in ipairs(self.Slots) do
  if slot.Player~=player then continue end
  occupant(slot,nil)
  if self.ReadyStation==slot.Station then self.ReadyStation=nil end
  cancel(self.Groups[slot.Station])
 end
end

function Pads:modeOf(player)
 for _,slot in ipairs(self.Slots) do
  if slot.Player==player then return slot.Mode end
 end
end

local function position(player)
 local character=player.Parent and player.Character
 local root=character and character:FindFirstChild("HumanoidRootPart")
 local hum=character and character:FindFirstChildOfClass("Humanoid")
 if not root or root.Anchored or not hum or hum.Health<=0 or hum.Sit then return end
 if character:IsDescendantOf(workspace) and hum.FloorMaterial==Enum.Material.Air then return end
 return root.Position
end

-- Use the actual marks as the source of truth. The two banks face opposite
-- ways, so world Z alone cannot identify the team.
local function findMark(stations,point)
 for _,group in ipairs(stations) do
  local pad=group.Part
  if not pad.Parent then continue end
  local height=point.Y-pad.Position.Y-pad.Size.Y*.5
  if height<1 or height>4.25 then continue end
  for i=1,2 do
   local mark=group[i].Circle
   local delta=point-mark.Position
   if mark.Parent==pad and delta.X*delta.X+delta.Z*delta.Z<=group.Radius2 then return mark end
  end
 end
end

function Pads:scan(players,stamp,eligible,busy)
 local marks={}
 for _,p in ipairs(players) do
  local pos=eligible(p) and position(p)
  if pos then marks[p]=findMark(self.Stations,pos) end
 end
 -- Keep existing seats first. Leaving or swapping sides restarts only
 -- this station's timer, even when a substitute immediately fills the spot.
 for _,slot in ipairs(self.Slots) do
  local old=slot.Player
  if old and marks[old]==slot.Circle then
   marks[old]=nil
  elseif old then
   occupant(slot,nil)
   self.Groups[slot.Station].Deadline=nil
  end
 end
 for _,slot in ipairs(self.Slots) do
  if slot.Player then continue end
  for _,p in ipairs(players) do
   if marks[p]==slot.Circle then
    occupant(slot,p)
    marks[p]=nil
    break
   end
  end
 end
 set(self.Folder,"Busy",busy==true)
 local selected,earliest
 for _,group in ipairs(self.Stations) do
  local full=not busy
  for _,slot in ipairs(group) do
   if not slot.Player then full=false;break end
  end
  if full then
   group.Deadline=group.Deadline or stamp+countdown
   set(group.Part,"Countdown",math.max(0,math.ceil(group.Deadline-stamp)))
   if group.Deadline<=stamp and (not earliest or group.Deadline<earliest) then
    selected,earliest=group.Key,group.Deadline
   end
  else
   cancel(group)
  end
 end
 self.ReadyStation=selected
 return selected
end

function Pads:take(key)
 local group=self.Groups[key]
 if not group or self.ReadyStation~=key or not group.Deadline then return end
 local match={Mode=group.Mode,Station=key,Players={},Sides={}}
 for _,slot in ipairs(group) do
  local p=slot.Player
  if not p or match.Sides[p] then return end
  table.insert(match.Players,p)
  match.Sides[p]=slot.Side
 end
 -- Commit just this roster. Other decks continue counting down and this
 -- deck can be used again as soon as new players step in.
 self.ReadyStation=nil
 for _,slot in ipairs(group) do occupant(slot,nil) end
 cancel(group)
 return match
end

-- A winning side includes its already eliminated teammates. Departed players
-- are omitted by the round handler. A timeout compares survivors, then hits.
function Pads.outcome(entries,living,timeout,departedHits)
 local a,b=0,0
 local representative={}
 for _,p in ipairs(living) do
  local side=entries[p].Side
  if side=="A" then a+=1 elseif side=="B" then b+=1 end
  representative[side]=representative[side] or p
 end
 if not timeout and a>0 and b>0 then return false end
 if timeout and a==b and a>0 then
  if departedHits then a+=departedHits.A;b+=departedHits.B end
  for _,entry in pairs(entries)do
   if entry.Side=="A" then a+=entry.Hits else b+=entry.Hits end
  end
 end
 if a==b then return true,nil end
 return true,representative[a>b and "A" or "B"]
end

return Pads
