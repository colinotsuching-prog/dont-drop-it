-- Phantom's spectral fire is shared by the menu and awakened character.
-- Generation happens once. Every animation frame only moves existing layers.
local make=require(script.Parent.UITheme).make
local Aura={}
local center=Vector2.new(.5,.5)
local rel,hex=UDim2.fromScale,Color3.fromHex
local colors={Mist=hex("009825"),Edge=hex("5DFF0D"),Hot=hex("CAFF3C"),Tip=hex("EBFF94")}
local soft,flame,attempted

local function mask(w,h,sample)
 local image=game:GetService("AssetService"):CreateEditableImage({Size=Vector2.new(w,h)})
 if not image then return end
 local pixels=buffer.create(w*h*4)
 for y=0,h-1 do
  for x=0,w-1 do
   local a=math.clamp(sample((x+.5)/w,(y+.5)/h),0,1)
   buffer.writeu32(pixels,4*(y*w+x),0xffffff+math.round(255*a)*0x1000000)
  end
 end
 image:WritePixelsBuffer(Vector2.zero,image.Size,pixels)
 return image
end

local function prepare()
 if attempted then return end
 attempted=true
 if game.ReplicatedStorage.DontDrop:GetAttribute("DDNativeVisuals") then return end
 -- Clients with no editable-image budget can use the bundled Roblox sprites.
 pcall(function()
  soft=mask(80,80,function(u,v)
   local r=math.sqrt((u-.5)^2+(v-.5)^2)*2
   local a=math.clamp(1-r,0,1)
   return a*a*(3-2*a)
  end)
  flame=mask(96,192,function(u,v)
   -- Three scales of warped noise separate a single taper into wispy tips.
   local x=(u-.5)*2
   local bend=.17*math.sin(v*9-.7)+.07*math.sin(v*20)
   local j=x+bend+.33*math.noise(x*1.7,v*4.1,7.38)
   local f=math.noise(j*5,v*3.3,5.8)+.44*math.noise(j*14,v*7,2.6)
   local distance=math.abs(j+.12*f)
   local envelope=math.sin(v*math.pi)^.65
   local width=(.075+.53*v)*envelope
   local hot=math.clamp(1-distance/(.025+width),0,1)
   local core=math.max(0,hot+.67*f-(1-v)^3)
   local haze=math.exp(-5*distance*distance)*.31
   return (core*1.36+haze)*envelope*math.clamp((1-math.abs(x))*5,0,1)
  end)
 end)
end

local function sprite(layer,name,maskImage,fallback,color,z)
 local label=make("ImageLabel",{Name=name,AnchorPoint=center,BackgroundTransparency=1,
  ImageColor3=color,ZIndex=layer.ZIndex+z},layer)
 if maskImage then label.ImageContent=Content.fromObject(maskImage)
 else label.Image="rbxasset://textures/particles/"..fallback.."_main.dds" end
 return label
end

local function field(parent,low)
 prepare()
 local layer=make("Frame",{Name="SpectralFire",
  BackgroundTransparency=1,AnchorPoint=center},parent)
 local haze=sprite(layer,"Haze",soft,"forcefield_glow",colors.Mist,1)
 haze.Position=rel(.5,.55)
 local plumes={}
 local count=low and 3 or 6
 for _,side in {-1,1} do
  for j=1,count do
   local i=(j-1)/count
   local label=sprite(layer,"Flame",flame,"fire",colors.Edge,2)
   local gradient=make("UIGradient",{Rotation=90,Color=ColorSequence.new({
    ColorSequenceKeypoint.new(0,colors.Mist),ColorSequenceKeypoint.new(.43,colors.Edge),
    ColorSequenceKeypoint.new(.72,colors.Hot),ColorSequenceKeypoint.new(1,colors.Edge)})},label)
   label.ImageColor3=Color3.new(1,1,1)
   table.insert(plumes,{Image=label,Side=side,Offset=i+(side==1 and .21 or 0),Gradient=gradient})
  end
 end
 local rim={}
 for _,side in {-1,1} do
  for i=1,3 do
   local s=sprite(layer,"Light",soft,"forcefield_glow",i==2 and colors.Tip or colors.Hot,3)
   table.insert(rim,{Image=s,Side=side,Index=i})
  end
 end
 local motes={}
 if not low then
  for i=1,12 do
   motes[i]=sprite(layer,"Drift",soft,"sparkles",i%2==0 and colors.Hot or colors.Edge,4)
  end
 end

 return function(x,y,width,height,t,power)
  local q=math.clamp(power,0,1)
  local scale=.89+.11*q+.02*math.sin(t*3.3)
  layer.Position=rel(x,y)
  layer.Size=rel(width*scale,height*scale)
  haze.Size=rel(1.45,1.38)
  haze.ImageTransparency=.43-.27*q
  for _,row in plumes do
   local side,k=row.Side,row.Offset
   local phase=(t*.46+k)%1
   local pulse=math.sin(phase*math.pi)
   local sway=math.sin(t*3.1+k*17+side)
   local arc=.135+.27*pulse^.8+.029*sway
   local node=row.Image
   node.Position=rel(.5+side*arc,.90-.78*phase)
   node.Rotation=side*(37-77*phase+9*sway)
   node.Size=rel(.27+.12*pulse+.028*sway,.48+.20*pulse+.08*sway)
   node.ImageTransparency=1-(.59+.41*q)*pulse^.85
   row.Gradient.Offset=Vector2.new(0,sway*.08)
  end
  for _,row in rim do
   local j,side=row.Index,row.Side
   local beam=row.Image
   local f=math.sin(t*3+j*2.8+side)
   beam.Position=rel(.5+side*((j==2 and .35 or .255)+.023*f),.57+(j-2)*.263+.025*f)
   beam.Size=rel(.45,.47+.065*f)
   beam.ImageTransparency=.49-.23*q+.09*f
  end
  for i,mote in motes do
   local u=(t*(.35+.04*(i%4))+i*.38197)%1
   local a=math.sin(math.pi*u)
   local w=.007+.014*a
   local side=i%2==0 and -1 or 1
   mote.Position=rel(.5+side*(.29+.19*a+.068*math.sin(t*3.1+i*7)),.99-u)
   mote.Size=rel(w,w*2.25)
   mote.ImageTransparency=1-a*q
   mote.Rotation=side*(23-46*u)
  end
 end
