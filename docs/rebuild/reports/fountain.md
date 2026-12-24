# fountain: enchanted ability fountain (replaces the ability workbench)

## Files
- `art/rebuild/src/build_fountain.py` (`-- --export front eye dusk water base back [--fast]`), 7 manifests, 27 FBX parts
- 7 new procedural materials in `materials/gen.py` + `materials.json`: starwater, mosaic, crystal, balloon_dream (alpha), glow_violet, glow_teal, glow_gold
- `layout/district_sample.json` regenerated from `build_district_scene.py` (its placement list now adds the fountain set and drops ability_bench + canopy_small; cylinder colliders kept as cylinders for this asset; new `fountain` camera). `CourtLayout/DistrictSample.lua` regenerated with layouts.py.
- `src/client/AbilityFountainView.lua` (new), `src/client/AbilityStationView.lua` (delegates), `src/server/AbilityStation.lua` (fountain when all 7 kit models exist; workbench branch gone; native/Import fallback unchanged)

| asset | tris | materials |
|---|---|---|
| ability_fountain | 10,297 / 12,000 | 8 |
| _water / _balloon / _galaxy / _shards | 1,460 / 2,152 / 952 / 1,204 | 4 / 4 / 3 / 3 |
| ability_charm / ability_lantern | 612 / 592 | 3 / 2 |
| moving set, one of each | 6,972 / 7,000 | |
| placed in game (7 charms, 3 lanterns) | 22,125 | 49 mesh parts, 41 of them move |

Plinth is 10.6 studs across; crystals and the front step stretch the bounds to 13.0 x 12.7. Total height about 13.

## To import it
1. Pack and build the kit with the new assets (`--only ability_fountain,ability_charm,ability_lantern`).
2. **`starwater` must import with DoubleSided = false.** Inside the balloon it is an inward-facing shell; if the GLB marks it double sided, the galaxy disappears behind it. AbilityStation tries to switch it off at runtime, but that write may not be allowed, so set it in build_kit.luau.
3. AbilityStation makes glow_* parts Neon itself, so build_kit needs no glow entries for the station.
4. When the court lobby is built, do not place the layout rows `ability_fountain*`, `ability_charm`, `ability_lantern` (or their colliders and three lights) through StreetCourt as well. Call `AbilityStation.build(lobby, origin, frame)` with the layout's `ability_fountain` frame, or there will be two fountains and only one will move.

## Checked
- Preview renders from the built meshes and, in the district, from the exported FBX files; four rounds of changes.
- All three Lua files pass luau-compile. Server and view also ran together in the Luau CLI against small stand-ins for Roblox types: 41 parts per move, 9 icon swaps in 20 s and nothing else created, roll celebration starts and ends, Reduced motion does one pose then stops, 20 updates a second beyond 45 studs, none beyond 85, old station still builds without the kit.

## Weak spots
- Never seen in Studio. Transparency sorting, Neon colour, bloom and real icon size on the medallions are guesses until then.
- The water and the night sky are ordinary lit textures: Roblox cannot make them glow without an emissive mask. Only the swirl arms, galaxy, cracks, stars and lanterns are Neon. At dusk the crystals and medallion dishes go dark.
- The balloon is see-through at the front only. Its far wall is opaque, which is what makes the galaxy read against busy houses.
- In the present indoor lobby the fountain sits 3 studs in front of the old recess; clearance there was not measured. It is designed for the court.
- Medallions share one dish picture, and the hovering steps hide part of the water from the front.
- The brass inside the basin renders dark brown in shade.
- From the spawn it shows on the far right, partly behind the ring floodlight leg.
- layouts.py converts every layout JSON, so running it also refreshed `CourtLayout/Classroom.lua` from another agent's in-progress file.
