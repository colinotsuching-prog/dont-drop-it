"""Include the real spin balance migration and calendar in the offline Luau suites."""
from pathlib import Path

source = (Path(__file__).resolve().parents[1] / 'src/server/SpinRewards.lua').read_text()
spin_profiles = '\n'.join([
    'local Spins=(function()',
    'local spins,progression={},Progression',
    'local fields=' + source.split('local fields=', 1)[1].split('-- Use a new uppercase code', 1)[0],
    source[source.index('local function stamp'):source.index('local function add')],
    'return spins end)()',
])
