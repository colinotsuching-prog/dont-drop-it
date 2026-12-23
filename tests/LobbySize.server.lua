-- Read-only checks against the active Studio server. No players are moved.
local run=game:GetService("RunService")
assert(run:IsStudio() and run:IsServer() and run:IsRunning(),"Start a Studio server first")
local lobby=workspace:WaitForChild("DontDropWorld",10):WaitForChild("Lobby",10)
local solid=lobby.Collision
local net=lobby.TrainingCollision
local floor=solid["Practice floor"]
local court=net["Court floor"]
local center=court.Position+Vector3.yAxis*court.Size.Y*.5
local V=Vector3.new
local checked=0
local function check(ok,label)
 assert(ok,label)
 checked+=1
end
local function near(a,b,label)
 check(math.abs(a-b)<.05,label.." ("..a.." vs "..b..")")
end
local params=RaycastParams.new()
params.FilterType=Enum.RaycastFilterType.Include
params.FilterDescendantsInstances={solid}
local function support(p,name)
 local hit=workspace:Raycast(V(p.X,center.Y+6,p.Z),V(0,-7,0),params)
 check(hit and hit.Instance.Name==name and hit.Instance.CanCollide and hit.Instance:GetAttribute("DropFloor"),
  "Expected "..name.." under "..tostring(p).." but found "..(hit and hit.Instance.Name or "nothing"))
 return hit.Instance
end
local spawn=lobby:WaitForChild("LobbySpawn",10)
local ground=support(spawn.Position,"Ground")
check(ground.Size.X>72 and ground.Size.Z>72,"Lobby is still at its old size")
check(floor.Size.X>30 and floor.Size.Z>47,"Physical practice room did not grow")
check(court.Size.X>29 and court.Size.Z>46,"Playable practice area did not grow")
near((floor.Position+Vector3.yAxis*floor.Size.Y*.5-center).Magnitude,0,"Court centered on floor")
check(court.Size.X<=floor.Size.X and court.Size.Z<=floor.Size.Z,"Playable bounds extend past the floor")
-- These points sit just inside all four edges and corners of the new playable area.
-- The doorway shares its last few studs with the rotunda's coplanar floor.
local practiceParts={}
for _,p in solid:GetChildren() do
 if p.Name~="Ground" then table.insert(practiceParts,p) end
end
params.FilterDescendantsInstances=practiceParts
for x=-1,1 do
 for z=-1,1 do
  support(center+V(x*(court.Size.X*.5-.6),0,z*(court.Size.Z*.5-.6)),"Practice floor")
 end
end
params.FilterDescendantsInstances={solid}
local sides,ends=0,0
for _,wall in net:GetChildren() do
 if wall.Name=="Sideline" then
  sides+=1
  near(math.abs(wall.Position.X-center.X)-wall.Size.X*.5,court.Size.X*.5,"Sideline")
 elseif wall.Name=="Baseline" then
  ends+=1
  near(math.abs(wall.Position.Z-center.Z)-wall.Size.Z*.5,court.Size.Z*.5,"Baseline")
 end
end
check(sides==2 and ends==2,"Missing balloon boundary")
local obstacle=solid["Practice hurdle"]
check(obstacle:HasTag("DDTraversal"),"Hurdle lost its vault tag")
near((obstacle.Position-net.Hurdle.Position).Magnitude,0,"Player and balloon hurdle positions")
near((obstacle.Size-net.Hurdle.Size).Magnitude,0,"Player and balloon hurdle dimensions")
local origin=ground.Position+Vector3.yAxis*ground.Size.Y*.5
local scale=ground.Size.X/72
near((center-origin-V(-49*scale,0,0)).Magnitude,0,"Training location relative to lobby")
near(court.Size.X,29*scale,"Scaled court width")
near(court.Size.Z,46*scale,"Scaled court depth")
check(math.abs(center.X-origin.X)<=.5*(ground.Size.X+floor.Size.X)+.05,"Gap at practice entrance")
for _,z in {-2,0,2} do
 check(not workspace:Raycast(origin+V(0,3,z),center-origin,params),"Blocked practice entrance")
end
local ffa=lobby:WaitForChild("FreeForAllPad",10)
support(ffa.Deck.Position,"Ground")
near(ffa.Deck.Position.Z,origin.Z-5*scale,"FFA position")
near(ffa.Deck.Size.X*.5,ffa:GetAttribute("Radius"),"FFA radius")
near(ffa.Watch.Position.Z,ffa.Deck.Position.Z,"Spectate position")
check(math.abs(spawn.Position.Z-ffa.Deck.Position.Z)>ffa:GetAttribute("Radius")+spawn.Size.Z*.5,"Spawn overlaps FFA")
local pads=lobby.MatchPads:GetChildren()
check(#pads==6,"Expected six team pads")
for _,pad in pads do
 local deck=support(pad.Position,"Pad deck")
 near(deck.Position.X,pad.Position.X,pad.Name.." center X")
 near(deck.Position.Z,pad.Position.Z,pad.Name.." center Z")
 near(deck.Size.X,pad.Size.X,pad.Name.." width")
 near(deck.Size.Z,pad.Size.Z,pad.Name.." depth")
 for _,mark in {pad.Circle1,pad.Circle2} do
  check(support(mark.Position,"Pad deck")==deck,pad.Name.." marker on wrong deck")
  near(mark.Size.X*.5,pad:GetAttribute("CircleRadius"),pad.Name.." radius")
  near(math.abs(mark.Position.Z-pad.Position.Z),pad:GetAttribute("CircleOffset"),pad.Name.." offset")
 end
end
return {Checks=checked,Lobby={ground.Size.X,ground.Size.Z},Practice={floor.Size.X,floor.Size.Z},
 Playable={court.Size.X,court.Size.Z},PracticeCenter=tostring(center)}
