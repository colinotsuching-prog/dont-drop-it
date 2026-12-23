# DON'T DROP IT! — Blender VFX library

`blender/Arcade-VFX-Library.blend` contains the original meshes, editable icon geometry, packed texture images, and the generator as a Blender text block. Rebuild with `tools/build_vfx_library.py`. Run `tools/present_vfx_library.py` to organize the source and render a contact sheet. Run `tools/validate_vfx_library.py` in Blender for FBX re-import, UV/triangle, PNG alpha, and unique flipbook-frame checks.

Six FBX meshes are exported in `meshes/`, with GLB alternatives. Each mesh has 580 triangles; SpiralAura has 868. Meshes are closed, thin, double-sided ribbons with authored UVs, continuous curved geometry and tapered ends. Animation is applied in Roblox with scale, rotation, translation and transparency envelopes. These are cosmetic geometry only.

Seven RGBA flipbooks are included: six 512×512 atlases with 16 frames each (SmokeFlipbook, ShockwaveFlipbook, AuraFlipbook, FireFlipbook, FrostBloomFlipbook, ImpactFlipbook), and a 1024×1024 VortexFlipbook with 64 frames. Set Grid4x4 for the 16-frame atlases and Grid8x8 for the vortex; use OneShot and FlipbookBlendFrames. Frames run from top left, left to right, then top to bottom, with transparent padding on every tile. The runtime reads each layout from VisualAssets.Flipbooks.

The vortex has evolving inward-curled wisps; frost branches grow and shimmer; impact rays extend and dissolve. The seven flipbooks contain 160 unique frames in total. Supporting PNGs are 128×128. `Wisp-Original.png` is the untouched generated smoke source; Blender derives the small runtime wisp from it.

## What is already integrated

The local place reconstructs the exact authored vertices/UVs and PNG pixels from `VFXMeshData` and `VisualTextureData`. Roblox converts temporary EditableMesh/EditableImage data into session content and releases editing memory. MeshParts and ParticleEmitters use this content. Native Beams and Trails use the uploaded image URI when configured; this Studio renderer displayed local opaque/object content as solid strips. Until upload, those paths use pooled, alpha-textured Blender ribbon MeshParts instead. This is a tested local rendering fallback, not a fabricated asset ID. Moving attachment pairs draw curved trails for attraction, gravity, charging and portals. Contact flashes follow the hand-facing balloon surface; pressure waves raycast to the actual floor and align with its normal. No external asset ID is needed for the tested local Studio build.

Trail rendering behavior is documented in the [Roblox Trail reference](https://create.roblox.com/docs/reference/engine/classes/Trail). Both opaque session content and direct EditableImage content were visually tested; neither textured native trails in this Studio build.

The runtime uses MeshPart.TextureContent; the restricted SurfaceAppearance.ColorMapContent setter is deliberately not used by game scripts. Empty configuration entries do not point to fabricated or inaccessible asset IDs.

## Manual import / publication still required

Studio rejected `asset:read` and `asset:write` on the permission probes. No cloud assets were uploaded. Your authorization is recorded, but Studio's MCP switches and upload-folder allowlist still control that operation. This is the remaining release boundary, not a missing local mesh or texture.

To publish assets manually:

1. Import each FBX through Studio's 3D Importer. Import geometry only, anchor it, enable DoubleSided, and turn CanCollide, CanTouch, CanQuery and CastShadow off. Runtime templates remain invisible until an effect is played.
2. Verify the imported maximum dimension against `asset-manifest.json` → meshes → max_studs; scale the whole model by expected/imported. Source convention is one authored unit per stud. FBX unit conversion can vary, so do not blindly accept importer size.
3. The horizontal source plane becomes Roblox XZ. EnergyTendril, CurvedStreak and ImpactPetal run along local X; the runtime rotates them to follow the launch direction. WindRibbon/PressureWave curl in XZ; SpiralAura rises along Y. Do not mirror the source.
4. Upload PNGs as images, preserving alpha. Assign Streak.png to ribbon meshes and Wind.png to PressureWave via MeshPart.TextureID, or use a Studio-authored transparent SurfaceAppearance. Mesh FBX exports carry a plain pearl material; texture binding is configured separately in the game.
5. Copy verified **mesh asset** IDs (not outer Model IDs) into `src/shared/VisualAssets.lua` → Meshes, and verified image IDs into Textures and Icons, as `rbxassetid://...`. Keys match file stems. The loader supports both uploaded content and the embedded authoring fallback.
6. Original sounds live in `art/audio/`; its upload manifest has 17 WAVs. Verified audio IDs go into `src/shared/Assets.lua` → Audio. Until uploaded, the game uses installed Roblox sounds with distinct pitch/layers; it does not pretend the original WAVs are published.
7. Publish a private test experience and test with the owning creator/group. Confirm asset moderation/access and live DataStore persistence there before public release. Local save tests use an isolated in-memory UpdateAsync store; they are not evidence of a live cloud write.

The asset manifest paths for textures and icons are relative to `art/`; mesh FBX/GLB paths are relative to `art/vfx/`. No cloud IDs exist in the manifest yet.

## Preview controls

Press **F8** or **VFX LAB** in the Studio lobby. Replay normal/medium/maximum hits, perfect saves, dash, sprint, jump preview, landing, vault, victory, all 15 abilities and all eight trails. Loop, quality and intensity controls update without restarting. Preview actors use the actual avatar and balloon; no combat/economy remotes are sent. Normal jumping remains disabled in gameplay.

## Smoke source provenance

Original generated grayscale smoke-wisp asset, generated for this project using the imagegen skill. Prompt: one airy curling white smoke/energy wisp, transparent background, grayscale, no lettering, scenery or other objects. Unedited source: `textures/Wisp-Original.png`. Blender derives `Wisp.png`; other effects, flipbooks and icons are authored by the included Python script.

Verified against the current [Roblox modeling specifications](https://create.roblox.com/docs/art/modeling/specifications) and [particle flipbook guidance](https://create.roblox.com/docs/effects/particle-emitters). Each mesh is closed and below the 20,000-triangle limit; every flipbook frame has transparent padding.
