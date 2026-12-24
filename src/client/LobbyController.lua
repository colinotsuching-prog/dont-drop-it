local Run=game:GetService("RunService")
local player=game:GetService("Players").LocalPlayer
local Showcase=require(script.Parent.ClubShowcase)
local Station=require(script.Parent.AbilityStationView)
local Controller={}
function Controller:init(ui)
 local current
 local doors={}
 local opened=0
 local scale=1
 local function bind(lobby)
  current=lobby;opened=0
  scale=lobby:GetAttribute("LobbyScale") or 1
  doors={}
  Showcase:bind(lobby,ui)
  task.defer(function()
   -- The street brings its own finish. These pieces dress the indoor club.
   if lobby.Parent and not lobby:GetAttribute("CourtLobby") then require(script.Parent.ArenaFinish).mount(lobby,ui) end
  end)
 end
 local function slide(lobby,root,dt)
  local ambient=lobby:FindFirstChild("Ambient")
  if not ambient then return end
  if not doors[1] or not doors[2] then
   for index,name in ipairs({"TrainingDoorLeft","TrainingDoorRight"}) do
    local door=ambient:FindFirstChild(name)
    if door and not doors[index] and door:FindFirstChild("Glazing") then
     doors[index]={Model=door,Base=door:GetPivot()}
    end
   end
   if not doors[1] or not doors[2] then return end
  end
  local center=doors[1].Base.Position:Lerp(doors[2].Base.Position,.5)
  local offset=(root.Position-center)/scale
  local near=math.abs(offset.X)<11 and math.abs(offset.Z)<10 and math.abs(offset.Y)<9
  local nextOpen=math.clamp(opened+(near and 1 or -1)*dt*3.3,0,1)
  if nextOpen==opened then return end
  opened=nextOpen
  local travel=6.95*scale*opened*opened*(3-2*opened)
  for i,door in ipairs(doors) do
   door.Model:PivotTo(door.Base+Vector3.new(0,0,i==1 and -travel or travel))
  end
 end
 Run.Heartbeat:Connect(function(dt)
  local world=workspace:FindFirstChild("DontDropWorld")
  local lobby=world and world:FindFirstChild("Lobby")
  local character=player.Character
  local root=character and character:FindFirstChild("HumanoidRootPart")
  if not (lobby and root)then return end
  if current~=lobby then bind(lobby)end
  slide(lobby,root,dt)
  Station.step(ui,lobby,root,dt)
 end)
end
return Controller
