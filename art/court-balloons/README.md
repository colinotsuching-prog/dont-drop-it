# Court Collection

[Editable Blender source](CourtCollection.blend) · [Render of the 21 styles](Collection.png) · [Per-style geometry counts](manifest.json)

The Blender file uses one collection per saved skin ID. The names match the individual [FBX files](fbx/) and the packed modules in [CourtBalloons](../../src/shared/CourtBalloons/). The shop uses the player-facing names from [CosmeticCatalog](../../src/shared/CosmeticCatalog.lua). Pastel, Molten and Golden Crown keep their previous save keys of `Bubblegum`, `Lava` and `Golden`.

Each mesh uses a common balloon center. The client imports the baked geometry at one stud per authored unit. The rolled collar and knot are part of the shell. The long string uses the existing game's shared Blender mesh. Epic and higher styles include a separate accent surface, so its animation leaves the balloon center and collision code untouched.

## Rebuild

Run from the game directory with Blender available on the command line. The generator rewrites the Blender source, FBX files, render, manifest and packed modules. Save manual Blender edits separately before rebuilding.

```sh
blender --background --factory-startup --python-exit-code 1 --python tools/balloon_collection.py
python3 tests/court_balloons.py
python3 tests/trail_collection.py
```

The runtime uses [CourtBalloonMeshes](../../src/client/CourtBalloonMeshes.lua) for the authored meshes, [NativeBalloon](../../src/client/NativeBalloon.lua) for devices without editable content, and [BalloonSignature](../../src/client/BalloonSignature.lua) for cosmetic accents. There are no external mesh IDs to configure. The native versions use simpler geometry and differ visually from the Blender render.

## Studio verification

Run [CourtBalloons.client.lua](../../tests/CourtBalloons.client.lua) as a temporary LocalScript in a local Studio Play session. Read the client workspace attribute `DDCourtBalloonsQA` for counts and failures. This checks all 21 skins, switching previews and flight poses, harmless split copies, per-part collision flags, and effect dispatch. To exercise the fallback in isolation, start a fresh test with the `DDNativeVisuals` attribute on ReplicatedStorage.DontDrop set to true. Restore the original setting and remove the test script before saving the game.
