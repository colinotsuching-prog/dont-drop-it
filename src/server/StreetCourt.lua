-- Places a Blender layout: models, hidden colliders and lights share one frame.
local Kit=require(script.Parent.Kit)
local Layouts=script.Parent.CourtLayout
local Court={}
local V,CF=Vector3.new,CFrame.new
-- The layouts carry Blender lamp values, which burn out under the late sun.
local lampPower=.3
local function frame(origin,row)
 local cf=origin*CF(V(table.unpack(row.pos)))*CFrame.Angles(0,math.rad(row.yaw or 0),0)
 return row.pitch and cf*CFrame.Angles(math.rad(row.pitch),0,0) or cf
end
-- True only when every model in the layout is in the kit, so a partly
-- imported kit keeps the old art instead of leaving holes.
function Court.ready(name)
 local layout=require(Layouts[name])
 for _,row in layout.placements do if not Kit.has(row.asset)then return false end end
 return #layout.placements>0
end
-- skip(asset) leaves a row out, for pieces another module builds and animates.
-- Collider rows name their asset. Light rows only carry the 0-based placement index.
function Court.build(name,origin,parent,skip)
 local layout=require(Layouts[name])
 local function keep(row)
  local owner=row.asset or (row.index and layout.placements[row.index+1] or {}).asset
  return not (skip and owner and skip(owner))
 end
 local model=Instance.new("Model");model.Name=name
 local art=Instance.new("Folder");art.Name="Art"
 for _,row in layout.placements do if keep(row)then Kit.place(row.asset,frame(origin,row),art,row.scale)end end
 local solid=Instance.new("Folder");solid.Name="Collision"
 for _,row in layout.colliders do
  if not keep(row)then continue end
  local cf,size=frame(origin,row),V(table.unpack(row.size))
  local p=Kit.block(solid,row.asset or "Solid",size,cf)
  -- Cylinder rows give a normal Y-up size; Roblox cylinders run along X.
  if row.shape=="Cylinder"then
   p.Shape=Enum.PartType.Cylinder;p.Size=V(size.Y,size.X,size.Z);p.CFrame=cf*CFrame.Angles(0,0,math.pi/2)
  elseif row.shape=="Wedge"then
   local wedge=Instance.new("WedgePart")
   wedge.Name=p.Name;wedge.Size=size;wedge.CFrame=cf;wedge.Anchored=true;wedge.Transparency=1;wedge.CastShadow=false;wedge.CanTouch=false
   p:Destroy();wedge.Parent=solid;p=wedge
  end
  if row.kind=="floor"then p:SetAttribute("DropFloor",true)
  elseif row.tag=="DDTraversal"then p:SetAttribute("SlideUnder",false);p:AddTag("DDTraversal")end
 end
 local lights=Instance.new("Folder");lights.Name="Lights"
 for _,row in layout.lights do if keep(row)then local lamp=Kit.light(lights,row,origin);lamp.Brightness*=lampPower end end
 art.Parent=model;solid.Parent=model;lights.Parent=model
 model.Parent=parent
 return model
end
-- Where a layout puts one asset, so its own module can build there.
function Court.find(name,origin,asset)
 for _,row in require(Layouts[name]).placements do if row.asset==asset then return frame(origin,row)end end
end
return Court
