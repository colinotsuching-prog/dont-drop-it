# Reference maps — December 3, 2026

The two latest user photographs supersede the earlier pastel classroom geometry and earlier living-room layout. They are visual references for original Blender reconstruction, with space adapted for the standard 5.6-stud avatar and multiplayer balloon gameplay.

## Living Room

Source: `../art/LivingRoom-Loft.blend`; generator: `../tools/build_living_room.py`; export: `../art/LivingRoom.glb`.

The loft has pale oak planks, an orange leather sofa, gray sectional, ivory lounge chairs and bench, a coffee table, a dining alcove, a kitchen backdrop, a double-height ceiling, a 28-tread open staircase, cable railings and an L-shaped mezzanine. The footprint is 80 × 80 studs. The balcony floor is 16.1 studs high, stair rises stay below 0.6 studs, coffee-table height is 2.61 studs, and dining-table height is 3.4 studs. Original geometry is grouped into 165 meshes; no photo texture or downloaded model is used.

The separate Kitchen arena is removed from the configured pool, preview definitions, packaged mesh modules and collision catalog. Its source files remain archived. The integrated kitchen backdrop belongs to Living Room.

## Classroom

Source: `../art/Classroom-Reference.blend`; generator: `../tools/build_reference_classroom.py`; export: `../art/Classroom.glb`.

The classroom follows the photograph's paired light-wood desks, dark molded chairs, whiteboard and projection screen, suspended fluorescent ceiling, gray carpet, wall cabinets, student-art displays, right-side vertical blinds, colorful cubbies and bookcases. The December 4 revision removes all classroom lettering, alphabet letters, numbers, sign text and decorative writing marks; display boards and papers remain blank.

There are 18 student desks, 19 chairs, one teacher table and one reading bench. Desktops are 3.3285 studs high and chair seats are 2.0265 studs high. These 39 furniture items have explicit traversal collision proxies. Fixed wall cabinets and tall shelves remain solid boundaries. Vault eligibility still requires a clear approach, body sweep and supported landing; proximity prompts appear only for a valid nearby route.

## Runtime and rebuilding

The existing local authoring pipeline converts the Blender GLBs into embedded geometry and reconstructs MeshParts in Studio. This adds both maps to the playable local game and its actual 3D preview cards. It does not create or claim cloud asset IDs.

Run both reference generators in Blender after the older base/stylized generators, then run `python3 tools/prepare_local_build.py` and build the Rojo project. The build reads the active map list and excludes retired Kitchen geometry. The active pool is Classroom, Living Room, Supermarket and Gym, with three randomly offered choices each ballot.

`ClassroomQA.lua` checks every intended classroom vault item against actual collision geometry, facing away from the furniture. `LivingRoomQA.lua` checks the staircase, mezzanine, avatar scale, spawn support, chair/table vaults and dining-table slide. The final three-client run passed all 218 checks, including all 39 classroom vault items and the loft traversal/scale checks. See `reference-maps-multiplayer-qa.json`. Six actual-avatar walking segments climbed the stair, crossed both galleries and descended without jumping. All three chooser previews loaded; Classroom contains 158 rendered parts and Living Room 165, with readable names and no loading cover. See `reference-maps-visual-qa.json`.

## Saved delivery

Open `../dist/DontDrop-ReferenceMaps.rbxlx`. Studio saved this local file with the classroom visible in Edit mode. The saved XML matches all 709 source scripts, all 716 source/test Lua files compile, and no temporary live-test scripts or retired Kitchen mesh package are included. `reference-maps-build-qa.json` records its size and SHA-256. Realistic lighting and global shadows are enabled; rendering quality is restored to Automatic.

The first integration attempt exposed an obsolete ability test position above the new lower classroom ceiling: Portal correctly refused the ceiling intersection. The fixture was moved inside the room and the complete suite rerun successfully; collision protection was retained. The gallery railing was also shortened at its joining corner before final checks, preserving continuous walking access. These are local Studio results, not a published or 16-player performance certification.

## December 4 — classroom text removed

Removed 105 text/writing objects from the Blender scene and regenerated the GLB, embedded geometry and preview. The classroom now has 155 meshes / 196,688 triangles. `build_reference_classroom.py` also omits the text so full regeneration preserves this change; `remove_classroom_text.py` performs the targeted edit. All 160 collision proxies are byte-for-byte equivalent as JSON data, and only classroom mesh modules changed. The December 3 multiplayer evidence above remains historical; this art-only edit is checked by source comparison and visual inspection.

## December 4 — school supply detail

`classroom_props.py` authors 108 pencils with hexagonal lacquered barrels, wood tapers, graphite points, metal ferrules and erasers; 18 closed binders with separate covers, spines, layered blank pages, hinge seams and divider tabs; and an open three-ring binder on the teacher table. `improve_classroom_props.py` upgrades the existing Blender scene and renders close-up views. The full classroom generator calls the same authoring functions so future regeneration preserves the improved supplies. Props remain decorative geometry. All 160 collision proxies match the previous map exactly. Blender and Studio close-ups confirm the new details and corrected binder/tray spacing. The classroom and its live preview each contain 173 meshes / 260,496 triangles. All 797 saved script sources match the project; evidence is recorded in `classroom-props-qa.json`.

The latest school-supply build is `../dist/DontDrop-ClassroomProps.rbxlx`. `DontDrop-ReferenceMaps.rbxlx` also contains the updated runtime source, but the separate filename provides an editable Studio copy when an older window holds the original file.

## December 4 — produce market and school gym

The current Blender sources are `../art/Supermarket-Produce.blend` and `../art/Gym-School.blend`. Generators are `build_produce_market.py` and `build_school_gym.py`; the standard `Supermarket.glb` and `Gym.glb` exports replace the earlier maps without changing the active four-map pool.

The produce market has timber display crates, original fruit/vegetable geometry, hanging prices, stepped refrigerated cases, drinks shelves, clerestory windows and black ceiling tracks. Its 88 × 84 stud footprint contains nine 12 × 8 stud islands with 3.96-stud tops and clear intervening aisles. Explicit collision proxies keep decorative fruit from catching players; the islands are tagged for vaulting.

The school gym has a 112 × 100 stud footprint and 35-stud roof, maple court planks, navy paint, basketball markings, two suspended hoops with laced nets, two six-tier bleacher banks, blue wall pads, frosted high windows, a neutral scoreboard, white roof trusses and folded divider nets. Half-height aisle steps and tier floors support the no-normal-jump controls. Twelve high-bay fixtures and two clerestory light sources cast shadows in Studio. The scoreboard is decorative gym geometry, not live match state.

Classroom cards use the actual 173-part classroom with a lower interior camera angle. Bootstrap clears saved viewport templates along with arena art because their generated mesh content is session-scoped. A failed preload no longer marks a card complete and permanently leaves its loading cover visible; it retries with backoff.

The combined local delivery is `../dist/DontDrop-SchoolMaps-Final.rbxlx`. Current runtime evidence is recorded in `MOVEMENT_MARKET_UPDATE.md`; older counts and builds above are historical.
