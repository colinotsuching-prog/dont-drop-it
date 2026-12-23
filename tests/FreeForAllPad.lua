-- Run on the Studio server. No real players or live lobby parts are touched.
local Pad = require(game.ServerScriptService.DontDropServer.FreeForAllPad)
local V = Vector3.new
local origin = V(40,2,2000)
local lobby = Instance.new("Model")
local pad = Pad.new(lobby,origin)
local checks = 0
local function check(ok, why)
    assert(ok,why)
    checks += 1
end

local function player(id)
    local root = {Position=pad.Center+V(0,3,0)}
    local hum = {Health=100,FloorMaterial=Enum.Material.Wood}
    local character = {
        FindFirstChild = function(_,name) return name == "HumanoidRootPart" and root end,
        FindFirstChildOfClass = function(_,class) return class == "Humanoid" and hum end,
        IsDescendantOf = function(_,model) return model == workspace end,
    }
    return {Parent=true,Character=character,Root=root,Hum=hum,UserId=id}
end
local players = {player(1)}
local first = players[1]
local function eligible(p) return not p.Busy end
local function scan(time, phase)
    return pad:scan(players,time,eligible,phase and {Phase=phase})
end

local radius = pad.Model:GetAttribute("Radius")
local spot = first.Root.Position
check(#lobby:GetChildren()==1 and pad.Model.Parent==lobby,"Expected one shared lobby pad")
check(pad.Time.Text=="20s","Idle pad should show the 20s wait")
check(not pad.Prompt.Enabled and not pad:canSpectate(first),"Spectate available before a match")
first.Root.Position = origin+V(0,3,10.5)
check(not pad:contains(first),"Near edge of spawn must stay clear of queue")
first.Root.Position = spot+V(radius,0,0)
check(pad:contains(first),"Standing on rim")
first.Root.Position = spot+V(radius*.8,0,radius*.8)
check(not pad:contains(first),"Outside circle, inside square")
first.Root.Position = spot+V(0,4,0)
check(not pad:contains(first),"Too far above floor")
first.Root.Position = spot
first.Hum.FloorMaterial = Enum.Material.Air
check(not pad:contains(first),"Passing through in the air")
first.Hum.FloorMaterial = Enum.Material.Wood
first.Hum.Health = 0
check(not pad:contains(first),"Eliminated character")
first.Hum.Health = 100
first.Busy = true
scan(2)
check(not pad.Deadline,"Already queued for a team game")
first.Busy = false
scan(3)
check(pad.Deadline==23 and pad.Model:GetAttribute("Countdown")==20,"First occupant starts 20s clock")
first.Root.Position = spot+V(15,0,0)
scan(17)
check(not pad.Deadline and pad.Count==0,"Empty pad must stop countdown")
first.Root.Position = spot
scan(20)
check(not scan(40) and pad.Deadline==60,"Single player should wait for another cycle")

for id=2,128 do players[id] = player(id) end
check(not scan(59.99) and pad.Count==128 and pad.Seconds==1,"No seat cap or early launch")
first.Root.Position = spot+V(0,0,15)
players[2].Busy = true
players[3].Parent = nil
players[129] = player(129)
local group = scan(60)
check(group and group.FFA and group.Mode==0 and not next(group.Sides),"FFA has no teams")
check(#group.Players==126 and group.Players[1]==players[4] and group.Players[126]==players[129],
    "Only eligible occupants at expiry play")
check(not pad.Deadline and pad.Count==0 and not pad.Prompt.Enabled,"Queue consumed once")
for _,phase in {"Voting","Preparation","Playing","Results"} do
    check(not scan(140,phase) and not pad.Deadline,"No second session during "..phase)
    check(pad:canSpectate(players[4])==(phase=="Playing"),"Incorrect spectator availability during "..phase)
    check(not pad:canSpectate(first),"Cannot trigger prompt from outside range")
    if phase=="Playing" then check(pad.Status.Text=="Match in progress","Missing live status") end
end
scan(160)
check(pad.Deadline==180 and pad.Seconds==20,"Queue reopens after match")
lobby:Destroy()
return {Passed=checks}
