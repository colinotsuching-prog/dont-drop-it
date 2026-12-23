# Score workshop

[Watch the 60 fps master](ScoreReel.mp4) · [Compare Studio playback](../../docs/atelier/ScoreStudioV2.mp4) · [Game integration](../../docs/atelier/ScoreEffects.md)

Each project contains a Blender scene with animation and materials, a transparent 1280 × 720 PNG sequence at 60 fps, a silent MP4 preview and optimized FBX geometry sampled at frame 55. FBX provides the mesh snapshot. The Blender scene and exported Luau data carry the animation. The flipbooks folder includes 4×4 and 8×8 summaries, ten numbered 4×4 pages for all 150 frames and the frame mapping in layout.json. Every sheet uses straight alpha.

The [v80 release](https://github.com/colinotsuching-prog/dont-drop-it/releases/tag/studio-v80) holds five full-resolution PNG archives. Extract any archive at the repository root to restore its frame directory. Each scene, flipbook set and FBX is included in Git.

| Order in reel | Files | Frames | Flipbooks | Geometry |
| --- | --- | --- | --- | --- |
| 1 | [Black Hole](../black-hole/BlackHole.blend) | [150 PNGs](https://github.com/colinotsuching-prog/dont-drop-it/releases/download/studio-v80/BlackHole-Frames.zip) | [Sheets](../black-hole/flipbooks/) | [FBX](../black-hole/meshes/BlackHole.fbx) |
| 2 | [Solar Verdict](SolarVerdict/SolarVerdict.blend) | [150 PNGs](https://github.com/colinotsuching-prog/dont-drop-it/releases/download/studio-v80/SolarVerdict-Frames.zip) | [Sheets](SolarVerdict/flipbooks/) | [FBX](SolarVerdict/meshes/SolarVerdict.fbx) |
| 3 | [Glacier Choir](GlacierChoir/GlacierChoir.blend) | [150 PNGs](https://github.com/colinotsuching-prog/dont-drop-it/releases/download/studio-v80/GlacierChoir-Frames.zip) | [Sheets](GlacierChoir/flipbooks/) | [FBX](GlacierChoir/meshes/GlacierChoir.fbx) |
| 4 | [Riptide](Riptide/Riptide.blend) | [150 PNGs](https://github.com/colinotsuching-prog/dont-drop-it/releases/download/studio-v80/Riptide-Frames.zip) | [Sheets](Riptide/flipbooks/) | [FBX](Riptide/meshes/Riptide.fbx) |
| 5 | [Stormforge](Stormforge/Stormforge.blend) | [150 PNGs](https://github.com/colinotsuching-prog/dont-drop-it/releases/download/studio-v80/Stormforge-Frames.zip) | [Sheets](Stormforge/flipbooks/) | [FBX](Stormforge/meshes/Stormforge.fbx) |

## Rebuild with Blender 5.2

Run from the dont-drop project directory. The generation script writes corresponding Motion.lua modules under src/client. Use the standalone Python files on disk. The embedded text blocks provide editable copies for inspection.

```sh
BLENDER=/Applications/Blender.app/Contents/MacOS/Blender
for shot in BlackHole SolarVerdict GlacierChoir Riptide Stormforge
do
    "$BLENDER" --background --factory-startup --python-exit-code 1 -P art/black-hole/forge.py -- "$shot" render || exit 1
    folder="$PWD/art/score-v2/$shot"
    if [ "$shot" = BlackHole ]; then folder="$PWD/art/black-hole"; fi
    "$BLENDER" --background --factory-startup --python-exit-code 1 -P art/black-hole/pack.py -- "$folder" || exit 1
done
"$BLENDER" --background --factory-startup --python-exit-code 1 -P art/black-hole/pack.py -- "$PWD/art/score-v2" --reel
python3 tests/score_cinematics.py
```

Use `build` in place of `render` to regenerate the .blend, FBX and motion data only. Use `study 24 56 98 128` to render individual stills. [review.py](../black-hole/review.py) accepts a list of still paths after the Blender argument separator and assembles them in a timing sheet.

[forge.py](../black-hole/forge.py) builds the contact-space geometry, curves, animated materials, custom shape keys, procedural debris and compositor. [duo.py](../black-hole/duo.py) provides the serpent and hammer. [pack.py](../black-hole/pack.py) packs the RGBA textures and renders the master. [soundtrack.py](../black-hole/soundtrack.py) synthesizes the five preview mixes inside Blender.
