-- Run in Studio Play Server. Real hit validation and physics launch, a private
-- avatar clone, no moving the connected player or writing to any data store.
local run=game:GetService("RunService")
assert(run:IsStudio() and run:IsServer() and run:IsRunning())
local shared=game.ReplicatedStorage.DontDrop
local server=game.ServerScriptService.DontDropServer
local C=require(shared.Config)
local Rules=require(shared.Rules)
local Styles=require(shared.StyleConfig)
local Play=require(server.StylePlay)
local Session=require(server.MatchSession)
local Physics=require(server.BalloonPhysics)
local Data=require(server.DataService)
local template=game.Players:GetPlayers()[1].Character
local previous=template.Archivable
template.Archivable=true
local rig=template:Clone()
template.Archivable=previous
local root,hum=rig.HumanoidRootPart,rig.Humanoid
local home=Vector3.new(-711,0,-180)
local actor={UserId=-983,IsBot=true,Character=rig,GetAttribute=function()return nil end}
local helper={UserId=-984,IsBot=true}
local e={Alive=true,Side="A",Hits=0,Perfect=0}
local mate={Alive=true,Side="A"}
local geometry=Instance.new("Folder")
geometry.Name="StyleTest"
geometry.Parent=workspace
local ball=Physics.new(geometry)
local hits,charge=0,0
local round=setmetatable({
 Phase="Playing",RoundId=100,PadMode=2,Rally=0,Longest=0,Data=Data,
 Entries={[actor]=e,[helper]=mate},Receiver=actor,Balloon=ball,
 broadcast=function()end, selectTarget=function()return actor end,
 Remote={FireAllClients=function(_,kind,packet)
  if kind=="Effect" and packet.Kind=="Hit" then
   hits+=1
   charge=packet.ChargePower
  end
 end},
},Session)
local report={Passed=0,Failures={}}
local function check(label,pass)
 if pass then report.Passed+=1 else table.insert(report.Failures,label) end
end
local function near(a,b)
 return math.abs(a-b)<.001
end
local function shot(distance,duration,low)
 local pos=root.Position+Vector3.new(distance,1.8,0)
 if low then pos=Vector3.new(pos.X,C.BalloonRadius+.5,pos.Z) end
 ball:launch(pos,-Vector3.yAxis*2)
 -- Shorten the fixture wait between attempts. Do not bypass the server
 -- receiver, flight, cooldown or contact checks inside release.
 e.HitUntil=0
 round:beginCharge(actor)
 assert(e.ChargeStart)
 e.ChargeStart=workspace:GetServerTimeNow()-duration
 local before,rally=hits,round.Rally
 round:release(actor,Vector3.xAxis,ball.Flight)
 task.wait(C.ContactDelay+.06)
 if hits==before then return false end
 local speed=Rules.speed(charge,rally,0)
 return true,ball.Velocity.Magnitude/speed
