# Independent code review: rebuild/street-court against 68e0dde

Read from source only. Nothing was run in Studio or on a device. "Confirmed" means the cause is traced in code.
"Plausible" means the code allows it, but the result depends on engine or device behaviour that was not tested.

## Findings

### 1. HIGH, confirmed: the FFA ring floor collider becomes an invisible pole
- Where: `src/server/StreetCourt.lua:33-35`, `src/server/CourtLayout/FfaRing.lua:123`, called from `src/server/FreeForAllPad.lua:144-148`.
- Cause: `Court.build` expects cylinder sizes to be Y-up and swaps X and Y. The two fountain rows in `DistrictSample.lua:271-272` are Y-up (`{10.5,0.44,10.5}`). The ring row is already in Roblox X-axis form (`{1.12,37.2,37.2}`), so it is swapped a second time.
- Failure: the part ends up `Size=(37.2,1.12,37.2)` with its X axis vertical. A Roblox cylinder takes its diameter from the smaller of Y and Z, so this is an invisible, collidable pole 1.12 studs wide, reaching about 18 studs above the floor at the centre of the pad. Players and balloons hit nothing visible. The intended floor disc does not exist, so feet sink 0.12 studs into the ring art; the old club floor still holds players up.
- When: as soon as every ring model is in `ServerStorage.DDKit`. The old-art fallback is not affected.
- Fix: use one convention. Either write `size={37.2,1.12,37.2}` in `art/rebuild/layout/ffa_ring.json` (and its generator) and regenerate, or have StreetCourt use `row.height` and `row.radius` when present. Add an assertion on the built size to `tests/room_kit.py`.

### 2. MEDIUM, confirmed: the outdoor sunset preset is applied to the old indoor lobby
- Where: `src/shared/ArenaLighting.lua:4-11`, `src/client/MatchLighting.lua:39`, `src/server/World.lua:14,158-162`.
- Cause: `presets.Lobby` is now a low outdoor sun aimed for `district_sample.json` (Ambient 58,62,88; Brightness 3.3; ClockTime 15.95; Bloom .34; Haze 1.5). `World.build("Lobby")` still builds ClubLobby, and nothing in `src` builds DistrictSample. The preset has no kit check, although the comment in MatchLighting promises that old art keeps its light.
- Failure: every player in the current indoor club gets about half the old ambient, a low sun, haze and strong bloom, including when no kit models exist. How bad it looks was not checked.
- Fix: put the old Lobby values back and select the sunset through an attribute set only when the district is built, as rooms do with `KitRoom_<Room>`.

### 3. MEDIUM, confirmed: a coin spend is labelled "Use spin" with no price
- Where: `src/client/StylesMenu.lua:438` with `act()` at 183-184; server charge at `src/server/DataService.lua:459`.
- Failure: an open, empty slot with 0 free spins. The button says "Use spin"; pressing it sends `SpinStyle` and the server charges `SpinCost`, with no confirmation. The old label (68e0dde, line 557) read "SPIN • <cost> COINS" in that case. The separate big Spin button still shows the cost.
- Fix: `not saved and (free>0 and "Use spin" or Config.SpinCost.." coins")`.

### 4. MEDIUM, confirmed: controller focus now lands on the paid Spin button
- Where: `src/client/StylesMenu.lua:634`. The old menu set no selection on open.
- Failure: a gamepad player opens Styles and presses A once more. With a Common style or an empty slot, `spin()` (211) asks nothing, so a free spin or coins are spent and the slot is overwritten.
- Fix: focus the current slot row or the close button.

### 5. MEDIUM, confirmed by arithmetic: results text overlaps on short landscape phones
- Where: `src/client/UI.lua:753-767`.
- Cause: placements occupy `by+104` to `by+124`, but the stat tiles start at `y+top+gap`. The space `top=bh-action-stats-2*gap` falls below 124 when the sheet body is under about 244 px, which is roughly a 356 px high usable screen.
- Failure: the placements line is drawn under or over the stat tiles.
- Fix: when `top<124`, shrink the winner and reward rows, put placements beside the rewards, or hide the picture and re-stack.

