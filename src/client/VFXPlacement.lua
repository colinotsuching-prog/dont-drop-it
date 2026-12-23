-- Visual placement only: these queries never participate in combat or traversal validation.
local Players=game:GetService("Players")
local Placement={}
function Placement.contact(center,direction,actor)
 local hand=actor and(actor:FindFirstChild("RightHand")or actor:FindFirstChild("Right Arm"))
 local toward=hand and(hand.Position-center)or-direction
 if toward.Magnitude<.001 then toward=-Vector3.zAxis end
 toward=toward.Unit
 -- The rendered body is an ellipsoid: keep the flash just outside its surface.
 local radius=1/math.sqrt((toward.X/1.5)^2+(toward.Y/1.88)^2+(toward.Z/1.5)^2)
 return center+toward*(radius+.09)
end
function Placement.floorFrame(position,folder,actor)
 local ignore={};if folder then ignore[#ignore+1]=folder end;if actor then ignore[#ignore+1]=actor end
 for _,player in Players:GetPlayers()do if player.Character then ignore[#ignore+1]=player.Character end end
 local bots=workspace:FindFirstChild("DontDropBots");if bots then ignore[#ignore+1]=bots end
 local stage=workspace:FindFirstChild("DontDropVFXPreviewStage")
 if stage then for _,child in stage:GetChildren()do if child:IsA("Model")then ignore[#ignore+1]=child end end end
 local params=RaycastParams.new();params.FilterType=Enum.RaycastFilterType.Exclude;params.FilterDescendantsInstances=ignore
 local hit=workspace:Raycast(position+Vector3.yAxis,Vector3.new(0,-80,0),params)
 if not hit then return CFrame.new(position)end
 local up=hit.Normal;local right=up:Cross(math.abs(up.Z)<.95 and Vector3.zAxis or Vector3.xAxis).Unit
 return CFrame.fromMatrix(hit.Position+up*.07,right,up,right:Cross(up))
end
return Placement
