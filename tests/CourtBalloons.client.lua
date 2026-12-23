-- Temporarily run as a Studio LocalScript. No currency, data or remotes are touched.
if not game:GetService("RunService"):IsStudio() then return end
local client=game.Players.LocalPlayer:WaitForChild("PlayerScripts"):WaitForChild("DontDropClient")
local shared=game.ReplicatedStorage:WaitForChild("DontDrop")
local Visual=require(client:WaitForChild("BalloonVisual"))
local Catalog=require(shared.CosmeticCatalog)
local Split=require(client.BalloonSplitController)
local Native=shared:GetAttribute("DDNativeVisuals")==true and not shared:FindFirstChild("PublishedArt")
local report={Native=Native,Count=0,Signatures=0,Parts=0,Triangles=0,Checks=0,Failures={}}
local function check(condition,key,id)
 report.Checks+=1
 if not condition then table.insert(report.Failures,key.." "..id) end
end
local stage=Instance.new("Folder")
stage.Name="CourtBalloonQA"
stage.Parent=workspace
local start=os.clock()
local ok,err=xpcall(function()
 local pos=Vector3.new(36,-115,-13)
 local hero=Visual.create(stage,"Classic")
 hero:SetAttribute("Ready",true)
 local split=Split.new(stage)
 local state={Started=0,Until=4,Right=Vector3.xAxis,Id="qa"}
 local sample={Settings=function()return {}end,factor=function()return 1 end}
 local hits=0
 local function count()hits+=1 end
 sample.emit,sample.beam,sample.orbit,sample.discharge=count,count,count,count
 for _,item in ipairs(Catalog.List)do
  if item.Legacy then continue end
  local key=item.Id
  local source=Visual.template(key)
  check(source:GetAttribute("Skin")==key,"Cache",key)
  Visual.setSkin(hero,key)
  check(hero:GetAttribute("Skin")==key,"Equip preview",key)
  if Native then
   check(hero:GetAttribute("NativeBalloon"),"Native fallback",key)
  else
   check(hero:GetAttribute("CourtBalloon")==key,"Baked mesh",key)
   check(#hero:GetChildren()<=3,"Part budget",key)
  end
  Visual.flight(hero,pos,Vector3.new(-5,19,17),1,.98,.81,Vector3.yAxis,false)
  local countParts,animated=0,false
  for _,part in ipairs(hero:GetChildren())do
   countParts+=1
   check(part:IsA("BasePart") and part.Anchored and not part.CanQuery and not part.CanTouch and not part.CanCollide,"Physics",key)
   check((part.Position-pos).Magnitude<6,"Placement",key)
   if part:GetAttribute("Signature") then animated=true end
   report.Triangles+=part:GetAttribute("BlenderTriangles") or 0
   if not Native then
    check(part:IsA("MeshPart") and part.MeshContent~=Content.none,"Geometry",key)
   end
  end
  report.Parts+=countParts
  local before=hits
  Visual.impact(hero,sample,pos,Vector3.yAxis)
  local high=item.Rarity=="Epic" or item.Rarity=="Legendary" or item.Rarity=="Mythic"
  check((hits>before)==high and animated==high,"Hit signature",key)
  if animated then report.Signatures+=1 end
  split:update(hero,pos,true,state,1)
  check(#split.Copies==2 and #split.Copies[1].Parts==countParts,"Two matching copies",key)
  Visual.flight(hero,pos,Vector3.zero,2,0,0,Vector3.yAxis,true)
  local body=hero.BalloonBody
  check((body.Position-body:GetAttribute("OriginalPosition")-pos).Magnitude<.001,"Shared flight origin",key)
  report.Count+=1
 end
 split:clear()
 check(report.Count==21 and report.Signatures==11,"Collection count","all")
end,debug.traceback)
stage:Destroy()
report.Elapsed=os.clock()-start
if not ok then table.insert(report.Failures,tostring(err)) end
report.Passed=ok and #report.Failures==0
workspace:SetAttribute("DDCourtBalloonsQA",game.HttpService:JSONEncode(report))
return report
