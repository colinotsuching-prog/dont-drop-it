-- The server owns membership and the spectator flag. A click requests a change.
-- Keep the controls up until the matching State arrives, including after a reset.
local Players=game:GetService("Players")
local Gui=game:GetService("GuiService")
local Input=game:GetService("UserInputService")
local Kit=require(script.Parent.UIKit)
local motion=Kit.Motion
local C=Kit.Colors
local px,rel=UDim2.fromOffset,UDim2.fromScale
local middle=Vector2.new(.5,.5)
local View={}
View.__index=View

local function link(left,right)
 left.NextSelectionRight=right
 right.NextSelectionLeft=left
end

local function focus(b)
 if Input:GetLastInputType().Name:match("^Gamepad") then Gui.SelectedObject=b end
end

function View.new(ui)
 local self=setmetatable({UI=ui},View)
 local function leave()
  local s=ui.State
  if s.MatchId and (s.Phase=="Results" or (s.Phase=="Playing" and s.Eliminated)) then
   ui.Remote:FireServer("LeaveMatch",{MatchId=s.MatchId,RoundId=s.RoundId})
  end
 end
 local function spectate()
  local s=ui.State
  if self.Root.Visible and s.MatchId and s.Eliminated and s.Phase=="Playing" then
   ui.Remote:FireServer("Spectate",{MatchId=s.MatchId,RoundId=s.RoundId})
  end
 end
  -- Let the arena stay visible until the player chooses whether to spectate.
 local root=Kit.clear(ui.Gui.Root,"Elimination",{Visible=false,Active=true,Size=rel(1,1),ZIndex=45})
 self.Root=root
 Kit.backdrop(root)
 self.Sheet=Kit.panel(root,"Panel",{Title="YOU'RE OUT!",Icon="Career",Color=C.Red})
 local panel=self.Sheet.Root
 self.Scale=Instance.new("UIScale");self.Scale.Parent=panel
 self.Reason=Kit.text(panel,"Reason","","Number",{TextSize=20,TextWrapped=true})
 self.MetaBox,self.Meta=Kit.pill(panel,"Match","",C.Paper)
 self.CountBox,self.Count=Kit.pill(panel,"Remaining","",C.Sun)
 self.Note=Kit.text(panel,"Note","","Small",{TextWrapped=true})
 self.Watch=Kit.button(panel,"Spectate","Spectate","primary",{TextSize=20},spectate)
 self.Leave=Kit.button(panel,"Leave","Back to lobby","secondary",{TextSize=18},leave)
 link(self.Watch,self.Leave)

 local bar=Kit.card(ui.Gui.Root,"Spectating",{Visible=false,AnchorPoint=Vector2.new(.5,1),ZIndex=30})
 self.Bar=bar
 self.Header=Kit.text(bar,"Header","Spectating","Small",{TextColor3=C.Muted})
 self.Actor=Kit.text(bar,"Actor","","Number",{TextSize=20,TextTruncate=Enum.TextTruncate.AtEnd})
 self.Next=Kit.button(bar,"Next","Next player","sky",{TextSize=16},function()
  if self.Bar.Visible then self:track(true) end
 end)
 self.Exit=Kit.button(bar,"Leave","Lobby","secondary",{TextSize=16},leave)
 link(self.Next,self.Exit)
 self.ResultLeave=Kit.button(ui.Results,"Leave","BACK TO LOBBY","primary",{TextSize=24},leave)
 return self
end

function View:resize(available)
 local view=Kit.screen(available)
 self.Scale.Scale=view.Scale
 local w,h=math.min(view.W-16,520),math.min(view.H-16,view.Compact and 264 or 320)
 local x,y,bw,bh=self.Sheet:layout(w,h,view.Compact)
 local button=view.Compact and 48 or 60
 local gap=view.Gap
 Kit.place(self.Reason,x,y,bw,26)
 local half=math.floor((bw-gap)*.5)
 Kit.place(self.MetaBox,x,y+26+gap,half,32)
 Kit.place(self.CountBox,x+half+gap,y+26+gap,half,32)
 local top=y+26+gap+32+4
 Kit.place(self.Note,x,top,bw,math.max(18,y+bh-button-gap-top))
 Kit.place(self.Watch,x,y+bh-button,half,button)
 Kit.place(self.Leave,x+half+gap,y+bh-button,half,button)
 local wide=math.min(available.X-16,520)
 local exit,after=wide<440 and 88 or 104,wide<440 and 116 or 136
 self.Bar.Size=px(wide,68)
 self.Bar.Position=UDim2.new(.5,0,1,Input.TouchEnabled and -24 or -16)
 Kit.place(self.Exit,wide-10-exit,10,exit,48)
 Kit.place(self.Next,wide-18-exit-after,10,after,48)
 local name=wide-18-exit-after-28
 Kit.place(self.Header,16,10,name,18)
 Kit.place(self.Actor,16,30,name,26)
