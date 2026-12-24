# lobby: full outdoor lobby

## Files
- `art/rebuild/layout/court_district.json`: placements, colliders, lights, `hooks`, boundary outline. `ffa_ring.json` is loaded with it.
- Scripts: `art/rebuild/src/build_lobby_kit.py` (helpers), `build_lobby_assets.py` (24 assets), `build_lobby_scene.py` (layout, renders, `--rects` check).
- `tools/rebuild/check_lobby.py [--packs]`: the checker. Renders: `renders/rebuild/lobby_{spawn,aerial,gate,matchstreet,training,fountain}_look.png`.
- Pack: `art/rebuild/pack/district_1..3.glb` (14.5, 14.8, 11.4 MB) and `district.json`. It now holds only the 24 `lobby_*` assets.

## Numbers
- 277,105 triangles (limit 300,000): 197,807 here, 79,298 in the ring. 692 MeshParts (limit 700): 434 here, 258 in the ring.
- Largest single mesh 6,788 triangles. 51 placements, 263 colliders (20 are boundary), 41 lights plus 12 in the ring.
- Ring trim: all 4 tyre stacks, 2 crate stacks and 2 cones on the spawn side removed. Walls, gates, floor and their colliders untouched. `build_ffa_ring.py` was changed to match, but not rerun.

## Choices
- Pads are flat paint on ground at y = 0 (paint top .06, collider top .05). Hook y is .06.
- Bank A is at +x and B at -x, which is the indoor hall turned 180 degrees.
- Training centre is lobby (-66, 0, 2.25), layout z = 8. Gate from the plaza is about 10.6 clear.
- Fountain at layout (38.2, -6.0); all ability_* rows moved together. From spawn it stands right of the front right floodlight, not between the floodlights: there the ring fence hid it.
- Most scenery is merged into large assets so each material is one part. That is what keeps the part count under 700.

## For the integrator
- `layouts.py` was not run. `CourtDistrict.lua` must be generated, with `hooks`, and `FfaRing.lua` is now out of date.
- Collider rows with asset `boundary` have no `index` and no model.
- `DistrictSample` can no longer be built from the district pack (old bldg_*, ground_*, wall_mural_* are not in it).
- Skip the `ability_*` rows as before. `lobby_skyline` should not cast shadows.

## Checked (script exit 0, 88 checks)
- Pads, 18 stud lane, spawn, vendor and 9 studs in front, prompts, training floor up to 23 high, gate and 5 checkpoints are free of solid colliders, with floor under them.
- Boundary flood fill does not escape; solid ground everywhere inside; every zone can be walked to from spawn.
- Ray test on all 16 live rectangles: nothing within 6 studs in front, one flat panel .3 behind.
- Every used asset has its files and is packed exactly once across district, props and fountain. All GLBs are under 20 MB.

## Weak spots
- Never opened in Roblox Studio: frame rate, chain-link, light count, vaulting and climbing are untested.
- 692 of 700 parts leaves no room for additions. Merged pieces are large, so they are culled less well than separate houses.
- The gateway wall faces north and is always in shade. It relies on its lamps; it may look dull in the game.
- The gateway is behind the player at spawn, so it is not in the first view.
- House backs and the outside ground are plain; only seen from above. The aerial also shows a gap between two skyline pieces.
- Street house fronts sit partly behind the boards. Street house colliders are straight boxes while the houses lean.
- Preview haze and sky are stand-ins for Roblox Atmosphere. Board contents in the renders are dummies.
- Match street has no palms: they reached in front of the boards and were removed.
- Red is still used on the ring, small balloons and murals.
