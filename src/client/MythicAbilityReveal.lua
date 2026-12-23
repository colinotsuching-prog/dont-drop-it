-- Short Lab reveals. The server has already selected and equipped the card.
local Run=game:GetService("RunService")
local Theme=require(script.Parent.UITheme)
local Icons=require(script.Parent.UIIcons)
local Audio=require(script.Parent.AudioController)
local make,rel,hex=Theme.make,UDim2.fromScale,Color3.fromHex
local v=Vector2.new
local mid=v(.5,.5)
local white=hex("FFF8FF")
local function ease(t)
 t=math.clamp(t,0,1)
 return t*t*(3-2*t)
end
local function frame(parent,name,color,z)
 return make("Frame",{Name=name,AnchorPoint=mid,Position=rel(.5,.5),BackgroundColor3=color,ZIndex=z},parent)
end
local function text(parent,name,value,color,level)
 local label=make("TextLabel",{Name=name,Text=value,TextScaled=true,TextColor3=color,
  TextStrokeTransparency=.54,TextStrokeColor3=hex("140627"),BackgroundTransparency=1,
  FontFace=Font.fromName("Montserrat",Enum.FontWeight.Heavy,Enum.FontStyle.Italic),
  AnchorPoint=mid,ZIndex=level},parent)
 return label
end
local function line(node,a,b,width,alpha)
 local diff=b-a
 local c=(a+b)*.5
 node.Position=rel(c.X,c.Y)
 node.Size=rel(diff.Magnitude+.001,width)
 node.Rotation=math.deg(math.atan2(diff.Y,diff.X))
 node.BackgroundTransparency=math.clamp(1-alpha,0,1)
end
local function halo(parent,color,depth)
 local disk=frame(parent,"Wave",color,depth)
 Theme.corner(disk,4096)
 disk.BackgroundTransparency=1
 local stroke=Theme.stroke(disk,color,2,.15)
 make("UIGradient",{Rotation=65,Color=ColorSequence.new(color,white)},stroke)
 return function(t)
  disk.Visible=t>=0 and t<1
  if not disk.Visible then return end
  local d=.18+1.31*(1-(1-t)^2)
  disk.Size=rel(d,d)
  stroke.Thickness=1+4*(1-t)^3
  stroke.Transparency=.15+.85*t
 end
end

local function gravity(stage,art,low)
 local count=low and 12 or 23
 local paths={}
 for i=1,3 do
  local path={}
  for j=1,count do
   local color=hex("7430FE"):Lerp(i==2 and hex("F4A8FF") or white,(j/count)^2)
   path[j]=frame(stage,"Orbit",color,3)
  end
  paths[i]=path
 end
 local function point(t,i,u,scale)
  local angle=i*2.0944+t*(4.9+i*.48)+t*t*1.43+u*3.8
  local radius=(.58-.15*u+.035*i)*scale
  local x,y=math.cos(angle)*radius,math.sin(angle)*radius*.38
  return mid+v(x*.87+y*.49,y*.87-x*.49)
 end
 return function(t,hit)
  local collapse=ease((t-.52)/.41)
  local radius=1.45-.87*collapse+.41*hit
  for i,path in paths do
   local last=point(t,i,0,radius)
   for j,edge in path do
    local u=j/count
    local current=point(t,i,u,radius)
    line(edge,last,current,.002+.013*u^2,(.15+.85*u)*(1-.4*hit))
    last=current
   end
  end
  art.Position=rel(.5,.5)
  art.Rotation=-140*(1-ease(t/1.12))+math.sin(t*4)*5
  return .15+.31*ease(t/.66)-.15*collapse+.30*hit
 end
end

