# props agent report

## Files
- Scripts: `art/rebuild/src/build_props_common.py` (mesh kit, preview), `build_props_lab.py`, `build_props_plants.py`, `build_props_tree.py`, `build_props_small.py`
- Run one asset: `tools/rebuild/blender.sh art/rebuild/src/build_props_lab.py -- ability_bench`
- Manifests in `art/rebuild/manifest/`, parts in `art/rebuild/export/`, previews in `renders/rebuild/<asset>_look.png`, `_2_look`, `_3_look` (bench also `_4_look`)

| Asset | Tris / limit | Size (Roblox x, y, z) |
|---|---|---|
| ability_bench | 15,998 / 16,000 (15 parts, largest 4,388) | 11.3 x 8.3 x 5.7 |
| ability_bench_lever | 612 / 1,500 (own limit) | 0.7 x 3.0 x 0.7 |
| plant_monstera | 3,376 / 4,000 | 4.6 x 5.9 x 4.7 |
| plant_snake | 2,826 / 4,000 | 2.6 x 5.2 x 2.5 |
| plant_palm | 3,978 / 4,000 | 7.1 x 7.5 x 7.0 |
| xmas_tree | 9,876 / 10,000 | 8.5 x 13.7 x 8.7 |
| xmas_gifts | 2,128 / 3,000 (own limit) | 6.4 x 2.4 x 2.8 |
| street_bench | 1,398 / 1,500 | 7.2 x 3.9 x 3.2 |
| crate_wood | 1,384 / 1,500 | 3.1 x 3.1 x 3.1 |
| planter_box | 1,490 / 1,500 | 5.9 x 3.9 x 2.5 |
| hero_balloon | 4,456 / 6,000 | 3.0 x 3.8 x 3.0 |
| hero_balloon_string | 956 / 1,500 (own limit) | 0.4 x 4.8 x 0.4 |

## What the integrator must do
- Bench front is +Y. The station Base has the room on +Z, so place it at `Base * CFrame.Angles(0, math.pi, 0)`. `extra` values named `station` are already in Base space.
- Display spot moved from (0, 5.63, .4) to `extra.display.station` = (0, 5.35, -.35), clear 2.5 studs. The two side holograms at (+-3.22, 4.6, .74) must go: they would sit inside tools.
- Lever hinge, axis, rest (-22) and pulled (48) degrees are in `extra.lever`. The sign is untested in Studio; positive tips the handle to the player.
- Bench part `glass_window`: SmoothPlastic, transparency .78, no SurfaceAppearance. Glass material hides the SurfaceGui behind it.
- hero_balloon: recolour `plastic_white`, no SurfaceAppearance. Balloon and string share one origin, the body centre.
- UVs are all authored in the mesh. Do not re-project them. Glossy pieces sample one clean texel at UV (.65, .45) (brass .35, .80); if the enamel textures are regenerated, check that spot has no chip.
- Lights, bulbs, colliders and emissive parts are in each manifest.

## Checks
- Every asset rendered with the library textures from 3+ angles; several passes each, looked at and revised.
- 3 of the exported parts re-imported into Blender: UVs present, no flipped normals, smooth shading kept. Not imported into Roblox.
- Manifest part files exist; clean texels checked against the 00:34 textures.

## Weak spots
- Bench is 11.3 wide with the helium tank and lever; the old cabinet was 8.85. Fit in the lobby alcove has not been checked. It has 2 triangles of budget left.
- From straight ahead the lamp shade covers part of the saw and the balloon covers the tape measure.
- Tree snow is light, about 30 clumps, and some read as white patches close up. Tree bulbs and ornaments show facets close up.
- Palm leaflets and planter leaves are angular; the planter is the plainest of the foliage.
- Some backfaces are missing on purpose: upper tree boughs, inner planter leaves, snow. Visible only from below or behind.
- The balloon preview is soft plastic; the window reflections in the reference photo need the game's environment lighting.
