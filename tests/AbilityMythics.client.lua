-- Studio client fixture. Replays local results only, with no spins or network calls.
local run=game:GetService("RunService")
assert(run:IsStudio() and run:IsClient() and run:IsRunning())
local player=game.Players.LocalPlayer
local client=player.PlayerScripts:WaitForChild("DontDropClient",10)
local Lab=require(client.AbilityLab)
local audio,motion=require(client.AudioController),require(client.UIMotion)
local gui=game:GetService("GuiService")
local focus,play,reduced=gui.SelectedObject,audio.play,motion.Reduced
local screen=Instance.new("ScreenGui")
screen.Name="AbilityMythicsTest"
screen.DisplayOrder=101
screen.ZIndexBehavior=Enum.ZIndexBehavior.Sibling
screen.Parent=player.PlayerGui
local profile={Equipped="DoubleJump",AbilitySlot=1,AbilitySlots={"DoubleJump","","",""},
 Owned={DoubleJump=true,ChaosHit=true,BlackHole=true},Settings={},LuckyAbilitySpins=2}
local ui={Profile=profile,Gui={Root=Instance.new("Frame",screen)},
 Currency={bind=function()end},Remote={FireServer=function()error("Unexpected network action")end}}
ui.Gui.Root.Size=UDim2.fromScale(1,1)
ui.Gui.Root.BackgroundTransparency=1
local lab
function ui:close()lab:hide()end

local function repeatRoll(id,slot,cancel)
 local last=lab.Last
 local start=os.clock()
 profile.Equipped,profile.AbilitySlot,profile.AbilitySlots[slot]=id,slot,id
 lab:reveal({Id=id,Slot=slot,Duplicate=true,Lucky=slot==3})
 local layer=lab.Root.AbilityReveal
 local stage=layer.Stage.Carousel
 while stage.Parent and os.clock()-start<4.5 do
  assert(lab.Last==last and not layer:FindFirstChild(id.."Reveal"),"Reveal preceded landing")
  task.wait(.03)
 end
 assert(not stage.Parent and os.clock()-start>=2.9,"Carousel timing")
 -- First use can yield briefly while requiring the animation module.
 while lab.Reel and not lab.Reel.Cancel and os.clock()-start<4.6 do task.wait() end
 local landed=os.clock()
 local effect=layer:FindFirstChild(id.."Reveal")
 assert(effect and effect.Visible,id.." repeat skipped its reveal")
 assert(lab.Last==last and lab.Reel.Cancel,"Award preceded animation")
 if cancel then
  ui:close()
  assert(not lab.Reel and not effect.Parent and not layer.Parent and lab.Last==last,"Cancel failed")
  lab:show()
  return
 end
 local visible=false
 while lab.Last==last and os.clock()-landed<2.6 do
  if effect.Parent and effect.GroupTransparency<.5 and effect.Title.TextTransparency<.5 then
   visible=effect.Title.Text==(id=="ChaosHit" and "CHAOS HIT" or "BLACK HOLE")
  end
  task.wait(.03)
 end
 local duration=os.clock()-landed
 assert(visible,id.." animation never showed its title")
 assert(duration>=1.4 and duration<2.2,id.." reveal lasted "..duration)
 assert(not lab.Reel and not effect.Parent and not layer.Parent,"Reveal leaked")
 assert(lab.Last.Id==id and lab.Selected==id and lab.Slot==slot,"Wrong award")
 return duration
end

local ok,result=xpcall(function()
 if not audio.Initialized then audio.play=function()end end
 motion.Reduced=function()return false end
 lab=Lab.new(ui)
 lab:show()
 -- A late callback from the cancelled effect would interrupt the following roll.
 repeatRoll("BlackHole",3,true)
 local chaos=repeatRoll("ChaosHit",2)
 local hole=repeatRoll("BlackHole",3)
 motion.Reduced=function()return true end
 for slot,id in {[2]="ChaosHit",[3]="BlackHole"} do
  profile.Equipped,profile.AbilitySlot=id,slot
  local last=lab.Last
  lab:reveal({Id=id,Slot=slot,Duplicate=true})
  assert(lab.Last~=last and lab.Last.Id==id and not lab.Reel and not lab.Root:FindFirstChild("AbilityReveal"))
 end
 return {ChaosHit=chaos,BlackHole=hole,Cancelled=true,Reduced=true}
end,debug.traceback)
motion.Reduced,audio.play=reduced,play
if lab then lab:hide() end
screen:Destroy()
if not focus or focus.Parent then gui.SelectedObject=focus end
assert(ok,result)
return result
