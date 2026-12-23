-- Temporary Script in a running Studio server; removed by stopping Play.
local Round=require(game.ServerScriptService.DontDropServer.RoundManager)
local hook=Instance.new("BindableFunction")
hook.Name="NetworkQAServer";hook.Parent=game.ServerStorage
hook.OnInvoke=function(command,speed)
 local player=game.Players:GetPlayers()[1]
 if command=="Prepare" then
  require(game.ServerScriptService.DontDropServer.BotService).clear()
  Round.Training=false;Round.Practice=true;Round.Phase="Playing";Round.RoundId+=1;Round.Rally=0;Round.Ready={}
  local time=workspace:GetServerTimeNow()
  Round.Entries={[player]={Alive=true,Hits=0,Perfect=0,LastPosition=Vector3.new(0,8,28),LastMoveAt=time,MoveGrace=time+60}}
  Round.Receiver=player;Round.StartedAt=time;Round.EndsAt=time+120
  local root=player.Character.HumanoidRootPart;root.Anchored=true;root.CFrame=CFrame.new(0,8,28)
  Round.Balloon:launch(root.Position+Vector3.new(0,1.8,-6),Vector3.zero)
  Round.Balloon.Effects.Freeze=time+60;Round.Eligible=false;Round:broadcast()
  task.delay(3,function()Round.Balloon.Effects={};Round.Balloon.Velocity=Vector3.new(0,0,-(speed or 42))end)
  return Round.Balloon.Flight
 elseif command=="Report" then
  return {hits=Round.Entries[player].Hits,position=tostring(Round.Balloon.Position),flight=Round.Balloon.Flight,phase=Round.Phase}
 end
end
