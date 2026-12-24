-- Client motion for the enchanted ability fountain. AbilityStation places the
-- pieces and stores the numbers as attributes; this module only moves them.
-- Every moving part goes through one BulkMoveTo call. Nothing is created per frame.
local Icons=require(script.Parent.UIIcons)
local Motion=require(script.Parent.UIMotion)
local FX=require(script.Parent.Effects)
local V,CF,ANG=Vector3.new,CFrame.new,CFrame.Angles
local View={}
local FAR,NEAR=85,45
local FRESH=6 -- seconds the fountain celebrates a roll
local SWAP=2.2 -- seconds between icon changes, one medallion at a time
local GALAXY=V(0,9.2,0)
local GALAXY_AXIS=V(.225,.5999,-.7678).Unit
local BALLOON=V(0,5.6,0)
local shown={"QuickDash","BalloonFreeze","SuperHit","Teleport","BlackHole","BalloonSplit","GravityFlip","Curveball","Overcharge"}

local function icon(holder,id,fade)
 if holder.Id==id then return end
 holder.Id=id
 holder.Frame:ClearAllChildren()
 local image=Icons.add(holder.Frame,Icons.AbilityNames[id],UDim2.new(),UDim2.fromScale(1,1))
 if fade then
  image.ImageTransparency=1
  Motion.tween(image,{ImageTransparency=0},.3)
 end
end
local function canvas(gui,share)
 -- Icons.add expects a GuiObject parent for its own z-order.
 local frame=Instance.new("Frame")
 frame.BackgroundTransparency=1
 frame.AnchorPoint=Vector2.new(.5,.5)
 frame.Position=UDim2.fromScale(.5,.5)
 frame.Size=UDim2.fromScale(share,share)
 frame.Parent=gui
 return frame
end

