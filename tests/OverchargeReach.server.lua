-- Temporary Studio integration: real charge, ownership, curve and reach rules.
local S=game.ServerScriptService.DontDropServer
local Shared=game.ReplicatedStorage.DontDrop
local Rules=require(Shared.Rules);local C=require(Shared.Config)
local Round=require(S.RoundManager);local Physics=require(S.BalloonPhysics)
local Ability=require(S.AbilityService)
local player=game.Players:GetPlayers()[1]
while not player.Character or not player.Character:GetAttribute("DDStandardAvatar")do task.wait(.1)end
local root=player.Character.HumanoidRootPart;local old,anchored=root.CFrame,root.Anchored
local result={Passed=0,Failures={},PowerSamples={},Speeds={}}
local function check(name,ok,detail)if ok then result.Passed+=1 else table.insert(result.Failures,{Name=name,Detail=tostring(detail)})end end
local folder=Instance.new("Folder");folder.Name="TemporaryChargeFixture";folder.Parent=workspace
local source=S.DataService:Clone();source.Name="TemporaryPassiveData";source.Parent=S;local D=require(source)
local attributes,packet={},nil
D.Remote={FireClient=function(_,_,_,data)packet=data end}
local fake={UserId=70000001,Parent=true,SetAttribute=function(_,key,value)attributes[key]=value end}
local function near(a,b)return math.abs(a-b)<.03 end
local ok,err=xpcall(function()
 check("Overcharge is a passive selection",require(Shared.AbilityDefinitions).ById.Overcharge.Passive==true)
 D.load(fake);local profile=D.Profiles[fake].Data
 D.equip(fake,"Overcharge");check("Unowned passive cannot replace equipped ability",profile.Equipped=="DoubleJump"and profile.Passive==nil)
 profile.Owned.Overcharge=true;D.equip(fake,"Overcharge")
 check("Equipping passive replaces active ability",profile.Equipped=="Overcharge"and profile.Passive==nil)
 check("Passive compatibility attribute derives from selected slot",attributes.DDPassive=="Overcharge"and packet.Equipped=="Overcharge"and packet.Passive==nil)
 D.equip(fake,"Overcharge");check("Equipping same passive keeps it selected",profile.Equipped=="Overcharge")
 local passiveRestored=D.sanitize(game.HttpService:JSONDecode(game.HttpService:JSONEncode(profile)))
 check("Selected passive survives save migration",passiveRestored.Version==3 and passiveRestored.Equipped=="Overcharge"and passiveRestored.Passive==nil)
 profile.Owned.Curveball=true;D.equip(fake,"Curveball")
 check("Equipping active replaces passive",profile.Equipped=="Curveball"and profile.Passive==nil and attributes.DDPassive=="")
 local restored=D.sanitize(game.HttpService:JSONDecode(game.HttpService:JSONEncode(profile)))
 check("Active selection survives save migration",restored.Passive==nil and restored.Equipped=="Curveball")
 local legacy=D.sanitize({Version=2,Owned={Curveball=true,Overcharge=true},Equipped="Curveball",Passive="Overcharge"})
 check("Legacy dual slots migrate to one selected passive",legacy.Version==3 and legacy.Equipped=="Overcharge"and legacy.Passive==nil)
 check("Legacy active-only saves preserve active choice",D.sanitize({Owned={Curveball=true},Equipped="Curveball"}).Equipped=="Curveball")
 local modern=D.sanitize({Version=3,Owned={Curveball=true,Overcharge=true},Equipped="Curveball",Passive="Overcharge"})
 check("Version three ignores stale passive field",modern.Equipped=="Curveball"and modern.Passive==nil)
 check("Spoofed saved passive is rejected",D.sanitize({Version=2,Owned={DoubleJump=true},Passive="Overcharge"}).Equipped=="DoubleJump")
 check("Unowned passive in shared slot is rejected",D.sanitize({Version=3,Owned={DoubleJump=true},Equipped="Overcharge"}).Equipped=="DoubleJump")
 profile.Owned.Overcharge="yes";D.equip(fake,"Overcharge");check("Truthy ownership is not valid ownership",profile.Equipped=="Curveball");profile.Owned.Overcharge=true
 local previous=0;local previousGain=math.huge
 for i=0,24 do
  local t=i*.25;local power=Rules.power(t,"Overcharge")
  table.insert(result.PowerSamples,{Time=t,Power=power})
  check("Charge stays monotonic and bounded",power>=previous and power<=2)
  if t>1.5 then local gain=power-previous;check("Additional charge gets progressively slower",gain<=previousGain+.00001);previousGain=gain end
  previous=power
 end
 check("Normal charge reaches 100 percent in 1.5 seconds",Rules.power(1.5)==1 and Rules.power(20)==1)
 check("Overcharge reaches 200 percent in six seconds",near(Rules.power(1.5,"Overcharge"),1)and Rules.power(6,"Overcharge")==2 and Rules.power(20,"Overcharge")==2)
 for _,bad in ipairs({0/0,math.huge,-math.huge,"bad"})do check("Invalid charge values cannot reach physics",Rules.power(bad,"Overcharge")==0)end
 check("Overcharge increases speed without bypassing cap",Rules.speed(2,0,0)==66 and Rules.speed(1,0,0)==44 and Rules.speed(2,100,200)<=66)
 local p=Physics.new(folder,function()end,function()end);p:launch(Vector3.new(0,40,0),Vector3.new(0,0,-20));p.Effects.Curve=workspace:GetServerTimeNow()+10
 for _=1,120 do p:step(1/120)end
 local angle=math.deg(math.atan2(p.Velocity.X,-p.Velocity.Z));result.CurveDegreesAfterOneSecond=angle
 check("Curve turns roughly 49 degrees per second",angle>48 and angle<50,angle)
 check("Curve preserves speed apart from normal drag",near(Vector3.new(p.Velocity.X,0,p.Velocity.Z).Magnitude,20*math.exp(-C.Drag)))
 local events={};local entry;local state
 local function shot(equipped,owned,held,legacyPassive)
  root.Anchored=true;root.CFrame=CFrame.new(0,25,0)
  local ball=Physics.new(folder,function()end,function()end);ball:launch(root.Position+Vector3.new(0,1.8,-4),Vector3.zero)
  entry={Alive=true,Hits=0,Perfect=0,MoveGrace=workspace:GetServerTimeNow()+60}
  state=setmetatable({Phase="Playing",RoundId=901,Entries={[player]=entry},Receiver=player,Rally=0,Longest=0,StartedAt=workspace:GetServerTimeNow(),Balloon=ball,
   Data={Profiles={[player]={Data={Equipped=equipped,Passive=legacyPassive,Owned={Overcharge=owned,LongArms=true}}}}}}, {__index=Round})
  state.Remote={FireAllClients=function(_,kind,data)events[#events+1]={Kind=kind,Data=data}end,FireClient=function()end};state.sendClient=function()end;state.broadcast=function()end
  state:beginCharge(player);local captured=entry.ChargePassive;entry.ChargeStart-=held
  state:release(player,Vector3.new(0,0,-1),ball.Flight);task.wait(C.ContactDelay+.08)
  return ball.Velocity.Magnitude,captured,entry.Hits
 end
 local normal=shot("LongArms",false,6);local boosted,captured,hits=shot("Overcharge",true,6)
 local passiveActivation=Ability.activate(state,player,Vector3.new(0,0,-1))
 check("Passive selection cannot activate an active ability",passiveActivation~=true and entry.Buff==nil and entry.ReachUntil==nil and entry.AbilityUntil==nil)
 local spoofed,denied=shot("Overcharge",false,6)
 local legacySpeed,legacyCaptured=shot("LongArms",true,6,"Overcharge")
 result.Speeds={Normal=normal,Overcharged=boosted,Unowned=spoofed,ActiveWithStalePassive=legacySpeed}
 check("Server release honors owned passive hold time",near(boosted,66)and captured=="Overcharge"and hits==1)
 check("Unowned passive cannot produce an overcharged shot",near(normal,44)and near(spoofed,44)and denied==nil)
 check("Stale passive cannot stack with equipped active",near(legacySpeed,44)and legacyCaptured==nil)
 local now=workspace:GetServerTimeNow();entry.AbilityUntil=0;Ability.activate(state,player,Vector3.new(0,0,-1))
 check("Long Arms publishes its actual timing",player.Character:GetAttribute("DDReachUntil")==entry.ReachUntil and player.Character:GetAttribute("DDReachStarted")==entry.ReachStarted)
 check("Reach matches the six-stud visual envelope",near(Rules.reachBonus(now,now+5,now+1),6)and Rules.reachBonus(now,now+5,now)==0 and Rules.reachBonus(now,now+5,now+5)==0)
end,debug.traceback)
if not ok then table.insert(result.Failures,{Name="Runtime",Detail=err})end
player.Character:SetAttribute("DDReachUntil",0);root.CFrame=old;root.Anchored=anchored;root.AssemblyLinearVelocity=Vector3.zero
source:Destroy();folder:Destroy()
workspace:SetAttribute("DontDropOverchargeQA",game.HttpService:JSONEncode(result))
