-- Temporary Studio Script; runs against the real server modules and avatar.
local Shared=game.ReplicatedStorage.DontDrop
local Rules=require(Shared.Rules);local C=require(Shared.Config)
local Server=game.ServerScriptService.DontDropServer
local Physics=require(Server.BalloonPhysics);local Round=require(Server.RoundManager)
local results={Passed=0,Failures={},Shots={}}
local function check(name,ok,detail)
 if ok then results.Passed+=1 else table.insert(results.Failures,{Name=name,Detail=tostring(detail)}) end
end
local player=game.Players:GetPlayers()[1]
while not player.Character or not player.Character:GetAttribute("DDStandardAvatar") do task.wait(.1) end
local root=player.Character.HumanoidRootPart
local old,anchored=root.CFrame,root.Anchored
local fixture=Instance.new("Folder");fixture.Name="MotionPhysicsFixture";fixture.Parent=workspace
local ok,err=xpcall(function()
 for _,height in ipairs({1.5,3.8,7}) do
  for _,power in ipairs({0,.5,1}) do
   for _,pitch in ipairs({0,45,90}) do
    local angle=math.rad(pitch);local aim=Rules.cameraShotDirection(Vector3.new(math.cos(angle),math.sin(angle),0))
    local speed=Rules.speed(power,0,0);local v=Rules.hitVelocity(aim,speed,height,3.8)
    check("Shot retains charge speed",math.abs(v.Magnitude-speed)<.001)
    check("Shot never travels behind facing",v.X>=-.001 and math.abs(v.Z)<.001)
    check("Upward aim stays upward",v.Y>=aim.Y*speed-.001)
    local y,apex,time=height,height,0
    while time<14 and (time==0 or y>C.BalloonRadius) do
     v=Rules.balloonVelocity(v,Vector3.new(0,-C.Gravity,0),C.FixedStep)
     y+=v.Y*C.FixedStep;apex=math.max(apex,y);time+=C.FixedStep
    end
    check("Flight rises above chest before falling",apex>=3.8+C.BalloonRadius+C.HitChestClearance-.03,apex)
    check("Flight still falls to the ground",y<=C.BalloonRadius and time<14,time)
    if pitch==0 then table.insert(results.Shots,{Height=height,Power=power,Apex=apex,AirTime=time,FallSpeed=-v.Y}) end
   end
  end
  task.wait()
 end
 local v=Vector3.zero
 for _=1,1200 do v=Rules.balloonVelocity(v,Vector3.new(0,-C.Gravity,0),C.FixedStep)end
 check("Natural descent approaches nine studs per second",-v.Y>8.5 and -v.Y<9.1,v.Y)
 check("Gravity flip can still rise",Rules.balloonVelocity(Vector3.zero,Vector3.new(0,C.Gravity*.6,0),.1).Y>0)
 local floor=Instance.new("Part");floor.Anchored=true;floor.Size=Vector3.new(160,1,120);floor.Position=Vector3.new(0,-.5,0);floor:SetAttribute("DropFloor",true);floor.Parent=fixture
 local landed,invalid=false,false
 local ball=Physics.new(fixture,function(_,bad)landed=true;invalid=bad==true end,function()end)
 ball:launch(Vector3.new(0,4,0),Rules.hitVelocity(Vector3.xAxis,C.MinSpeed,4,3.8))
 for i=1,1200 do if not ball.Active then break end;ball:step(C.FixedStep);if i%120==0 then task.wait()end end
 check("Real spherecast detects the floor after glide",landed and not invalid and not ball.Active,tostring(ball.Position))
 floor:Destroy()
 root.Anchored=true;root.CFrame=CFrame.new(0,3.5,0)
 local current=Physics.new(fixture,function()end,function()end)
 local entry={Alive=true,Hits=0,Perfect=0,ChargeStart=workspace:GetServerTimeNow()-.01}
 current:launch(Vector3.new(0,1.6,-3),Vector3.new(0,-6,0))
 local initial=current.Position;local contact,hit
 local launch=current.launch
 current.launch=function(self,position,velocity)contact=position;return launch(self,position,velocity)end
 local fake=setmetatable({Phase="Playing",RoundId=987,Rally=0,Longest=0,Entries={[player]=entry},Receiver=player,Balloon=current,StartedAt=workspace:GetServerTimeNow(),
  Remote={FireAllClients=function(_,kind,data)if kind=="Effect" and data.Kind=="Hit" then hit=data end end},
  sendClient=function()end,broadcast=function()end,selectTarget=function()return player end},{__index=Round})
 fake:release(player,Vector3.new(0,0,-1),current.Flight)
 task.wait(C.ContactDelay+.15)
 check("Actual release accepts a low flat save",entry.Hits==1 and hit~=nil)
 check("Actual release never teleports the balloon",contact~=nil and (contact-initial).Magnitude<.0001,contact)
 check("Actual release adds chest-clearing upward velocity",current.Velocity.Y>=C.MinimumHitLift,current.Velocity.Y)
 check("Impact direction matches outgoing flight",hit and hit.Direction:Dot(current.Velocity.Unit)>.999)
 local World=require(Server.World)
 World.loadMap("Classroom")
 root.Anchored=false
 require(Server.TraversalQA).run(Round,{player},check)
end,debug.traceback)
if not ok then table.insert(results.Failures,{Name="Runtime",Detail=err})end
fixture:Destroy();root.CFrame=old;root.Anchored=anchored;root.AssemblyLinearVelocity=Vector3.zero
workspace:SetAttribute("DontDropMotionQA",game:GetService("HttpService"):JSONEncode(results))
