-- Runs from ReplicatedFirst. No uploaded assets or game modules are required.
local Players=game:GetService("Players")
local ReplicatedFirst=game:GetService("ReplicatedFirst")
local ReplicatedStorage=game:GetService("ReplicatedStorage")
local RunService=game:GetService("RunService")
local TweenService=game:GetService("TweenService")
local TeleportService=game:GetService("TeleportService")
local player=Players.LocalPlayer
local playerGui=player:WaitForChild("PlayerGui")
local old=playerGui:FindFirstChild("DontDropLoading")
if old then old:Destroy()end

local ink=Color3.fromRGB(34,43,92)
local cream=Color3.fromRGB(255,249,228)
local blue=Color3.fromRGB(81,211,255)
local coral=Color3.fromRGB(255,75,112)
local muted=Color3.fromRGB(76,88,132)
local heading=Font.fromName("FredokaOne")
local body=Font.fromName("FredokaOne")
local function make(class,properties,parent)
 local object=Instance.new(class)
 for key,value in pairs(properties)do object[key]=value end
 object.Parent=parent
 return object
end
local function corner(parent,radius)
 make("UICorner",{CornerRadius=UDim.new(0,radius)},parent)
end
local function label(parent,name,text,position,size,textSize,color,bold)
 return make("TextLabel",{Name=name,Text=text,Position=position,Size=size,BackgroundTransparency=1,
  TextColor3=color,FontFace=bold and heading or body,TextSize=textSize,
  TextWrapped=true,TextXAlignment=Enum.TextXAlignment.Center,TextYAlignment=Enum.TextYAlignment.Center},parent)
end

local gui=make("ScreenGui",{Name="DontDropLoading",ResetOnSpawn=false,DisplayOrder=1000,
 ScreenInsets=Enum.ScreenInsets.None,ClipToDeviceSafeArea=false,ZIndexBehavior=Enum.ZIndexBehavior.Sibling},playerGui)
-- Render text directly so graphics quality cannot downsample the whole loading card.
local canvas=make("Frame",{Name="LoadingCanvas",Size=UDim2.fromScale(1,1),
 BackgroundColor3=Color3.new(1,1,1),BorderSizePixel=0,BackgroundTransparency=1,Active=true},gui)
local sky=make("Frame",{Name="Sky",Size=UDim2.fromScale(1,1),BackgroundColor3=Color3.new(1,1,1),BorderSizePixel=0},canvas)
make("UIGradient",{Rotation=90,Color=ColorSequence.new(Color3.fromRGB(71,188,255),Color3.fromRGB(178,250,247))},sky)
local function cloud(x,y,w)
 local group=make("Frame",{AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(x,y),Size=UDim2.fromScale(w,w),BackgroundTransparency=1},sky)
 make("UIAspectRatioConstraint",{AspectRatio=2.8,DominantAxis=Enum.DominantAxis.Width},group)
 for _,p in ipairs({{0,.49,.99,.51},{.09,.27,.36,.72},{.3,0,.4,1},{.56,.35,.32,.65}})do
  local puff=make("Frame",{BackgroundColor3=Color3.fromRGB(231,250,255),BorderSizePixel=0,
   Position=UDim2.fromScale(p[1],p[2]),Size=UDim2.fromScale(p[3],p[4])},group)
  corner(puff,500)
 end
end
cloud(.08,.22,.32);cloud(.92,.29,.26);cloud(.01,.98,.6);cloud(.92,.96,.5)
local card=make("Frame",{Name="LoadingCard",AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),
 Size=UDim2.fromOffset(500,346),BackgroundColor3=cream,BorderSizePixel=0},canvas)
corner(card,32)
make("UIStroke",{Color=ink,Thickness=3},card)
local scale=make("UIScale",{Scale=1},card)
-- Draw the brand badge locally, before the image service and game modules load.
local badge=make("Frame",{Name="BalloonBadge",Position=UDim2.fromOffset(191,9),Size=UDim2.fromOffset(118,80),
 BackgroundTransparency=1},card)
