# Asset provenance

## Environment and balloon meshes

All four active arenas, the retired Kitchen source, the courtyard lobby, furniture, props, and the balloon are original geometry authored for this project by the included Blender scripts. No unverified Toolbox models are used. GLBs, Blender scenes, collision reports, and embedded geometry sources are included. Colors are material colors rather than externally sourced textures.

The local build creates EditableMeshes and session-scoped DataModel mesh content. These are not published Roblox asset IDs. Saved opaque mesh references are cleared and rebuilt at runtime. To ship stable uploaded models, publish the supplied original GLBs and replace the local authoring fallback with verified asset references.

## Motion capture

Source: Carnegie Mellon University Motion Capture Database, https://mocap.cs.cmu.edu/ . The database permits use in commercial products and prohibits direct resale of the motion data. Dataset credit: Carnegie Mellon University Graphics Lab, with support from NSF EIA-0196217.

Actual ASF/AMC files from subjects 13, 16, and 124 were downloaded and retargeted onto an R15 skeleton in Blender. `art/animations/registry.json` records each source URL, source clip, slice, duration, gameplay action, and exported FBX. The original source data is retained in `art/mocap` for provenance. The game uses sampled joint quaternions from these sources as a local fallback.

Roblox animation IDs remain null because publication permissions were unavailable. Do not replace these with guessed IDs. Several action matches (especially dive, elimination, and victory) are adaptations of broader sports/gesture captures and still need dedicated animation polish. Foot placement and all avatar packages have not passed a full production animation review.

## Audio and visual textures

Current audio cues use built-in Roblox client sounds with spatialization and pitch/volume variation. The charge sparkle uses a built-in Roblox particle texture. These are fallbacks, not a custom published soundtrack or complete bespoke audio library. No external audio license is claimed.

## User avatar assets

Players retain clothing and accessories; the body is replaced with a standard R15 shape and normalized height. Asset ownership and availability remain governed by Roblox. A legacy avatar asset ID (`203785492`) emitted an asset-type warning during tests; it was supplied by Roblox appearance loading, not invented or installed as a game asset.

## November 18 visual and motion revision

The floating lobby was rebuilt in Blender as an original architectural plaza (127 meshes, 143,920 triangles), with limestone, concrete, timber and metal surfaces and no foliage. `DontDrop-FloatingIsland.blend` and `Lobby.glb` contain the source/export. Native avatar locomotion now remains active; bounded authored hit/charge/traversal overlays use small neutral-relative accents from the already credited CMU capture. No new published animation IDs were introduced.

## November 19 lobby simplification

The architectural lobby was replaced at the user’s request with a plain Blender-authored platform, low rim, title sign, PLAY circle and simple menu boards (20 meshes, 9,846 triangles). All canopy, arch, machine, bench, lamp and paving details were removed. Source and GLB paths remain the same.

## November 19 functional lobby room

The floating platform was replaced with a neutral rectangular lobby room: floor, plain boundary walls, title, PLAY circle and menu boards. Original Blender export has 21 meshes and 6,962 triangles. The historical Blender/preview filenames are retained for build compatibility; there is no Sky Club theme in the game UI or current model.

## November 29 courtyard revision

The user supplied visual references for an outdoor camp/plaza and requested Blender authoring first. The original courtyard was built and rendered in Blender before Studio import. `DontDrop-Courtyard.blend` and `Lobby.glb` contain 99 meshes / 36,830 triangles: timber paving, roofed stalls, framed boards, lanterns, benches, low-poly trees and faceted rocks. Runtime labels display actual connected players and map votes. No meshes or textures were extracted from the reference screenshots.

## November 30 map-selection revision

The center PLAY circle and physical map board were removed in Blender. The courtyard now has one centered leaderboard, 96 original meshes / 33,082 triangles, and nine lanterns. Map-preview cards use cloned original arena MeshParts inside native ViewportFrames; no screenshot or third-party thumbnail is used. The gold frames, cyan heading, bold Gotham Black lettering, and two-above/one-below card layout are styled after the user-provided menu reference.

## December 2 party-game overhaul

`tools/build_stylized_art.py` creates the rounded pastel classroom and pear-shaped hero balloon in Blender. Its desks/chairs, molded edges, original poster graphics, curved door, books and supplies are actual geometry. The earlier Poly Haven realism trial is retained under `art/third_party/PolyHaven` and in backups, but its furniture is replaced in the current stylized classroom. The camp courtyard and four other existing arenas remain original geometry.

The vault uses the exact Quaternius SafetyVault clip supplied through KinemIQ, CC0 1.0. The downloaded source, catalog entry, checksum, retargeted Blender scene and FBX are in `art/animations/Quaternius`; see `PROVENANCE.md` there. All 23 source frames are sampled for local playback. This does not imply a published Roblox animation ID. Native locomotion, original action poses and credited CMU secondary motion remain elsewhere.

Thirteen original synthesized WAV files are in `art/audio`, generated by `tools/build_audio.py` without external recordings or copied melodies. Runtime fallbacks use Roblox's installed sounds until verified audio uploads are added to `Assets.Audio`. See `art/audio/README.md` and `upload-manifest.json`.

UI uses Roblox-supported Fredoka One and Nunito font families. Three-dimensional board lettering uses the locally installed Arial Rounded Bold font; the font file itself is not redistributed. Balloon patterns are original surface geometry, with no external textures.

## December 3 photographed-room reconstructions

The two user-provided photographs guide original Blender geometry in `Classroom-Reference.blend` and `LivingRoom-Loft.blend`. The classroom contains 158 meshes / 210,536 triangles, and the loft 165 meshes / 138,448 triangles. No mesh, photograph texture, brand logo, or personal information was extracted from the references. Classroom lettering uses locally installed Arial Bold converted to geometry; the font file is not distributed. Kitchen remains only as an archived standalone source and as part of the reference loft backdrop; it is excluded from the active map catalog.

## December 4 classroom text removal

All classroom lettering and decorative writing marks were removed from the Blender source and game export at the user’s request. The current classroom contains 155 meshes / 196,688 triangles and no text geometry. No new external assets were added.

## December 4 school supplies

Pencil and binder replacements are original Blender geometry from `tools/classroom_props.py`. Their shape, material colors, metal rings and blank page layers use no downloaded models, textures, or lettering.


## December 4 produce market and school gym

`build_produce_market.py` and `build_school_gym.py` author original geometry from the user’s photographic references. No photo textures, people, school logos, brands or downloaded meshes are extracted. The market contains 144 meshes / 300,664 triangles; the gym 170 meshes / 56,870 triangles. Market price signs use locally installed Arial Bold converted to geometry, without distributing the font file. Gym court graphics and scoreboard are original and unbranded.
