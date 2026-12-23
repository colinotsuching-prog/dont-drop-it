-- Run in a Studio client. All state is local to this fixture.
local run=game:GetService("RunService")
assert(run:IsStudio() and run:IsClient() and run:IsRunning())
local player=game.Players.LocalPlayer
local client=player.PlayerScripts:WaitForChild("DontDropClient",10)
local Lab=require(client.AbilityLab)
local defs=require(game.ReplicatedStorage.DontDrop.AbilityDefinitions)
local audio=require(client.AudioController)
local motion=require(client.UIMotion)
local gui=game:GetService("GuiService")
local previousFocus=gui.SelectedObject
local previousReduced,previousPlay=motion.Reduced,audio.play
local screen=Instance.new("ScreenGui")
screen.Name="AbilityRevealTest"
screen.DisplayOrder=101
screen.ZIndexBehavior=Enum.ZIndexBehavior.Sibling
screen.Parent=player.PlayerGui
local requests={}
local ui={
 Gui={Root=Instance.new("Frame",screen)},
 Profile={Equipped="DoubleJump",Owned={DoubleJump=true},Settings={},AbilitySlot=1,
  AbilitySlots={"DoubleJump","","",""},LuckyAbilitySpins=2,NormalAbilitySpins=2},
 Currency={bind=function(_,label)label.Text="125" end},
 Remote={FireServer=function(_,action,data)table.insert(requests,{Action=action,Data=data})end},
}
ui.Gui.Root.Size=UDim2.fromScale(1,1)
ui.Gui.Root.BackgroundTransparency=1
local lab
function ui:close()lab:hide()end

-- Sample the visible card as a player would see it, independently of the award.
local function observe(packet)
 local expected=defs.ById[packet.Id]
 local selected,last=lab.Selected,lab.Last
 local started=os.clock()
 lab:reveal(packet)
 local layer=lab.Root.AbilityReveal
 local stage=layer.Stage.Carousel
 local seen={}
 local count=0
 local name,tier,x,since
 local function elapsed()return os.clock()-started end
 while stage.Parent and elapsed()<4.5 do
  local focus
  for _,card in stage:GetChildren() do
   if card.Name=="Candidate" and card.Visible then
    if packet.Lucky then assert(card.Tier.Text~="COMMON","Common on a Lucky reel") end
    if not focus or card.ZIndex>focus.ZIndex then focus=card end
   end
  end
  assert(focus,"No card visible")
  if name~=focus.Ability.Text then
   name=focus.Ability.Text
   since=elapsed()
   if not seen[name] then count+=1;seen[name]=true end
  end
  tier=focus.Tier.Text
  x=focus.Position.X.Scale
  assert(lab.Selected==selected and lab.Last==last,"Selection leaked before reveal")
  task.wait(.03)
 end
 local cycle=elapsed()
 assert(count>=4 and cycle>=2.9 and cycle<4.5,"Carousel timing or variety")
 assert(name==expected.Name,("Landed on %s but server awarded %s"):format(name,expected.Name))
 assert(tier==expected.Rarity:upper() and math.abs(x-.5)<.02,"Wrong tier or off-center card")
 assert(cycle-since>=.2,"Final card disappeared before it could settle")
 if packet.Id=="TimeStop" and not packet.Duplicate then
  assert(layer.Parent and lab.Reel and lab.Reel.Cancel,"Clock reveal was skipped")
  while lab.Last==last and elapsed()<7.5 do task.wait(.05) end
  assert(elapsed()-cycle>=1.6 and elapsed()-cycle<3.45,"Clock missed its expected completion")
 end
 assert(lab.Last and lab.Last~=last and lab.Last.Id==packet.Id and lab.Selected==packet.Id)
 assert(lab.Slot==packet.Slot and ui.Profile.AbilitySlots[lab.Slot]==lab.Selected,"Wrong result slot")
 assert(lab.Name.Text==name and not lab.Reel and not layer.Parent,"Award did not match final card")
 return {Cycle=cycle,Total=elapsed(),Candidates=count,Landed=name,Slot=lab.Slot}
