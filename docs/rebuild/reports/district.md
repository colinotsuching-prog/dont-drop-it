# Report: district (outdoor court plaza sample)

## Files
- `art/rebuild/src/build_district_kit.py` mesh kit, FBX reload helper. `build_district_bldg.py` houses. `build_district_props.py` street kit.
  `build_district_ground.py` plaza, terrace, skyline. `build_district_scene.py` layout JSON and renders.
- `art/rebuild/layout/district_sample.json`. Exports and manifests for the assets below.
- Renders in `renders/rebuild/`: `district_eye_look.png` (spawn), `district_aerial_look.png`, `district_close_look.png` (ability bench),
  `district_left_look.png` (hoop, tree, stall), `district_deck_look.png` (looking back from the deck), plus `<asset>_look.png` for each asset.

## Triangles
bldg_a 4652, bldg_b 5434, bldg_c 4456, bldg_d 4894, wall_mural_1..4 512 each, court_fence 424, court_fence_gate 434, hoop 1932, street_lamp 988,
power_pole 933, power_cables 604, festoon_lights 1032, market_stall 1982, stairs_wide 852, roof_ramp 490, vault_rail 1008, obstacle_ac_box 772,
canopy_small 1302, ground_plaza 2310, ground_terrace 3660, skyline_far 5360. Largest single MeshPart: 1794.
Scene: 156,802 placed here + 100,866 in the FFA ring = **257,668**. 63 placements, 564 MeshParts (+282 in the ring = 846), 198 box colliders, 20 lights.

## Layout notes
- Same schema as `ffa_ring.json`. The ring is not copied in; `includes: ["ffa_ring.json"]` says to load it at the same centre.
- Extra fields: `pitch` on the roof ramp collider only (rotation order is in `_doc`), and `tag: "DDTraversal"` on the vault pieces.
- Levels: plaza 0, deck 6, lane 12, houses 20.6. Stairs lead 0 > 6 > 12. The ramp also goes from the deck to the lane.
- The west side is kept low on purpose so the sun (`sun.direction_to_sun`) reaches the ring. The south-west house shades the spawn side.
- `glass_window` on houses is opaque: use the texture, not Glass. Skyline: no collision, no cast shadow, needs Atmosphere haze.
- Added beyond the brief: `canopy_small`, `ground_terrace`, `power_cables` (separate from the pole so spans can repeat).

## Vault limits (src/shared/Traversal.lua, avatar 5.6)
Vault tops must be above 0.45 and below 5.18 studs (11.5 with `TallFurniture`); slide 4.53 and needs `SlideUnder`. Reach is 6.5 (slide 4.5).
Parts need the `DDTraversal` tag. vault_rail top is 3.0, obstacle_ac_box 3.2.

## Checked
- Renders load the exported FBX files back in; every part centre matched its manifest to 0.02 studs.
- Script checks: every collider centre lies within its asset's bounds (+1.2), no solid collider inside the ring's 25 stud radius, no missing FBX.
- Three composition rounds: (1) murals hidden, bench and tree blocked by floodlights, flat light; (2) raised houses and murals one level, moved bench, tree
  and stall, added the shadow house, yellow ring collar; (3) logo mural moved clear of the balloon post, wider shadow, darker fill, ramp turned round.

## Weak spots
- Over the 200k whole-map budget: 258k for this corner alone. The ring is 101k and the ability bench 16k. Nothing has been merged or given LODs.
- 846 MeshParts is a lot for phones. Houses use 20-23 materials each. No performance test was done.
- Not opened in Roblox Studio. Lighting, chain-link alpha, collision and vaulting are untested there.
- Preview light is flattering: this scene lowers the sky fill and fakes haze on the skyline. The shared look file was not changed.
- From spawn the ring's floodlights and crates still hide much of the bench, stall and lower murals.
- House colliders are straight boxes while the houses lean, so walls can be off by roughly a stud near the top. Awnings and balconies are only partly covered.
- The south edge and outer ground are open; the aerial shows bare asphalt. Lit windows are plain bright panels with nothing inside.
- Sizes slightly off the brief: bldg_c is 23.8 high, bldg_b 44.9 with its aerial; overhangs, awnings and stairs make footprints up to 27 x 21.
- The same four houses repeat (nine placed), recognisable from the air. Skyline copies overlap at the corners.
