Latest local build: `../dist/DontDrop-SchoolMaps-Final.rbxlx`. The December 4 movement fixes and reference-based market/gym replacement supersede the earlier map-status notes below. See `MOVEMENT_MARKET_UPDATE.md` and `REFERENCE_MAPS.md` for current details.

# DON'T DROP IT! — local overhaul handoff

Updated December 3, 2026. The overhaul is preserved in `../OVERHAUL_BRIEF.md`; the later classroom and loft photographs supersede its room geometry. See `REFERENCE_MAPS.md` for the latest Blender reconstructions. Camera-directed aiming and the existing party interface remain. This is a playable local build, not a published, performance-certified release.

## Open and play

Open `../dist/DontDrop-ReferenceMaps.rbxlx` in Roblox Studio and press Play. Open Map Selection and choose a preview to vote and join. Each ballot offers three unique maps from four arenas. One human in Studio gets three testing bots. Human multiplayer does not add bots. Bot rounds intentionally do not award coins, wins, XP, or quest progress.

Hold left mouse, right trigger, or touch HIT to charge; release toward the camera aim. Only the receiver can hit, within server-validated range and line of sight. Shift toggles optional shift lock. Q/X dashes, E/Y uses the equipped ability, Space/A or F/B vaults, and C/left-stick click slides. Vaults work regardless of facing when a safe nearby route exists. Normal jumping remains disabled. Nearby lobby interactions use E/left bumper/touch. No desktop keybind strip or custom loading screen is added.

All avatars use a standard R15 body at 5.6 studs; clothing and accessories remain. Tables are about 3.33 studs high and chair seats about 2.03 studs high. The camera stays free to orbit and zoom, with collision sweeps against the gameplay geometry. Turn announcements clear after 2.8 seconds to keep the balloon visible.

## Implemented changes

- Original Blender reference classroom: paired maple desks, dark molded chairs, gray carpet, whiteboard, fluorescent ceiling, wall displays, cabinets, window blinds and colored cubbies. The Living Room is now a modern double-height loft with orange/gray seating, an open stair and mezzanine. The standalone Kitchen arena is removed from rotation and previews. The lobby retains the requested camp courtyard with timber paths, red roofs, lanterns, and a nearby leaderboard interaction. The physical center PLAY marker and map board are removed.
- The build now refreshes shared client balloon geometry from the current Blender export before chunking; this fixes a stale client copy that was discovered during visual QA.
- A sculpted glossy balloon with tied neck, curved string, highlight patch, impact deformation, wobble, ground warning, occlusion indicator, and six unlockable colors/patterns. The string swings from the knot. Candy Stripe and Star Party use actual surface geometry.
- Camera-directed hits with server charge timing, finite input checks, range/occlusion validation, duplicate-flight protection, and gradual speed pressure. Continuous neutral returns and client interpolation avoid position cuts between normal flight states.
- December 3: the display buffer adapts to packet delay. A maximum 0.65-second server position history validates the balloon the receiver saw; the swing continues from the current position. Old flights, collisions, inactive/returning balloons, malformed/expired timestamps, and blocked sightlines cannot supply extra reach. Contact buffering accounts for the existing swing animation. Client positions are never accepted as hit evidence.
- Soft, medium, and overhead hit poses with contact timing, movement lean, landing, victory and elimination reactions. The exact selected Quaternius SafetyVault is sampled locally and retimed to the validated traversal. Native Roblox locomotion remains active; no fabricated uploaded animation IDs are used.
- Fredoka One headings, Nunito body text, cream panels, pastel accents, rounded buttons, motion utilities, counters, notices, inventory, settings, shop, results, and three live 3D map previews. The horizontal bottom-center power meter appears while charging. Camera feedback, reduced motion, and lightweight effects are configurable.
- Warm global lighting with shadows, restrained bloom/atmosphere, local ceiling/window lighting, and per-map color moods. No gameplay depth-of-field blur.
- Separate music and sound effects volume, mute, charging/countdown/danger cues, distinct impact strengths, and victory feedback. Thirteen original WAV files are ready for upload; built-in Roblox cues provide the current audible fallback.
- Three server-owned test bots with movement, interception, charging, hit validation, misses, elimination, cleanup, and progression guards.

## Main changed files

