# Don't Drop It! · Motion and effects

Open `dist/DontDrop-Club.rbxlx` in Roblox Studio. Start Play in the lobby and press **F8** or click **VFX LAB**. Choose any of 50 previews and use Replay or Loop. Change quality or intensity to compare the same action. Close with F8. This stage only appears in Studio and uses a clone of the player's R15 character.

## What changed

The Blender rig has 20 keyed actions. Walk, run and sprint share stride timing. Turning and strafing use the character's velocity, and the upper body blends a tap, hit or power swing over that movement. The hand sweep follows the strike's Contact marker, retimed to the existing 0.13-second server contact delay. Impact sounds, particles and balloon compression require the accepted hit event. Existing vault poses, slide, avatar scaling and the walkable maps remain in place. Jump is available as a preview and does not enable free jumping.

The display balloon uses the project's Blender model. Directional lean, string motion, impact compression, rebound and the pop play on noncolliding visuals. The server keeps the original trajectory and hit validation. Balloon Split still produces two harmless copies. The practice court and multiplayer share the same effect modules.

## Equipment

Open Pip's shop and choose **Trails**. A locked effect's **View Balloon** button leads to the matching balloon. Owners receive the added effects with their existing unlocks.

| Balloon | Extra cosmetic |
| --- | --- |
| Bubblegum | Sakura Petals |
| Mint | Butterfly Aura |
| Galaxy | Cosmic Void |
| Lava | Crimson Energy |

The other eight trail identifiers remain available to existing accounts. Prices come from the server catalog. There is no separate trail currency or effect stat bonus.

## Source and delivery

| File or folder | Contents |
| --- | --- |
| `art/motion-pass/Court.blend` | R15 action rig and keyframes. The accompanying JSON lists timings and markers. |
| `art/impact/Motion-Glass.blend` | Impact, vortex and wind studies. The meshes folder contains seven FBXs. |
| `art/impact/textures` | Five 4×4 transparent flipbooks and two directional brush textures. |
| `art/trail-collection/TrailArt.blend` | The 12 cosmetic sprites, with PNGs and a manifest in the same directory. |
| `art/Balloon-Stylized.blend` and `art/vfx` | Existing balloon and six earlier mesh templates reused by the runtime. |
| `src/client/CourtMotionData.lua` | Compressed motion samples read by CourtMotion and MotionController. |
| `src/shared/ImpactMeshes.lua`, `ImpactTextures`, `CosmeticTextures` | Embedded mesh data, normals, UVs and compressed textures used in the place. |

The local Studio build uses these embedded resources. Studio has already loaded all 13 mesh templates. No manual FBX import is needed to reproduce the tested local build. To rebuild, run Blender in background mode with the Python scripts in tools. The generators target the same relative directories in the project.

The published game may restrict editable image and mesh creation. Clients then use simpler native visuals. For full fidelity in that situation, upload the textures and meshes under the experience owner and set the matching keys in `src/shared/VisualAssets.lua` to the approved IDs. Audio uses the existing sound library and Roblox fallbacks. The build does not publish assets, upload audio or deploy a place to Roblox.

## Verification

- The Studio lab suite exercised 50 previews, contact markers, every trail, all flipbooks, collision exclusion, reduced flashes, intensity, object limits and cleanup. The report records any frames advanced with Heartbeat when the viewport was inactive.
- The load test deliberately triggers eight simultaneous strong hits at each quality. The Dropped counter includes decorative work skipped at the caps. The final active emitter, mesh, light, ghost and job counts should all be zero. The pooled counts are reusable resources.
- The separate three-player Gym test activates Super Hit, Long Arms and Quick Dash in one server step and verifies cooldown rejection, exactly one event per player on each client and effect budgets.
- Practice court checks used the client charge and release path. Super Hit and Balloon Split advanced the real flight and hit counts. Existing balance, XP and wins were unchanged. The shop test followed all 11 locked trail links. A local owner purchase of Bubblegum unlocked Sakura, which equipped successfully.
- Persistence tests use the real profile service with in-memory storage. They do not touch live accounts. This release was tested on desktop Studio, including the Low preset and restricted-content fallback. Physical mobile hardware and published servers remain untested.
- Studio logged an asset-type mismatch for 203785492 on startup. It was absent from the game source and could not be traced to the new textures, models or animations. The visual loader reported no failed textures.
