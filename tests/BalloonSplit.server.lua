-- Isolated integration fixture. Never starts/stops the live round or changes profiles.
local Server=game.ServerScriptService.DontDropServer
local Shared=game.ReplicatedStorage.DontDrop
local Round=require(Server.MatchSession)
local Physics=require(Server.BalloonPhysics)
local Ability=require(Server.AbilityService)
local C=require(Shared.Config)
local player=game.Players:GetPlayers()[1]
while not player or not player.Character or not player.Character:GetAttribute("DDStandardAvatar")do task.wait(.1);player=game.Players:GetPlayers()[1]end
local character=player.Character;local root=character.HumanoidRootPart
local originalCF,originalAnchored=root.CFrame,root.Anchored
local report={Passed=0,Failures={}}
local function check(name,condition,detail)
 if condition then report.Passed+=1 else report.Failures[#report.Failures+1]={Name=name,Detail=tostring(detail)}end
end
local function near(a,b)return math.abs(a-b)<.005 end
local fixture=Instance.new("Folder");fixture.Name="TemporarySplitFixture";fixture.Parent=workspace
local floor=Instance.new("Part");floor.Name="Original balloon floor";floor.Size=Vector3.new(70,1,60);floor.Position=Vector3.new(0,14.5,0);floor.Anchored=true;floor:SetAttribute("DropFloor",true);floor.Parent=fixture
local events={};local floorCalls,eliminations=0,0;local entry,state,ball
local remote={FireAllClients=function(_,kind,data)events[#events+1]={Kind=kind,Data=data}end,FireClient=function(_,_,kind,data)events[#events+1]={Kind=kind,Data=data}end}
local function hit()
 entry.HitUntil=0;entry.ChargeStart=workspace:GetServerTimeNow()-.5*C.ChargeTime
 state:release(player,Vector3.new(0,0,-1),ball.Flight)
 task.wait(C.ContactDelay+.08)
end
local ok,err=xpcall(function()
 root.Anchored=true;root.CFrame=CFrame.new(0,25,0);root.AssemblyLinearVelocity=Vector3.zero
 entry={Alive=true,Hits=0,Perfect=0,AbilityUntil=0}
 ball=Physics.new(fixture,function(contact,outOfBounds)
  floorCalls+=1;state:floor(contact and contact.Position or nil,outOfBounds)
 end,function()end)
 ball:launch(root.Position+Vector3.new(0,1.8,-14),Vector3.zero)
 state=setmetatable({Phase="Playing",RoundId=917,Entries={[player]=entry},Receiver=player,Rally=0,Longest=0,StartedAt=workspace:GetServerTimeNow(),Balloon=ball,
  Data={Profiles={[player]={Data={Equipped="BalloonSplit",Owned={BalloonSplit=true}}}}},Remote=remote},{__index=Round})
 state.broadcast=function()end
 state.sendClient=function(_,who,kind,data)remote:FireClient(who,kind,data)end
 state.eliminate=function(_,who)eliminations+=1;check("Only original receiver is eliminated",who==player);entry.Alive=false end

 check("Balloon Split arms through the actual ability service",Ability.activate(state,player,Vector3.new(0,0,-1))==true)
 local armed=entry.Buff;local before=ball.Flight
 hit()
 check("A missed original leaves split armed",entry.Buff==armed and entry.Hits==0)
 check("A miss creates no split or new flight",state.SplitVisual==nil and ball.Flight==before)
 check("A miss alone does not eliminate",eliminations==0 and entry.Alive)

 ball.Position=root.Position+Vector3.new(0,1.8,-4)
 hit()
 local split=state.SplitVisual
 check("An accepted original hit consumes the armed split",entry.Hits==1 and entry.Buff==nil)
 check("Accepted split publishes visual state",type(split)=="table",split)
 assert(split,"Accepted split did not create state")
 local splitStarted,splitUntil=split.Started,split.Until
 check("Copies have exactly four seconds of life",near(split.Until-split.Started,4)and C.SplitDuration==4)
 check("Split identity belongs to the accepted flight",split.Id==tostring(state.RoundId)..":"..tostring(ball.Flight))
 check("Split side axis is horizontal and normalized",near(split.Right.Magnitude,1)and near(split.Right.Y,0))
 check("Copies share the exact launch",split.Origin==ball.Position and split.Velocity==ball.Velocity)
 check("Copies only sweep this fixture",split.Collision==fixture and not split.QueryOnly)
 local initialOrigin,initialVelocity=split.Origin,split.Velocity
 local physicalBalls=0;for _,value in pairs(state)do if type(value)=="table"and getmetatable(value)==Physics then physicalBalls+=1 end end
 check("Split retains one authoritative physics balloon",state.Balloon==ball and physicalBalls==1)
 check("Split creates no server-side collision balloons",#fixture:GetChildren()==1)

 -- Stand close enough to the right copy but outside the original's hit range.
 local right=ball.Position+split.Right*6+Vector3.new(0,2,-6)
 root.CFrame=CFrame.new(right+split.Right*6-Vector3.new(0,1.8,0))
 local from=root.Position+Vector3.new(0,1.8,0)
 check("Miss fixture is in copy range but outside original range",(from-right).Magnitude<C.HitRange and(from-ball.Position).Magnitude>C.HitRange)
 local hits,flight,position=entry.Hits,ball.Flight,ball.Position
 hit()
 check("Trying to hit a side copy awards no hit",entry.Hits==hits)
 check("Trying to hit a side copy cannot relaunch original",ball.Flight==flight and ball.Position==position)
 check("A side-copy miss leaves the existing split timer intact",state.SplitVisual==split and state.SplitVisual.Until==splitUntil)
 check("A side-copy miss causes no loss or floor event",eliminations==0 and floorCalls==0 and entry.Alive)

 root.CFrame=CFrame.new(ball.Position+Vector3.new(0,-1.8,4))
 hit()
 check("The middle original remains hittable during split",entry.Hits==hits+1 and ball.Flight==flight+1)
 check("A normal hit does not restart the four-second timer",state.SplitVisual==split and state.SplitVisual.Started==splitStarted and state.SplitVisual.Until==splitUntil)
 check("Second hit preserves each independent flight",split.Origin==initialOrigin and split.Velocity==initialVelocity)
 check("Split survives just before its expiry",state:splitState(split.Until-.001)==split)
 check("Split expires at exactly four seconds",state:splitState(split.Until)==nil and state.SplitVisual==nil)
 check("Expiry changes no score, flight or life",entry.Hits==hits+1 and ball.Flight==flight+1 and entry.Alive and eliminations==0)

 state.SplitVisual={Id="serve-clear",Started=workspace:GetServerTimeNow(),Until=workspace:GetServerTimeNow()+4,Right=Vector3.xAxis}
 state:serve(player)
 check("A fresh serve clears old copies",state.SplitVisual==nil)
 check("Serving keeps the same single physics balloon",state.Balloon==ball)

 -- Only this original simulated balloon can invoke the real floor-loss handler.
 ball:launch(Vector3.new(0,15+C.BalloonRadius+.4,0),Vector3.new(0,-10,0))
 for _=1,30 do if not ball.Active then break end;ball:step(1/60)end
 check("Original floor contact invokes exactly one callback",floorCalls==1,floorCalls)
 check("Original floor contact still loses the receiver's turn",eliminations==1 and not entry.Alive and not ball.Active)
 report.CopyLifetime=split.Until-split.Started;report.AuthoritativeBalloons=physicalBalls
end,debug.traceback)
if not ok then report.Failures[#report.Failures+1]={Name="Runtime",Detail=err}end
if root.Parent then root.CFrame=originalCF;root.Anchored=originalAnchored;root.AssemblyLinearVelocity=Vector3.zero end
fixture:Destroy()
workspace:SetAttribute("DontDropBalloonSplitServerQA",game.HttpService:JSONEncode(report))
return report
