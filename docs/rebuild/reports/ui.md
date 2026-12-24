# ui: design system, lobby HUD, play menu (sample)

## Files
- `src/client/UIKit.lua` (new): tokens, panel, card, row, button, tabs, pill, meter, coin chip, toast, tooltip, icon, keycap, list, balloon art, header pattern, scaling, motion.
- `src/client/ArcadeNavigation.lua`: PLAY with a tethered balloon, 8 equal tiles, matching cards. Restyles the coin, level, daily, Winter Cup, shift lock and queue status objects that other modules still own and update.
- `src/client/FindMatchView.lua`: quick play, then 1v1 to 5v5 and bots in one grid; searching state with clock, player meter and red CANCEL.
- `UITheme.lua` and `UI.lua` not changed. No remotes, attributes or public functions renamed.

## Behaviour to know about
- QUICK PLAY is new. It sends the same `Queue` request, for the mode closest to full, or 1v1 when nobody waits. The server is unchanged.
- VFX LAB: `VFXLab.lua` already built it only in Studio. It is now 76x24 in the corner, and `attachLab` also removes it outside Studio.
- Lobby toasts are nudged above PLAY, because the HUD is taller at large scales.
- No free-for-all hint was added: the play menu never had one (it is a floor pad).
- Outlines are drawn inside frames, so a gap in code is the gap on screen.

## Checked
- `luau-compile` passes on all three files.
- `tests/*.py`: same results before and after. keybinds, portal_range, progression and score_cinematics failed before and still fail.
- Studio Edit previews with stubbed data, four rounds. Measured gaps: HUD 8 between tiles and cards, 16 margins and PLAY gap; menu 12 between cards, 16 elsewhere (the card grid rounds down by up to 1 px).
- Overlap, off-screen and clipped-text checks at 320x640, 375x812, 640x280, 744x380, 768x1024, 1280x720, 1920x1080. The one overlap found (640x280) was fixed; the fix was looked at on a 667x317 preview.
- Pictures (git-ignored): `renders/rebuild/ui_*.jpg`.

## Not checked, weak spots
- Never run in Play mode. Real input, gamepad focus travel, queue round trip, toast nudge, VFX LAB button and the no-image fallback scene were not exercised. The preview used copies without those parts.
- The `*.client.lua` Studio tests (CoinCounter, MapPreviewPreload) were read, not run.
- Restyling objects owned by CareerView, CoinCounter and ArenaFeed from the navigation file is a bridge. Move it into those files when they migrate.
- The narrowest tile captions (Stats, Party, Setup under 60 px) were added after the last capture.
- On short phones the mode pictures crop to the balloon and hair.
- The Friends icon and the calendar are drawn shapes beside rendered 3D icons. They need matching artwork.
- White outlined titles at 18 px on white cards are the weakest text for contrast; same as the reference.
- Small phones drop the XP numbers from the level chip.

## Still on the old styles (migrate next)
| Screen | File |
|---|---|
| Shared window, settings, leaderboard, results, toast, match timer, power meter, old main menu | `UI.lua` |
| Career, daily tasks, hard quests, levels, favorite bonus, lobby cards | `CareerView.lua` |
| Balloon shop, inventory, trails | `CosmeticShop.lua` (`ScorePreview.lua`) |
| Ability lab | `AbilityLab.lua`, `MythicAbilityReveal.lua` |
| Styles | `StylesMenu.lua` |
| Lucky spins and codes | `LuckyRewards.lua` |
| Party and friends | `ArenaParty.lua` |
| Winter Cup panel, news banner, arrow | `ArenaFeed.lua` |
| Map vote | `MapSelectionView.lua` |
| Round intro and score | `RoundScreen.lua` |
| Eliminated, spectating, results buttons | `EliminationView.lua` |
| Ability buttons in a match | `ActionDock.lua` |
| Vault and slide prompts | `TraversalController.lua` |
| Practice abilities | `TrainingView.lua` |
| Key bindings | `KeybindView.lua` |
| Name tags | `ArenaNames.lua` |
| Coin chip | `CoinCounter.lua` |
| Effects lab (Studio only) | `VFXLab.lua` |
