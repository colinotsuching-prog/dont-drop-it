-- The server owns membership and the spectator flag. A click requests a change.
-- Keep the controls up until the matching State arrives, including after a reset.
local Players=game:GetService("Players")
local Gui=game:GetService("GuiService")
local Input=game:GetService("UserInputService")
local Theme=require(script.Parent.UITheme)
local Sky=require(script.Parent.SkyTheme)
local Loader=require(script.Parent.VisualAssetLoader)
local make, motion=Theme.make, Theme.Motion
local px, rel, hex=UDim2.fromOffset, UDim2.fromScale, Color3.fromHex
local center=Vector2.new(.5,.5)
local heavy=Theme.Fonts.Heading
local white,ink,muted=Sky.White,Sky.Ink,Sky.Muted
local paper=Sky.Paper
local View={}
View.__index=View

local function label(parent,name,text,position,size,font,color)
 return make("TextLabel",{Name=name,Text=text,Position=position,Size=size,TextScaled=true,
  FontFace=font or heavy,TextColor3=color or ink,BackgroundTransparency=1,
  TextXAlignment=Enum.TextXAlignment.Left},parent)
end

local function button(parent,name,text,position,size,primary,callback)
 local b=make("TextButton",{Name=name,Text=text,Position=position,Size=size,AnchorPoint=center,
  FontFace=heavy,TextSize=18,TextColor3=primary and white or ink,
  AutoButtonColor=false,Selectable=true},parent)
 Sky.pill(b,primary and "purple" or "plain")
 motion.button(b)
 b.Activated:Connect(callback)
 return b
end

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
 local root=make("Frame",{Name="Elimination",Visible=false,Active=true,BackgroundTransparency=1,
  Size=rel(1,1),ZIndex=45},ui.Gui.Root)
 self.Root=root
 -- Let the arena stay visible until the player chooses whether to spectate.
 make("Frame",{Name="Shade",ZIndex=1,BackgroundColor3=ink,BackgroundTransparency=.48,
  Position=px(-144,-144),Size=UDim2.new(1,288,1,288),Active=true},root)
 local panel=make("Frame",{Name="Panel",BackgroundColor3=paper,Size=px(524,274),
  Position=rel(.5,.5),AnchorPoint=center},root)
 Sky.panel(panel)
 self.Scale=make("UIScale",{},panel)
 local art=make("ImageLabel",{Name="Illustration",Size=px(365,184),Position=px(157,2),
  ImageRectSize=Vector2.new(756,382),
  BackgroundColor3=paper,ScaleType=Enum.ScaleType.Crop,ImageTransparency=.05},panel)
 Theme.corner(art,18)
 local fade=make("Frame",{Name="Fade",Size=rel(1,1),BackgroundColor3=paper},art)
 Theme.corner(fade,18)
 make("UIGradient",{Transparency=NumberSequence.new({
  NumberSequenceKeypoint.new(0,0),NumberSequenceKeypoint.new(.46,.03),
  NumberSequenceKeypoint.new(.72,.9),NumberSequenceKeypoint.new(1,.95)})},fade)
 local base=make("Frame",{Name="Base",Position=rel(0,.55),Size=rel(1,.45),BackgroundColor3=paper},art)
 make("UIGradient",{Rotation=90,Transparency=NumberSequence.new({
  NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(.63,.05),NumberSequenceKeypoint.new(1,0)})},base)
 self.Meta=label(panel,"Match","",px(26,25),px(280,17),heavy,Sky.Purple)
 local title=label(panel,"Title","YOU'RE OUT!",px(22,49),px(307,59),heavy)
 Theme.Lettering.title(title).Color=ink
 self.Reason=label(panel,"Reason","",px(26,120),px(332,23),Theme.Fonts.Amount,ink)
 self.Count=label(panel,"Remaining","",px(26,157),px(445,19),Theme.Fonts.Amount,muted)
 self.Watch=button(panel,"Spectate","Spectate",px(138,221),px(225,64),true,spectate)
 self.Leave=button(panel,"Leave","Back to Lobby",px(385,221),px(225,64),false,leave)
 self.Watch.TextSize=23
 self.Leave.TextSize=21
 link(self.Watch,self.Leave)

 local bar=make("Frame",{Name="Spectating",Visible=false,AnchorPoint=Vector2.new(.5,1),
  Size=px(490,72),Position=UDim2.new(.5,0,1,-20),BackgroundColor3=paper,ZIndex=30},ui.Gui.Root)
 self.Bar=bar
 Theme.corner(bar,22);Theme.stroke(bar,white,2,0)
 Theme.shadow(bar,4).BackgroundColor3=Sky.Purple
 self.BarScale=make("UIScale",{},bar)
 local dot=make("Frame",{Name="Live",Size=px(9,9),Position=px(17,17),BackgroundColor3=hex("FF5263")},bar)
 Theme.corner(dot,9)
 label(bar,"Header","SPECTATING",px(33,14),px(147,15),heavy,muted)
 self.Actor=label(bar,"Actor","",px(16,32),px(187,26),heavy)
 self.Next=button(bar,"Next","Next player",px(272,36),px(121,50),false,function()
  if self.Bar.Visible then self:track(true) end
 end)
 self.Exit=button(bar,"Leave","Back to Lobby",px(411,36),px(140,50),true,leave)
 self.Next.TextSize=16;self.Exit.TextSize=16
 link(self.Next,self.Exit)
 self.ResultLeave=button(ui.Results,"Leave","Back to Lobby",px(345,501),px(406,62),true,leave)
 self.ResultLeave.TextSize=24
 return self
end

function View:resize(available)
 self.Scale.Scale=math.clamp(math.min((available.X-24)/524,(available.Y-26)/274),.35,1.15)
 self.BarScale.Scale=math.clamp((available.X-18)/490,.4,1)
 self.Bar.Position=UDim2.new(.5,0,1,Input.TouchEnabled and -24 or -18)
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
 self.Next.Active=#live>1
 self.Next.Selectable=self.Next.Active
 self.Next.TextTransparency=self.Next.Active and 0 or .48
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
 self.Meta.Text=state.FFA and "FREE FOR ALL" or string.upper(mode).."   /   ROUND "..(state.RoundNumber or 1).." OF "..(state.TotalRounds or 3)
 self.Reason.Text=state.EliminationReason or "The balloon touched the floor."
 local count=state.Remaining or 0
 self.Count.Text=("%d %s still playing"):format(count,count==1 and "player" or "players")
 if (state.RoundNumber or 1)<(state.TotalRounds or 1) then
  self.Count.Text..=size>1 and "   /   Stay to rejoin if your team advances" or "   /   Waiting for the result"
 elseif size>1 then self.Count.Text..="   /   Leaving counts as a loss" end
 if changed then
  if not self.Loaded then
   self.Loaded=true
   Loader.apply(self.Root.Panel.Illustration,"ImageContent","Mode5",function()
    require(script.Parent.UIIcons).add(self.Root.Panel,"MapEmblem",px(357,20),px(134,127))
   end)
  end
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
