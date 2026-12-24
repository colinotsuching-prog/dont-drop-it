-- The outdoor lobby. The Blender layout supplies the street, its collision and
-- its lamps. Pads, boards, training court and vendor keep their own code and are
-- only moved to the spots named in the layout's "hooks".
local Court=require(script.Parent.StreetCourt)
local HallPanels=require(script.Parent.HallPanels)
local District={}
local V,CF=Vector3.new,CFrame.new
local layoutName="CourtDistrict"
local half=CFrame.Angles(0,math.pi,0)
-- The ring is the layout's centre. FreeForAllPad puts it here at lobby scale.
local function ground(origin,scale)return CF(origin+V(0,0,-5*scale))end
local function spot(frame,row)
 return frame*CF(V(table.unpack(row.pos)))*CFrame.Angles(0,math.rad(row.yaw or 0),0)
end
local function anchored(model)
 for _,p in model:GetDescendants()do if p:IsA("BasePart")then p.Anchored=true end end
end
-- True only with every model and every hook present, so a partly imported kit
-- keeps the indoor club instead of leaving players in a half-built street.
function District.ready()
 local source=script.Parent.CourtLayout:FindFirstChild(layoutName)
 local hooks=source and require(source).hooks
 if not hooks or not Court.ready(layoutName) or not Court.ready("FfaRing")then return false end
 for _,name in {"boards","pads","leaderboards","leaderboardPrompt","vendor","favoriteBoard","training","circuit"}do
  if not hooks[name]then return false end
 end
 return #hooks.boards==6 and #hooks.pads==6 and #hooks.leaderboards==3 and #hooks.circuit>0
end
-- Carry a pad, its circles and both boards as one rigid piece, so the painted
-- marks, sensors and portrait columns keep facing each other.
local function stations(lobby,frame,hooks)
 local height={}
 for _,row in hooks.pads do height[row.name]=spot(frame,row).Position end
 for _,row in hooks.boards do
  local pad,board=lobby.MatchPads[row.name],lobby.MatchBoards[row.name.."Board"]
  local move=spot(frame,row)*board.CFrame:Inverse()
  board.CFrame=move*board.CFrame
  local mode=lobby.MatchBoards[row.name.."Mode"]
  mode.CFrame=move*mode.CFrame
  local flat=move*pad.CFrame
  local want=height[row.name]
  local off=V(flat.Position.X-want.X,0,flat.Position.Z-want.Z).Magnitude
  if off>1 then warn(("Match pad %s sits %.1f studs from its painted spot"):format(row.name,off))end
  local shift=CF(0,want.Y+.05-flat.Position.Y,0)*move
  for _,p in pad:GetDescendants()do if p:IsA("BasePart")then p.CFrame=shift*p.CFrame end end
  pad.CFrame=shift*pad.CFrame
 end
end
-- tools: group, resize, training, favoriteBoard and scale from ClubLobby.
function District.build(origin,parent,tools)
 local hooks=require(script.Parent.CourtLayout[layoutName]).hooks
 local lobby=tools.group(nil,"Lobby",true)
 local labels=tools.group(lobby,"Signage")
 tools.group(lobby,"Showcase")
 tools.training(lobby,origin)
 tools.favoriteBoard(labels,origin)
 HallPanels.build(lobby,origin)
 tools.resize(lobby,origin)
 local scale=lobby:GetScale()
 lobby:SetAttribute("LobbyScale",tools.scale)
 lobby:SetAttribute("CourtLobby",true)
 tools.measurePads(lobby)
 local frame=ground(origin,scale)
 stations(lobby,frame,hooks)
 local shift=V(table.unpack(hooks.training.center))+frame.Position
 local floor=lobby.TrainingCollision["Court floor"]
 local move=shift-(floor.Position+V(0,floor.Size.Y*.5,0))
 for _,p in lobby.TrainingCollision:GetChildren()do p.CFrame+=move end
 labels.FavoriteBoard.CFrame=spot(frame,hooks.favoriteBoard)
 -- Scenery is already in studs, so it joins after the scaling above.
 local street=Court.build(layoutName,frame,lobby,function(asset)return asset:sub(1,8)=="ability_"end)
 for _,folder in street:GetChildren()do folder.Parent=lobby end
 street:Destroy()
 anchored(lobby.Art)
 local count=0
 for _,p in lobby.Art:GetDescendants()do if p:IsA("MeshPart")then count+=1 end end
 lobby.Art:SetAttribute("PartCount",count)
 lobby.Collision:SetAttribute("RoomScale",tools.scale)
 lobby.Parent=parent
 game.ReplicatedStorage.DontDrop:SetAttribute("CourtLobby",true)
 return lobby,lobby.Collision
end
-- World frames for the pieces other modules own. Nil for the indoor club.
function District.places(lobby,origin)
 if not lobby:GetAttribute("CourtLobby")then return end
 local hooks=require(script.Parent.CourtLayout[layoutName]).hooks
 local frame=ground(origin,lobby:GetScale())
 local places={Fountain=Court.find(layoutName,frame,"ability_fountain"),Vendor=spot(frame,hooks.vendor),
  Leaderboard=spot(frame,hooks.leaderboardPrompt).Position,Displays={},Circuit={}}
 -- Live screens are drawn on the back face of their part.
 for _,row in hooks.leaderboards do places.Displays[row.name]=spot(frame,row)*half end
 for _,row in hooks.circuit do table.insert(places.Circuit,{row.name,spot(frame,row).Position})end
 return places
end
return District
