-- Places Blender kit models stored in ServerStorage.DDKit. Each model is a
-- folder of anchored MeshParts already positioned around its ground origin.
local Kit={}
local V,CF=Vector3.new,CFrame.new
local function library()
 return game.ServerStorage:FindFirstChild("DDKit")
end
function Kit.has(name)
 local folder=library()
 return folder~=nil and folder:FindFirstChild(name)~=nil
end
function Kit.place(name,frame,parent,scale)
 local folder=library()
 local source=folder and folder:FindFirstChild(name)
 if not source then return nil end
 local model=source:Clone()
 model.WorldPivot=CFrame.identity
 -- Scale and move before parenting. Parts are anchored, so no weld can lock in an offset.
 if scale and scale~=1 then model:ScaleTo(scale)end
 model:PivotTo(frame)
 model.Parent=parent
 return model
end
-- Simple hidden blocks carry collision. Visible meshes never collide.
function Kit.block(parent,name,size,frame,tags)
 local p=Instance.new("Part")
 p.Name=name;p.Size=size;p.CFrame=frame;p.Anchored=true;p.Transparency=1
 p.CanCollide=true;p.CanQuery=true;p.CanTouch=false;p.CastShadow=false
 for key,value in tags or {} do p:SetAttribute(key,value)end
 p.Parent=parent
 return p
end
function Kit.light(parent,row,frame)
 local p=Instance.new("Part")
 p.Name=row.name or "Light";p.Size=V(.2,.2,.2);p.Transparency=1;p.Anchored=true
 p.CanCollide=false;p.CanQuery=false;p.CanTouch=false;p.CastShadow=false
 local at=V(table.unpack(row.pos))
 local cf=frame*CF(at)
 if row.dir then
  local d=frame:VectorToWorldSpace(V(table.unpack(row.dir))).Unit
  local up=math.abs(d.Y)>.98 and V(0,0,1) or V(0,1,0)
  cf=CFrame.lookAt(cf.Position,cf.Position+d,up)
 end
 p.CFrame=cf
 local light=Instance.new(row.type or "PointLight")
 light.Color=Color3.fromHex(row.color);light.Range=row.range;light.Brightness=row.brightness
 light.Shadows=row.shadows==true
 if row.angle and light:IsA("SpotLight")then light.Angle=row.angle;light.Face=Enum.NormalId.Front end
 light.Parent=p;p.Parent=parent
 return light
end
return Kit
