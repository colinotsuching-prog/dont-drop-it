# Supermarket remodel

Status: art, layout, fit check and balloon contrast check are done in Blender. Nothing has been imported into or seen in Roblox Studio.

## Files
- `art/rebuild/src/build_market_kit.py`, `build_market.py` (all `mkt_*` assets), `build_market_scene.py` (layout, lights, renders, contrast)
- `art/rebuild/materials/gen_mkt.py`: mkt_floor, mkt_tile, mkt_plaster, mkt_wicker, mkt_awning, mkt_goods, mkt_fresh, mkt_signs
- Shared files touched: `materials.json` (11 entries added: the 8 above plus wood_paint_green, metal_green, glow_cool), `materials/gen.py` (small hook to gen_mkt)
- `art/rebuild/layout/supermarket.json`: same schema as the Classroom; colliders [], 22 lights (3 with shadows), `sun`, `arenaLighting` with Ambient and all six Air fields
- `tools/rebuild/check_room_market.py`: copy of the Classroom checker
- `renders/rebuild/market_{eye,corner,aisle,high,detail1,detail2,play,contrast}_look.png`

## Totals
52 placements, 233 of 260 mesh parts, 165,937 of 170,000 triangles, largest mesh 7,794 of 10,000.

## Checked
`tools/rebuild/blender.sh tools/rebuild/check_room_market.py`: PASS, 26/26 boxes, floor at 0.0000, no floor layers closer than 0.03, no loose solids over 0.4 studs outside a box.
Rules changed from the Classroom copy: the two window walls use the 45% rule for glazed walls (they measure 68% and 70%), and the rear displays and juice shelving use the 55% side rule for open shelving (67% and 63%). Islands: tops 99%, sides 98%.
What the check does not catch: things standing ON a box above 0.15. See the first weak spot.

`build_market_scene.py -- contrast`: PASS, 10 views. Lowest mean 57, lowest eighth of the ring 41 (goal 35). Weakest: a distant balloon in front of the pantry shelves; next the bread wall, bread table and oven (44 to 45).

## To use it (not done)
Same steps as `classroom.md`, for key Supermarket: skip the old sconce, spotlight and window block in `World.build`, and place the layout lights before the 1.08 scale.
`mkt_street` must have CastShadow off on every part, or the houses block the 23 degree sun.
CollisionData.lua stays unchanged.

## Weak spots
- Small things stand 1 to 2 studs above the counter and island tops with no collision: fruit pyramids, picture tags, the fish, tills and belt groceries. A balloon or foot passes through them. If that looks bad in play, delete the `heaps(...)` and `pins(...)` calls first.
- Because tops must stay flat, produce reads as a low carpet from eye height. The pyramids and tags hide this only partly.
- Bunting, pinata, lamps, awnings and hanging plants (lowest point 12.1) have no collision, so a high balloon passes through them.
- Lamp strength is a guess, as in the Classroom. The sun direction uses the Classroom's formula for ClockTime 16.13 and Latitude 56.5; if Roblox mirrors it, the patches lean the other way.
- Sun reaches only the left half and the front strip. The right side depends on lamps and looks flatter.
- Only 4,063 triangles are left. Phone cost of 233 parts and 22 lights is not measured.
- Oven flames are flat shapes, bread is a little faceted up close, the four boards repeat, and enamel chips on the yellow lamps and rails look large.
- The street is simple blocks, meant to be seen only through glass.
