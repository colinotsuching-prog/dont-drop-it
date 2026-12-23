-- Actual balloon meshes and split controller; isolated from the live round.
local p=game.Players.LocalPlayer
local client=p.PlayerScripts:WaitForChild("DontDropClient")
local Visual=require(client.BalloonVisual);local Split=require(client.BalloonSplitController)
local result={Passed=0,Failures={}}
local function check(name,ok,value)if ok then result.Passed+=1 else result.Failures[#result.Failures+1]={Name=name,Detail=tostring(value)}end end
local stage=Instance.new("Folder");stage.Name="SplitClientQAFixture";stage.Parent=workspace
local controller=Split.new(stage)
local balloon=Visual.create(stage,"Watermelon");balloon:SetAttribute("Ready",true)
local position=Vector3.new(0,30,-1200);local now=workspace:GetServerTimeNow()
local walls=Instance.new("Folder");walls.Name="SplitWalls";walls.Parent=stage
local wall=Instance.new("Part");wall.Anchored=true;wall.CanCollide=false;wall.CanQuery=true
wall.Size=Vector3.new(1,30,160);wall.Position=position+Vector3.new(-11,0,-30);wall.Parent=walls
local state={Id="test:1",Started=now,Until=now+4,Right=Vector3.xAxis,Collision=walls,QueryOnly=true,
 Origin=position,Velocity=Vector3.new(0,9,-23),FloorY=24}
local function render(age,pos)
 Visual.animate(balloon,CFrame.new(pos)*CFrame.Angles(0,.4,0),Vector3.new(.95,1.1,.95),now+age)
 controller:update(balloon,pos,true,state,now+age)
end
local ok,err=xpcall(function()
 controller:update(balloon,position,true,state,now+.1,now-.02)
 check("No decoy before the visible contact",#controller.Copies==0)
 render(0,position)
 check("Exactly two full balloon copies",#controller.Copies==2)
 local copies=controller.Copies;local left,right=copies[1].Model,copies[2].Model
 check("Decoys start on the original",left:GetAttribute("Center")==position and right:GetAttribute("Center")==position)
 render(.3,position)
 local a,b=left:GetAttribute("Center"),right:GetAttribute("Center")
 check("Copies split to opposite sides at different heights",a.X< -3 and b.X>3 and b.Y>a.Y+.8)
 check("Copies follow different headings",math.abs(a.Z-b.Z)>1)
 local parts=0
 for _,copy in ipairs(copies)do
  check("Copies are marked harmless",copy.Model:GetAttribute("HarmlessBalloonCopy")==true)
  for _,pair in ipairs(copy.Parts)do local source,part=pair.Source,pair.Part;parts+=1
   check("Copy cannot collide, touch, or enter queries",not part.CanCollide and not part.CanTouch and not part.CanQuery and part.Anchored)
   local geometry=if source:IsA("MeshPart")then part.MeshContent==source.MeshContent else part:FindFirstChildOfClass("SpecialMesh")~=nil
   check("Copy matches balloon mesh, skin and opacity",geometry and part.Color==source.Color and part.Transparency==source.Transparency and part:GetAttribute("OriginalSize")==source:GetAttribute("OriginalSize"))
  end
 end
 result.CopyParts=parts
 local moved=position+Vector3.new(12,-6,7);render(.3,moved)
 check("Original motion cannot drag either copy",left:GetAttribute("Center")==a and right:GetAttribute("Center")==b)
 local impact={}
 local last={a,b}
 local prevDY={0,0}
 local wallBounce=false
 for i=19,222 do
  render(i/60,moved)
  for index,copy in ipairs(copies) do
   local point=copy.Model:GetAttribute("Center")
   local delta=point-last[index]
   assert(point.Y>=25.94 and point.X>=-9.2 and delta.Magnitude<.65,"Escaped stage or snapped")
   if prevDY[index]<0 and delta.Y>0 then impact[index]=impact[index] or i/60 end
   if index==1 and point.X< -7 and delta.X>0 then wallBounce=true end
   last[index],prevDY[index]=point,delta.Y
  end
 end
 check("Query-only training boundaries reflect the flight",wallBounce)
 check("Each copy bounces at a different time",impact[1] and impact[2] and impact[2]-impact[1]>.2)
 result.FirstBounces=impact
 render(3.9,moved);check("Copies remain until four seconds",#controller.Copies==2 and left.Parent~=nil and right.Parent~=nil)
 local visibleBody;for _,pair in ipairs(copies[1].Parts)do if pair.Source:GetAttribute("BalloonBody")then visibleBody=pair;break end end
 check("Copies dissolve just before expiry",visibleBody.Part.Transparency>visibleBody.Source.Transparency and visibleBody.Part.Transparency<1)
 render(4,moved);check("Both copies disappear at four seconds",#controller.Copies==0 and left.Parent==nil and right.Parent==nil)
 check("Original balloon remains intact",balloon.Parent==stage and balloon:GetAttribute("Skin")=="Watermelon")
 state={Id="test:2",Started=now,Until=now+4,Right=Vector3.zAxis};render(.3,position)
 controller:update(balloon,position,false,state,now+.4);check("Round end hides and cleans copies",#controller.Copies==0)
 render(.5,position);controller:update(balloon,position,true,nil,now+.6);check("Fresh serve clears split state",#controller.Copies==0)
 state={Id="test:3",Started=now,Until=now+4,Right=Vector3.xAxis};render(.5,position)
 local old=controller.Copies[1].Model;state={Id="test:4",Started=now,Until=now+4,Right=Vector3.zAxis};render(.6,position)
 check("A newer split replaces copies instead of stacking",#controller.Copies==2 and old.Parent==nil)
end,debug.traceback)
if not ok then result.Failures[#result.Failures+1]={Name="Runtime",Detail=err}end
controller:clear();stage:Destroy()
workspace:SetAttribute("DontDropBalloonSplitClientQA",game.HttpService:JSONEncode(result))
return result