end

local function restoreSubject()
 local character=Players.LocalPlayer.Character
 local localHum=character and character:FindFirstChildOfClass("Humanoid")
 local camera=workspace.CurrentCamera
 if camera and localHum then camera.CameraSubject=localHum end
end

-- Stay on a chosen actor as the roster shrinks. Cycle only living members.
function View:track(advance)
 local s=self.UI.State
 if not self.Bar.Visible or not s.Spectating then return end
 local live={}
 local chosen=self.SubjectId or s.Receiver
 for _,e in ipairs(s.Entries) do
  if e.Alive and e.Id~=Players.LocalPlayer.UserId then table.insert(live,e) end
 end
 table.sort(live,function(a,b)return a.Id<b.Id end)
 if #live<=1 and Gui.SelectedObject==self.Next then Gui.SelectedObject=self.Exit end
 if self.Next.Active~=(#live>1) then Kit.setEnabled(self.Next,#live>1) end
 local start=1
 for i,e in ipairs(live) do
  if e.Id==chosen then start=advance and i%#live+1 or i;break end
 end
 local camera=workspace.CurrentCamera
 for offset=0,#live-1 do
  local e=live[(start-1+offset)%#live+1]
  local c=self.Resolve(e.Id)
  local h=c and c:FindFirstChildOfClass("Humanoid")
  local r=c and c:FindFirstChild("HumanoidRootPart")
  if camera and r and h and h.Health>0 and (not s.ArenaOrigin or (r.Position-s.ArenaOrigin).Magnitude<160) then
   self.SubjectId=e.Id
   self.Actor.Text=e.Name
   camera.CameraType=Enum.CameraType.Custom
   camera.CameraSubject=h
   return
  end
 end
 if self.SubjectId then restoreSubject() end
 self.SubjectId=nil
 self.Actor.Text="Waiting for players…"
end

-- Reacquire a streamed-in actor or a camera reset by CharacterAdded. Avoid
-- polling every player or creating extra connections while the HUD is hidden.
function View:tick(dt)
 if not self.Bar.Visible then return end
 self.Elapsed+=dt
 if self.Elapsed<.25 then return end
 self.Elapsed=0
 self:track(false)
end

function View:show(state)
 local watching=state.Spectating==true
 local changed=not (self.Root.Visible or self.Bar.Visible) or watching~=self.Bar.Visible
 self.Root.Visible=not watching
 self.Bar.Visible=watching
 if watching then
  self.Elapsed=0
  self:track(false)
  if changed then
   motion.pop(self.Bar,self.Bar.Position)
   focus(self.Next.Active and self.Next or self.Exit)
  end
  return
 end
 local size=state.PadMode or 0
 local mode=size>0 and (size.."v"..size) or "Practice"
 self.Meta.Text=state.FFA and "Free for all" or mode.."  ·  Round "..(state.RoundNumber or 1).."/"..(state.TotalRounds or 3)
 self.Reason.Text=state.EliminationReason or "The balloon touched the floor."
 local count=state.Remaining or 0
 self.Count.Text=("%d still playing"):format(count)
 self.Note.Text=""
 if (state.RoundNumber or 1)<(state.TotalRounds or 1) then
  self.Note.Text=size>1 and "Stay to rejoin if your team advances." or "Stay for the next round."
 elseif size>1 then self.Note.Text="Leaving counts as a loss." end
 if changed then
  motion.pop(self.Root.Panel,rel(.5,.5))
  focus(self.Watch)
 end
end

function View:hide()
 if self.Bar.Visible then restoreSubject() end
 self.SubjectId=nil
 self.Root.Visible=false
 self.Bar.Visible=false
end

return View