end
local ok,err=xpcall(function()
 for _,v in rig:GetDescendants() do if v:IsA("BaseScript") then v:Destroy() end end
 root.Anchored=true
 root.CFrame=CFrame.new(home+Vector3.yAxis*(hum.HipHeight+root.Size.Y*.5+.04))
 rig.Name="StyleTestRig"
 rig.Parent=workspace
 local floor=Instance.new("Part")
 floor.Anchored=true
 floor.Size=Vector3.new(80,1,80)
 floor.Position=home-Vector3.yAxis*.5
 floor:SetAttribute("DropFloor",true)
 floor.Parent=geometry
 -- Table keys unique to this fixture, without Player parents or stores.
 local d,other=Data.sanitize(nil),Data.sanitize(nil)
 Data.Profiles[actor]={Data=d,Loaded=true,Writable=false}
 Data.Profiles[helper]={Data=other,Loaded=true,Writable=false}
 for _,s in Styles.List do
  for stat,step in pairs({Reach=.04,Speed=.03,Power=.04,Charge=.05}) do
   check(s.Id.." "..stat,near(Play.scale({Style=s.Id},stat),1+(s[stat]-6)*step))
  end
  if s.Rarity~="Mythic" then check(s.Id.." budget",s.Reach+s.Speed+s.Power+s.Charge==24) end
 end
 d.Style="Phantom"
 Play.begin(actor,e)
 check("Unowned selection falls back to Kairo",e.Style=="Kairo" and hum.WalkSpeed==C.WalkSpeed)
 local hit,ratio=shot(C.HitRange-.1,C.ChargeTime*.5)
 check("Kairo baseline reach, charge and power",hit and near(ratio,1) and near(charge,.5))
 check("Kairo outside range",not shot(C.HitRange+.1,2))
 d.Style="Volt"
 d.Styles.Volt=true
 Play.begin(actor,e)
 hit,ratio=shot(6,C.ChargeTime*.5)
 check("Volt power and charge applied at contact",hit and near(ratio,.88) and near(charge,.575))
 check("Volt default speed",hum.WalkSpeed==C.WalkSpeed)
 Play.drop(round,actor)
 d.Style="Phantom"
 d.Styles.Phantom=true
 Play.begin(actor,e)
 check("Cannot awaken early",not Play.awaken(round,actor))
 check("Phantom base speed",near(hum.WalkSpeed,C.WalkSpeed*1.06))
 check("Phantom loses Kairo reach",not shot(C.HitRange*.95,2) and e.StyleHits==0)
 round:beginCharge(actor)
 check("Cooldown suppresses repeated input",e.ChargeStart==nil)
 e.HitUntil=0
 round:beginCharge(actor)
 round:release(actor,Vector3.xAxis,ball.Flight-1)
 check("Expired flight does not count",e.StyleHits==0 and not e.ChargeStart)
 for i=1,6 do
  hit,ratio=shot(C.HitRange*.91,C.ChargeTime*.5)
  check("Phantom contact "..i,hit and near(ratio,1) and near(charge,.475))
  if i<6 then check("No early awakening "..i,e.StyleHits==i and e.Awakened==0) end
 end
 check("Sixth hit arms the manual key",e.StyleHits==6 and e.Awakened==0 and near(hum.WalkSpeed,C.WalkSpeed*1.06))
 check("Cannot activate while traversing",not Play.awaken(round,actor))
 root.Anchored=false
 local activated=Play.awaken(round,actor)
 root.Anchored=true
 check("Manual activation",activated and e.StyleHits==0 and e.Awakened==4 and near(hum.WalkSpeed,C.WalkSpeed*1.12))
 check("Cannot reactivate",not Play.awaken(round,actor))
 check("Miss during awakening preserves meter",not shot(C.HitRange*.95,2) and e.Awakened==4)
 for i=1,4 do
  hit,ratio=shot(3,2,i==1)
  check("Awake power "..i,hit and near(ratio,1.2))
  check("Awake meter "..i,e.Awakened==4-i and e.StyleHits==0)
 end
 check("Fourth boosted hit restores normal speed",near(hum.WalkSpeed,C.WalkSpeed*1.06))
 hit,ratio=shot(3,C.ChargeTime*.5)
 check("Next contact restarts at one",hit and near(ratio,1) and e.StyleHits==1)
 local q=d.HardQuests
 check("Only low descending return counts",q.Saves==1)
 check("Fully charged hits counted",q.Charged==4)
 check("Rally includes all and only legal returns",q.Rally==11)
 Play.drop(round,actor)
 check("Self-assist ineligible",not q.Assists or q.Assists==0)
 Play.begin(helper,mate)
 Play.hit(round,helper,mate,home,Vector3.xAxis,.4,false)
 Play.hit(round,actor,e,home,Vector3.xAxis,.3,false)
 Play.drop(round,actor)
 Play.drop(round,actor)
 check("Teammate assist paid once",other.HardQuests.Assists==1)
 check("Shorter rally keeps previous best",q.Rally==11 and round.StyleRally==nil)
 round.ScoreA,round.ScoreB=0,1
 Play.round(round)
 round.ScoreA,round.ScoreB=2,1
 Play.round(round)
 Play.finish(round,actor,e,true)
 check("Comeback, win and completed match",q.Comebacks==1 and q.Wins==1 and q.Matches==1)
 round.Practice=true
 Play.hit(round,actor,e,home,Vector3.xAxis,1,true)
 Play.finish(round,actor,e,true)
 check("Practice awards no quest progress",q.Matches==1 and q.Wins==1 and q.Charged==4 and q.Saves==1)
 Play.clear(actor,e)
 check("Round reset",e.Awakened==0 and e.StyleHits==0 and hum.WalkSpeed==C.WalkSpeed)
 round.Practice=false
 round.Members={[actor]=true,[helper]=true}
 round.detach=function(self,p)self.Members[p]=nil end
 e.Alive=false
 round:leave(actor,false)
 round:leave(actor,false)
 check("Eliminated player's lobby exit counts once",q.Matches==2 and q.Wins==1 and e.Settled)
 report.Hits=hits
end,debug.traceback)
round.Phase="Closed"
Data.Profiles[actor]=nil
Data.Profiles[helper]=nil
rig:Destroy()
geometry:Destroy()
if not ok then error(err) end
return game:GetService("HttpService"):JSONEncode(report)