end

local ok,result=xpcall(function()
 -- Tool execution may have an isolated module cache. Keep the test from
 -- initializing a second audio controller with persistent UI listeners.
 if not audio.Initialized then audio.play=function()end end
 motion.Reduced=function()return false end
 lab=Lab.new(ui)
 lab:show()
 task.wait(.55)
 assert(lab.Slot==1 and #lab.Slots==4)
 for i=1,4 do
  local button=lab.Slots[i].Button
  assert(button==lab.Root.Panel.Slots["Slot"..i] and button.Visible and button.AbsoluteSize.X>0)
 end
 local row
 for _,candidate in lab.Rows do
  if candidate.Def.Id=="TimeStop" then row=candidate end
 end
 assert(row and row.Def.Rarity=="Mythic","Missing Time Stop card")
 assert(lab.Selected=="DoubleJump" and not row.Owned)
 -- Slot selection does not equip or spend. Only the mock receives the roll.
 lab:pickSlot(2)
 assert(lab.Slot==2 and #requests==0)
 lab:roll(false)
 assert(#requests==1 and requests[1].Action=="Roll" and requests[1].Data.Slot==2)
 -- The profile packet normally precedes the corresponding result packet.
 ui.Profile.Owned.TimeStop=true
 ui.Profile.AbilitySlots[2]="TimeStop"
 ui.Profile.AbilitySlot=2
 ui.Profile.Equipped="TimeStop"
 lab:refresh()
 assert(not row.Owned,"Profile refresh leaked the result")
 local normal=observe({Id="TimeStop",Slot=2})
 assert(row.Owned and lab.Policy.Text:find("Time Stop",1,true))
 -- Owning every ability must still allow both reels, including a Lucky repeat.
 for _,def in defs.List do ui.Profile.Owned[def.Id]=true end
 lab:refresh()
 assert(lab.CanRoll,"Full ownership blocked a funded normal roll")
 lab:pickSlot(4)
 lab:roll(true)
 assert(#requests==2 and requests[2].Action=="LuckyRoll" and requests[2].Data.Slot==4)
 ui.Profile.AbilitySlots[4]="Portal"
 ui.Profile.AbilitySlot=4
 ui.Profile.Equipped="Portal"
 lab:refresh()
 local lucky=observe({Id="Portal",Slot=4,Lucky=true,Duplicate=true})
 -- Closing the lab must detach the carousel even while a step is pending.
 lab:reveal({Id="SuperHit",Slot=3,Duplicate=true})
 local interrupted=lab.Root.AbilityReveal
 ui:close()
 task.wait(.28)
 assert(not interrupted.Parent and not lab.Reel and lab.Last.Id=="Portal")
 motion.Reduced=function()return true end
 lab:show()
 ui.Profile.AbilitySlots[3]="GravityFlip"
 ui.Profile.AbilitySlot=3
 ui.Profile.Equipped="GravityFlip"
 lab:reveal({Id="GravityFlip",Slot=3,Duplicate=true})
 assert(lab.Last.Id=="GravityFlip" and lab.Slot==3 and not lab.Reel,"Reduced motion must skip the carousel")
 -- Inspect a filled slot, then select a different owned ability to save there.
 lab:pickSlot(1)
 assert(lab.Selected=="DoubleJump" and #requests==2)
 lab:select("ChaosHit")
 lab:equip()
 assert(#requests==3 and requests[3].Action=="Equip")
 assert(requests[3].Data.Slot==1 and requests[3].Data.Id=="ChaosHit","Wrong equip request")
 return {Normal=normal,Lucky=lucky,Slots=#lab.Slots,Cancelled=true,Reduced=true}
end,debug.traceback)
motion.Reduced, audio.play=previousReduced,previousPlay
if lab then lab:hide() end
screen:Destroy()
if not previousFocus or previousFocus.Parent then gui.SelectedObject=previousFocus end
assert(ok,result)
return result
