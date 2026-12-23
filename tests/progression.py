"""Run Studio's progression checks offline with the real profile and reward code."""
from pathlib import Path
from spin_fixture import spin_profiles
import re
import subprocess
from tempfile import NamedTemporaryFile

root = Path(__file__).resolve().parents[1]
src = root / 'src'
config = (src / 'shared/Config.lua').read_text()
rules = (src / 'shared/Rules.lua').read_text()
data = (src / 'server/DataService.lua').read_text()
checks = (root / 'tests/Progression.server.lua').read_text()
style_checks = (root / 'tests/StyleRewards.server.lua').read_text()
constants = [re.search(key + r'\s*=\s*\d+', config).group() for key in
             ('WinCoins', 'ParticipationCoins', 'StartingCoins')]
shim = '''
local SESSION, serial = "local-test",0
local HttpService = {GenerateGUID=function()
 serial+=1
 return tostring(serial)
end}
local function clone(value)
 if type(value)~="table" then return value end
 local copy={}
 for k,v in pairs(value) do copy[k]=clone(v) end
 return copy
end
local function today()return "2026-12-15" end
local Definitions = {ById={DoubleJump={Id="DoubleJump"}}}
local StyleAccess={allowed=function(_,slot,level)return slot==1 or slot==2 and level>=15 end}
local Owners = {isOwner=function()return false end}
local Color3 = {fromHex=function(s)return s end}
local task = {defer=function(fn) fn() end}
math.randomseed(102)
local Random={new=function()return {NextNumber=function()return math.random()end} end}
local Balance = {Values={RarityWeights={}}}
local Data = {Profiles={},RetryDelays={},SaveTimeout=1}
local Rules = {}
'''
program = '\n'.join([
    shim,
    'local C={SkinCosts={},'+','.join(constants)+'}',
    'local Catalog=(function()', (src / 'shared/CosmeticCatalog.lua').read_text(), 'end)()',
    'local StyleConfig=(function()', (src / 'shared/StyleConfig.lua').read_text(), 'end)()',
    'local Keybinds=(function()', (src / 'shared/Keybinds.lua').read_text(), 'end)()',
    'local Progression=(function()', (src / 'shared/Progression.lua').read_text(), 'end)()',
    rules[rules.index('function Rules.finite'):rules.index('function Rules.validDirection')],
    rules[rules.index('function Rules.reward'):rules.index('function Rules.pickTarget')],
    spin_profiles,
    data[data.index('function Data.isLoaded'):data.index('local function openStore')],
    data[data.index('function Data.load'):data.index('function Data.shutdown')],
    data[data.index('function Data.canSpend'):data.index('function Data.roll')],
    data[data.index('function Data.daily'):data.index('local function transaction')],
    'Data.sanitize=sanitize',
    'local function runChecks()', checks[checks.index('-- Shared checks'):], 'end',
    'print("PASS",runChecks().Passed,"progression checks")',
    'local function runStyleChecks()', style_checks[style_checks.index('-- Shared checks'):], 'end',
    'print("PASS",runStyleChecks().Passed,"style reward checks")',
])
with NamedTemporaryFile('w', suffix='.luau') as script:
    script.write(program)
    script.flush()
    subprocess.run([root.parent / 'tools/bin/luau',script.name], check=True)
