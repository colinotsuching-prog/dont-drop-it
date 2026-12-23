# Balloon Plaza • December 12, 2026

Open `dist/DontDrop-BalloonPlaza.rbxlx` in Studio and press Play. This is a local build. The original place is backed up in `dist/backups/Before-BalloonPlaza-20261212.rbxlx`.

The lobby appears immediately with a native version while the server builds the decorative meshes. Press Play to see the full Blender plaza on supported devices. The signs, the live leaderboard, Pip and proximity prompts stay interactive in both versions. The four arenas use the original colliders. Mesh and image API access is optional for joining. Servers without it use simplified rooms, a lightweight balloon and lower-resolution artwork.

Find the editable Blender scenes and renders in `art/arcade`. The complete rooms retain their existing furniture and architectural geometry. Their Roblox equivalents reuse that embedded geometry, apply the matching surface colors and import the new Blender decorations. The map cards show the same scene as gameplay.

To regenerate the artwork, run Blender in background mode with `--factory-startup --python-exit-code 1 --python` and each script in order.

1. `tools/build_balloon_plaza.py` creates the floating court and includes `plaza_kiosks.py`.
2. `tools/arcade_trim.py` produces the four sets of arena decorations.
3. `tools/arcade_rooms.py -- --preview --require-trim` saves all four editable rooms with their new materials, trim and wall details.
4. `tools/export_arcade.py` writes mesh modules and the source checksums in `art/arcade/meshes.json`.

After syncing the project to Studio and saving locally, run `python3 tools/sync_manifest.py` and `python3 tools/verify_arcade_build.py DontDrop-BalloonPlaza` from the project root. See `docs/visual-overhaul/balloon-plaza-qa.json` for test results.

## Earlier build notes

# Visual overhaul — December 8, 2026

Open `dist/DontDrop-VisualOverhaul.rbxlx` and press Play. The original game modes, four maps, R15 height normalization, camera-aimed hits, receiver validation, vault/slide rules and solo test bots are preserved.

## Latest update: loading, player saves, one equipment slot and Balloon Split

- Added a self-contained ReplicatedFirst loading screen. Its progress follows server/lobby, client controls, balloon, profile and normalized-avatar readiness. It fades only when all five are ready. Startup exceptions show a clear failure state; published sessions offer rejoin and Studio offers restart guidance. The screen uses no uploaded assets and covers the full phone display, including device insets. Avatar setup retries up to three times and exposes failures instead of retrying silently forever.
- Map preview builds retry twice after transient failures. The chooser now displays a failed-preview message and rejoin guidance instead of remaining silently pending. Voting still requires three complete previews; restored content returns to the usual cinematic chooser.
- Abilities and passives now share one equipped slot. Equipping Overcharge replaces the active ability; equipping an active replaces Overcharge. Version 3 profiles migrate a previously owned/equipped passive into that slot and remove the old independent field. Both server charging and the HUD use the same owned selection. Passive equipment shows no active-use keybind.
- Balloon Split creates two copies of the actual rendered balloon for four seconds after an accepted armed hit. They inherit its mesh, skin, squash, string and movement, remain symmetrically beside the original, and fade at expiry. Copies are non-colliding, non-queryable and never enter authoritative hit/floor validation. Only the middle original can be hit or cause a loss. Subsequent normal hits preserve the original four-second timer.
- Profiles keep separate per-user keys and deep-copied inventories. Added unique load-session tokens, bounded retry schedules, idempotent save retries, leave-during-load/autosave coordination, retryable failed releases and parallel shutdown saves. Failed loads cannot spend or overwrite saved records with defaults. Lost locks stop progression; transient save failures retain memory and pause spending until a successful retry. A single yielding Roblox DataStore call cannot be cancelled; shutdown saving remains best-effort within Roblox's close window.
- Turn banner and hint backgrounds are fully opaque.
- `playtester-save-split-qa.json`: 72 charge/equipment checks, 29 persistence checks, 28 server split checks, 64 client split checks and 34 economy checks passed. Persistence fixtures invoke the real module using an in-memory UpdateAsync transport. A real Studio E + mouse hit produced two matching copies and one accepted hit; copies expired. Both passive and active equipment displayed exactly one equipped ability card. Startup, failure/recovery, map-preview failure/recovery and landscape iPhone 17 Pro loading layouts were checked. Studio was reset to its default viewport.
- Saved locally in Edit mode: 1,466 scripts match source exactly, 1,486 source/test files compile, and no temporary test scripts were saved. No publication occurred.