local function bind(station)
 local frame=station:GetAttribute("FountainFrame")
 local art=station:FindFirstChild("Fountain")
 if not (frame and art)then return nil end
 -- Wait for every charm, or a late one would never be animated.
 local ready=0
 for _,piece in art:GetChildren()do
  if piece.Name=="ability_charm"and piece:FindFirstChild("metal_yellow")then ready+=1 end
 end
 if ready<(station:GetAttribute("Charms")or 0)then return nil end
 local state={Station=station,Frame=frame,Parts={},Frames={},Groups={},Charms={},Lanterns={},Lights={},
  Water=0,Galaxy=0,Shards=0,Orbit=0,Surge=0,Wait=0,NextSwap=0,Swaps=0}
 -- A group remembers where its parts sit relative to its own origin.
 local function group(piece)
  local g={}
  local pivot=piece:GetPivot()
  for _,p in piece:GetDescendants()do
   if p:IsA("BasePart")then
    table.insert(state.Parts,p)
    local i=#state.Parts
    state.Frames[i]=p.CFrame
    table.insert(g,{i,pivot:ToObjectSpace(p.CFrame)})
   end
  end
  return g,pivot
 end
 for _,name in {"water","balloon","galaxy","shards"}do
  local piece=art:FindFirstChild("ability_fountain_"..name)
  if not piece then return nil end
  state.Groups[name]=group(piece)
 end
 for _,piece in art:GetChildren()do
  if piece.Name=="ability_charm"then
   local g=group(piece)
   local face=piece:FindFirstChild("metal_yellow")
   if face then
    local gui=Instance.new("SurfaceGui")
    gui.Name="Icon"
    gui.Face=Enum.NormalId.Front
    gui.CanvasSize=Vector2.new(196,196)
    gui.LightInfluence=0
    gui.Brightness=1.15
    gui.MaxDistance=88
    gui.Parent=face
    table.insert(state.Charms,{Group=g,Frame=canvas(gui,.56),Angle=piece:GetAttribute("Angle"),Radius=piece:GetAttribute("Radius"),
     Height=piece:GetAttribute("Height"),Speed=piece:GetAttribute("Speed")})
   end
  elseif piece.Name=="ability_lantern"then
   local g,pivot=group(piece)
   table.insert(state.Lanterns,{Group=g,Rest=pivot})
  end
 end
 for i,charm in state.Charms do icon(charm,shown[(i-1)%#shown+1])end
 for _,name in {"WaterLight","GalaxyLight","FrontLight"}do
  local anchor=station:FindFirstChild(name)
  local light=anchor and anchor:FindFirstChildWhichIsA("Light")
  if light then table.insert(state.Lights,{light,light.Brightness})end
 end
 -- One reusable floating icon for the ability that was just rolled.
 local anchor=Instance.new("Part")
 anchor.Name="Reveal"
 anchor.Size=V(.1,.1,.1)
 anchor.Anchored=true
 anchor.CanCollide=false
 anchor.CanTouch=false
 anchor.CanQuery=false
 anchor.CastShadow=false
 anchor.Transparency=1
 anchor.CFrame=frame*CF(0,6.9,-3.9)
 local gui=Instance.new("BillboardGui")
 gui.Name="Ability"
 gui.Size=UDim2.fromScale(2.7,2.7)
 gui.LightInfluence=0
 gui.Brightness=1.4
 gui.MaxDistance=88
 gui.Enabled=false
 gui.Parent=anchor
 anchor.Parent=station
 state.Reveal={Part=anchor,Gui=gui,Frame=canvas(gui,1)}
 return state
end

local function put(state,g,cf)
 for _,row in g do state.Frames[row[1]]=cf*row[2]end
end
local function about(point,rotation)
 return CF(point)*rotation*CF(-point)
end

-- Writes every part position. "still" is the Reduced motion pose.
local function pose(state,clock,still)
 local f=state.Frame
 local surge=state.Surge
 local function wave(period,offset)
  return still and 0 or math.sin(clock*math.pi*2/period+(offset or 0))
 end
 put(state,state.Groups.water,f*ANG(0,state.Water,0))
 local bob=wave(5.2)*.22+(still and 0 or surge*1.1)
 local lift=f*CF(0,bob,0)*about(BALLOON,ANG(math.rad(wave(6.1,1)*1.6),0,math.rad(wave(7.3)*1.6)))
 put(state,state.Groups.balloon,lift)
 put(state,state.Groups.galaxy,lift*about(GALAXY,CFrame.fromAxisAngle(GALAXY_AXIS,state.Galaxy)))
 put(state,state.Groups.shards,f*CF(0,wave(6.5,2)*.13+(still and 0 or surge*.3),0)*ANG(0,state.Shards,0))
 local camera=workspace.CurrentCamera
 local eye=camera and camera.CFrame.Position
 for i,charm in state.Charms do
  local a=charm.Angle+math.rad(charm.Speed)*state.Orbit
  local r=charm.Radius+(still and 0 or surge*.35)
  local at=(f*CF(math.cos(a)*r,charm.Height+wave(3.9,i*1.7)*.16+(still and 0 or surge*.5),-math.sin(a)*r)).Position
  local centre=V(f.Position.X,at.Y,f.Position.Z)
  -- Medallions turn to the viewer so their icons stay readable from every side.
  local look=not still and eye and V(eye.X,at.Y,eye.Z) or at+(at-centre)
  if (look-at).Magnitude<.5 then look=at+(at-centre)end
  put(state,charm.Group,CFrame.lookAt(at,look)*ANG(0,math.rad(wave(4.7,i)*7),math.rad(wave(5.9,i*2)*4)))
 end
 for i,lantern in state.Lanterns do
  put(state,lantern.Group,lantern.Rest*ANG(math.rad(wave(4.6,i*2)*4),0,math.rad(wave(5.7,i)*3)))
 end
 workspace:BulkMoveTo(state.Parts,state.Frames,Enum.BulkMoveMode.FireCFrameChanged)
end

local function reveal(state,root,result,age,still)
 local item=state.Reveal
 if not result then
  if item.Gui.Enabled then item.Gui.Enabled=false end
  return
 end
 icon(item,result.Id,false)
 local rise=still and 1 or math.clamp(age/1.1,0,1)
 rise=1-(1-rise)^3
 -- Between the balloon and the player, whichever side they stand on.
 local flat=(root.Position-state.Frame.Position)*V(1,0,1)
 local side=flat.Magnitude>.5 and flat.Unit or state.Frame.LookVector
 local float=still and 0 or math.sin(age*2.4)*.1
 item.Part.Position=state.Frame.Position+side*(1.2+2.8*rise)+V(0,2.6+5*rise+float,0)
 local out=math.clamp((FRESH-age)/.35,0,1)
 local size=2.7*(still and 1 or (.25+.75*rise)*out)
 item.Gui.Size=UDim2.fromScale(size,size)
 item.Gui.Enabled=true
end

function View.step(ui,station,root,dt)
 local frame=station:GetAttribute("FountainFrame")
 if not frame then return end
 local distance=(root.Position-frame.Position).Magnitude
 if distance>FAR then
  if View.State and View.State.Reveal.Gui.Enabled then View.State.Reveal.Gui.Enabled=false end
  return
 end
 local state=View.State
 if not state or state.Station~=station then
  state=bind(station)
  if not state then return end
  View.State=state
 end
 state.Wait+=dt
 if distance>NEAR and state.Wait<1/20 then return end
 dt=math.min(state.Wait,.1)
 state.Wait=0
 local clock=os.clock()
 local still=Motion.Reduced()
 local result=ui.AbilityLab and ui.AbilityLab.Last
 local age=result and clock-result.Time or math.huge
 local fresh=age<FRESH
 state.Surge+=((fresh and 1 or 0)-state.Surge)*(1-math.exp(-dt*(fresh and 3.2 or 1.4)))
 if state.Surge<.002 then state.Surge=0 end
 if state.Surge~=state.Lit then
  state.Lit=state.Surge
  for _,row in state.Lights do row[1].Brightness=row[2]*(1+1.5*state.Surge)end
 end
 reveal(state,root,fresh and result or nil,age,still)
 if still then
  -- One quiet pose, then no more part updates until the setting changes.
  if not state.Still then
   state.Still=true
   pose(state,clock,true)
  end
  return
 end
 state.Still=false
 local haste=1+4*state.Surge
 state.Water-=math.rad(26)*dt*haste
 state.Galaxy-=math.rad(20)*dt*haste
 state.Shards+=math.rad(4)*dt*haste
 state.Orbit+=dt*(1+3*state.Surge)
 pose(state,clock,false)
 if clock>state.NextSwap and #state.Charms>0 then
  state.NextSwap=clock+SWAP
  local i=state.Swaps%#state.Charms+1
  state.Swaps+=1
  -- Seven medallions share nine icons. Stepping by seven keeps neighbours different.
  icon(state.Charms[i],shown[(#state.Charms+state.Swaps-1)%#shown+1],true)
 end
 if FX.Runtime and distance<38 and clock>(state.NextSpark or 0)then
  state.NextSpark=clock+(fresh and .16 or .7)
  local a=clock*2.3
  FX.Runtime:emit("Star",(state.Frame*CF(math.cos(a)*2.6,2.7,math.sin(a)*2.6)).Position,
   Color3.fromHex(fresh and "FFE08A" or "9CF3E6"),2,1.8,.25,.9,Vector3.yAxis,{Light=.5})
 end
end
return View
