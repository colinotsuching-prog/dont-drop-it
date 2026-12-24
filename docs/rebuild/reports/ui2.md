# ui2: vote, shop, styles, abilities, shared window

Status: written and compiled. **Not run in Studio.** The user's own playtest was
running the whole time, so nothing was synced into the place, clicked in Play or
photographed. Treat every screen as untested until the list at the end is done.

## What changed
- **Map vote** (`MapSelectionView.lua`): three equal cards with a large picture, name, vote
  count, one bar segment per voter and a Vote button. The timer turns red for the last 5 s.
  Cards sit side by side on wide screens and stack in portrait. Number badges removed.
- **Shop** (`CosmeticShop.lua`): big picked item on the left with one action; grid on the right.
  Every card has picture, name, then an Equipped, Owned or price pill in the same place. Codes
  page is two ticket counts and one form. The old Pip status line is gone; toasts remain.
- **Styles** (`StylesMenu.lua`): slots left, avatar centre, SPIN as the one large button, odds
  and stats right. Both odds tables, the confirm before replacing and price checks are kept.
- **Abilities** (`AbilityLab.lua`): titled STARLIGHT FOUNTAIN, night sky with stars and ripples.
  Stars stay still with Reduced motion. Each ability shows its chance; the odds and "Repeats
  possible" lines remain. No bench or lab wording in this file's visible text.
- **Shared** (`UI.lua`): window, settings, leaderboard, results and toast use Kit parts.
  Settings controls wrap to a second line on narrow screens.
- **Also touched**: `UIKit.lua` (added backdrop, cap, say, state and a Star mark),
  `EliminationView.lua` (Back to Lobby button), `ArcadeNavigation.lua` (VFX LAB button moves
  above the dock when the dock would cover it).

## Checked offline
- `luau-compile`: 8 of 8 files, exit 0.
- `tests/*.py`: same exit codes as before my edits. keybinds, portal_range, progression and
  score_cinematics fail, as they did before.
- A throwaway stand-in for the Roblox UI API ran old and new code through the same scripted
  presses. Shop, styles, abilities and settings sent the same requests, in the same order.
  Not covered: map vote, slot purchase, and lucky style spins (cooldown stopped the script).
- Layouts drawn at 1280x720, 844x390 and 390x844: `renders/rebuild/ui2_offline_*.jpg`.
  These are **drawings, not game screenshots**: wrong font, no icons, 3D or gradients.

## Weak spots
- Keybinds shrinks to very small text in portrait. Its layout lives in `KeybindView.lua`,
  whose test only mocks the old theme, so only its rows were restyled.
- Portrait results can cut off the placements line when names are long.
- The VFX LAB fix, controller focus and the ability reveal's look were never seen on screen.
- Career and Winter Cup draw inside the new shared window and were not checked in it.

## Left to do in Studio
1. Take `.locks/studio`, run `sync_list.py`, then `sync.luau` in Edit.
2. Play at the three sizes. Click shop tabs and owned items, codes, style slots, ability slots,
   settings, a bot map vote, results, and Career and Winter Cup.
3. Check the console, controller focus, Reduced motion and VFX LAB in a narrow window.