### Published startup diagnosis — December 9, 2026

The local Roblox Player log from `2026-12-09T02:39:00Z` identifies joined place `102318870343035`; the public place lookup resolves universe `10782406070`. It explicitly reports both `EditableMesh is not accessible` and `EditableImage is not accessible`, directing the creator to enable them in Experience Settings → Security. Client failures occur in BalloonVisual, CosmeticShop and VisualAssetLoader. The server world uses the same mesh API before avatar/profile setup, consistent with the sky-only HUD report; server logs have not been inspected. The client's old Bootstrap line number also indicates a build predating the current loading instrumentation.

No published setting or place version was changed. Native Chrome/Studio controls timed out, no browser connection was available, and the optional Open Cloud metadata lookup was denied because `universe:read` is off. The fix needs the Mesh/Image setting enabled for this universe and the tested current local file published over the existing start place, followed by a fresh join. See `published-startup-diagnosis.json`; do not copy authentication or full join URLs out of Player logs.

### Published playtest verification still required

The connected Studio places are local files with PlaceId and UniverseId both zero. Their local profiles are intentionally session-only. The published target is now identified above, but successful live cloud saving, published startup, and rejoin teleport have not been verified.

The maps, balloon and original images use Roblox's EditableMesh/EditableImage pipeline. These APIs are disabled by default in published experiences, and the user's failed Player join confirms they were blocked there. Enable **Creator Dashboard → Configure → Settings → Enable Mesh / Image APIs**, or **Studio Experience Settings → Security → Allow Mesh / Image APIs**, for the intended experience. See [Roblox's EditableMesh documentation](https://create.roblox.com/docs/reference/engine/classes/EditableMesh). A loading screen now exposes startup failure, but does not itself enable that experience setting.

## Previous update: wall details, visible Long Arms, Curveball and Overcharge

- Added original Blender wall details to all four arenas and their preloaded previews: classroom picture frames, wordless artwork and sage paneling; living-room wood slats, framed landscapes, sconces and molding; supermarket glazed wall tiles and fruit relief art; gym masonry, acoustic panels and pennants. The supplemental layer has 39 non-colliding meshes and 48,324 triangles. Existing collision exports and spawn routes are unchanged. Editable source, FBX/GLB files, regeneration instructions and import notes are in `art/wall-details/`.
- Curveball now turns sharply right at 0.85 radians per second for 2.4 seconds, preserving horizontal speed apart from normal drag. The measured one-second turn was 48.70 degrees.
- Long Arms visibly lengthens each R15 arm by six studs, with smooth growth and retraction matching the timed server reach curve. Shoulders, elbows, wrists and attachments follow the longer limbs; body height and traversal dimensions stay unchanged. The client restores original arm properties on expiry, traversal or unbinding. A timestamp validation issue found during testing was fixed.
- Overcharge is a new Rare passive; roll ownership is required. Its original independent slot was superseded by the single-slot update above. Charge reaches 100% at 1.5 seconds, 150% at 3 seconds and 200% at 6 seconds, with progressively slower gain beyond 100%. The server records elapsed time and ownership, and caps shot speed at 66 studs/second. Standard charging remains capped at 100%. The roll teaser uses the full definition list; passive entries are excluded from active-only VFX lab replays.
- A generated transparent Overcharge illustration is embedded through the existing local-content loader. Source PNG, optimized PNG, exact prompt and provenance are in `art/ui-generated/overcharge-generation.json`. No fabricated asset ID or new cloud upload is involved.
- `walls-passive-qa.json`: 64 server rules/equip/charge checks, 89 active-ability/drop checks and 20 live arm-morph checks passed. Eleven hit-history and eleven balloon-interpolator regression checks also passed. An actual mouse hold displayed 200%, then produced an accepted stronger hit. The extended arms, generated inventory card, power meter and final wall materials were visually reviewed in Studio. All four map previews reported ready with their supplemental geometry. Landscape phone text-fit probing passed; Studio was reset to the default viewport.
- Saved locally in Edit mode: 1,464 project scripts match the place exactly, all 1,481 source/test files compile, and no temporary QA scripts are included. No publication occurred. Passive persistence tests use an in-memory profile; live cloud DataStore delivery remains part of publication verification.

## Previous update: idle pose, ability controls and drop rules

- Shared player/bot idle has a clearer relaxed arm pose, subtle upper-body breathing and a planted lower body. Movement intent immediately blends it out; traversal and gameplay poses keep priority. Reduced Motion uses the same static stance. Sixteen focused checks passed, including zero measured foot drift, live run/stop transitions and the actual rendered pose. See `universal-idle-review.mp4`.
- Removed the in-game rally/hit counter. Match result statistics remain. A compact illustrated ability card shows the equipped ability, E on keyboard or Y on controller, readiness/cooldown and an armed/reach timer; touch keeps its existing ability button. Round changes clear stale local cooldown state.
- Fixed Long Arms to extend actual hit reach by six studs for the full five seconds across hits. Gravity Flip immediately lifts a descending balloon. Blocked teleports, impossible dashes and unavailable vault routes do not spend ability cooldown. Freeze and Time Slow publish velocity matching their visible motion. Portal invalidates old hit history and resets visual interpolation at its exit. Next-hit powers expire and consume correctly; descriptions state their actual durations and modifiers.
- Removed free recovery returns after floor hits, out-of-bounds flights and stalled flights. The receiver is eliminated; a fresh serve goes to a surviving player. No recovery flight mode remains. Actual round verification reduced four surviving participants to three and changed receiver without recovery.
- Removed map-selection instruction text and map-description captions. Names, complete arena scenes, vote counts, selection state, countdown and navigation remain. Desktop and landscape iPhone 17 Pro (750×381) views were inspected; all fifteen ability descriptions fit. Device simulation was reset to the default viewport. After scene reparenting, GPU rendering can settle after the first captured frame even though geometry/content is preloaded; the existing preload test measures geometry readiness rather than pixel completeness.
- `ability-idle-cleanup-qa.json`: 89 focused ability/drop checks across all fifteen abilities; E was pressed through Studio input and armed Super Hit through the actual client/server path. Final movement regression passed 221 server checks and 349 client checks, including a real vault/slide, with maximum measured route error below 0.010 studs. Eleven hit-history and eleven interpolator checks also passed. Bot/idle evidence earlier in this turn precedes removal of the old eligibility field.
- The final local place has 1,335 saved scripts matching source exactly; all 1,350 source/test files compile. No temporary QA scripts are saved. This update needs no new cloud assets and has not been published.

## Previous update: R6 catalog clown, shared idle, cinematic voting

- Pip is a classic R6 vendor wearing five verified Roblox catalog items: Rainbow Clown Wig (12670272623), Rainbow Clown Bowtie (12670288131), Rainbow Clown Top with Vest (3547958918), Rainbow Clown Pants (3547959988), and Red Clown Nose (126794013811426). The first four are by Dualpoint Interactive; the nose is by Reynard Club. Exact links and metadata are in `art/Pip-catalog-manifest.json`; configurable IDs are in `src/server/BalloonVendorCatalog.lua`.
- The fully dressed R6 template is saved at `ServerStorage.DontDropAssets.PipR6`, with a description-based rebuild path. All catalog content preloaded without failures. No account purchases were made. The earlier custom Blender clown source is retained in `art/` but its embedded geometry and runtime loader entry were removed.
- Pip stands in the former shop pavilion, looks toward nearby players, and gently waves. Reduced Motion disables the wave and breathing. Press E nearby (X on controller, native touch prompt) to browse balloons. The old shop board and sidebar shop entry are removed. The existing server-owned purchase/equip system is reused; the server checks player distance and lobby/intermission phase before opening the shop.
- UniversalIdle supplies a shared relaxed pose and breathing for player/test-bot animation rigs. It blends out for movement, traversal, and priority gameplay poses. Five focused checks passed, including the live player's full idle blend.
- Map voting has three tall cinematic cards, full-scene previews, condensed italic heading, navy framing, restrained cyan vote/focus accents, votes and smooth entrances. All four arenas are still warmed in advance. Subtle movement pans an oversized viewport image instead of changing three heavy scene cameras every frame; the latter produced missing geometry during visual review and was replaced. Voting rules remain unchanged.
- All 32 cold-start/reorder/reopen/cancellation checks passed, with no incomplete chooser frames and one load attempt per map. Desktop, landscape iPhone 17 Pro (750×381), and Xbox emulation (1919×1079) were inspected. All map names fit and controller focus starts on the first card. Studio was reset to the default viewport.
- The native proximity prompt opened Pip's shop in Play. Near/far/round checks passed; a Bubblegum purchase and equip completed through the existing client/server path. This was a local practice owner session (no gold deduction), not a cloud persistence test. See `pip-cinematic-idle-qa.json`.

## Previous update: preload maps before previewing

- Server startup prepares the three offered arenas first, then the fourth. The same cached Blender mesh content supplies the preview and the playable arena.
- `MapPreviewCache` verifies replicated geometry is complete, preloads the content, and keeps one reusable scene per map. Ballot changes and reopening the chooser reparent these scenes instead of cloning and fetching again.
- The chooser opens only after all three offered previews are ready. While a first load is pending, the player can use the lobby; opening another menu or closing the pending chooser cancels its delayed appearance. No new loading screen was added.
- All 32 cold-start/reopen/reorder/cancellation checks passed. The monitor observed zero visible incomplete preview frames, and all four arenas loaded on their first attempt. The classroom preview was inspected in Studio along with the other selected maps. See `map-preview-preload-qa.json`.

## Previous update: chest-height hits and smooth movement

- Flat hits receive enough upward velocity to lift a low save above the actual hitter's torso. The balloon launches from its existing position, preserves charge speed and facing, and still follows higher camera aim. It then descends naturally with quadratic air resistance approaching nine studs per second; no height lock is used.
- Balloon snapshots now use the simulated timestamp and retain the fractional send interval. The client gradually adjusts its playback rate when network jitter changes the buffer, avoiding visible pauses while keeping collision boundaries and bounded extrapolation.
- Server-approved vault/slide plans are rendered on each client before the camera update. Collision validation, landing positions and cooldowns remain server-controlled. Captured Quaternius vault joint rotations use spherical cubic interpolation instead of independent linear frame segments. Stale completion packets, cancellation and destroyed characters clean up their render overrides.
- Verified 221 server physics/traversal checks, 349 client pose/path checks, seven traversal lifecycle checks, 11 interpolation checks and 11 hit-history checks. A live two-second client sample measured 60 FPS; the largest measured vault path error was under 0.008 studs over 390 rendered samples. All network-emulation settings were zero and were left unchanged.

Evidence: `motion-smoothing-qa.json`, `balloon-motion-qa.json`, and `vault-smoothing-review.mp4`. The updated local place was saved in Edit mode. These changes do not require new uploaded assets.

## Previous update: illustrated icons, running, traversal and economy

- Generated 15 distinct ability illustrations and six matching sidebar illustrations using the built-in image generator. Full transparent PNG sources, optimized 160×160 PNGs, exact prompts and checksums are in `art/ui-generated/generation-manifest.json`. `contact-sheet.png` reviews the complete family. The game loads the generated pixels through its existing local-content system; no asset IDs were invented. The original Blender utility icons remain available for currency and secondary controls.
- Ability cards now feature large illustrations; phone layouts use two columns with 51-pixel Equip touch targets on iPhone 17 Pro. Roll reveals use each ability's illustration. Asynchronous image loading keeps the most recently requested image. Controller menus focus a visible action button.
- `UniversalRun` supplies the same distance-driven running gait for players and bots, regardless of their avatar animation package. It blends in/out, handles strafing/backward travel, releases in the air and leaves gameplay poses layered above it. Five runtime checks passed, including two moving bots. `universal-run-review.mp4` and `run-motion-qa.json` record the live review.
- Low storage, cabinets and the living-room island are now eligible traversal surfaces. Vaults can mantle onto supported broad tops; stepped landings and narrow bleacher routes retain full-body and swept clearance checks. The Blender living-room source and GLB were rebuilt with both lounge chairs clear of the stairs. All 235 tagged colliders across the four maps and lobby have at least one safe route in an eight-approach audit (944 accepted routes). Physically blocked approaches remain rejected. All 79 traversal regression checks pass, including facing-independent approaches, invalid payloads, ceiling/landing clearance, sliding and cleanup.
- Server roll probabilities are Common 70%, Rare 22%, Epic 6%, Legendary 1.7%, Mythic 0.3%; abilities within each tier are equally likely. The interface displays the server's active probabilities. Validated, decreasing ConfigService weights can override defaults between rounds in a published experience.
- Unlimited gold is an owner privilege, not an infinite saved number. The server verifies the published experience's user owner or group owner; this unpublished Studio project uses the verified author ID 2552259454. Other testers receive normal gold. Owners can buy/roll at zero gold; prices and ownership still validate server-side, and unsafe saving still blocks purchases. The HUD, shop and roll menu display ∞. All 34 economy checks pass, including normal-player denial, spoof rejection and in-memory persistence.

Latest evidence: `illustrated-icons-qa.json`, `illustrated-ui-mobile-qa.json`, `universal-run-qa.json`, `vault-coverage-qa.json`, `vault-regression-qa.json`, `owner-economy-qa.json`. Desktop, landscape iPhone 17 Pro and Xbox-emulated menus were inspected. Studio was returned to Edit mode and its default viewport. Cloud image publication is still pending the previously denied asset scopes; the source PNGs are ready for import and `VisualAssets.Icons` accepts verified IDs under the manifest keys.

## Implemented

- Twelve requested balloons plus legacy ownership migration. Animated 3D shop previews and cards, rarity filters, buy/equip states, owned-only inventory and eight equipment-selectable trails.
- Authoritative catalog prices, atomic debit/grant, ownership checks, remote rate limiting, persisted skin/trail inventory, profile migration and session locks. Leaving during an in-flight autosave now waits before writing the latest state and releasing the lock.
- Blender-authored continuous wind ribbons, energy tendrils, curved streaks, irregular pressure waves, tapered impact petals and spiral auras. Six FBX/GLB exports, 580–868 triangles each, with closed surfaces, UVs/normals; local game content comes from those same authored coordinates.
- Seven RGBA flipbooks with 160 unique frames total: six 4×4 atlases and one 8×8 vortex, ten supporting particle/marker textures and ten rendered custom UI icons. Runtime uses the authored pixels, not default particle images. Original smoke source and editable Blender file are included.
- Separate VFXCompositions timelines for frost growth, gravity updrafts, inward vortices, hand charging, teleport departure/arrival and portal wisps. Animated attachment paths use native textured Trails after upload, with pooled textured Blender ribbons in the local authoring build.
- Layered contact flashes, sparkles, shockwaves, directional meshes, mist, branching lightning and distinct compositions for all 15 abilities. Dash afterimages, landing dust, vault streak/contact particles, sprint wind and short confetti bursts.
- Eight trails with different textures, particles and behavior. Emission/width follows measured velocity; teleport-sized displacements clear the trail.
- Client-only cosmetic rendering, non-colliding/query-free parts, pooled anchors/emitters, distance culling, capped meshes/lights/afterimages and deterministic cleanup. No competitive collision or balloon trajectory changes.
- Low/Medium/High quality, intensity, reduced flashes/motion, camera feedback and existing independent audio settings. Ten custom icons replace the major navigation/ability glyphs. Currency moves upper-right, timer stays centered, and the power meter is compact.
- Studio-only F8 lab: actual character/balloon, all 33 effect choices, replay/loop and quality/intensity controls. Jump is a VFX preview only; normal gameplay jumping remains disabled.

## Evidence

`multiplayer-qa.json`: 352 passing checks in a three-player Studio test, including game/round rules, all abilities, traversal, maps, secure cosmetic purchasing and save/load migration.

`cosmetic-qa.json`: 20 passing isolated checks, including a follow-up test for leaving during autosave. This exercises real DataService methods with a temporary in-memory UpdateAsync implementation, not a live cloud DataStore.

`vfx-runtime-qa.json`: 68 passing runtime checks for all 33 previews, eight velocity trails, six textured meshes, quality caps, flash/intensity settings and cleanup. Final active anchors/meshes/ghosts/lights/jobs are all zero. Eight simultaneous maximum hits intentionally exceed the cap; excess layers are dropped rather than creating unbounded effects.

`compile-qa.json` and `build-qa.json` contain the current compile count and exact saved-place source audit. The previous VFX baseline compiled 1,243 source/test files and matched 1,235 source scripts. `art/vfx/validation.json` records 98 checks covering FBX re-import counts, closed surfaces, UV data, finite geometry, PNG sizes/alpha, transparent frame borders and unique animated tiles.

The live shop purchase was exercised through its actual client callback and server remote: Ocean Blue costs 250, 300 coins becomes 50, ownership appears, and a second action equips without charging again. Desktop, landscape iPhone 17 Pro and Xbox-emulated layouts were inspected. An overlapping phone label layout was corrected; the console shop focuses its action button. Device emulation was restored afterward. Console simulation is not a physical gamepad/hardware certification.

Runtime compatibility fixes: cached balloon templates retained too much EditableMesh memory; and SurfaceAppearance.ColorMapContent cannot be assigned by a game script. Geometry is now converted to session content and released, and ribbon meshes use the supported MeshPart.TextureContent property. This Studio version accepted opaque/object content on Beams/Trails but rendered solid strips; the local fallback now uses pooled alpha-textured Blender ribbons, while verified uploaded URIs select the native path. The native uploaded-asset path still requires cloud import validation.

Final visual review also corrected hidden contact effects, double-tapered ribbon textures and flipbook scaling that cancelled the baked pressure-wave expansion. The final meshes have wider tapered strips, impact surfaces sit outside the balloon, and expansion/dissipation was reviewed in `vfx-motion-review.mp4`. `peak-frames/` contains frames from that final recording; `motion-frames/` is the earlier diagnostic recording and is not the final appearance. The current runtime and export reports cover the final changes.

`gameplay-vfx-smoke.json` records a live Gym bot round: 10 accepted hit events, 19 bounces, 3 balloon landings and 2 eliminations reached the actual client listener. The remaining bots moved about 30 and 43 studs over five seconds.

Contact flashes now sit on the hand-facing balloon surface, floor ripples follow actual ground height and slope, and vault contact particles use the moving support hand. The lab waits for the normalized R15 avatar before cloning it. Intensity affects particle opacity as well as count.

## Remaining publication work

No custom asset cloud uploads occurred: Studio rejected the asset permission scopes despite chat authorization. Local meshes, flipbooks and icons work in the tested Studio session. `art/vfx/IMPORT.md` documents FBX/PNG/WAV upload, scale/orientation checks, exact configuration locations and how to verify creator permissions/moderation. No asset IDs were invented.

Original audio has 17 WAV files. Until those are published, sound feedback uses installed Roblox sounds with pitch/layers. A private published experience is still needed to verify asset delivery and actual persistent DataStore writes. This turn does not certify 16-player/mobile-hardware performance.

Studio also emits an existing asset-type warning for Roblox asset 203785492. It is not referenced by the project's source and did not prevent the tested effects, icons, previews or gameplay from rendering.
