# Match menu artwork

[Lineups.blend](Lineups.blend) contains all five sets of editable characters, scarlet balloons, studio lights and cameras. The backdrop comes from the game's [original gym](../reference/Gym.blend). In the Outliner, enable the desired Match portraits collection for viewport and render, hide the other four, and set the matching camera active.

## Play menu

Each mode keeps the full camera resolution. When changing the render dimensions, update the image crop in FindMatchView and the Mode5 crop in EliminationView.

| Loader key | Master and embedded size |
| --- | --- |
| [Mode1](Mode1.png) | 624 × 384 |
| [Mode2](Mode2.png) | 624 × 384 |
| [Mode3](Mode3.png) | 624 × 384 |
| [Mode4](Mode4.png) | 624 × 384 |
| [Mode5](Mode5.png) | 756 × 712 |

## Map vote

The map packer reads the original camera renders and applies a single Lanczos resize to the three larger arenas. The Classroom preview and balloon emblem keep their native pixels.

| Loader key | Master | Embedded size |
| --- | --- | --- |
| [MapLivingRoom](../reference/LivingRoom-card.png) | 1360 × 1136 | 1024 × 855 |
| [MapSupermarket](../reference/Supermarket.png) | 1600 × 900 | 1024 × 576 |
| [MapGym](../reference/Gym.png) | 1600 × 900 | 1024 × 576 |
| [MapClassroom](../arcade/Classroom-preview.png) | 928 × 580 | 928 × 580 |
| [MapEmblem](../garden/Emblem.png) | 256 × 256 | 256 × 256 |
| [MapOutlook](../garden/Chooser.png) (legacy background) | 1280 × 720 | 960 × 540 |

## Rebuild

Use Blender 5.2.1 from the project root. The first command regenerates the mode artwork and replaces Lineups.blend. Preserve hand edits under a separate filename. Run only the second command to package existing master PNGs for both screens.

```sh
/Applications/Blender.app/Contents/MacOS/Blender --background --factory-startup --python-exit-code 1 --python tools/match_cards.py
/Applications/Blender.app/Contents/MacOS/Blender --background --factory-startup --python-exit-code 1 --python tools/pack_match_cards.py --python tools/pack_map_renders.py
```

To render one camera, append `-- --only 3` to the first command. Add `--draft` after the separator for faster framing checks. Drafts are excluded from packaging.

The [shared packer](../../tools/pack_card_rgba.py) uses Blender's bundled OpenImageIO, NumPy and Zstandard modules. It reads back each generated payload, decompresses it and verifies every pixel. The [mode manifest](manifest.json) and [map manifest](../reference/cards.json) record the PNG and decoded RGBA hashes, dimensions, byte sizes and chunk counts.

Sync all generated children in `src/shared/VisualTextureData` with their parent ModuleScripts. Each parent decodes its Base64 chunks with Roblox EncodingService, decompresses the Zstandard frame, checks the output length and returns the width, height and RGBA buffer to VisualAssetLoader.
