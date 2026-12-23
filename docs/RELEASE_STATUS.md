# Release status — December 3, 2026

The December overhaul supersedes the earlier forward-only aim, realistic furniture trial, unrestricted body packages, and older HUD descriptions below. See `OVERHAUL_HANDOFF.md` for the current implementation and test evidence. Historical checks below describe their dated builds, not a fresh certification of the overhaul.

## Current overhaul verification

- December 3 reference maps: replaced Classroom and Living Room with original photo-guided Blender geometry; removed Kitchen from the four-map rotation. All 218 three-client checks pass, including safe any-facing routes for 39 classroom furniture items. Six live-avatar loft stair/gallery walking segments pass without jumping. Both new 3D preview cards load. All 716 Lua source/test files compile and all 709 saved scripts match local sources. Open `../dist/DontDrop-ReferenceMaps.rbxlx`; see `REFERENCE_MAPS.md` and `reference-maps-*-qa.json`.

- December 3: added adaptive balloon buffering and bounded server history for hit reach validation. Nine live actual-controller hits passed across Fiber/Wi-Fi/3G conditions, plus an unshaped control. All three 3G map votes and leaving the queue passed. See `overhaul-network-qa.json`. Eleven history checks and eleven interpolation checks pass. Network shaping was restored to the original off setting.
- The updated December 3 build passed all 167 three-client regression checks (`overhaul-network-multiplayer-qa.json`). The final saved-file audit matches all 589 scripts; all 596 source/test files compile (`overhaul-network-build-qa.json`). The temporary live network harness is excluded from the place.

- December 2: 167/167 three-client integration checks passed in `overhaul-multiplayer-qa.json`. This includes camera-directed charged shots, standard R15 bodies, avatar-scaled furniture, any-facing vaults, slide validation, all 15 abilities, live map ballots, settings, patterns, rewards, and five map builds.
- Solo bot integration: 31/31 checks passed in `overhaul-bot-qa.json`, including a real AI hit and no progression awards.
- Ten interpolation regressions and the NPC binding regression passed. All 595 source/test Lua files compiled. Nineteen current camera collision checks also passed.
- New original Blender classroom, balloon, pastel interface, lighting, audio controls, and local animation playback are documented in `OVERHAUL_HANDOFF.md`. The 13 original WAV files still require upload; published mesh/animation IDs remain empty.

- The final client build includes the actual new Blender balloon geometry, receiver-only charge UI, and the polished desktop/phone map chooser. See `overhaul-client-qa.json` and `OVERHAUL_HANDOFF.md`.

- Map chooser polish: all three previews loaded; live voting and queue controls worked. Final layout checks passed 15/15 desktop and 16/16 phone. The saved place matches all 588 source scripts.

## Historical implementation notes

- Blender-authored courtyard lobby based on the user’s camp/plaza references: timber paths, red roofed stalls, nine warm lanterns, perimeter trees and rock backdrop. A centered leaderboard opens with nearby E / bumper / touch. Map Selection uses three random offered maps with actual arena previews, gold frames and bold lettering; choosing a card votes and queues the player. The center PLAY marker and old map board are removed. No custom loading screen.
- Five original mesh environments and a custom oval balloon with knot/string.
- Charge meter, server-enforced forward-facing shots, server simulation, receiver passing, continuous neutral returns, elimination, results and rewards.
- All 15 ability activation/cooldown paths, inventory, coins-based rolls, skin selection, and daily quest logic.
- Server-side avatar normalization to a 5.6-stud body height. Direct tests normalized both small and large R6/R15 bodies. Three connected clients were observed with normalized 5.6-stud bodies.
- Phone simulator layout checked in landscape. Menu can collapse to keep the joystick clear; touch charge visibility was corrected.
- November 29 logic build: three-player integration run passed all 146 checks, including any-facing vaults, validated client/server route selection, live rankings, map votes, forward-only hits and all prior gameplay regressions. Results are in `courtyard-qa.json`; this does not imply a 16-player performance certification.
- The courtyard contains 96 original meshes / 33,082 authored triangles. Blender source: `art/DontDrop-Courtyard.blend`. This is an asset count, not a device performance benchmark.

## Latest map selection

- Three unique maps are drawn from four active arenas each lobby cycle: Classroom, Living Room, Supermarket and Gym. Votes carry the current selection ID; the server rejects stale and unoffered choices. Only queued participants determine the winner; ties randomize among the highest-voted offered choices.
- The first three-player regression passed with these selection rules, the centered leaderboard, removal of the physical map/PLAY interactions, and the existing movement/ability cases.
- Preview models reuse the original Blender arena geometry through ViewportFrames. New maps prepare asynchronously in the background and are cached for subsequent rounds.