local function balloon(x,y,size,tilt,color)
 local holder=make("Frame",{Name="Balloon",Position=UDim2.fromOffset(x,y),Size=UDim2.fromOffset(size,size*1.6),Rotation=tilt,BackgroundTransparency=1},badge)
 local stringPart=make("Frame",{Name="String",Position=UDim2.fromScale(.48,.71),Size=UDim2.new(0,2,.25,0),
  BackgroundColor3=ink,BorderSizePixel=0},holder)
 corner(stringPart,2)
 local knot=make("Frame",{Name="Knot",Position=UDim2.fromScale(.41,.69),Size=UDim2.fromScale(.18,.12),Rotation=45,BackgroundColor3=color,BorderSizePixel=0},holder)
 corner(knot,2);make("UIStroke",{Color=ink,Thickness=1.5},knot)
 local shell=make("Frame",{Name="Body",Size=UDim2.fromScale(1,.74),BackgroundColor3=color,BorderSizePixel=0},holder)
 corner(shell,size);make("UIStroke",{Color=ink,Thickness=2.5},shell)
 local glint=make("Frame",{Name="Shine",Position=UDim2.fromScale(.2,.13),Size=UDim2.fromScale(.19,.28),Rotation=24,BackgroundColor3=Color3.new(1,1,1),BackgroundTransparency=.08,BorderSizePixel=0},shell)
 corner(glint,10)
end
balloon(12,19,37,-24,blue);balloon(70,19,37,24,Color3.fromRGB(255,218,66));balloon(37,1,44,2,coral)
-- ReplicatedFirst renders before shared modules arrive.
local title=label(card,"Title","DON'T DROP IT!",UDim2.fromOffset(24,88),UDim2.fromOffset(452,48),39,Color3.fromHex("FFFEFF"),true)
make("UIStroke",{Name="LetterOutline",Color=Color3.fromHex("14233D"),Thickness=.106,
 StrokeSizingMode=Enum.StrokeSizingMode.ScaledSize,LineJoinMode=Enum.LineJoinMode.Round},title)
local headline=label(card,"Headline","Getting everything ready",UDim2.fromOffset(24,137),UDim2.fromOffset(452,27),16,muted,false)
local stage=label(card,"LoadingStage","Connecting to the game",UDim2.fromOffset(32,182),UDim2.fromOffset(360,38),15,ink,true)
stage.TextXAlignment=Enum.TextXAlignment.Left
local percentage=label(card,"ProgressPercent","0%",UDim2.fromOffset(400,184),UDim2.fromOffset(68,34),17,ink,true)
percentage.TextXAlignment=Enum.TextXAlignment.Right
local track=make("Frame",{Name="ProgressTrack",Position=UDim2.fromOffset(32,226),Size=UDim2.fromOffset(436,13),
 BackgroundColor3=Color3.fromRGB(214,229,248),BorderSizePixel=0,ClipsDescendants=true},card)
corner(track,7);make("UIStroke",{Color=ink,Thickness=2},track)
local fill=make("Frame",{Name="ProgressFill",Size=UDim2.fromScale(0,1),BackgroundColor3=blue,BorderSizePixel=0},track)
corner(fill,7)
local notice=label(card,"LoadingNotice","Loading the lobby and your saved progress",UDim2.fromOffset(32,250),UDim2.fromOffset(436,36),13,muted,false)
local retry=make("TextButton",{Name="Retry",AnchorPoint=Vector2.new(.5,0),Position=UDim2.new(.5,0,0,288),
 Size=UDim2.fromOffset(184,44),Text="Rejoin game",FontFace=heading,TextSize=18,TextColor3=ink,
 BackgroundColor3=blue,BorderSizePixel=0,AutoButtonColor=true,Visible=false},card)
corner(retry,22);make("UIStroke",{Color=ink,Thickness=2,ApplyStrokeMode=Enum.ApplyStrokeMode.Border},retry)
local studioHint=label(card,"StudioRetryHint","Restart this playtest to retry.",UDim2.fromOffset(24,295),UDim2.fromOffset(452,34),13,muted,false)
studioHint.Visible=false

-- Only remove Roblox's loading screen after our independent GUI exists.
ReplicatedFirst:RemoveDefaultLoadingScreen()
local function resize()
 local size=canvas.AbsoluteSize
 if size.X>0 and size.Y>0 then scale.Scale=math.max(.2,math.min(1,(size.X-32)/500,(size.Y-32)/346))end
end
resize()
local resizeConnection=canvas:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize)
local started=os.clock();local leaving=false;local retrying=false;local retryError=false
local progressTween;local lastProgress=-1
local isStudio=RunService:IsStudio()
local function retryFailed()
 retrying=false;retryError=true;retry.Active=true;retry.Text="Try again"
end
local teleportConnection=TeleportService.TeleportInitFailed:Connect(function(who)
 if who==player and retrying then retryFailed()end
end)
retry.Activated:Connect(function()
 if leaving or retrying or isStudio then return end
 if game.PlaceId<=0 then retryFailed();return end
 retrying=true;retryError=false;retry.Active=false;retry.Text="Rejoining..."
 local ok=pcall(function()TeleportService:Teleport(game.PlaceId,player)end)
 if not ok then retryFailed()end
end)
local function message(value)
 return type(value)=="string"and value~=""and value or nil
