-- A style is snapshotted from the server profile for the life of a round.
-- Replicated attributes drive presentation only.
local Shared=game.ReplicatedStorage.DontDrop
local Style=require(Shared.StyleConfig)
local Config=require(Shared.Config)
local Data=require(script.Parent.DataService)
local Play={}
local function publish(p,key,value)
 if typeof(p)=="Instance" and p.Parent then p:SetAttribute(key,value) end
end
function Play.scale(e,stat)
 return Style.multiplier(e.Style,stat,(e.Awakened or 0)>0)
end
local function speed(p,e)
 local h=p.Character and p.Character:FindFirstChildOfClass("Humanoid")
 if h then h.WalkSpeed=Config.WalkSpeed*Play.scale(e,"Speed")*(e.VoltAt and Style.VoltSlow or 1) end
end
function Play.clear(p,e)
 if e then e.VoltAt=nil;e.Awakened=0;e.StyleHits=0 end
 publish(p,"DDVoltStart",nil)
 publish(p,"DDPhantomHits",nil)
 publish(p,"DDPhantomLeft",nil)
 speed(p,{})
end
function Play.begin(p,e)
 Play.clear(p,e)
 local profile=Data.Profiles[p]
 local data=profile and profile.Data
 local id=data and data.Style
 e.Style=Style.ById[id] and data.Styles and data.Styles[id] and id or Style.Default
 speed(p,e)
end
local function fx(r,p,e,kind,position,direction,charge)
 if typeof(p)~="Instance" then return end
 r.Remote:FireAllClients("StyleFX",{Player=p,Style=e.Style,Kind=kind,Position=position,
  Direction=direction,Charge=charge or 0,Awake=(e.Awakened or 0)>0})
end
function Play.hold(r,p,t)
 local e=r.Entries[p]
 local root=p.Character and p.Character:FindFirstChild("HumanoidRootPart")
 if r.Phase~="Playing" or not e or not e.Alive or e.Style~="Volt" or e.VoltAt
  or t<(e.DashUntil or 0) or not root or root.Anchored then return end
 e.VoltAt=t
 speed(p,e)
 publish(p,"DDVoltStart",t)
 fx(r,p,e,"Charge",root.Position)
 -- Release slowdown even if the input device disconnects.
 task.delay(8,function()
  if e.VoltAt==t then Play.cancel(r,p,e) end
 end)
end
function Play.cancel(r,p,e)
 if not e or not e.VoltAt then return 0 end
 local elapsed=workspace:GetServerTimeNow()-e.VoltAt
 e.VoltAt=nil
 publish(p,"DDVoltStart",nil)
 speed(p,e)
 local root=p.Character and p.Character:FindFirstChild("HumanoidRootPart")
 if root then fx(r,p,e,"Cancel",root.Position) end
 return elapsed<.13 and 0 or math.clamp(elapsed/Style.VoltTime,0,1)
end
function Play.dashed(r,p,e,pos,dir,charge)
 fx(r,p,e,"Dash",pos,dir,charge)
end
local function competitive(r)
 return not r.Practice and not r.Training and (r.PadMode or r.FFA)
end
function Play.awaken(r,p)
 local e=r.Entries[p]
 if r.Phase~="Playing" or not e or not e.Alive or e.Style~="Phantom"
  or e.StyleHits~=Style.PhantomHits or e.Awakened~=0 then return false end
 local char=p.Character
 local root=char and char:FindFirstChild("HumanoidRootPart")
 local hum=char and char:FindFirstChildOfClass("Humanoid")
 if not root or not hum or hum.Health<=0 or root.Anchored then return false end
 e.StyleHits=0
 e.Awakened=Style.PhantomDuration
 speed(p,e)
 publish(p,"DDPhantomHits",0)
 publish(p,"DDPhantomLeft",e.Awakened)
 fx(r,p,e,"Awaken",root.Position,root.CFrame.LookVector)
 return true
end
function Play.hit(r,p,e,pos,velocity,power,saving)
 fx(r,p,e,"Hit",pos,velocity.Unit,power)
 if e.Style=="Phantom" then
  if e.Awakened>0 then
   e.Awakened-=1
  else
   e.StyleHits=math.min(Style.PhantomHits,e.StyleHits+1)
  end
  speed(p,e)
  publish(p,"DDPhantomHits",e.StyleHits)
  publish(p,"DDPhantomLeft",e.Awakened)
 end
 if not competitive(r) then return end
 local rally=r.StyleRally
 if not rally then rally={Counts={},Last={}};r.StyleRally=rally end
 rally.Counts[p]=(rally.Counts[p] or 0)+1
 if e.Side then
  rally.Assist=rally.Last[e.Side]
  rally.Last[e.Side]=p
 end
 Data.styleProgress(p,"Rally",rally.Counts[p])
 if power>=1 then Data.styleProgress(p,"Charged",1) end
 if saving then Data.styleProgress(p,"Saves",1) end
end
function Play.drop(r,scorer)
 local rally=r.StyleRally
 r.StyleRally=nil
 local helper=rally and rally.Assist
 local other=helper and r.Entries[helper]
 local e=scorer and r.Entries[scorer]
 if competitive(r) and e and e.Alive and scorer==r.LastHitter and other and helper~=scorer
  and e.Side and e.Side==other.Side and not other.Forfeited then
  Data.styleProgress(helper,"Assists",1)
 end
end
function Play.round(r)
 if r.PadMode and r.ScoreA~=r.ScoreB then
  r.Trailed=r.Trailed or {}
  r.Trailed[r.ScoreA<r.ScoreB and "A" or "B"]=true
 end
end
function Play.finish(r,p,e,won)
 if not competitive(r) then return end
 Data.styleProgress(p,"Matches",1)
 if won then
  Data.styleProgress(p,"Wins",1)
  if e.Side and r.Trailed and r.Trailed[e.Side] then Data.styleProgress(p,"Comebacks",1) end
 end
end
return Play
