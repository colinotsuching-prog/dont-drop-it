# Rebuild contracts (every agent reads this first)

Goal: docs/rebuild/PLAN.md. Reference pictures are local only in `.refs/` (never commit, never trace or copy logos/characters):
teleport.png = UI style, balloon.jpg = hero balloon, 5/6/7.png = street court mood, **8.png = target look for props and arena**.

## Look
Chunky, slightly exaggerated shapes. Bevel every hard edge (0.05-0.15 studs) so it catches light. Real materials from the
library. Silhouette first, then secondary shapes, then small story details (bolts, tape, stickers, wear). No bare primitives,
no thin meaningless lines, no flat unpainted planes. If a detail does not explain what the object is, delete it.

## Brand
Hero object: glossy red balloon with a white string. Name on screen: DON'T DROP IT!
Red FF3B4E, Court teal 12B5A6, Sun FFC531, Sky 5DB4FF, Go green 4FE08A, Grape 8A5CFF, Ink 17233F, Paper FFFFFF, Mist EAF2FB.
Fonts: FredokaOne for titles, buttons, numbers. BuilderSans (Medium/Bold) for sentences. Nothing else.
Blue team 2F7BFF, Red team FF3B4E. Rarity colours stay as in SkyTheme.

## UI rules
Panel: coloured header band (icon + white title with ink outline), white/mist body, 4 px ink outline, corner 18.
Row/card: white, 3 px ink outline, corner 12. Button: solid colour, 3 px ink outline, corner 12, lower lip 4 px darker.
Spacing only 4, 8, 12, 16, 24, 32. Icons only 24, 32, 48, 72 px boxes, optically centred. Min touch target 44 px.
One primary button per screen (green or red, largest). Sizes at 1280x720 reference, scaled with UIScale. No text under 14 px.
Motion: 0.12-0.25 s, Back/Quad out; press squashes to .95. Respect the game's Reduced motion setting.

## Units and art
1 Blender unit = 1 stud, Z up, forward = +Y, asset origin (0,0,0) = placement point on the ground.
Avatar 5.6 studs tall. Desk 3.33, chair seat 2.03.
Script: art/rebuild/src/build_<name>.py -> `tools/rebuild/blender.sh <script>` (2-slot lock; never run Blender any other way).
Use `dd.pbr(name)` + `dd.export_multi(...)`. Materials: art/rebuild/materials/materials.json. Each part <= 20k tris.
Budgets: small prop 1.5k, hero prop 8k, tree 10k, building 6k, whole map 200k.
Render a real preview with textures (Eevee, 1200 px, sun + sky) to renders/rebuild/<name>_look.png, LOOK at it with Read,
compare with .refs/8.png, and iterate at least three times. An ugly model that exports is a failed task.

## Code
Luau, matches the repo's module layout. Do not rename remotes, attributes, save keys, instance names used by gameplay, or change rules,
prices, odds, or ability numbers. Keep public functions of any module you replace. No Rojo rebuild of dist/. No downloads, no new assets
from the web. `luau-compile --null <file>` must pass for each file you touch.
Studio: coordinator owns it. UI agents may use it only while holding `.locks/studio` (mkdir to take, rmdir to free, hold < 5 min):
Edit mode only, preview under StarterGui in a ScreenGui named DDPreview_<agent>, delete it after. Never save, play, close or open a place.

## Process
Only edit files you own (in your brief). Never commit, push, upload or publish. No subagents.
Finish with docs/rebuild/reports/<agent>.md (under 60 lines): files, how it was checked, known weak spots, stated honestly.