end
while gui.Parent and not leaving do
 local shared=ReplicatedStorage:FindFirstChild("DontDrop")
 local serverReady=shared and shared:GetAttribute("DDServerReady")==true
 local clientReady=player:GetAttribute("DDClientReady")==true
 local balloonReady=player:GetAttribute("DDBalloonReady")==true
 local profileReady=player:GetAttribute("DDProfileLoaded")==true
 local character=player.Character
 local avatarReady=player:GetAttribute("DDAvatarReady")==true and character~=nil and character:GetAttribute("DDStandardAvatar")==true and character:FindFirstChild("HumanoidRootPart")~=nil
 local serverError=shared and message(shared:GetAttribute("DDServerError"))
 local clientError=message(player:GetAttribute("DDClientLoadError"))
 local profileError=message(player:GetAttribute("DDProfileError"))
 local avatarError=message(player:GetAttribute("DDAvatarError"))
 local errorText=serverError or clientError or profileError or avatarError
 local worldProgress=shared and shared:GetAttribute("DDServerProgress")or 0
 if type(worldProgress)~="number"or worldProgress~=worldProgress then worldProgress=0 end
 worldProgress=serverReady and 1 or math.clamp(worldProgress,0,1)
 local progress=.55*worldProgress+(clientReady and .15 or 0)+(balloonReady and .1 or 0)+(profileReady and .15 or 0)+(avatarReady and .05 or 0)
 local readyCount=(serverReady and 1 or 0)+(clientReady and 1 or 0)+(balloonReady and 1 or 0)+(profileReady and 1 or 0)+(avatarReady and 1 or 0)
 gui:SetAttribute("LoadProgress",progress);gui:SetAttribute("StagesReady",readyCount);gui:SetAttribute("LoadError",errorText)
 if progress~=lastProgress then
  lastProgress=progress
  if progressTween then progressTween:Cancel()end
  progressTween=TweenService:Create(fill,TweenInfo.new(.18,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),{Size=UDim2.fromScale(progress,1)})
  progressTween:Play()
 end
 percentage.Text=tostring(math.floor(progress*100+.0001)).."%"
 local slow=os.clock()-started>=60
 retry.Visible=(errorText~=nil or slow)and not isStudio and game.PlaceId>0
 studioHint.Visible=(errorText~=nil or slow)and isStudio
 fill.BackgroundColor3=errorText and coral or blue
 if errorText then
  headline.Text="Couldn't finish loading"
  stage.Text=profileError and "Saved progress is unavailable"or avatarError and "Your avatar couldn't finish loading"or serverError and "The server couldn't finish starting"or "The game couldn't finish starting"
  notice.Text=retryError and "Couldn't reconnect. Please try again."or "Rejoin the game to try again."
 else
  headline.Text="Getting everything ready"
  if not shared then stage.Text="Connecting to the game"
  elseif not serverReady then stage.Text=message(shared:GetAttribute("DDServerStage"))or "Preparing the lobby"
  elseif not clientReady then stage.Text="Starting game controls"
  elseif not balloonReady then stage.Text="Preparing the balloon"
  elseif not profileReady then stage.Text="Loading your saved progress"
  elseif not avatarReady then stage.Text="Preparing your avatar"
  else stage.Text="Ready to play"end
  notice.Text=retryError and "Couldn't reconnect. Please try again."or slow and "This is taking longer than usual. You can keep waiting or retry."or "Loading the lobby and your saved progress"
 end
 if readyCount==5 and not errorText then
  leaving=true;stage.Text="Ready to play";percentage.Text="100%";retry.Visible=false;studioHint.Visible=false
  if progressTween then progressTween:Cancel()end
  fill.Size=UDim2.fromScale(1,1)
  headline.Text="Ready to play"
  notice.Text=""
  local fade=TweenInfo.new(.3,Enum.EasingStyle.Quad,Enum.EasingDirection.Out)
  for _,item in ipairs(canvas:GetDescendants()) do
   if item:IsA("GuiObject") then
    local goals={BackgroundTransparency=1}
    if item:IsA("TextLabel") or item:IsA("TextButton") then goals.TextTransparency=1 end
    TweenService:Create(item,fade,goals):Play()
   elseif item:IsA("UIStroke") then
    TweenService:Create(item,fade,{Transparency=1}):Play()
   end
  end
  task.wait(fade.Time)
  resizeConnection:Disconnect();teleportConnection:Disconnect();gui:Destroy()
  break
 end
 task.wait(.1)
end
if resizeConnection.Connected then resizeConnection:Disconnect()end
if teleportConnection.Connected then teleportConnection:Disconnect()end