### 6. MEDIUM, plausible: the Settings list jumps to the top on each change
- Where: `src/client/UI.lua:326-330`, `src/client/UIKit.lua:552-558`.
- Cause: every profile update rebuilds the panel and restores `CanvasPosition` at once. The old list had a fixed 812 px canvas. The new one starts at zero and uses `AutomaticCanvasSize`, which may not have laid out yet, so the position can clamp to 0.
- Failure: scroll down, tap "Effects quality", and the list returns to the top. For gamepads, focus also returns to the first button, but that is old behaviour.
- Fix: restore the position after `AbsoluteCanvasSize` changes (or after one deferred frame), or set an explicit canvas height. Test in Studio.

### 7. LOW, plausible: loading-screen gradient fallback shows solid boxes
- Where: `src/loading/Loading.client.lua:105`, then `161`, `250-251`, `410`, `474`.
- Cause: when `GradientType.Elliptical` is unavailable, `light()` hides the frame with `BackgroundTransparency=1`. Later lines overwrite that value for the bokeh, glow, haze, shadow and flash.
- Failure: on a client without that enum item, flat rectangles cover parts of the screen. The docs list the item today, so this affects old clients only.
- Fix: return a `supported` flag and skip those writes, or set `Visible=false`.

### 8. LOW, plausible: a fountain that replicates in pieces can bind without all its charms
- Where: `bind()` in `src/client/AbilityFountainView.lua`.
- Cause: it retries when the water, balloon, galaxy or shards are missing, but not when charms are.
- Failure: a late charm never animates for that player. The lobby is a Persistent model, which makes this unlikely.
- Fix: also compare the charm count with the expected number before binding.

### 9. LOW, confirmed: tool edge cases
- `tools/rebuild/layouts.py:11,13` uses `json.dumps` for Lua strings. Non-ASCII text becomes `\uXXXX`, which Luau rejects (it needs `\u{XXXX}`). No current layout contains any. Fix: `ensure_ascii=False`.
- `tools/rebuild/sync_list.py` and `sync.luau` never remove scripts deleted from `src`, so a deleted module stays in the open place. Fix: report or remove leftovers.

### 10. LOW, confirmed: smaller wording and accessibility losses
- `src/client/StylesMenu.lua:214`: the long "SPIN AGAIN TO REPLACE <NAME>" notice can truncate on screens about 568 px wide. The confirmation still works and the Info line still names the style.
- `src/client/CosmeticShop.lua`: the line "Plays when your opponent drops your shot." is gone from score effects.
- `src/loading/Loading.client.lua`: the pop follows only the system reduced-motion setting, not the saved in-game one, which is not loaded that early.

## Checked and found sound
- Remote names and payloads for vote, queue, spin, lucky spin, equip, buy, try, roll and settings match the old code, as do the guards.
- Replace confirmation in Styles, the Robux price recheck, and ability odds text are still there.
- No old view field or instance name still used in `src` was removed. Exception for tests: `tests/Atelier.client.lua` and the other `*.client.lua` files were only grepped, not run.
- Room collision still comes from `CollisionData`; kit art is anchored and does not collide. Match rules, DataService, AbilityService, purchases and matchmaking have no diff.
- The ring does not overlap the old club's collision blocks or the lobby spawn (computed from ClubLayout at scale 1.15).
- All layout light ranges are 60 or less.
- `UIGradient.Scale` and `Type`, `GradientType.Elliptical` and `Radial`, and the Lighting properties set at runtime are in the create.roblox.com reference with no "not scriptable" tag.
- MapSelectionView keeps the old vote guard, timer checks, preview cache and cleanup.

## Checks run
- `luau-compile --null`: every changed or new `src` file and `tools/rebuild/*.luau` compiles.
- `tests/*.py`: 14 pass (exit 0), 4 fail (exit 1): keybinds, portal_range, progression, score_cinematics.
- The same four tests were run against the 68e0dde `src` in a scratch copy and stop at the same error: `table.create` given nil in `defaults` (keybinds, progression), a missing module in the test shim (portal_range), and missing rendered frames (score_cinematics). The cause is the old one.
- These failures mean keybinds, progression and portal range currently have no working automated cover.

## Not covered
- Nothing was run in Studio: no look, frame rate, touch, controller or multiplayer check. Findings 6 to 8 need one.
- The Studio-only tests (`*.client.lua`, `*.server.lua`) were not run.
- Kit model contents (pivots, facing, scale, texture ids) could not be checked from source.
- Path2D limits, per-corner UICorner and `BorderStrokePosition` were not checked in the docs; the last two are inside pcall.
- `art/rebuild` Blender scripts and the `check_room*.py` tools were out of scope. Claims in the other reports were not audited.
