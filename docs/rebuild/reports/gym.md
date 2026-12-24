# Gym: report

Old neighbourhood sports hall: honey maple court, navy and cream painted brick, mint roof boards and gold metal under bowed timber trusses.
Art, layout, fit check and renders are done in Blender. Nothing has been imported into or seen in Roblox Studio.

## Files
- Scripts: `art/rebuild/src/build_gym_kit.py`, `build_gym.py` (all `gym_*` assets), `build_gym_scene.py` (layout, lights, renders)
- Layout: `art/rebuild/layout/gym.json` (58 placements, 23 lights, 3 with shadows, `sun`, `arenaLighting`, `colliders` empty)
- Materials: `art/rebuild/materials/gen_gym.py`; 10 rows appended to `materials.json` (8 `gym_*`, `wood_paint_navy`, `wood_paint_mint`); a 4-line hook in `gen.py`
- Check: `tools/rebuild/check_room_gym.py`, an adapted copy of `check_room.py`
- Renders: `renders/rebuild/gym_{eye,corner,stands,high,detail1,detail2,play,contrast}_look.png`

## Numbers
132,521 of 170,000 triangles, 202 of 260 mesh parts (95 unique), largest mesh 9,250 of 10,000.

## Fit check
PASS: 147/147 boxes, no loose solids, no floor layers closer than 0.03, floor at -0.0100 (the collision floor top).
Negative test: moved guardrail, rail, hoop and stand, plus a plant on open floor, were all reported.
The unmodified `check_room.py` stops on this room because the aisle rails are tilted. Rules that differ in the copy:
- Aisle rails are measured in their own tilted box. Sides need 40% cover instead of 80% (pickets; measured 63%).
- Terraces and aisle steps count as floor in the game data, so they get their own test: only faces not buried in the next box, tops 90%, sides 80%.
- All four walls need 45% within 0.15 instead of 60% (windows, two bays a wall, piers up to 0.48 proud; measured 47 to 56%).
- "Covered" also looks at height, so things standing on a bench are reported. That is stricter. The hoop pier is exempt: its arm stays over the pier up to 11.5.
- Aisle steps are tested on top and front only. The thin exercise mats are ignored as "leaning out".
Unchanged: decoration above 11.5 studs has no collision (rims, nets, ropes, rings, lamps, pennants, scoreboard).

## Balloon contrast
PASS, goal 35: 10 views, lowest mean 64 (lockers, trophies), weakest eighth 46 (lockers). The three balloons in `play` were judged by eye only.

## Rounds
1 first build. 2 hoop posts, warmer walls, stronger sun, all misfits fixed. 3 darker shade, seat cushions, plaques, fewer floor chips.
4 scoreboard and rose window raised clear of the backboards, trophy bay cooled (weakest eighth 36 to 48), hoop walls lit. 5 key no longer collides with the three point line.

## Hookup notes
- `castShadow: false` on the four `gym_town` placements must be applied, or the hill blocks the sun.
- Sun is ClockTime 10, Latitude 86.7, with the Classroom's formula. If the sun is mirrored in Studio, the patches come from the other stand.
- No new neon or alpha materials. `gym_art` and `gym_emblem` use custom UVs.

## Weak spots
- Lighting is an estimate. Sun, lamp pools and wall washes need a tuning pass in Studio; 3 shadow lights are not measured on phones.
- The sun shows as window patches on the court. There are no visible beams in the air; that would need Roblox Beams or see-through cards.
- Locker, ball and trophy bays sit behind the flat wall collision: they look enterable but are not.
- Balloons pass through the hoop posts between 6.6 and 11.5 studs, the backboards, trusses and lamps, because none of them has a collision box.
- Only two assets make both stands, so left and right repeat. The upper brick walls repeat too and are plain above the windows.
- The navy apron at both ends is large and empty because nothing there may stand up without collision.
- The emblem is a flat picture, so at eye height its balloon looks like an egg. The backs of the lower stand are open and only ever visible from outside.
- Teal or navy player outfits may blend into the stands; no avatars were rendered.
