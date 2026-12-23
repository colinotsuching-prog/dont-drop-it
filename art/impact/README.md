# Impact effects

Open `Motion-Glass.blend` and scrub frames 1 through 16. The three Blender studies show gathering, contact at frame 6, and recovery. The vortex and pressure studies include editable shape keys. The brush stroke study uses a changing scale and roll.

`previews/ImpactAtlas.png` shows six moments from each of the five masks in order. The last row shows the two beam textures and a colorized composite. Runtime colors are applied in Roblox, so each source graphic uses white pixels with transparent alpha.

| Texture | Layout | Purpose |
| --- | --- | --- |
| BlazeBurst | 4 × 4 | Strike core, radial cuts and short fragments |
| InkPlume | 4 × 4 | Two rising, curling smoke lobes |
| IceBranches | 4 × 4 | Six-way frost growth and thaw |
| RiftBloom | 4 × 4 | Branching surface fissures |
| VortexCurl | 4 × 4 | Rotating three-arm field with a clear center |
| ArcFork | Horizontal | Branching current |
| FluxRibbon | Horizontal | Feathered brush strands |

The five 512 × 512 flipbooks play once, left to right and then top to bottom. Keep frame blending enabled. The 512 × 128 strips use the long dimension for the direction of motion.

## Runtime assets

`src/shared/ImpactMeshes.lua` contains split geometry, UVs, normals and texture names. The axis normal to the action plane points down local Roblox −Z. `PressureCrown1` and `VortexFold1` are gather shapes, the plain names are the main poses, and suffix 3 indicates the trailing phase. All FBX exports have closed geometry. Use them as visual effects with collision, touch and spatial query disabled.

`src/shared/ImpactTextures` contains compressed alpha modules. They reproduce all seven transparent PNGs without hard-coded cloud asset IDs. The game's visual loader constructs content on the client when editable content is available. For cloud-only use, upload the PNG and FBX files to the experience's owner, then configure approved IDs in the project's asset registry. If manually importing the FBX files, assign FluxRibbon as their texture. The baked PNGs and static FBX poses are independent of the animated Blender scene.

## Regeneration

Run from the project directory. The generator replaces the scene, exported FBXs, masks, previews, manifest and eight Luau source modules, so copy out any hand edits first.

```sh
/Applications/Blender.app/Contents/MacOS/Blender --background --factory-startup --python-exit-code 1 --python tools/build_impact.py
/Applications/Blender.app/Contents/MacOS/Blender --background --factory-startup --python-exit-code 1 --python tools/verify_impact.py
```

`validation.json` records FBX reimport, UV and manifold checks, source motion, the count of distinct cells in each flipbook, and pixel comparisons between the packed masks and the exported PNGs.
