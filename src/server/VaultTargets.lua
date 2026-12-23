-- A seat and its table are one obstacle for route selection. The physical
-- parts still support the balloon, standable surfaces and slides underneath.
local function groupFor(room,p)
 local n=p.Name
 if room=="Classroom" then
  if n=="Teacher desk top" then return "Teacher" end
  if n=="Maple rounded desk" or n=="Molded chair seat" or n=="Chair back" then
   if p.Position.Z < -30 then return "Teacher" end
   -- Desks are paired across a narrow seam with one row of seats behind.
   return string.format("Pair%d_%d",math.round(p.Position.X/23),math.round(p.Position.Z/20))
  end
 elseif room=="Living Room" then
  if n=="Dining tabletop" or n=="Dining seat" or n=="Dining back" then return "Dining" end
  if n=="Island countertop" or n=="Island body" or n=="Molded chair seat" and p.Position.Z < -12 then return "Island" end
 end
end

local extra={
 ["Fixed cubby storage"]=true,["Tall classroom bookcase"]=true,["Wall cupboard"]=true,
 ["Tall drink fridge"]=true,["Tall juice shelving"]=true,["Tall rear produce display"]=true,
 ["Refrigerator"]=true,["Gallery bookcase"]=true,["Basket support"]=true,
 ["Low cabinet"]=true,["Worktop"]=true,["Back cabinet"]=true,
}
return function(room,collision,origin)
 local sets={}
 for _,part in collision:GetChildren() do
  local n=part.Name
  if n=="Aisle rail" or n=="Front guardrail" or part:GetAttribute("Rail") then
   part:SetAttribute("Rail",true)
   part:SetAttribute("SeparateTier",true)
   part:AddTag("DDTraversal")
  elseif extra[n] then
   -- Keep the low counter reachable beneath the upper cabinets. The
   -- refrigerator has its own clearance under the mezzanine as well.
   if room=="Living Room" and (n=="Refrigerator" or n=="Wall cupboard") then
    part:SetAttribute("SeparateTier",true)
   end
   part:SetAttribute("TallFurniture",true)
   part:AddTag("DDTraversal")
  end
  local key=groupFor(room,{Name=n,Position=part.Position-origin})
  if key then
   local set=sets[key] or {min=part.Position,max=part.Position}
   sets[key]=set
   set.min=set.min:Min(part.Position-part.Size*.5)
   set.max=set.max:Max(part.Position+part.Size*.5)
  end
 end
 for key,set in pairs(sets) do
  local target=Instance.new("Part")
  target.Name="Vault "..key
  target.Size=set.max-set.min
  target.Position=(set.min+set.max)*.5
  target.Transparency=1
  target.Anchored=true
  target.CanCollide=false
  target.CanTouch=false
  target.CanQuery=false
  target.CastShadow=false
  target:SetAttribute("VaultTarget",true)
  target:SetAttribute("SeparateTier",true)
  target:AddTag("DDTraversal")
  target.Parent=collision
 end
end
