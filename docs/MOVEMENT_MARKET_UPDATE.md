# December 4 movement, map and preview update

The active requests are sustained bot movement, camera-pitch-directed balloon hits, safe vaults from every approach direction, a Blender-authored replacement Supermarket based on the supplied produce-market photograph, a school gym based on the latest photograph, and a working classroom preview.

## Movement

Bot destinations previously started their ground ray above the interior ceiling. The ray hit the ceiling, rejected it as a floor, and left bots without walking goals. Navigation now checks only walkable floor geometry near the bot’s current elevation, and checks full-body clearance separately. Idle bots choose separated clear spawn locations, keep roaming after arriving, and reroute if blocked. Receiver bots continue predicting and chasing the balloon and use validated contextual vaults. Physics remains server-owned.

Shot direction now follows the center camera ray directly. The earlier wall/ceiling projection could distort shot pitch relative to the balloon. Upward pitch is preserved through vertical, with the existing small lift retained for level/downward aim. Server range, charge timing, occlusion, history and flight validation remain in force.

Vault routing joins paired desktops separated by narrow gaps, accepts wider furniture spans, and scales traversal duration to distance. Body-sweep, headroom, supported landing, proximity and server revalidation remain required. The existing no-normal-jump behavior remains.

## Validation so far

- Three-client movement regression: 250 passing checks, including 28 added directional approach cases and four actual server shot pitches. Evidence: `movement-regression-qa.json`.
- Classroom bot test: 37 checks pass. Each bot kept moving for seven seconds and covered 119–135 studs while choosing multiple destinations. A bot landed a normal charged hit. Evidence: `movement-classroom-bots-qa.json`.
- Actual client controller aimed 80 degrees upward and hit successfully. Server launch velocity was approximately (0, 24.89, -4.39), matching that pitch. Evidence: `movement-camera-aim-qa.json`.
- One earlier test startup connected only two of three clients; it was not counted as a passing run.

## Market authoring

`tools/build_produce_market.py` builds original timber produce islands, fruit/vegetable geometry, stepped wall displays, glass-door drink refrigeration, shelves, black overhead lighting tracks, high windows and hanging price signs. It adapts the reference layout to the 5.6-stud avatar, with open aisles and low vaultable display islands. No photo texture, person or brand is extracted from the reference.

The market is exported as 144 meshes / 300,664 triangles, with 24 explicit gameplay colliders. Maximum mesh size is 18,216 triangles. Blender render inspection confirmed the corrected readable price signs.

## School gym and classroom preview

`tools/build_school_gym.py` creates original maple court planks and lines, navy bleachers, blue wall pads, white exposed roof trusses, two suspended basketball hoops, laced nets, overhead divider mesh, high-bay lights and a neutral scoreboard. The 112 × 100 stud gym exports as 170 meshes / 56,870 triangles and 164 collision proxies. Realistic lighting and shadows align with the Blender fixtures.

Both server arena-art and replicated viewport caches are cleared at session startup. Classroom camera framing is lower and directed at the desks/front board. Client preload failures retry with backoff instead of leaving a permanently covered card.

## Combined build verification

- Three-client Studio regression: **333 checks passed**, including every produce island from eight approach directions, all four arena builds, at least sixteen clear spawns per map, voting, progression guards, camera shot pitch, and classroom/loft traversal. Evidence: `school-maps-regression-qa.json`.

- Market bot integration: **37 checks passed**. Each bot traveled 116–148 studs during the seven-second sustained roam window, selected multiple destinations, and a bot landed a normal validated hit. Evidence: `school-maps-market-bots-qa.json`.
- Gym bot integration: **37 checks passed**. Each bot traveled 164–167 studs in the same window, with normal hits, standard avatar bodies and no practice rewards. Evidence: `school-maps-gym-bots-qa.json`.
- Cold-start preview check seeded an intentionally stale saved classroom template. Bootstrap removed it; the live client displayed Classroom (173 parts), Supermarket (144) and Gym (170) with successfully loaded content, readable names and no loading covers. Screenshot inspection confirmed the classroom interior in its card. Evidence: `school-maps-preview-qa.json`.
- Studio reports Realistic lighting and enabled global shadows. The combined build is local and has not been cloud-published.

Final visual review corrected outward-facing gym surface normals. The final gym retains exactly the tested 164 collision proxies and unchanged gameplay scripts; only rendered mesh data changed. The rebuilt source and test suite compile cleanly (1,069 Lua files).

The final local file was saved through Studio with Gym visible in Edit mode. Its 1,062 script sources exactly match the project, no temporary inspection scripts are included, and all 1,069 source/test Lua files compile. Gym has 34 clear spawn positions and 14 shadow-casting fixture lights. `school-maps-build-qa.json` records the final size and SHA-256. Rendering quality is restored to Automatic.
