local Test={}
function Test.run(Round,players,check)
 local Server=game.ServerScriptService.DontDropServer
 local World=require(Server.World)
 local Boards=require(Server.LobbyBoards)
 local displays=World.Lobby:FindFirstChild("Leaderboards")
 check("Lobby has three separate standings panels",displays and #displays:GetChildren()==3)
 for _,name in ipairs({"StreakDisplay","LeaderboardDisplay","PlaytimeDisplay"})do
  local panel=displays:FindFirstChild(name)
  check(name.." is a non-blocking sign",panel and panel.LiveBoard and not panel.LiveBoard.AlwaysOnTop and not panel.CanCollide and not panel.CanQuery)
  check(name.." has three distinct medal colors",panel.LiveBoard.Row1.Medal.BackgroundColor3~=panel.LiveBoard.Row2.Medal.BackgroundColor3 and panel.LiveBoard.Row2.Medal.BackgroundColor3~=panel.LiveBoard.Row3.Medal.BackgroundColor3)
 end
 check("Map board and center PLAY interaction removed",not World.Lobby:FindFirstChild("MapsDisplay") and not World.Lobby:FindFirstChild("PlayInteraction"))
 local saved={}
 for i,player in ipairs(players)do
  saved[player]=player:GetAttributes()
  player:SetAttribute("DDWins",i*3)
  player:SetAttribute("DDWinStreak",#players-i+1)
  player:SetAttribute("DDPlaytimeSeconds",i*3600+5*60)
 end
 Boards.updatePlayers()
 local wins,streak,clock=Boards.Displays.Wins.Rows[1],Boards.Displays.WinStreak.Rows[1],Boards.Displays.PlaytimeSeconds.Rows[1]
 local winner,value,leader,time=wins.Frame:GetAttribute("UserId"),wins.Value.Text,streak.Frame:GetAttribute("UserId"),clock.Value.Text
 for player,attributes in pairs(saved)do
  for _,key in ipairs({"DDWins","DDWinStreak","DDPlaytimeSeconds"})do player:SetAttribute(key,attributes[key])end
 end
 Boards.updatePlayers()
 check("Wins are sorted using live totals",winner==players[#players].UserId and value==tostring(#players*3))
 check("Streaks are sorted independently",leader==players[1].UserId)
 check("Total played hours and minutes are displayed",time==tostring(#players).."h 05m")
 local Data=require(Server.DataService)
 local prior=Data.sanitize({Version=3,Wins=7})
 check("Older profiles retain wins and start new counters cleanly",prior.Wins==7 and prior.WinStreak==0 and prior.PlaytimeSeconds==0)
 local dirty=Data.sanitize({Wins=3,WinStreak=math.huge,PlaytimeSeconds=0/0})
 check("Invalid streak and time data cannot enter the boards",dirty.WinStreak==0 and dirty.PlaytimeSeconds==0)
end
return Test