| Area | Files |
| --- | --- |
| Server gameplay and avatars | `src/server/RoundManager.lua`, `HitHistory.lua`, `DataService.lua`, `StandardAvatar.lua`, `BotService.lua`, `Bootstrap.server.lua` |
| World and art | `src/server/World.lua`, `ArtService.lua`, generated `MeshData/**`; `src/shared/CollisionData.lua`, `BalloonGeometry.lua`, `LobbyLayout.lua` |
| Rules and registry | `src/shared/Rules.lua`, `Config.lua`, `Assets.lua`, `VaultMotionData.lua` |
| Client gameplay | `src/client/Bootstrap.client.lua`, `BalloonInterpolator.lua`, `MotionController.lua`, `BalloonVisual.lua`, `Effects.lua`, `AudioController.lua`, `TraversalController.lua` |
| Interface | `src/client/UI.lua`, `UITheme.lua`, `UIMotion.lua`, `MapSelectionView.lua`; `src/server/MapPreviews.lua` |
| Authoring | `tools/build_reference_classroom.py`, `build_living_room.py`, `build_stylized_art.py`, `build_audio.py`, `retarget_vault.py`, `validate_vault.py`, `prepare_local_build.py`; `default.project.json` |
| Validation | `src/server/StudioQA.server.lua`, `BotQA.server.lua`; mirrored `tests/Multiplayer.server.lua`, `Bots.server.lua`; interpolation and NPC binding regressions |
| Delivery | `README.md`, this handoff, `ASSET_CREDITS.md`, `RELEASE_STATUS.md`, `dist/DontDrop-ReferenceMaps.rbxlx` |

Paths in the table are relative to the project root. `dist/source-manifest.json` maps all generated/source scripts to their Studio locations.

## Assets and import requirements

Local Studio play uses embedded original geometry and motion samples, so manual import is not required for the supplied local build. Stable published model, animation, and custom audio IDs have not been created. The last asset permission probe returned that `asset:read` and `asset:write` were not granted in Studio, despite the user's authorization in chat.

- Classroom source/export: `art/Classroom-Reference.blend` and `art/Classroom.glb`.
- Living Room source/export: `art/LivingRoom-Loft.blend` and `art/LivingRoom.glb`.
- Hero balloon: `art/Balloon-Stylized.blend` and `art/Balloon.glb`.
- Courtyard: `art/DontDrop-Courtyard.blend` and `art/Lobby.glb`.
- Vault: `art/animations/Quaternius/SafetyVault-R15.blend`, `R15-SafetyVault.fbx`, and `PROVENANCE.md`. This is the selected Quaternius CC0 clip, not a substitute. Root travel is controlled by the server, so the embedded clip omits its original root translation.
- Audio: upload the thirteen WAVs in `art/audio/` using the experience owner's account, grant the experience access, and enter verified `rbxassetid://…` values under the matching `Assets.Audio` keys in `src/shared/Assets.lua`. See `art/audio/README.md` and `upload-manifest.json`. Then rebuild the place.

For production mesh imports, use the GLBs with one source unit equal to one stud, preserve the authored part positions and colors, and validate against the 5.6-stud avatar. Keep collision proxies separate from visible art. The current `ArtService` intentionally reconstructs session geometry and Bootstrap clears its cache; simply inserting published meshes in that cache is insufficient. A production template path must be wired and tested before replacing local reconstruction. `Assets.Maps`, `Assets.Balloon`, and `Assets.Animations` are reserved empty registries, not active automatic importers.

Previously downloaded CC0 Poly Haven school models remain archived in `art/third_party/PolyHaven`; they are not used in the current reference classroom. Credits and provenance are retained in `ASSET_CREDITS.md`.

## Validation

- December 3 reference maps: replaced Classroom and Living Room with original photo-guided Blender geometry; removed Kitchen from the four-map rotation. All 218 three-client checks pass, including safe any-facing routes for 39 classroom furniture items. Six live-avatar loft stair/gallery walking segments pass without jumping. Both new 3D preview cards load. All 716 Lua source/test files compile and all 709 saved scripts match local sources. Open `../dist/DontDrop-ReferenceMaps.rbxlx`; see `REFERENCE_MAPS.md` and `reference-maps-*-qa.json`.

- December 3 network checks: all nine actual-controller hit trials passed across Ideal Fiber, Home Wi-Fi, and 3G simulation; the final unshaped control also passed. Measured ping was approximately 20 ms, 75 ms, and 401 ms respectively. All three 3G map votes and leaving the queue succeeded. Confirmation still takes roughly 0.6–0.9 seconds under 3G. Evidence: `overhaul-network-qa.json`.
- Eleven hit-history contracts and eleven interpolation regressions now pass. The additional interpolation test covers sustained delayed/jittery delivery; the history tests cover invalid timestamps, expired history, flight/bounce boundaries, returns, and server hitches. `tools/qa/network_server.lua` and `network_client.lua` reproduce the moving-balloon trial in a running Studio session. The client's local-only Studio bridge invokes the actual input functions and cannot be called over a remote.
- The updated build passed all 167 three-client regression checks on December 3. Evidence: `overhaul-network-multiplayer-qa.json`. All 596 source/test Lua files compiled; all 589 saved scripts match the source manifest with no temporary network harness scripts included. Evidence: `overhaul-network-build-qa.json`. Studio is in Edit mode with its default viewport, automatic rendering quality, and all six network simulation settings at zero.
- The initial Studio process stopped rendering after a mouse-input tool stalled. A fresh process completed the live network trials. A duplicate-interpolator test was also replaced with the actual controller so the test uses the same adaptive render clock as the player. These diagnostic attempts are not counted as passing gameplay checks.

