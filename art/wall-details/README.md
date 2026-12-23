# Wall details

This original Blender asset library adds shallow wall decoration to the four existing arenas. It is a supplemental layer: base map geometry and collision exports are unchanged. Classroom artwork contains no text.

## Editable source and exports

`Wall-Details.blend` keeps individual objects in four collections: `Classroom`, `LivingRoom`, `Supermarket`, and `Gym`. Only Classroom is visible initially; enable another collection to edit its details. Exported copies are joined by material to reduce the number of runtime meshes.

| Map | Editable objects | Exported meshes | Triangles | Export files |
|---|---:|---:|---:|---|
| Classroom | 169 | 11 | 14,888 | `ClassroomWalls.fbx`, `ClassroomWalls.glb` |
| Living Room | 135 | 9 | 13,284 | `LivingRoomWalls.fbx`, `LivingRoomWalls.glb` |
| Supermarket | 376 | 10 | 8,992 | `SupermarketWalls.fbx`, `SupermarketWalls.glb` |
| Gym | 694 | 9 | 11,160 | `GymWalls.fbx`, `GymWalls.glb` |
| Total | 1,374 | 39 | 48,324 | Four FBX and four GLB files |

`manifest.json` records the per-mesh triangle counts, material names, source object counts, and export filenames. The largest exported mesh has 9,504 triangles.

- Classroom: sage paneling, molding, cork display backing, wood picture frames, and wordless botanical, planet, and landscape illustrations.
- Living Room: wall paneling, oak slats, framed landscapes, wall sconces, and upper-loft molding.
- Supermarket: varied glazed wall tiles, timber trim, and framed citrus, apple, and botanical relief art.
- Gym: shallow staggered masonry, fabric acoustic panels, and school pennants.

## Regeneration

The repeatable source is `tools/build_wall_details.py`. From any working directory on the authoring Mac, run:

```sh
/Applications/Blender.app/Contents/MacOS/Blender --background --python tools/build_wall_details.py
```

This rewrites the Blender library, the eight exports, `manifest.json`, and the four generated `src/server/WallDetailData` modules and their chunks. Make repeatable changes in the Python builder; save hand-edited Blender variants separately before regenerating.

After regeneration, refresh the project source manifest and use the project's existing Studio source-sync workflow:

```sh
python3 tools/sync_manifest.py
```

Refreshing the manifest alone does not update an already-open Studio place.

## Scale and orientation

The authoring convention is **one Blender unit = one game stud**. The Blender file uses unit system `NONE`; its coordinates should not be interpreted as real-world metres. The builder accepts game coordinates `(x, y-up, z)` and writes Blender coordinates `(x, -z, y)`. Embedded runtime geometry converts back to `(x, y-up, z)` and retains its absolute position within each arena.

These are wall-only exports positioned for the existing rooms, not complete standalone maps. For orientation checks, the classroom teaching wall is at negative game Z, the supermarket produce-display wall is at negative game Z, the living-room slat feature is on positive game X, and the new gym pennants are on positive game Z.

## Current Roblox integration

`src/server/ArtService.lua` appends each arena's generated `WallDetailData` to its existing `MeshData` before constructing the cached MeshParts. Map previews and playable arenas share that decorated template. The generated files contain geometry, normals, material identifiers, and color values; the current build needs no asset upload.

The runtime parts are anchored, non-colliding, non-touchable, and excluded from queries. They carry the `WallDetail` attribute. ArtService uses Roblox's native plaster, wood, concrete, fabric, and metal finishes for the corresponding materials; the colored relief art and tiles use smooth surfaces. Existing plaster walls also receive the native Plaster finish. Blender's procedural grain remains editable in the source file and is not a baked image-texture package.

## Optional direct file import

FBX or GLB can be imported manually into Roblox Studio as an alternative asset workflow. No cloud upload or asset IDs are supplied by this library. Direct import is optional for the current embedded build.

Before replacing the embedded layer, manually verify imported scale against the one-unit/one-stud convention, axis orientation against the features above, placement against the existing wall surfaces, outward-facing geometry, colors, and material appearance. Importer unit conversions and procedural material support can differ from the embedded path. Keep the imported decoration anchored and non-colliding, and remove or disable the equivalent embedded layer to avoid duplicate surfaces.