local function ricochet(stage,art)
 local nodes={v(-.18,.67),v(.58,.29),v(.18,.54),v(.81,.38),v(.31,.68),v(.64,.59),mid}
 local path={}
 for i=1,#nodes-1 do
  path[i]={frame(stage,"Shock",hex("FF1685"),2),frame(stage,"Slash",hex("FFEBF9"),3)}
 end
 local last=0
 return function(t,hit)
  local travel=math.min(1,t/.91)^1.24*#path
  local step=math.min(#path,math.floor(travel)+1)
  if last~=step then Audio:play("Click",nil,.32,1.35+step*.12);last=step end
  for i,pair in path do
   local u=math.clamp(travel-i+1,0,1)
   local from=nodes[i]
   local to=from:Lerp(nodes[i+1],u)
   local alpha=u==0 and 0 or (1-ease((travel-i)/4))*(1-hit)
   line(pair[1],from,to,.037,.59*alpha)
   line(pair[2],from,to,.009,.94*alpha)
  end
  local pos=nodes[step]:Lerp(nodes[step+1],travel-step+1)
  art.Position=rel(pos.X,pos.Y)
  art.Rotation=math.sin(travel*math.pi)*21
  return .15+.14*t+.32*hit
 end
end

return function(layer,def,done,settings)
 local chaos=def.Id=="ChaosHit"
 local accent=hex(chaos and "FF4995" or "AB83FF")
 local low=settings.LowEffects
 local root=make("CanvasGroup",{Name=def.Id.."Reveal",Size=rel(1,1),BackgroundTransparency=1,
  ZIndex=70,Active=true,GroupTransparency=1},layer)
 local backdrop=frame(root,"Dusk",white,1)
 backdrop.Size=rel(1,1)
 make("UIGradient",{Color=ColorSequence.new({
  ColorSequenceKeypoint.new(0,hex("080823")),ColorSequenceKeypoint.new(.5,hex(chaos and "551440" or "2F1861")),
  ColorSequenceKeypoint.new(1,hex("06051E"))}),Rotation=chaos and 43 or 67},backdrop)
 local stage=frame(root,"Stage",white,2)
 stage.BackgroundTransparency=1
 local art=frame(stage,"Reward",white,6)
 art.BackgroundTransparency=1
 Icons.add(art,Icons.AbilityNames[def.Id],rel(0,0),rel(1,1))
 local title=text(root,"Title",def.Name:upper(),white,9)
 title.Size=rel(.8,.093)
 title.Rotation=-3
 make("UIGradient",{Color=ColorSequence.new(white,accent:Lerp(white,.34)),Rotation=90},title)
 local tag=text(root,"Tier","M Y T H I C",accent:Lerp(white,.49),9)
 tag.Position=rel(.5,.109)
 tag.Size=rel(.61,.052)
 local paint=chaos and ricochet(stage,art) or gravity(stage,art,low)
 local wave=halo(stage,accent,4)
 local trail=halo(stage,white,4)
 local pieces={}
 for i=1,low and 17 or 44 do
  pieces[i]=frame(stage,"Fragment",i%4==0 and white or accent,5)
 end
 local start,impact=os.clock(),false
 local link
 local function cancel()
  if link then link:Disconnect();link=nil end
  root:Destroy()
 end
 local function draw(t)
  local span=math.min(layer.AbsoluteSize.X,layer.AbsoluteSize.Y)
  stage.Size=UDim2.fromOffset(span,span)
  local hit=ease((t-.89)/.17)
  local release=math.clamp((t-.89)/.72,0,1)
  if t>=.9 and not impact then
   impact=true
   Audio:play("HitBass",nil,.73,chaos and .89 or .58)
   Audio:play("Perfect",nil,.29,chaos and 1.57 or .86)
  end
  local size=paint(t,hit)-.065*ease((t-1.06)/.25)
  art.Size=rel(size,size)
  wave((t-.89)/.67)
  trail((t-.98)/.47)
  for i,node in pieces do
   local f=(i*47%79)/79
   local theta=2.4*i+(chaos and 0 or 1.9*t+2.8*t*t)
   local dir=v(math.cos(theta),math.sin(theta))
   local r=(.45+f*.55)*(1-ease(t/.96))
   if chaos then r=.13+((t*.65+f)%.95) end
   local mass=1-(1-release)^3
   r=r*(1-hit)+(.32+f*.54)*mass
   local tilt=chaos and dir or v(-dir.Y,dir.X):Lerp(dir,hit)
   local a=mid+dir*r
   local len=(.01+.04*f)+(chaos and .09 or .027)*(1-release)
   line(node,a,a+tilt*len,.002+.006*f,(.35+.58*f)*(1-release*.86))
  end
  title.Position=rel(.5,1.03-.161*hit)
  title.TextTransparency=1-hit
  root.GroupTransparency=math.max(1-ease(t/.14),ease((t-1.41)/.19))
 end
 Audio:play(chaos and "Dash" or "Charge",nil,.31,chaos and 1.6 or .65)
 link=Run.RenderStepped:Connect(function()
  if not root.Parent or not layer:IsDescendantOf(game) then cancel();return end
  local t=os.clock()-start
  if t>=1.6 then cancel();done();return end
  local ok,msg=pcall(draw,t)
  if not ok then cancel();warn("Ability animation",msg);done() end
 end)
 return cancel
end