The following broader visual/gameplay checks were recorded on December 2; updated build/regression evidence is recorded separately below.

- All 595 current Lua source/test files compiled after the overhaul.
- Ten deterministic interpolation checks passed, including packet jitter/loss, flight changes, freeze, clock correction, and bounded history.
- NPC animation binding regression passed for late IDs/joints, streaming, removal, and replacement folders.
- Solo Studio bot integration passed all 31 checks. Evidence: `overhaul-bot-qa.json`.
- Classroom export: 154 meshes, 187,208 triangles, maximum 11,280 triangles per mesh; 109 gameplay colliders preserved. Balloon: four authored meshes, 5,340 triangles. Courtyard: 96 meshes, 33,082 triangles. These are asset counts, not FPS measurements.
- Three-client Studio integration passed all 167 checks, including map voting, avatar shape/height, any-facing traversal, camera aiming, all 15 ability paths, settings, cosmetics, rewards, and all five arena builds. Evidence: `overhaul-multiplayer-qa.json`.
- The first run stopped on a float32 boundary assertion (0.119999997 versus 0.12); the assertion now permits a 1e-6 tolerance. The complete corrected run passed. The subsequent client/UI changes were validated separately: active-receiver charging, spectator input guards, six-part balloon rendering/patterns, and responsive layouts. Evidence: `overhaul-client-qa.json`.
- Nineteen current camera collision checks passed against walls, floor, ceiling, desks, chairs, corners, zoom, and initial overlaps. Evidence: `overhaul-camera-qa.json`.
- Map chooser: desktop keeps the reference’s two-above/one-below arrangement; landscape phones use three readable cards in one row, 44-pixel footer buttons, clear selected votes, and a real countdown. In-world previews use closer camera framing and a neutral sky background. A preview stays covered until its mesh content loads. Live clicking voted/queued, highlighted the selected map, updated its vote count, and left the queue successfully.
- Final map-chooser checks passed 15/15 on desktop and 16/16 on the small phone viewport: loaded previews, card separation, readable names, safe-area bounds, hidden background navigation, and the 44-pixel phone Back button. Evidence: `overhaul-map-chooser-qa.json`.
- Saved-build audit matched all 588 embedded scripts against source with no temporary QA scripts included. All 595 source/test files compiled. Evidence: `overhaul-build-qa.json`.
- iPhone 17 Pro and Galaxy A06 landscape layouts were inspected in Studio. Settings scroll at readable size, the phone power meter does not overlap touch actions, and eliminated players no longer see active hit controls. The simulator was reset to the default desktop viewport afterward.

## Known limits and remaining release work

- Full 16-player load, mobile hardware frame rates, and long-session memory behavior have not been certified. Slow-network coverage is limited to the hit/vote trials described above; it is not bandwidth, streaming-download, or whole-game network certification. Simulator screenshots are layout checks, not hardware benchmarks.
- Custom WAVs and stable mesh/animation publication still need asset permissions/import. Local mesh reconstruction has an initial preparation cost and is not a validated production delivery path for every device.
- The selected vault motion is retargeted and blended, but hand contact is not solved with surface IK; different chair/table routes can show imperfect hand placement. Native locomotion is retained rather than replaced with an entirely new animation pack. Ordinary jumping stays disabled as previously requested.
- Only the classroom and hero balloon received the full new geometry pass. The other four arenas retain earlier Blender geometry with updated materials/lighting; proposed additional map concepts are not new finished maps.
- Live DataStore persistence/session recovery, global persistent leaderboards, ConfigService rollout, broader cosmetic catalog, environmental moving events, and ability balance are not release-verified. The leaderboard is server-local. Spectating follows living players with free orbit, rather than free flight.
- Studio has emitted an unrelated legacy avatar asset warning for `203785492`. One multiplayer client also emitted a built-in ChatScript/SetCore startup error. Neither is used as an invented game asset ID; game-specific errors must be assessed separately in the QA results.

## Rebuild

Run `python3 tools/prepare_local_build.py`, then `rojo build default.project.json -o dist/DontDrop-ReferenceMaps.rbxlx` using the installed Rojo 7.7.1 executable. To regenerate the newest art, run `tools/build_stylized_art.py` in Blender first; it updates only Classroom and Balloon. Do not run the older base art generator afterward, because that would overwrite the newer exports. `tools/build_audio.py` regenerates the original sound pack.
