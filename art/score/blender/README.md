# Score effect geometry

Open **ScoreGeometry.blend** in Blender. **Tidal star** is a two-second animation study at 30 fps. The two incoming stars collide at frame 13. The crest, vortex, impact crowns and shards separate through frame 25, then the ripples thin out as the fragments fall. The **Stroke studies** scene displays the nine individual silhouettes with keyed motion. The preview material uses surface angle and height to light the edges.

- [Individual forms](Studies.png) run from Helix, Scythe and Flare on the first row to Crown, Crystal and Comet on the second, then Star, Fang and Rock.
- [Frame sequence](frames/) contains the Blender animation on a transparent background, including the clear endpoint. [Peak](frames/Tide_24.png) and [falloff](frames/Tide_34.png) show how the strokes overlap.
- [ScoreGeometry.fbx](ScoreGeometry.fbx) carries the unlit shape library at the origin. Each component has its own name and centered pivot. The gameplay sequences choreograph these reusable forms in Luau. The Blender study is a visual assembly example.
- [Geometry and frame checks](ScoreGeometry.json) list natural dimensions along local X, Y and Z and the triangle count of each component.

From the game project directory, regenerate with Blender 5.2:

```sh
/Applications/Blender.app/Contents/MacOS/Blender --background --factory-startup --python-exit-code 1 --python tools/score_blender.py
```

Append `-- --preview` to regenerate the keyed scenes and PNGs while keeping the current FBX and Luau source unchanged. The script checks outward manifold faces, zero-area triangles, the FBX transforms, indices and axes, then checks alpha coverage in every rendered frame.

The generated `src/shared/ScoreGeometry.lua` uses centered Y-up vertices in `V`, one-based triangle indices in `F` and dimensions in `Size`. The four columns in each `Keys` entry are normalized phase, uniform scale, rotation about Y in radians and elevation in multiples of shape height.
