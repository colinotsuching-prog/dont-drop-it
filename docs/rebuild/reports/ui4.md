# ui4: in-match screens

Status: written, compiled, checked offline. **Never run in Studio or seen in the game.**
Pictures are drawings from a stand-in for the Roblox UI API (wrong font, no icon art or
gradients): `renders/rebuild/ui4_offline_phone.jpg`, `ui4_offline_desktop.jpg`.

## What changed
- **ActionDock.lua**: HIT is the largest tile (yellow), dash is blue, ability is purple. Bright =
  usable, dark with a rising fill and a large number = cooling down, green = active, grey = wait.
  A small bounce marks the end of a cooldown. Key and name sit on one line above each tile.
  Mouse and controller: a row at the bottom centre. **Touch, and any window narrower than 900 or shorter than 560: a cluster in the
  bottom right corner** (it was centred before). It also restyles and places the power meter that
  `UI.lua` builds; on phones the meter is now full size (it was shrunk to 65%).
- **RoundScreen.lua**: flat blue and red halves, yellow title band, large scores, VS disc, round
  cards. Drifting squares are now faint balloons, 24 instead of 44. The empty-round dash is gone.
- **TrainingView.lua**: matching chip and lipped buttons with key pills. Ability cards have picture,
  name, state pill and 14 px description.
- **KeybindView.lua**: card rows and lipped key buttons. Falls back to the old Theme when there
  is no UIKit, because `tests/keybinds.py` runs it that way.
- **ArenaNames.lua**: kit colours and outlines, never under 14 px. A winter medal is 4 frames
  instead of 25, and the level gradient is gone. Same timer, no new per-frame work.
- **CoinCounter.lua**: builds the white coin chip itself. Balance logic unchanged.
- **TraversalController.lua**: prompts are 152x48 with an up or down arrow, centred when only one
  shows. The only edit in the refresh loop removes a line that rewrote the same label text.

## Verified
- `luau-compile`: 7 of 7 files, exit 0.
- `tests/*.py`: same exit codes before and after. Only keybinds, portal_range, progression and
  score_cinematics fail, as before.
- keybinds stops at the same statement on a copy of HEAD (line numbers differ, the file is longer): the test's fake `Definitions` has no
  `SlotCount`, so it stops before reaching the view. In a scratch copy with that one value added,
  the whole test passes with both the old and new KeybindView.
- Old and new code given the same scripted presses (practice bar, ability cards, key capture, reset
  keys, prompts, dock states): same requests, payloads and guards. 24 of 24 lines match
  (cooldown text ignores the dropped "s": "1.0s" is now "1.0").
- `RoundMotion.client.lua` checks, adapted to the stand-in: 33 pass. Not run in Studio.
- 667x375, 751x381, 1280x720, 1489x622: no button of these files under 44 px or off screen in play.

## Not seen on screen
- Everything above in the real game: icons, font widths, thumb reach, press feel.
- **Name tags were only compiled.** Look at a crowded lobby: far tags are larger than before.
- Controller labels, FROZEN state colours, tablets, and the thumbstick beside the power meter.
- Red still fills the right half of the round screen. That overlay covers the court anyway.
- 3v3 names over about 12 letters are cut with "..." on a 667 px phone.
- `CoinCounter.client.lua` was read, not run.

## Requests for other files
1. `UI.lua` / `ArcadeNavigation.lua`: the match timer bar is still the old style. "3 left" is 13 px
   on phones and the map and score text can shrink below 14 px. "Who is still in" should be larger.
2. `UI.lua`: crosshair, range label (12 px), turn notice and off-screen arrow are still old style.
   The range label can touch the vault and slide prompts on phones.
3. `StyleEffects.lua`: the style meter (Volt, Phantom) is still old style and shrinks to 64%.
4. `EliminationView.lua`: the "You're out" card and spectating bar are still old style.
5. `ArcadeNavigation.lua`: `dressCoins` is now mostly redundant.
6. `tests/keybinds.py`: add `SlotCount=4` to the fake `Definitions` to make it run again.
