"""Offline integration test for the real keyboard view, actions and profile settings."""
from pathlib import Path
from spin_fixture import spin_profiles
from subprocess import run
from tempfile import NamedTemporaryFile

root = Path(__file__).resolve().parents[1]
src = root / "src"
data = (src / "server/DataService.lua").read_text()
shim = """
local function signal()
 local signal = {}
 function signal:Connect(callback)
  assert(not signal.fire, "duplicate capture listener")
  signal.fire = callback
  return {Disconnect=function() signal.fire=nil end}
 end
 return signal
end
local UIS = {KeyboardEnabled=true, InputBegan=signal(), WindowFocusReleased=signal(), TextBoxFocused=signal()}
function UIS:GetFocusedTextBox() return self.Box end
function UIS:GetStringForKeyCode(key) return key end
local GUI = {MenuOpened=signal()}
local CAS = {Bindings={}}
function CAS:BindActionAtPriority(name, callback, _, priority, ...)
 assert(not self.Bindings[name])
 self.Bindings[name] = {Call=callback, Priority=priority, Keys={...}}
end
function CAS:UnbindAction(name)
 assert(self.Bindings[name])
 self.Bindings[name] = nil
end
local Enum = {ContextActionPriority={High={Value=3000},Default={Value=2000}},
 UserInputType={Keyboard=1}, UserInputState={Begin=2}, ContextActionResult={Pass=3},
 KeyCode=setmetatable({}, {__index=function(_, key) return key end})}
local controls = {}
local function object(parent,name,text,_,_,_,callback)
 local widget = {Text=text, Click=callback}
 controls[name]=widget
 return widget
end
local script={Parent={UITheme={button=object,frame=object,label=object,stroke=function()end,Colors={}},
 SkyTheme={pill=function(widget,style) widget.Style=style end}}}
local shared={}
local game={ReplicatedStorage={DontDrop=shared}, UserInputService=UIS, GuiService=GUI, ContextActionService=CAS}
function game:GetService(name) return assert(self[name]) end
local function require(mod) return assert(mod) end
local UDim2={new=function()end,fromOffset=function()end}
local task={delay=function()end}
local Color3={fromHex=function(c)return c end}
local Data={Profiles={}}
local C={StartingCoins=0,SkinCosts={}}
local Rules={finite=function(n)return type(n)=="number"end}
local Definitions={ById={}}
local function today()return "date"end
"""
checks = """
local alice,bob={},{}
Data.Profiles[alice]={Data=sanitize({Settings={Muted=true}})}
Data.Profiles[bob]={Data=sanitize()}
local function settings() return Data.Profiles[alice].Data.Settings end
local fresh=Data.Profiles[bob].Data.Settings.Keybinds
assert(settings().Muted and fresh~=settings().Keybinds and fresh.Ability=="E")
for _, value in ipairs({false,"Dash",{}, {Action="Unknown",Key="G"},{Action="Dash",Key={}},
 {Action="Ability",Key="Q"},{Action="Dash",Key="W"},{Action="Dash",Key="ButtonX"}}) do
 Data.setting(alice,"Keybinds",value)
end
assert(settings().Keybinds.Dash=="Q" and settings().Keybinds.Ability=="E")
local old=table.clone(fresh)
old.Awaken=nil;old.Ability="G"
local upgraded=Keybinds.load(old)
assert(upgraded.Awaken=="V" and upgraded.Ability=="G" and fresh.Awaken=="G")
local invalid=table.clone(fresh)
invalid.Ability="Q"
assert(sanitize({Settings={Keybinds=invalid}}).Settings.Keybinds.Ability=="E")
local Controls=script.Parent.KeybindController
local hits=0
for _, action in ipairs(Keybinds.Actions) do
 Controls.bind(action.Id, function() hits+=1 end, "Gamepad")
end
local ability=CAS.Bindings.DontDropAbility
local charge=CAS.Bindings.DontDropCharge
assert(table.find(ability.Keys,"E") and table.find(ability.Keys,"Gamepad"))
assert(table.find(CAS.Bindings.DontDropShiftLock.Keys,"RightShift"))
UIS.Box=true
assert(ability.Call(nil,2)==3 and hits==0)
UIS.Box=nil
ability.Call(nil,2)
assert(hits==1)
local ui={Panel="Settings", Modal={Visible=true}, Profile={Settings=settings(), ProfileLoaded=true}, Remote={}}
function ui.Remote:FireServer(event,request)
 assert(event=="Setting" and request.Key=="Keybinds")
 Data.setting(alice,request.Key,request.Value)
end
function Data.push(player)
 assert(player==alice)
 Controls.apply(settings().Keybinds)
 ui.KeybindView:refresh()
end
View.show(ui,{})
local function key(name,processed) UIS.InputBegan.fire({UserInputType=1,KeyCode={Name=name}},processed) end
controls.BindAbility.Click()
key("Q")
assert(controls.KeyHint.Text:find("Dash"))
key("W")
assert(controls.KeyHint.Text:find("reserved"))
key("Backspace")
assert(not UIS.InputBegan.fire and controls.BindAbility.Text=="E")
controls.BindAbility.Click()
key("G",true)
assert(controls.BindAbility.Text=="Cancel")
UIS.TextBoxFocused.fire()
assert(not UIS.InputBegan.fire)
controls.BindAbility.Click()
key("G")
assert(controls.KeyHint.Text:find("Phantom awakening"))
key("V")
assert(not UIS.InputBegan.fire and controls.BindAbility.Text=="V")
local update=CAS.Bindings.DontDropAbility
assert(update~=ability and table.find(update.Keys,"V") and not table.find(update.Keys,"E"))
assert(table.find(update.Keys,"Gamepad") and CAS.Bindings.DontDropCharge==charge)
controls.BindDash.Click()
key("E")
controls.BindAbility.Click()
key("Q")
local loaded=sanitize(Data.Profiles[alice].Data).Settings.Keybinds
assert(loaded.Ability=="Q" and loaded.Dash=="E" and fresh.Ability=="E" and fresh.Dash=="Q")
controls.BindSlide.Click()
key("RightControl")
assert(Controls.label("Slide")=="Ctrl" and table.find(CAS.Bindings.DontDropSlide.Keys,"LeftControl"))
controls.ResetKeybinds.Click()
for id,code in pairs(fresh) do assert(settings().Keybinds[id]==code) end
assert(settings().Muted)
controls.BindCharge.Click()
ui.KeybindView:close()
assert(not UIS.InputBegan.fire and not UIS.WindowFocusReleased.fire and not GUI.MenuOpened.fire)
print("PASS keyboard capture, conflicts, chat focus, gamepad, hot reload, player isolation, save migration, reset and cleanup")
"""
program = "\n".join([
    shim,
    "local Catalog=(function()", (src / "shared/CosmeticCatalog.lua").read_text(), "end)()",
    "local StyleConfig=(function()", (src / "shared/StyleConfig.lua").read_text(), "end)()",
    "local Keybinds=(function()", (src / "shared/Keybinds.lua").read_text(), "end)()",
    "local Progression=(function()", (src / "shared/Progression.lua").read_text(), "end)()",
    "shared.Keybinds=Keybinds",
    "script.Parent.KeybindController=(function()", (src / "client/KeybindController.lua").read_text(), "end)()",
    "local View=(function()", (src / "client/KeybindView.lua").read_text(), "end)()",
    spin_profiles,
    data[data.index("function Data.isLoaded"):data.index("-- Keep fractional seconds")],
    data[data.index("function Data.setting"):data.rindex("return Data")],
    checks,
])
with NamedTemporaryFile("w", suffix=".luau") as script:
    script.write(program)
    script.flush()
    run([root.parent / "tools/bin/luau", script.name], check=True)
