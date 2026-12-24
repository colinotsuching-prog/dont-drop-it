local Icons=require(script.Parent.UIIcons)
local Motion=require(script.Parent.UIMotion)
local FX=require(script.Parent.Effects)
local Fountain=require(script.Parent.AbilityFountainView)
local View={}
local demo={"QuickDash","BalloonFreeze","SuperHit","Teleport","BlackHole","BalloonSplit","GravityFlip","Curveball","Overcharge"}
local function plate(station,offset,size)
 local part=Instance.new("Part")
 part.Anchored=true
 part.CanCollide=false
 part.CanTouch=false
 part.CanQuery=false
 part.Transparency=1
 part.Name="Hologram"
 part.Size=Vector3.new(size,size,.015)
 part.CFrame=station:GetAttribute("Base")*CFrame.new(offset)
 local gui=Instance.new("SurfaceGui")
 gui.Name="Projection"
 gui.CanvasSize=Vector2.new(196,196)
 gui.Face=Enum.NormalId.Back
 gui.LightInfluence=0
 gui.Brightness=1.12
 gui.MaxDistance=88
 gui.Parent=part
 -- Icons.add expects a GuiObject parent for its own z-order.
 local frame=Instance.new("Frame")
 frame.BackgroundTransparency=1
 frame.Size=UDim2.fromScale(1,1)
 frame.Parent=gui
 part.Parent=station
 return {Part=part,Frame=frame,Rest=part.CFrame}
end
function View.step(ui,lobby,root,dt)
 local placed=lobby:FindFirstChild("AbilityStation")
 if placed and placed:GetAttribute("Fountain")then return Fountain.step(ui,placed,root,dt)end
 View.Elapsed=(View.Elapsed or 0)+dt
 if View.Elapsed<1/24 then return end
 View.Elapsed=0
 local station=lobby:FindFirstChild("AbilityStation")
 local base=station and station:GetAttribute("Base")
 if not base or (root.Position-base.Position).Magnitude>85 then return end
 if station~=View.Station then
  View.Station=station
  View.Items={plate(station,Vector3.new(0,5.63,.4),2.81),
   plate(station,Vector3.new(-3.22,4.6,.74),1.56),plate(station,Vector3.new(3.22,4.6,.74),1.56)}
 end
 local clock=os.clock()
 local reduced=Motion.Reduced()
 local result=ui.AbilityLab and ui.AbilityLab.Last
 local fresh=result and clock-result.Time<4
 for i,item in ipairs(View.Items) do
  local index=(reduced and 0 or math.floor(clock/6))*3+i
  local id=i==1 and fresh and result.Id or demo[(index-1)%#demo+1]
  if item.Id~=id then
   item.Id=id
   item.Frame:ClearAllChildren()
   local image=Icons.add(item.Frame,Icons.AbilityNames[id],UDim2.new(),UDim2.fromScale(1,1))
   if not reduced then
    image.ImageTransparency=1
    Motion.tween(image,{ImageTransparency=0},.25)
   end
  end
  local wave=reduced and 0 or math.sin(clock*1.9+i*2)
  item.Part.CFrame=item.Rest*CFrame.new(0,wave*.12,0)*CFrame.Angles(0,0,wave*.05)
 end
 if not reduced and FX.Runtime and clock>(View.NextSpark or 0) and (root.Position-base.Position).Magnitude<38 then
  View.NextSpark=clock+(fresh and .24 or .86)
  local pos=base:PointToWorldSpace(Vector3.new(math.sin(clock*3)*1.5,4.46,1.14))
  FX.Runtime:emit("Star",pos,Color3.fromHex("FFD990"),2,1.4,.27,.68,Vector3.yAxis,{Light=.4})
 end
end
return View