end

-- Project the same effect into the menu's transparent camera and the match.
-- Size from body parts only so oversized accessories cannot inflate the aura.
local function surround(rig,canvas,low)
 local root=rig:FindFirstChild("HumanoidRootPart")
 local parts={}
 for _,p in rig:GetChildren() do
  if p:IsA("BasePart") and p~=root and p.Transparency<1 then table.insert(parts,p) end
 end
 local draw=field(canvas,low)
 local started
 return function(origin,sx,sy,now,strength)
  started=started or now
  local x0,x1,y0,y1=math.huge,-math.huge,math.huge,-math.huge
  for _,p in parts do
   local cf=origin:ToObjectSpace(p.CFrame)
   local x,y=cf.X,cf.Y
   local w=cf:VectorToObjectSpace(Vector3.xAxis):Abs():Dot(p.Size)*.5
   local h=cf:VectorToObjectSpace(Vector3.yAxis):Abs():Dot(p.Size)*.5
   x0=math.min(x0,x-w);x1=math.max(x1,x+w)
   y0=math.min(y0,y-h);y1=math.max(y1,y+h)
  end
  if x1<=x0 or y1<=y0 then return end
  local h=y1-y0
  local w=math.max(x1-x0,h*.86)
  draw(.5+(x0+x1)*.5/sx,.5-(y0+y1)*.5/sy,w*1.31/sx,h*1.19/sy,now-started,strength)
 end
end
function Aura.preview(rig,canvas,low)
 local root=rig:FindFirstChild("HumanoidRootPart")
 local paint=surround(rig,canvas,low)
 return function(camera,t)
  local size=canvas.AbsoluteSize
  if size.X<1 or size.Y<1 or not root then return end
  local span=-camera.CFrame:PointToObjectSpace(root.Position).Z*2*math.tan(math.rad(camera.FieldOfView)*.5)
  if span>0 then paint(camera.CFrame,span*size.X/size.Y,span,t,1) end
 end
end
function Aura.new(rig,parent,low)
 local root=rig:FindFirstChild("HumanoidRootPart")
 if not root then return end
 local canvas=make("BillboardGui",{Name="BodyLight",Adornee=root,Size=rel(10,10),AlwaysOnTop=false,
  LightInfluence=0,Brightness=1.42,MaxDistance=64,ClipsDescendants=false,StudsOffset=Vector3.new(0,0,-.86)},parent)
 local paint=surround(rig,canvas,low)
 return function(camera,t,strength)
  if not camera or not root.Parent then return end
  local depth=(root.Position-camera.CFrame.Position):Dot(camera.CFrame.LookVector)
  local shown=depth>1.8 and depth<64 and root.LocalTransparencyModifier<.95
  if canvas.Enabled~=shown then canvas.Enabled=shown end
  if not shown then return end
  local span=10*depth/(depth+.86)
  paint(CFrame.new(root.Position)*camera.CFrame.Rotation,span,span,t,strength)
 end
end
return Aura
