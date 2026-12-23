-- Pose library baked from the editable Court R15 Blender actions.
-- Signed 16-bit quaternions, optional pelvis offset and 10 ms time units.
-- Only requested clips are decoded. Playback uses game time, independent of frame rate.
local Encoding = game:GetService("EncodingService")
local source = require(script.Parent.CourtMotionData)
local Library = {Clips = source}
local cache = {}

local function decode(clip)
 local data = Encoding:Base64Decode(buffer.fromstring(clip.Data))
 local frames = {}
 local offset = 0
 while offset < buffer.len(data) do
  local frame = {Time = buffer.readu16(data,offset)/100}
  offset += 2
  for _,bone in ipairs(clip.Bones) do
   local x = buffer.readi16(data,offset)/32767
   local y = buffer.readi16(data,offset+2)/32767
   local z = buffer.readi16(data,offset+4)/32767
   local w = buffer.readi16(data,offset+6)/32767
   offset += 8
   local px,py,pz = 0,0,0
   if bone=="LowerTorso" then
    px = buffer.readi16(data,offset)/10000
    py = buffer.readi16(data,offset+2)/10000
    pz = buffer.readi16(data,offset+4)/10000
    offset += 6
   end
   frame[bone] = CFrame.new(px,py,pz,x,y,z,w)
  end
  table.insert(frames,frame)
 end
 cache[clip] = frames
 return frames
end

function Library.sample(name,time)
 local clip = source[name]
 local frames = cache[clip] or decode(clip)
 local t = clip.Loop and time%clip.Duration or math.clamp(time,0,clip.Duration)
 local lo,hi = 1,#frames
 while hi-lo>1 do
  local mid = math.floor((hi+lo)/2)
  if frames[mid].Time>t then hi=mid else lo=mid end
 end
 local a,b = frames[lo],frames[hi]
 local alpha = math.clamp((t-a.Time)/(b.Time-a.Time),0,1)
 local pose = {}
 for _,bone in ipairs(clip.Bones) do pose[bone]=a[bone]:Lerp(b[bone],alpha) end
 return pose
end

function Library.blend(a,b,alpha)
 for bone,value in pairs(a) do a[bone]=value:Lerp(b[bone] or CFrame.identity,alpha) end
 for bone,value in pairs(b) do if not a[bone] then a[bone]=CFrame.identity:Lerp(value,alpha) end end
 return a
end

-- Keep the hand contact and follow-through markers in sync across takes.
-- The remainder of the swing blends back into locomotion at the chosen pace.
local function takes(power)
 if power<=.18 then return "Tap" end
 if power>=.96 then return "PowerHit" end
 if power<=.55 then return "Tap","Hit",(power-.18)/.37 end
 return "Hit","PowerHit",(power-.55)/.41
end
local function recovery(name)
 local clip=source[name]
 return clip.Duration-clip.Markers.Contact
end
function Library.strikeDuration(power,delay)
 local a,b,t=takes(power)
 local length=recovery(a)
 return delay+length+(b and (recovery(b)-length)*t or 0)
end
local function strikePose(name,elapsed,delay,duration)
 local clip=source[name]
 local contact,follow=clip.Markers.Contact,clip.Markers.Follow
 local finishFollow=delay+follow-contact
 local time
 if elapsed<delay then
  time=elapsed*contact/delay
 elseif elapsed<=finishFollow then
  time=contact+(elapsed-delay)
 else
  time=follow+(elapsed-finishFollow)*(clip.Duration-follow)/(duration-finishFollow)
 end
 return Library.sample(name,time)
end
function Library.strike(power,elapsed,delay)
 local a,b,t=takes(power)
 local duration=Library.strikeDuration(power,delay)
 local pose=strikePose(a,elapsed,delay,duration)
 if not b then return pose end
 return Library.blend(pose,strikePose(b,elapsed,delay,duration),t)
end
return Library
