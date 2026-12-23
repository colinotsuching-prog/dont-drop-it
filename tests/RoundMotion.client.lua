-- Isolated scoreboard using local fixtures. No match or profile changes.
assert(game:GetService("RunService"):IsStudio() and game.PlaceId==0)
local p=game.Players.LocalPlayer
local scripts=p.PlayerScripts.DontDropClient
local RoundScreen=require(scripts.RoundScreen)
local motion=require(scripts.UIMotion)
local original=motion.Reduced
local view=RoundScreen.new(p.PlayerGui.DontDropUI)
view.Layer.Name="RoundAnimationTest"
local count=0
local function check(pass,why)
 assert(pass,why)
 count+=1
end
local function checkDrift(stamp,moving)
 local before={}
 for _,tile in view.Panel:GetDescendants() do
  if tile.Name=="Tile" then before[tile]=tile.Position end
 end
 view:tick(stamp)
 for _,team in {view.A,view.B} do
  local moved=false
  for tile,origin in before do
   if tile:IsDescendantOf(team.Root) then
    local pos=tile.Position
    moved=moved or pos~=origin
    if moving then
     local x,y=pos.X.Scale,pos.Y.Scale
     local w,h=tile.Size.X.Scale/2,tile.Size.Y.Scale/2
     assert(x>=w and x<=1-w and y>=h and y<=1-h,"Square left its team panel")
     assert(math.abs(x-origin.X.Scale)<.1 and math.abs(y-origin.Y.Scale)<.1,"Square jumped")
    end
   end
  end
  check(moved==moving,"Unexpected square motion on "..team.Root.Name)
 end
end
local ok,err=xpcall(function()
 local roster={{Id=p.UserId,Name=p.DisplayName,Side="A"},{Id=1,Name="Player2",Side="B"}}
 local function packet(id,side)
  local a=side=="A" and 1 or 0
  return {Phase="Preparation",MatchId=1,RoundId=id,RoundNumber=2,ScoreA=a,ScoreB=1-a,
   PadMode=1,EndsAt=workspace:GetServerTimeNow()+5,Entries=roster,
   LastRound={Number=1,WinnerSide=side,WinnerName="Player",Entries=roster}}
 end
 motion.Reduced=function()return false end
 for id,side in {"A","B"} do
  local state=packet(id,side)
  view:update(state)
  local winner,other=view[side],view[side=="A" and "B" or "A"]
  check(view.Layer.Enabled and view.Title.Text=="ROUND 1 COMPLETE","Round result")
  check(view.Pulse and view.Pulse.Side==winner,"Wrong winner")
  local start=view.Pulse.Start
  view:tick(start+.21)
  check(winner.Score.DisplayScale.Scale>winner.Zoom*1.12,"Missing pulse")
  check(math.abs(other.Score.DisplayScale.Scale-other.Zoom)<.001,"Losing score animated")
  view:update(state)
  check(view.Pulse.Start==start,"Duplicate packet restarted animation")
  view:tick(start+.55)
  check(not view.Pulse and math.abs(winner.Score.DisplayScale.Scale-winner.Zoom)<.001,"Scale drift")
  checkDrift(start+1.2,true)
  checkDrift(start+2.1,true)
  check(view.Title.Text=="ROUND 2","Missing next round")
  view:tick(state.EndsAt-1)
  check(not view.Layer.Enabled and #view.Tweens==0,"Entrance blocked serve")
  checkDrift(state.EndsAt,false)
 end
 motion.Reduced=function()return true end
 view:update(packet(3,"B"))
 check(view.Layer.Enabled and not view.Pulse and #view.Tweens==0,"Reduced motion")
 check(view.A.Root.Position==UDim2.fromScale(.25,.5),"Incorrect settled layout")
 checkDrift(workspace:GetServerTimeNow()+1,false)
 local ffa=packet(4,"A")
 ffa.FFA=true
 view:update(ffa)
 check(not view.Layer.Enabled,"Unexpected FFA round screen")
end,debug.traceback)
motion.Reduced=original
view:hide()
view.Layer:Destroy()
assert(ok,err)
return {Passed=count}
