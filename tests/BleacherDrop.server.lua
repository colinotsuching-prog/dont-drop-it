-- Run in Studio Play Server. Use a private Gym clone and a fresh bot entry
-- for each contact. Never register a court, move a player or settle rewards.
local run=game:GetService("RunService")
assert(run:IsStudio() and run:IsServer() and run:IsRunning())
local server=game.ServerScriptService.DontDropServer
local C=require(game.ReplicatedStorage.DontDrop.Config)
local World=require(server.World)
local Session=require(server.MatchSession)
local Physics=require(server.BalloonPhysics)
local catalog=require(game.ReplicatedStorage.DontDrop.CosmeticCatalog)
local report={Effects={},Steps=0,Terraces=0,Eliminations=0,MinHeight=math.huge,MaxHeight=0}
local model,collision=World.build("Gym",Vector3.new(-1536,0,-1536),nil)
local fixture=Instance.new("Folder")
fixture.Name="BleacherDropTest"
fixture.Parent=workspace

local function test(tread)
 local chosen=catalog.Scores[report.Eliminations%#catalog.Scores+1]
 local actor={UserId=-990,IsBot=true,GetAttribute=function(_,key)
  if key=="DDScoreEffect" then return chosen.Id end
 end}
 local entry={Alive=true}
 local score,point,eliminated,finished=nil,nil,0,0
 local round=setmetatable({
  Phase="Playing",MatchId=-91,RoundId=4,Practice=true,Receiver=actor,Entries={[actor]=entry},
  World={Collision=collision},Bots={eliminated=function(p)
   assert(p==actor)
   eliminated+=1
  end},
  Remote={FireAllClients=function(_,kind,event)
   if kind=="Effect" and event.Kind=="BalloonLanding" then
    assert(not score,"Duplicate score")
    score=assert(event.Score,"Missing landing score")
   end
  end},
  -- End the test at actual elimination, before any round reset or payouts.
  finish=function()finished+=1 end,
 },Session)
 local ball=Physics.new(collision,function(hit,outOfBounds)
  assert(not outOfBounds and hit.Instance==tread and hit.Normal.Y>.65,"Unexpected ground contact")
  point=hit.Position
  round:floor(hit,outOfBounds)
 end,function()error("Ball bounced off a DropFloor")end)
 round.Balloon=ball
 -- Isolate the target from the overhanging bench but keep the original
 -- collision folder and court bounds available to MatchSession:floor.
 tread.Parent=fixture
 ball.Params.FilterDescendantsInstances={tread}
 local top=tread.Position+Vector3.yAxis*(tread.Size.Y*.5)
 ball:launch(top+Vector3.yAxis*(C.BalloonRadius+.25),-Vector3.yAxis*12)
 for _=1,30 do
  ball:step(C.FixedStep)
  if not ball.Active then break end
 end
 assert(score and point and (point-top).Magnitude<.02,"Missing or misplaced tread contact")
 assert(score.Index==chosen.Order and score.ScorerId==actor.UserId,"Incorrect equipped score")
 report.Effects[chosen.Name]=(report.Effects[chosen.Name] or 0)+1
 assert((score.Point-point).Magnitude<.001,"Score moved to the main floor")
 local floor,ceiling=collision.Floor,collision.Ceiling
 assert(score.Size==floor.Size and score.Center==floor.Position,"Score used narrow tread bounds")
 local radius=math.min(floor.Size.X,floor.Size.Z)*.52
 local clearance=ceiling.Position.Y-ceiling.Size.Y*.5-point.Y
 assert(math.abs(score.Radius-radius)<.001 and score.Radius>=5,"Invalid score radius")
 assert(score.Height>=5 and score.Height<=radius and score.Height<=clearance,"Invalid score height")
 assert(math.abs(score.Height-math.clamp(.97*clearance,5,radius))<.001,"Wrong clearance above tread")
 assert(not entry.Alive and entry.EliminationReason=="The balloon touched the floor."
  and eliminated==1 and finished==1,"Drop did not eliminate the receiver exactly once")
 report.Eliminations+=1
 report.MinHeight=math.min(report.MinHeight,score.Height)
 report.MaxHeight=math.max(report.MaxHeight,score.Height)
end

local ok,err=xpcall(function()
 for _,tread in collision:GetChildren() do
  local step=tread.Name=="Bleacher aisle step"
  if not step and tread.Name~="Bleacher terrace" then continue end
  assert(tread:GetAttribute("DropFloor") and math.min(tread.Size.X,tread.Size.Z)<5,"Expected narrow DropFloor")
  test(tread)
  if step then report.Steps+=1 else report.Terraces+=1 end
 end
 assert(report.Steps>0 and report.Terraces>0,"Missing Gym steps or terraces")
end,debug.traceback)
fixture:Destroy()
model:Destroy()
if not ok then error(err) end
return game:GetService("HttpService"):JSONEncode(report)
