-- Studio Play server only. The cloned rig and course use the actual player dimensions.
assert(game:GetService("RunService"):IsStudio())
local S=game.ServerScriptService.DontDropServer
local C=require(game.ReplicatedStorage.DontDrop.Config)
local Play=require(S.StylePlay)
local Session=require(S.MatchSession)
local template=game.Players:GetPlayers()[1].Character
local old=template.Archivable
template.Archivable=true
local rig=template:Clone()
template.Archivable=old
for _,child in rig:GetDescendants() do if child:IsA("BaseScript") then child:Destroy() end end
local root,h=rig.HumanoidRootPart,rig.Humanoid
local who={UserId=-781,IsBot=true,Character=rig}
local entry={Alive=true,Style="Volt"}
local session=setmetatable({Phase="Playing",Entries={[who]=entry},Remote={FireAllClients=function()end}},Session)
local course=Instance.new("Folder")
course.Name="ThunderTest"
course.Parent=workspace.DontDropWorld
local home=Vector3.new(-712,0,-288)
local function part(offset,size)
 local p=Instance.new("Part")
 p.Size=size;p.Position=home+offset;p.Anchored=true;p.Parent=course
 return p
end
local report={Passed=0,Failures={}}
local function check(name,value)
 if value then report.Passed+=1 else table.insert(report.Failures,name) end
end
local function test(id,elapsed,dir)
 root.Anchored=true
 root.CFrame=CFrame.new(home+Vector3.yAxis*(h.HipHeight+root.Size.Y*.5+.04))
 root.AssemblyLinearVelocity=Vector3.zero
 root.Anchored=false;root:SetNetworkOwner(nil)
 task.wait(.2)
 entry.DashUntil=0
 entry.Style=id
 local t=workspace:GetServerTimeNow()
 Play.hold(session,who,t-elapsed)
 check("charge movement "..id,h.WalkSpeed==(id=="Volt" and 24 or C.WalkSpeed))
 local start=root.Position
 check("accepted",session:dash(who,dir))
 check("released",h.WalkSpeed==C.WalkSpeed and not entry.VoltAt)
 check("cooldown",not session:dash(who,dir))
 local cd=entry.DashUntil-t
 task.wait(.68)
 return (root.Position-start):Dot(dir),cd
end
local ok,err=xpcall(function()
 part(-Vector3.yAxis*.5,Vector3.new(180,1,180))
 root.Anchored=true
 rig.Parent=workspace
 h.WalkSpeed=C.WalkSpeed
 report.Base=test("Kairo",1.5,Vector3.xAxis)
 report.Tap,report.NormalCD=test("Volt",.05,Vector3.xAxis)
 report.Mid=test("Volt",.96,-Vector3.zAxis)
 report.Full,report.FullCD=test("Volt",1.6,Vector3.new(1,0,-1).Unit)
 check("tap",math.abs(report.Tap-report.Base)<2)
 check("64 percent",math.abs(report.Mid/report.Base-1.64)<.13)
 check("full",math.abs(report.Full/report.Base-2)<.14)
 check("longer cooldown",report.FullCD>report.NormalCD+1.7)
 part(Vector3.new(14,5,0),Vector3.new(.35,10,50))
 report.Blocked=test("Volt",3,Vector3.xAxis)
 check("wall",report.Blocked>1 and report.Blocked<=13)
end,debug.traceback)
rig:Destroy();course:Destroy()
if not ok then error(err)end
return game.HttpService:JSONEncode(report)
