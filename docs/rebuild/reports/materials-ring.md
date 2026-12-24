# materials-ring

## Built
- `art/rebuild/materials/gen.py`: original generator (numpy, scipy, Pillow; 3 processes). All 50 materials, 1024 px, OpenGL normals.
  `gen.py <names>` rebuilds some, `gen.py --sheet` rebuilds the contact sheets.
- `art/rebuild/lib/dd_look.py`: shared textured preview. `render(objs, name, cam_from, res, ...)`, `prepare(obj)` for cheap instances, `mood="dusk"`, `lights=[...]`.
- `art/rebuild/src/build_ffa_ring.py`: ten `ring_*` assets (`ring_plant` and `ring_cable` are extra) and `art/rebuild/layout/ffa_ring.json`.

| asset | tris | parts | placed |
|---|---|---|---|
| ring_floor | 4874 | 10 | 1 |
| ring_barrier_red / _blue | 2188 each | 8 | 6 + 6 |
| ring_gate | 2720 | 12 | 4 |
| ring_floodlight | 4218 | 10 | 4 |
| ring_crate_stack | 2676 | 3 | 4 |
| ring_tyres | 3840 | 3 | 4 |
| ring_cone | 428 | 3 | 8 |
| ring_plant | 925 | 3 | 8 |
| ring_cable | 1274 | 4 | 4 |

Placed total: 100,866 tris (half of the 200k map budget).

## Facts for integration
- Walk radius 16 studs, gate opening 7.34 clear, solid wall 3.55 high, fence to 7.95. Painted floor tops 0.06 to 0.15; collider top 0.12.
- Yellow line and kerb sit on the live join radius (9.5 x 1.15 = 10.925). If the lobby scale changes, change `SENSOR` and rebuild.
- `FreeForAllPad.lua` still draws its own base, deck and rim inlay. Those must be hidden or they cover the painted emblem.
- The emblem is upright looking toward -Z. Rotate the whole ring in 180 degree steps to face the spawn without moving gates off the axes.
- Colliders: `kind` = solid, fence or floor. The floor is a cylinder; the note in the JSON says how to turn it.
- `bulb_warm` and `window_warm` need Neon or emission in Roblox; the PNGs alone will not glow.
- `chainlink` and `needles` need SurfaceAppearance alpha mode Transparency.
- Changed in materials.json: `hazard` tile 6 -> 4 (stripes were too big for small parts); murals gained `aspect: 2`.
  Murals are painted for 2:1 walls and stored squeezed into the square, so they look narrow on a square wall.

## Checked
- Seams: every box-projected tile compared numerically across both wrap edges (0 failures) and viewed rolled by half a tile.
- Every `ring_*` FBX exists and is under 20k tris. Final build exited 0. Ring reviewed in renders over four passes.
- NOT checked: anything in Roblox Studio (import, orientation, alpha sorting, frame rate, walking through the gates).

## Weak spots
- 100k tris and about 300 MeshParts for one landmark is heavy. First cuts: tyres, crate stacks, far floodlights.
- Paint layers are 0.022 studs apart. Safe in Blender; watch for flicker from far away in Roblox.
- Repeats show on large flat areas from above, mostly concrete chips and the paver crack. Break up big plazas with other materials.
- Bulbs look flat peach in daylight. They need Roblox lights and bloom to match 8.png; the dusk render is the closest match.
- Compared with 8.png the ring is cleaner and brighter: less moss, dust and foreground clutter. Plants are only outside the wall.
- Floodlight colliders are upright boxes around a leaning frame, so they are approximate.
- Leaf and needle textures are single cards; `leaf_broad` needs leaf-shaped geometry.
