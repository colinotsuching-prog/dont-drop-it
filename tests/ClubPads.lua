-- Run on the Studio server once the lobby has loaded. No live characters,
-- datastore calls, round transitions or live pad attributes are touched.
local Pads = require(game.ServerScriptService.DontDropServer.PadMatches)
local source = workspace.DontDropWorld.Lobby.MatchPads
local folder = assert(source:Clone(), "MatchPads must be cloneable")
local rigs = Instance.new("Folder")
local checks = 0

local function check(condition, message)
 assert(condition, message)
 checks += 1
end

local function run()
 check(folder.Parent == nil and folder ~= source, "Expected an isolated copy of MatchPads")
 local pads = Pads.new(folder)
 check(#folder:GetChildren() == 6, "Expected two independent stations per mode")
 check(#pads.Slots == 24, "Expected two teams on each of six stations")
 local stations = {"A1","B1","A2","B2","A3","B3"}
 local function counts(pad, blue, red)
  check(pad:GetAttribute("Circle1Count")==blue and pad:GetAttribute("Circle2Count")==red
   and pad:GetAttribute("Count")==blue+red, pad.Name.." counts do not match "..blue.." blue, "..red.." red")
 end
 for _,key in ipairs(stations) do
  local pad = folder[key]
  local mode = tonumber(key:sub(2))
  check(pad:GetAttribute("Mode")==mode and pad:GetAttribute("Capacity")==mode and not pad:GetAttribute("Side"),key.." wrong station capacity or identity")
  check(pad:HasTag("DDTeamPad") and pad:FindFirstChild("Deck") and pad.Team.Countdown,key.." missing pad art, badge or light tag")
  check(not pad.Deck:FindFirstChild("HalfCourt"),key.." legacy symbol still present")
  local radius,offset = pad:GetAttribute("CircleRadius"),pad:GetAttribute("CircleOffset")
  check(radius and offset and radius>0 and offset>radius,key.." expected two disjoint playable circles")
  check(#pads.Groups[key]==2*mode,key.." wrong number of seats")
  for index,side in ipairs({"A","B"}) do
   local circle=pad["Circle"..index]
   check(circle:GetAttribute("Side")==side and circle.Team.Badge.Count,key.." missing team marker")
   local center=pad.CFrame:PointToObjectSpace(circle.Position)
   check(math.abs(center.X)+radius<=pad.Size.X/2+.001 and math.abs(center.Z)+radius<=pad.Size.Z/2+.001,key.." circle outside the pad")
   check(math.abs(Vector2.new(center.X,center.Z).Magnitude-offset)<.001,key.." wrong circle offset")
   for seat=1,mode do
    check(pad:GetAttribute(side..seat)==0,key.." missing or stale seat")
   end
  end
  check((pad.Circle1.Position-pad.Circle2.Position).Magnitude>2*radius,key.." overlapping circles")
  check(pad:GetAttribute("Countdown")==-1,key.." unexpected countdown on reset")
  counts(pad,0,0)
 end

 local nextId = -100
 local function eligible(p) return not p.Blocked end
 local function spot(pad,index,seat)
  local mode = pad:GetAttribute("Mode")
  local circle = pad["Circle"..index]
  local radius = pad:GetAttribute("CircleRadius")
  local x,z = 0,0
  if mode==2 then
   x = (seat==1 and -1 or 1)*radius*.56
  elseif mode==3 then
   local angle=(seat-1)*math.pi*2/3
   x,z=math.cos(angle)*radius*.65,math.sin(angle)*radius*.65
  end
  return circle.CFrame*CFrame.new(x,3,z)
 end
 local function rig(frame)
  local model = Instance.new("Model")
  model.Parent = rigs
  local root = Instance.new("Part")
  root.Name = "HumanoidRootPart"
  root.CFrame = frame
  root.Parent = model
  local humanoid = Instance.new("Humanoid")
  humanoid.RequiresNeck = false
  humanoid.Parent = model
  nextId-=1
  return {Parent=rigs, Character=model, UserId=nextId}
 end
 local function roster(key)
  local pad,list = folder[key],{}
  for seat=1,pad:GetAttribute("Mode") do
   for index=1,2 do table.insert(list,rig(spot(pad,index,seat))) end
  end
  return list
 end

 for _,key in ipairs(stations) do
  local pad = folder[key]
  local mode = pad:GetAttribute("Mode")
  local peer = folder[(key:sub(1,1)=="A" and "B" or "A")..mode]
  local name = key.." "
  local people = roster(key)
  local last = people[#people]
  local root = last.Character.HumanoidRootPart
  local home = root.CFrame
  local radius = pad:GetAttribute("CircleRadius")
  local function scan(time,busy) return pads:scan(people,time,eligible,busy) end
  local function timer() return pad:GetAttribute("Countdown") end

  -- A lone player can change colors or decks. No player can occupy two seats.
  local single = {last}
  local function move(frame,stamp)
   root.CFrame=frame
   check(not pads:scan(single,stamp,eligible) and pads:modeOf(last)==mode,name.."lost player changing circles")
  end
  move(home,0)
  counts(pad,0,1)
  move(spot(pad,1,1),.1)
  counts(pad,1,0)
  check(pad:GetAttribute("A1")==last.UserId and pad:GetAttribute("B1")==0,name.."switch kept old color")
  move(spot(peer,1,1),.2)
  counts(pad,0,0)
  counts(peer,1,0)
  pads:reset()
  root.CFrame=home

  last.Blocked = true
  check(not scan(.5) and not pads:modeOf(last) and timer()==-1,name.."ineligible player counted")
  last.Blocked = nil
  root.Anchored = true
  check(not scan(1) and not pads:modeOf(last),name.."anchored player counted")
  root.Anchored = false
  root.CFrame = home*CFrame.new(0,3,0)
  check(not scan(2) and not pads:modeOf(last),name.."airborne player counted")
  root.CFrame = pad.CFrame*CFrame.new(0,3,0)
  check(not scan(2.2) and not pads:modeOf(last),name.."gap between circles counted")
  root.CFrame = pad.Circle2.CFrame*CFrame.new(radius*.8,3,radius*.8)
  check(not scan(2.4) and not pads:modeOf(last),name.."corner outside the circle counted")
  -- A full set of players across different stations cannot start a match.
  root.CFrame=spot(peer,2,1)
  check(not scan(2.5) and timer()==-1 and peer:GetAttribute("Countdown")==-1,name.."merged stations")
  counts(pad,mode,mode-1)
  counts(peer,0,1)
  root.CFrame=home
  check(not scan(3,true) and folder:GetAttribute("Busy") and timer()==-1,name.."busy countdown")
  check(not scan(4) and timer()==3 and peer:GetAttribute("Countdown")==-1,name.."missing or mirrored countdown")
  check(not pads:take(key),name.."lock before countdown expired")
  counts(pad,mode,mode)
  counts(peer,0,0)
  root.CFrame=pad.Circle2.CFrame*CFrame.new(radius*.82,3,0)
  check(not scan(5) and timer()==2,name.."moving inside a circle restarted timer")
  root.CFrame=home
  for i,p in ipairs(people) do
   local seat=(i%2==1 and "A" or "B")..math.ceil(i/2)
   check(pads:modeOf(p)==mode and pad:GetAttribute(seat)==p.UserId,name.."incorrect occupant for "..seat)
  end
  local overflow=rig(spot(pad,1,1))
  table.insert(people,1,overflow)
  check(not scan(6) and not pads:modeOf(overflow) and timer()==1,name.."overflow displaced an existing player")
  counts(pad,mode,mode)
  table.remove(people,1)
  root.CFrame=spot(pad,1,1)
  check(not scan(6.9) and not pads:modeOf(last) and pads:modeOf(people[1])==mode,name.."occupied slot stolen")
  check(timer()==-1 and not pads:take(key),name.."walk-off did not cancel")
  counts(pad,mode,mode-1)
  root.CFrame=home
  check(not scan(7) and timer()==3,name.."stale deadline after walk-off")
  last.Parent=nil
  check(not scan(10) and timer()==-1,name.."disconnected player launched")
  last.Parent=rigs
  scan(11)
  pads:release(last)
  check(not pads:modeOf(last) and timer()==-1 and not pads:take(key),name.."release did not cancel")
  counts(pad,mode,mode-1)
  check(not scan(12) and not scan(14.99) and timer()==1,name.."premature start")
  check(scan(15)==key and not pads:take(peer.Name),name.."wrong station eligible to launch")
  local match=pads:take(key)
  check(match and match.Mode==mode and match.Station==key and #match.Players==mode*2,name.."incorrect roster")
  check(not folder:GetAttribute("Busy") and not pads:take(key),name.."duplicate launch or hall blocked")
  counts(pad,0,0)

  local entries = {}
  for i,p in ipairs(people) do
   local side = if i%2 == 1 then "A" else "B"
   check(table.find(match.Players,p) and match.Sides[p]==side,name.."wrong team assignment")
   entries[p] = {Side=side,Hits=0}
  end
  check(not Pads.outcome(entries,people,false),name.."ended with both teams alive")
  for _,i in ipairs({1,2}) do
   local over,winner = Pads.outcome(entries,{people[i]},false)
   check(over and winner==people[i],name.."incorrect winning survivor")
  end
  local over,winner = Pads.outcome(entries,people,true)
  check(over and winner==nil,name.."equal timeout should draw")
  entries[last].Hits = 9
  over,winner = Pads.outcome(entries,{people[1],people[2]},true)
  check(over and winner==people[2],name.."team hits failed to break timeout tie")
  over,winner = Pads.outcome(entries,{people[1],people[2]},true,{A=10,B=0})
  check(over and winner==people[1],name.."departed teammate hits lost")
  over,winner = Pads.outcome(entries,{people[1]},true)
  check(over and winner==people[1],name.."hits took priority over survival")
  over,winner = Pads.outcome(entries,{},false)
  check(over and winner==nil,name.."empty arena should draw")

  pads:reset()
  check(not folder:GetAttribute("Busy") and folder:GetAttribute("ActiveMode")==0 and folder:GetAttribute("ActiveStation")=="",name.."reset incomplete")
  for _,deck in ipairs(folder:GetChildren()) do
   counts(deck,0,0)
   check(deck:GetAttribute("Countdown")==-1,name.."leftover countdown on "..deck.Name)
  end
  for _,slot in ipairs(pads.Slots) do
   check(slot.Player==nil and slot.Part:GetAttribute(slot.Key)==0,name.."leftover occupant")
  end
 end

 -- Both 3v3 decks and a smaller match are ready in the same tick.
 -- Take all three rosters in order, preserving the other countdowns.
 local early,late,small=roster("B3"),roster("A3"),roster("A1")
 pads:scan(early,40,eligible)
 local combined=table.clone(early)
 for _,list in ipairs({late,small}) do
  for _,p in ipairs(list) do table.insert(combined,p) end
 end
 pads:scan(combined,41,eligible)
 check(folder.B3:GetAttribute("Countdown")==2 and folder.A3:GetAttribute("Countdown")==3,"Linked countdowns")
 check(pads:scan(combined,44,eligible)=="B3" and not pads:take("A3"),"Earliest completed party lost priority")
 check(pads:take("B3") and pads:modeOf(small[1])==1 and pads:modeOf(late[1])==3,"Taking one station cancelled another")
 for _,p in ipairs(early) do p.Blocked=true end
 check(pads:scan(combined,44,eligible)=="A1" and pads:take("A1"),"Smaller game was blocked")
 for _,p in ipairs(small) do p.Blocked=true end
 check(pads:scan(combined,44,eligible)=="A3" and pads:take("A3"),"Second 3v3 did not launch")
 counts(folder.B3,0,0)
 counts(folder.A3,0,0)
 counts(folder.A1,0,0)
 return ("PASS %d checks | six stations | circles, isolation, cancel, launch, teams, results, reset, concurrent launches"):format(checks)
end

local ok,result = xpcall(run,debug.traceback)
rigs:Destroy()
folder:Destroy()
if not ok then error(result,0) end
return result
