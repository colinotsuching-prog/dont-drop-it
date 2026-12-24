# Lobby pass 2: clearer, calmer, lighter to load

Built and checked on disk. Nothing uploaded, committed or opened in Studio, so load time in game is not measured yet.

## Lobby scene
| | before | after | target |
|---|---|---|---|
| MeshParts placed | 692 (counted in game) | 351 | 550 |
| unique textures (district + props + fountain) | 149 | 42 | 90 |
| texture pixels in them | 156.2 M | 13.1 M (-92%) | -60% |
| lights | 41 + 12 | 17 + 2 | about 20 |
| triangles placed | about 277k | 211k | |

## Packs, read from the GLB files (image entries, before -> after)
| tag | textures | Mpx | MB | meshes | tris |
|---|---|---|---|---|---|
| classroom | 75 -> 27 | 78.6 -> 8.3 | 25.3 -> 9.2 | 108 -> 105 | 63,936 same |
| living | 106 -> 41 | 111.1 -> 11.9 | 41.0 -> 14.9 | 177 -> 160 | 122,181 same |
| market | 82 -> 36 | 86.0 -> 11.7 | 28.7 -> 14.2 | 171 -> 166 | 143,979 same |
| gym | 69 -> 24 | 72.4 -> 7.6 | 19.8 -> 7.2 | 95 -> 88 | 61,551 same |
| fountain | 32 -> 15 | 33.6 -> 2.5 | 9.9 -> 2.7 | 27 same | 17,269 same |
| props | 105 -> 24 | 110.1 -> 5.9 | 39.1 -> 6.7 | 128 -> 60 | 73,909 -> 63,929 |
| district | 107 -> 35 | 112.2 -> 10.9 | 40.6 -> 12.9 | 297 -> 173 | 131,399 -> 111,996 |

## What changed
- Floodlights: two masts (`ring_mast`, 26.8 studs, 2,456 tris) at layout (+-36.5, -18.5), 41 studs from the centre behind the ring, one shadowless SpotLight each. A front pair was tried and dropped: its heads threw big dark shadows in front of the spawn.
- Removed: ring cables, cones, tyres, crates, most ring plants (2 left); power poles and wires, plaza pennants, wall pipes, laundry, brick patches, weeds, spare lamps and planters.
- Paint: wear cut to about a quarter in `gen.py`; wood, tile and room-only materials keep their old wear.
- Skyline: four quarter pieces in one closed ring, stepped hazy blocks, 2,146 tris each.
- Packer: plain painted parts of an asset are joined into one mesh called `painted` on one 512x256 swatch atlas. Colour is 1024 for 19 listed hero surfaces, else 512 or 256. Flat normal maps are gone, even roughness uses four 32 px maps.
- Unchanged: all hooks (pads, boards, training), spawn, bounds, vault pieces, training colliders, ring floor and walk radii.

## To upload (every GLB changed, none can be kept)
In `art/rebuild/pack/`: classroom_1, classroom_2, living_1, living_2, market_1, market_2, gym_1, fountain_1, props_1, district_1, district_2 (11 files, was 17; largest 9.4 MB).
- `tools/rebuild/asset_ids.json` still lists the 17 old ids: replace whole lists, since most tags now have fewer files.
- Build all seven tags again in one go. The `src/server/CourtLayout` files already ask for `ring_mast`, which is only in the new props pack.
- Clear `ServerStorage.DDKit` first: build_kit does not delete retired assets (ring_floodlight, ring_cone, ring_cable, ring_tyres, ring_crate_stack).

## Checks (exit codes)
- `layouts.py` 0. `KitLighting.lua` came out identical; only CourtDistrict.lua and FfaRing.lua changed.
- `check_lobby.py --packs` 0, 0 failures. Changed on purpose: MeshParts are counted from the packs (limit 700 -> 550), joined parts are compared through their source list, plus new checks for textures, lights and masts.
- `python3 tests/room_kit.py` 0. Room checks in Blender (`check_room`, `_gym`, `_living`, `_market`) 0 each.
- Rendered from the packed GLBs and looked at: lobby spawn, aerial, gate, street, training, deck; one view of each room. In `renders/rebuild/`.

## Weak spots
- 42 textures assumes Roblox merges identical images across files, as it seemed to before. Without that the lobby has 74.
- Joined parts are larger, so there is less to cull off screen. Frame rate needs a look in Studio.
- Mast brightness (x .42 in game) was only judged in Blender previews.
- Mast heads are close to the spawn view on purpose and read large; shrinking the head is a one-line change in `build_ffa_ring.py`.
- `wood_dark` and cloth outdoors are now flat colour: fine at play distance, plain with the camera against a beam.
- From high above, house backs are blank and paving runs past the houses. Players cannot reach that view.
- Do not run `build_*_scene.py` for the rooms without care: they overwrite the tuned lighting in the layout JSONs. I hit this, and restored the four files.