## Latest movement verification

- November 29: vault routing is independent of avatar facing and prefers a safe movement-aligned route. Server validation recomputes collision, full-chair bounds and supported landing. Keyboard Space vaulted a desk while facing away. E opened both lobby boards, clicking Gym updated the live vote count, E away from stations opened nothing, and E still activated the equipped ability in a live round.
- Typing/menu guards and activation-time route checks prevent stale prompts from causing traversal after UI state changes. The main menu starts collapsed so the courtyard remains visible.

- November 19 vault/camera revision: ordinary jumping and mobile auto-jump are disabled on both server and client. Space/A now requests the same contextual vault as F/B; vault/slide prompts appear only near a valid route. The saved DoubleJump ability identifier now displays Quick Vault and runs a faster checked vault.
- Whole-chair seat/back bounds are included in vault clearance. The full three-player regression suite passed 108 checks, including Quick Vault activation/cooldown. The focused server traversal suite passed 26 checks, including real furniture proportions, front/side chair routes, distant/wrong-facing rejection, blocked landings and low ceilings. Actual Space input vaulted a desk and did not launch the character in open space; gamepad A vaulted a real classroom chair.
- Camera collision sweeps the invisible gameplay proxies, including near-plane clearance, the shift-lock shoulder offset, and initial-overlap recovery. Nineteen focused camera checks passed against classroom walls, chair seats/backs, tables, floor, ceiling and corners; 21 live wall/orbit samples stayed outside collision geometry. Close camera positions fade the observed avatar locally.

- November 19: simplified lobby and shift-lock build passed all 93 multiplayer regression checks again. Shift lock was exercised using left/right Shift, the Settings toggle, and the on-screen LOCK button. Relative mouse input turned the camera and avatar together. Typing/menus released the cursor; disabling mid-vault restored normal autorotation; respawn reacquired the selected lock. The server profile accepted the choice. See `simple-lobby-qa.json`.

- Balloon interpolation passed 10 deterministic checks: 20 Hz packets at 120 fps, hit/bounce transitions, arrival jitter, packet loss, freeze, slow motion, clock correction, epoch changes, and bounded history. Run `python3 tests/balloon_interpolator.py`.
- All 554 current Lua sources compiled. The saved place uses Realistic lighting and global shadows; plugin-only lighting style writes are kept in the authored place, outside runtime scripts.
- Ten gameplay action poses ran on the current 15-joint AnimationConstraint avatar with native Animator tracks active and finite joint transforms. Charge and forward-hit contact poses were inspected visually, as were actual F vault / C slide inputs. See `motion-qa-results.json`. Walking/running stayed enabled and no game-script errors appeared in the final single-player session.

- Avatar-scaled furniture and contextual slide/vault movement passed 15 integration checks. Real F and C keyboard inputs both moved the avatar across/under a classroom desk and restored movement. Prompts were absent away from the obstacle. See `traversal-qa-results.json`.
- A negative animation sample timestamp during the landing transition was fixed by clamping elapsed time/frame indices. Streaming character binding was also hardened. The subsequent single-player traversal playtest produced no game-script errors.

## Not release-complete

- Studio asset read/write/upload permissions were unavailable despite the user's authorization. The local alternative uses original embedded geometry and captured animation samples. There are no published animation/model IDs in the registry.
- Live DataStore persistence and session-lock recovery are not verified against a published universe. Local games use session progression and clearly identify it in the menu.
- Full 16-player load, mobile hardware performance, adverse network testing, and broad ability balance testing remain outstanding.
- Native locomotion is preserved and bounded action poses replace the raw full-body retarget. Broader avatar-package and device visual review remains outstanding.
- Audio currently uses Roblox built-in cues. Custom music, ambience, and distinct audio for every ability remain unfinished.
- Spectating currently follows living players with free orbit/zoom, rather than a separate flying spectator camera.
- Global persistent leaderboard, practice balloons inside the island, environmental moving-obstacle events, and the broader cosmetic catalog from the brief are not implemented. Current leaderboard is server-local and cosmetics are balloon colors.
- Live ConfigService scaffolding is not yet connected to every tuning consumer. Treat shared Config.lua as the authoritative tuning source in this build.

The full master brief is preserved in `GAME_BRIEF.md`. These limits must not be presented as complete or tested features.
