# Classroom remodel

Status: art, layout and fit check are done in Blender. Nothing has been imported into or seen in Roblox Studio.

## Files
- `art/rebuild/src/build_classroom_kit.py`, `build_classroom.py` (all `cls_*` assets), `build_classroom_scene.py` (layout, lights, renders)
- `art/rebuild/materials/gen_cls.py`: stucco_terra (outside only), cls_floor, wood_paint_teal/blue/cream, cls_board, cls_posters, cls_paper
- Shared files touched: `materials.json` (10 entries: also stucco_dusk and fabric_mustard), `materials/gen.py` (small hook that sends my names to gen_cls)
- `art/rebuild/layout/classroom.json`: placements, colliders [], 15 lights, `sun`, `arenaLighting`
- `tools/rebuild/check_room.py`: also writes the readable boxes to `.locks/collision_classroom.json` (git-ignored)
- `renders/rebuild/classroom_{eye,corner,high,detail1,detail2}_look.png`; extras `play` (two balloons for readability), `window`, `reading`

## Totals
104 placements, 255 of 260 mesh parts, 123,362 of 170,000 triangles, largest mesh 3,872 of 10,000.

## Checked
`tools/rebuild/blender.sh tools/rebuild/check_room.py` reads the exported FBX and CollisionData.lua: PASS, 160/160 boxes, no loose solids over 0.4 studs, floor at 0.0000, no floor layers closer than 0.03.
The first run failed 66 boxes (proud legs, chair seats, storage plinths, bench, and one floor rule); geometry was fixed and the floor rule was changed to skip spots under furniture.
Negative test: one desk moved 0.4, the bench raised 0.3 and a plant put on open floor were all reported.
What PASS means (tolerance 0.15 studs):
- Tops: 90% of samples. Sides: 80%; 55% for shelving (gaps between items); 50% for legs.
- Walls and ceiling: 60% within tolerance, 45% for the window wall (openings). Relief up to 0.49 is accepted.
- Not flagged: decoration within 0.55 of a wall, above 11.5, or in the narrow gap between a tall case and the wall.
- The 0.03 layer test covers the floor only, not walls or posters.

## Balloon contrast
`... build_classroom_scene.py -- contrast` renders the red balloon in 8 views; `tools/rebuild/contrast_sheet.py` measures Lab distance (CIE76) to a ring around it.
PASS, goal 35: lowest mean 54 (ceiling), weakest eighth of a ring 47 (rear). Window view: 15% of ring pixels are still under 35 (red houses outside).
Control: with the old terracotta walls the same check fails 4 of 8 views (weakest eighth 22 to 29).

## Game hookup (all four rooms)
- `src/server/RoomKit.lua`: ready, build, light, scaleLights. No layout module, a missing model or an error means today's art.
- `ArtService.lua` tries the kit first. `World.lua` uses kit lights instead of the old block, then sets ranges to authored x room scale (limit 60).
- `Loft.lua`: `Loft.launchers` split out, so a kit Living Room gets the same two launch pads. Its art must not model its own pads.
- `layouts.py` writes `src/shared/KitLighting.lua` from the arenaLighting rows (the client cannot read CourtLayout). `castShadow` was already copied.
- The server sets `KitRoom_<Room>` on ReplicatedStorage.DontDrop; `MatchLighting.lua` uses the kit preset only when it is set.
- `tests/room_kit.py` runs the real modules on stand-in Roblox objects. To go live: import the models to `ServerStorage.DDKit`, run layouts.py.

## Weak spots
- Brightness is a guess. Blender lamp strength is my estimate of Roblox, and the preview draws pendants about 2.3 times stronger than the other spots for the same number. Expect to retune pendants first.
- Sun direction assumes Latitude 58.5 puts the sun toward +Z. If it is mirrored, the floor patches lean the other way.
- Five lights cast shadows (2 window, 3 pendant); cost on phones is not measured.
- Bunting (12.5), planets (13.3) and pendants (14.3) have no collision, so a high balloon passes through them.
- Only 5 parts of headroom remain. Plaster chips repeat along the walls, and the wainscot grain is large up close.
- The window view reuses the lobby skyline; trees outside are simple.
