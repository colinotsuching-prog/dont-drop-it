# Don't Drop It • Garden build

Open `DontDrop-Garden.rbxlx` locally in Roblox Studio and press **Play**. The editor opens on a lightweight version of the plaza. During Play, the game builds the detailed meshes from Blender data stored in the place. Map previews warm in the background while you explore.

- Walk up to Pip in the striped booth and use the prompt to open the balloon shop.
- Walk through the blue PLAY door for three random maps from the four-map rotation. The numbered cards are Roblox GUI controls. The green buttons vote and join the queue. Back to Lobby closes the chooser.
- Enter the red court to try abilities. The practice balloon resets after a drop. Practice equips and scoring are separate from the player's profile.
- The three boards show streaks, wins and playtime. A local Studio session can show local players even without access to published rankings.

## Art files

The editable masters are in `art/garden` and `art/reference`. Each includes a GLB and a rendered PNG. The Living Room overview uses a cutaway view. Its separate card camera looks into the **enclosed** game room. The refreshed Classroom master and its render are in `art/arcade`. The Classroom and Living Room use a uniform 1.10 scale in Studio at match creation. The authoring meshes and collision layouts remain at 1.00 so the scale is applied only once. The screenshots in `docs/visual-overhaul` show Roblox Studio Play, including a fallback example.

One Blender unit represents one Roblox stud before match scaling. Blender coordinates (x, y, z) become Roblox (x, z, -y). The GLBs retain UVs, normals and material assignments. In-game meshes use the material palette, split normals and per-surface finishes. Invisible floor, stair, wall and furniture colliders handle gameplay independently. Mesh surfaces never handle character or balloon collision. The exported GLBs are optional interchange files. The local place already includes the data it uses.

### Editing and rebuilding

Use Blender 5.2.1 or a compatible version. Edit the .blend files directly for visual changes. If rebuilding procedurally, run the relevant authoring script with Blender in background mode and factory startup. These scripts regenerate their master files, so preserve any hand edits first.

| Authoring script under tools | Output |
| --- | --- |
| arcade_rooms.py with `-- --only Classroom --preview --require-trim` | Classroom, coordinated material swatches and preview |
| garden_lobby.py | Garden, chooser background, emblem and GardenLayout |
| final_loft.py | Living Room, camera views and collision layout |
| final_market.py | Supermarket and collision layout |
| final_gym.py | Gym and collision layout |

For project updates, run `tools/export_arcade.py` in Blender once with `-- --garden` and once with `-- --reference`, followed by `tools/pack_map_renders.py` in Blender and `python3 tools/room_collisions.py` in the project. Reposition the matching collision layouts whenever the walkable geometry changes. Sync the generated modules to the local place, save it and run `python3 tools/sync_manifest.py` and `python3 tools/verify_arcade_build.py` from the full project. The Blender kit contains the art, build scripts and layout data. The Studio place contains the game.

## Studio verification • December 14, 2026

| Map | Safe spawns | Collision proxies | Vault targets reached | Successful approaches |
| --- | ---: | ---: | ---: | ---: |
| Living Room | 23 | 98 | 30 of 32 | 158 |
| Supermarket | 39 | 26 | 12 of 12 | 87 |
| Gym | 27 | 147 | 45 of 51 | 104 |
| Classroom | 26 | 160 | 67 of 67 | 415 |
| Garden lobby | — | — | 7 of 9 | 53 |

The Classroom now measures 80.3 by 93.5 studs and the Living Room measures 79.2 by 77 studs. The Studio tests compared every art part and collision proxy against its source at the expected scale. Both the detailed and fallback versions passed the room checks. The avatar walked all 28 steps to the loft. The classroom palette was checked against the previous Blender master. All 2,592 objects retained the same names, types, transforms and mesh coordinates before the gameplay scale was applied.

The new classroom uses an off-white and sage palette, matte navy seating, maple desktops, gray metal legs and light ceramic tile. Morning sunlight faces the windows. The lobby and other maps restore the original daylight. The aim instruction was removed. The opaque local turn indicator is 132 by 30 UI pixels on desktop and about 112 by 26 on a compact display. In the iPhone 17 Pro simulation, the match notice and the turn badge had separate bounds and the contextual vault control cleared the distance readout by 12 UI pixels.

The new captures are `Studio-Classroom-Warm.jpg` for the detailed room, `Studio-Sage-Phone.jpg` for the mobile fallback and `Sage-MapPicker.jpg` for the updated preview. Earlier captures illustrate the rest of the game.

The vault probe sampled eight directions per tagged piece, starting 2.6 studs outside the edge with the character facing away. It counted a route only if the planned vault included that exact collider. The ten pieces without a direct route were two dining chair backs by the wall, six front bleacher benches behind the guardrail and two hedge bases behind the front fence. The chair seats and gym guardrail have usable vaults. This test does not establish that every approach is open.

- All four gameplay environments passed floor, wall bounce, enclosure, spawn, representative vault and nonphysical art checks. The loft landing and eight gym aisles passed. Each map ran a local match with bots.
- Studio's iPhone 17 Pro landscape simulation passed 40 preview checks, with zero visible incomplete frames. The game is landscape-only. Desktop and simplified previews were also checked.
- Tested Pip's shop prompt, boards, PLAY doorway, voting, back navigation and round transitions. Tested a temporary training equip, activation, cooldown, hit and balloon reset. The tested profile's progression and saved equip stayed unchanged during practice.
- The saved place matched all 1,658 source scripts. The checker also validates GLB geometry attributes and the checksums of the Blender masters and six source renders.

## Deployment limits

This is a local Studio build. The detailed runtime visuals depend on Roblox allowing the Mesh and Image APIs and sufficient client memory. When unavailable the game uses simpler models and live 3D preview cards with the same gameplay colliders. No external mesh upload is required for local Play. Test with multiple real accounts in a private published experience before relying on cloud saves, global rankings, or published-server rendering. Those checks and physical-device performance measurements were outside the local tests.
