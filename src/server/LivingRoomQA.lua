-- Integration checks against the actual reconstructed loft and collision proxies.
local QA={}
function QA.run(World,player,check)
 local config=require(game.ReplicatedStorage.DontDrop.Config)
 local traversal=require(game.ReplicatedStorage.DontDrop.Traversal)
 local loft=require(script.Parent.Loft)
 check("Four active arenas exclude the retired Kitchen",#config.MapNames==4 and table.find(config.MapNames,"Kitchen")==nil)
 local collision=World.Collision
 local scale=World.Arena:GetScale()
 check("Living Room preserves the original loft adjustment at the new arena scale",math.abs(scale-1.188)<.001,scale)
 local function top(part) return part.Position.Y+part.Size.Y/2 end
 local function walkable(part)
  return part and part.CanCollide and part:GetAttribute("DropFloor")
 end
 local deckHeight=16.1*scale
 local floor=collision:FindFirstChild("Floor mezzanine rear")
 check("Loft balcony is a walkable drop surface",walkable(floor) and math.abs(top(floor)-deckHeight)<.01)
 local pads,west={},0
 for _,part in collision:GetChildren() do
  if part:GetAttribute("LoftPad") then
   table.insert(pads,part)
   if part.Position.X<floor.Position.X then west+=1 end
  end
 end
 check("One launcher on each side replaces the stairs",#pads==2 and west==1
  and not collision:FindFirstChild("Floor stair 1") and not collision:FindFirstChild("Stair safety rail"))
 local rails={}
 for _,p in collision:GetChildren() do
  if p:GetAttribute("Rail") then
   table.insert(rails,p)
   check(p.Name.." supports traversal",p:HasTag("DDTraversal"))
  end
 end
 check("Three sections guard the balcony between openings",#rails==3)
 local tableTop=collision:FindFirstChild("Coffee table")
 check("Coffee table matches the scaled mesh height",tableTop and math.abs(top(tableTop)-2.61*scale)<.01)
 local dining=collision:FindFirstChild("Dining tabletop")
 check("Dining table matches the scaled mesh height",dining and math.abs(top(dining)-3.4*scale)<.01)
 local art=World.Arena.Art
 local launches=0
 for _,p in art:GetChildren() do if p.Name=="Loft launcher" then launches+=1 end end
 local parts,meshes,safe=0,0,true
 for _,p in art:GetDescendants()do
  if p:IsA("BasePart")then
   parts+=1
   safe=safe and p.Anchored and not p.CanCollide and not p.CanTouch and not p.CanQuery
   if p:IsA("MeshPart")then
    meshes+=1
    safe=safe and p.MeshContent.SourceType~=Enum.ContentSourceType.None
   end
  end
 end
 check("Loft retains its room and launchers",parts>=98 and art:GetAttribute("LoftLauncherCount")==2 and launches==2 and not art:FindFirstChild("Floor stair 28",true),parts)
 check("Loft art is anchored and uses separate collisions",safe and parts>0,parts)
 local character=player.Character;local root=character.HumanoidRootPart;local hum=character.Humanoid
 local saved,anchoredBefore=root.CFrame,root.Anchored;root.Anchored=true
 local standing=hum.HipHeight+root.Size.Y/2+.04
 -- Use actual scaled edges, with reach and body clearances in avatar studs.
 local function probe(part,kind,outward,gap)
  if not part then return false end
  local edge=math.abs(part.Size:Dot(outward))/2
  local start=Vector3.new(part.Position.X,standing,part.Position.Z)+outward*(edge+gap)
  local facing=kind=="Vault" and outward or -outward
  root.CFrame=CFrame.lookAt(start,start+facing)
  root.AssemblyLinearVelocity=Vector3.zero
  local route=traversal.find(character,World.Arena,kind,-outward)
  return route and table.find(route.Obstacles,part)~=nil and route.Direction:Dot(-outward)>.98
 end
 local ok,err=xpcall(function()
  check("Coffee table can be vaulted while facing away",probe(tableTop,"Vault",-Vector3.xAxis,2.6))
  check("Lounge chair can be vaulted while facing away",probe(collision:FindFirstChild("Chair back"),"Vault",-Vector3.xAxis,2.6))
  check("Kitchen worktop can be mounted below the wall cabinets",probe(collision:FindFirstChild("Worktop"),"Vault",Vector3.zAxis,2.6))
  -- The side seats obstruct lateral exits. Slide lengthwise down the open center.
  check("Dining table has a clear slide route",probe(dining,"Slide",-Vector3.zAxis,4))
  local rays=RaycastParams.new();rays.FilterType=Enum.RaycastFilterType.Include;rays.FilterDescendantsInstances={collision}
  local body=Vector3.new(2.1,config.AvatarHeight-.15,1.65)
  local function checkPad(pad)
   local pulse
   for _,model in art:GetChildren() do
    if model.Name~="Loft launcher" then continue end
    local ring=model:FindFirstChild("Pulse")
    if ring and (ring.Position-pad.Position).Magnitude<.3*scale then pulse=ring;break end
   end
   if not pulse then return false,"missing pulse" end
   local approach=Vector3.new(pad.Position.X,deckHeight+body.Y/2+.1,-14*scale)
   local blocked=workspace:Blockcast(CFrame.new(approach),body,Vector3.zAxis*(-8*scale),rays)
   if blocked then return false,"blocked opening at "..blocked.Instance.Name end
   for _,p in art:GetDescendants() do
    if (p.Name=="Rail" or p.Name=="Newel") and math.abs(p.Position.X-pad.Position.X)<p.Size.X/2+4.95*scale then
     return false,"visible rail in opening"
    end
   end
   -- A stand-in lets us test the real launch planner without firing the character.
   local probeRoot={Size=root.Size,Anchored=false}
   for _,dir in {Vector3.zero,Vector3.xAxis,-Vector3.xAxis,Vector3.zAxis,-Vector3.zAxis} do
    probeRoot.Position=pad.Position+dir*(pulse.Size.Y*.5-.01)+Vector3.yAxis*(pad.Size.X*.5+standing)
    local plan=loft.launch({World=World},player,{},probeRoot,hum,0)
    if not plan or plan.Obstacle~=pad then return false,"no launch" end
    local landing=workspace:Raycast(plan.Finish,-Vector3.yAxis*8,rays)
    if not landing or landing.Instance~=floor then return false,"unsafe landing" end
    local offset=Vector3.yAxis*(body.Y*.5-plan.StandingRoot+.07)
    local previous=plan.Start+offset
    for i=1,20 do
     local current=traversal.point(plan,i/20)+offset
     local blocked=workspace:Blockcast(CFrame.new(previous),body,current-previous,rays)
     if blocked then return false,blocked.Instance.Name end
     previous=current
    end
   end
   return true
  end
  for _,pad in pads do check(pad.Name.." clears the rail and lands on the gallery",checkPad(pad)) end
  local corner=Vector3.new(-27*scale,deckHeight+body.Y/2+.1,-22*scale)
  local crossing=workspace:Blockcast(CFrame.new(corner),body,Vector3.xAxis*(54*scale),rays)
  check("The launch pad leads to a clear gallery walkway",crossing==nil,crossing and crossing.Instance.Name)
  local safe=true
  for _,p in World.SpawnPoints do
   local ground=workspace:Raycast(p,Vector3.new(0,-8,0),rays)
   if not ground or not ground.Instance:GetAttribute("DropFloor") or math.abs(ground.Position.Y)>.25 then safe=false end
  end
  check("All loft spawn positions have ground support",safe and #World.SpawnPoints>=16,#World.SpawnPoints)
 end,debug.traceback)
 root.CFrame=saved;root.Anchored=anchoredBefore
 if not ok then error(err)end
end
return QA
