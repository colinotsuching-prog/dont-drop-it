-- Run in Studio Play on the server. The isolated solver touches no live match.
local run=game:GetService("RunService")
assert(run:IsStudio() and run:IsServer() and run:IsRunning())
local shared=game.ReplicatedStorage.DontDrop
local C=require(shared.Config)
local Rules=require(shared.Rules)
local Physics=require(game.ServerScriptService.DontDropServer.BalloonPhysics)
local report={Passed=0,Failures={},Seconds={}}
local function check(name,value)
 if value then report.Passed+=1 else table.insert(report.Failures,name) end
end
local origin=Vector3.new(-680,100,0)
local V,up=Vector3.new,Vector3.yAxis
local geometry=Instance.new("Folder")
geometry.Name="SurfaceSlideTest"
geometry:SetAttribute("ArenaOrigin",origin)
geometry.Parent=workspace
local function part(name,pos,size,floor,yaw)
 local p=Instance.new("Part")
 p.Name=name;p.Anchored=true;p.Size=size;p.Transparency=1
 p.CFrame=CFrame.new(origin+pos)*CFrame.Angles(0,yaw or 0,0)
 p:SetAttribute("DropFloor",floor==true)
 p.Parent=geometry
 return p
end
local function simulate(start,velocity,stopOnBounce)
 local result={Scores=0}
 local ball=Physics.new(geometry,function(hit,out)
  result.Scores+=1
  result.Floor=hit and hit.Instance
  result.Out=out
 end,function(hit,_,v)
  if result.Prop then return end
  result.Prop=hit.Instance
  result.Rebound=v
 end)
 ball:launch(start,velocity)
 for _=1,math.ceil(7/C.FixedStep) do
  ball:step(C.FixedStep)
  if not ball.Active or (stopOnBounce and result.Prop) then break end
 end
 result.Time=ball.Age
 return result
end
local function drop(prop,offset,floor,heading)
 local start=prop.Position+offset+up*(prop.Size.Y*.5+C.BalloonRadius)
 local r=simulate(start,Vector3.zero)
 report.Seconds[prop.Name]=math.round(r.Time*100)/100
 check(prop.Name.." first contact",r.Prop==prop)
 check(prop.Name.." lateral motion",r.Rebound and V(r.Rebound.X,0,r.Rebound.Z).Magnitude>=4)
 if heading then check(prop.Name.." free edge",r.Rebound and r.Rebound:Dot(heading)>4) end
 check(prop.Name.." real floor once",r.Floor==floor and r.Scores==1 and not r.Out)
 return r
end
local ok,message=xpcall(function()
 local floor=part("Floor",V(0,-.5,0),V(96,1,96),true)
 local desk=part("Rotated desk",V(0,2,0),V(12,4,8),false,.63)
 local edge=desk.CFrame.LookVector
 drop(desk,edge*2+up*.02,floor,edge)
 desk.CFrame=CFrame.new(origin+V(0,2,0))
 desk.Name="Wall counter"
 local wall=part("Wall",V(0,6,-4.5),V(16,12,1))
 drop(desk,V(0,.25,-1.5),floor,Vector3.zAxis)
 wall:Destroy()
 desk.Name="Paired counter"
 local neighbor=part("Neighbor",V(0,2,-8),V(12,4,8))
 drop(desk,V(0,.25,-1.5),floor,Vector3.zAxis)
 neighbor:Destroy()
 local fast=V(21,-6,3)
 local launch=origin+up*(4+C.BalloonRadius+.02)
 local r=simulate(launch,fast,true)
 local original=Rules.reflect(Rules.balloonVelocity(fast,-up*C.Gravity,C.FixedStep),up,C.Restitution)
 check("Fast bounce unchanged",r.Prop==desk and (r.Rebound-original).Magnitude<.01)
 local bare=simulate(origin+V(18,6,0),Vector3.zero)
 check("Bare floor scores immediately",bare.Floor==floor and bare.Scores==1 and not bare.Prop)
 geometry:ClearAllChildren()

 -- Use the shipping collision dimensions, including neighboring shelving.
 local targets={}
 for _,row in ipairs(require(shared.CollisionData).Supermarket) do
  local p=part(row.name,V(table.unpack(row.p))*1.08,V(table.unpack(row.s))*1.08,row.floor,row.yaw)
  if row.floor then floor=p end
  targets[row.name]=targets[row.name] or p
 end
 drop(targets["Produce island"],up*.02,floor)
 drop(targets["Tall juice shelving"],V(.5,.35,0),floor,-Vector3.xAxis)
 drop(targets["Tall rear produce display"],V(0,.35,-.5),floor,Vector3.zAxis)
 drop(targets["Checkout counter"],up*.02,floor)
end,debug.traceback)
geometry:Destroy()
if not ok then table.insert(report.Failures,message) end
return game:GetService("HttpService"):JSONEncode(report)
