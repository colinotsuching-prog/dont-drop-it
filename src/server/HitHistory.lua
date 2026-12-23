-- Only server-recorded positions can extend a swing's reach under latency.
local History = {}
History.__index = History
History.Window = 0.65

function History.new()
 return setmetatable({Samples = {}}, History)
end

function History:record(time, balloon)
 local samples = self.Samples
 local last = samples[#samples]
 if last and (last.Flight ~= balloon.Flight or last.Serial ~= balloon.CollisionSerial) then
  table.clear(samples)
 end
 table.insert(samples, {Time = time, Position = balloon.Position, Flight = balloon.Flight,
  Serial = balloon.CollisionSerial, Active = balloon.Active})
 while #samples > 90 or (#samples > 2 and samples[2].Time < time - self.Window) do table.remove(samples, 1) end
end

function History:positionAt(viewTime, now, flight, serial)
 if type(viewTime) ~= "number" or viewTime ~= viewTime or viewTime > now
  or now - viewTime > self.Window then return nil end
 local samples = self.Samples
 local latest = samples[#samples]
 if not latest or latest.Flight ~= flight or latest.Serial ~= serial or not latest.Active then return nil end
 for i = #samples, 1, -1 do
  local a = samples[i]
  if a.Time <= viewTime then
   if not a.Active then return nil end
   if a.Time == viewTime then return a.Position end
   local b = samples[i + 1]
   if not b or not b.Active or b.Time - a.Time > .12 then return nil end
   return a.Position:Lerp(b.Position, (viewTime - a.Time) / (b.Time - a.Time))
  end
 end
 return nil
end

return History
