-- Render deck feedback on the observing client. Only occupancy and the
-- countdown state replicate. No per-frame scans or dynamic lights.
local Collection = game:GetService("CollectionService")
local TweenService = game:GetService("TweenService")
local subscriptions = {}
local function unbind(pad)
 local connections = subscriptions[pad]
 if not connections then return end
 subscriptions[pad] = nil
 for _,connection in ipairs(connections) do connection:Disconnect() end
end
local function bind(pad)
 if subscriptions[pad] then return end
 local folder = pad.Parent
 if not folder or folder.Name ~= "MatchPads" then return end
 local connections = {}
 subscriptions[pad] = connections
 local deck = pad:WaitForChild("Deck",10)
 if not deck then unbind(pad);return end
 local field, glow = deck:WaitForChild("Wash",10), deck:WaitForChild("Glow",10)
 local edge = field and field:WaitForChild("UIStroke",10)
 local spread = glow and glow:WaitForChild("UIStroke",10)
 if not (edge and spread and connections == subscriptions[pad]) then unbind(pad);return end
 local capacity = 2*pad:GetAttribute("Capacity")
 local last
 local function update()
  local count = pad:GetAttribute("Count") or 0
  local charging = (pad:GetAttribute("Countdown") or -1) >= 0
  local state = if folder:GetAttribute("Busy") then 0 elseif charging then 1
   elseif count > 0 then .5+.26*count/capacity else 0
  if last == state then return end
  local info = TweenInfo.new(if state > (last or 0) then .22 else .34,Enum.EasingStyle.Quad)
  last = state
  TweenService:Create(field,info,{BackgroundTransparency=1-.27*state}):Play()
  TweenService:Create(edge,info,{Transparency=.6*(1-state),Thickness=4+4*state}):Play()
  TweenService:Create(spread,info,{Transparency=1-.4*state}):Play()
 end
 connections[1]=pad:GetAttributeChangedSignal("Count"):Connect(update)
 connections[2]=pad:GetAttributeChangedSignal("Countdown"):Connect(update)
 connections[3]=folder:GetAttributeChangedSignal("Busy"):Connect(update)
 update()
 -- Each team light follows only its own roster.
 for i=1,2 do
  local marker=pad:WaitForChild("Circle"..i,10)
  local gui=marker and marker:WaitForChild("Inlay",10)
  local fill=gui and gui:WaitForChild("Light",10)
  local rim=fill and fill:WaitForChild("UIStroke",10)
  if not rim or subscriptions[pad]~=connections then return end
  local key="Circle"..i.."Count"
  local function illuminate()
   local on=(pad:GetAttribute(key) or 0)>0
   local tween=TweenInfo.new(on and .17 or .26,Enum.EasingStyle.Quad)
   TweenService:Create(fill,tween,{BackgroundTransparency=on and .54 or 1}):Play()
   TweenService:Create(rim,tween,{Thickness=on and 10 or 5,Transparency=on and .04 or 1}):Play()
  end
  table.insert(connections,pad:GetAttributeChangedSignal(key):Connect(illuminate))
  illuminate()
 end
end
Collection:GetInstanceAddedSignal("DDTeamPad"):Connect(bind)
Collection:GetInstanceRemovedSignal("DDTeamPad"):Connect(unbind)
for _,pad in ipairs(Collection:GetTagged("DDTeamPad")) do task.spawn(bind,pad) end
