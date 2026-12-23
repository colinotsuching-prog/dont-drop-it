# Don't Drop It! · Score effects

[Studio recording](ScoreStudioV2.mp4) · [Blender reel with original sound](../../art/score-v2/ScoreReel.mp4) · [Studio ZIP](../../dist/DontDrop-Club.zip)

Open **Inventory → Score Effects** to preview or equip a score. The [five cards](ScoreCollectionV2.jpg) show separate purchases from balloon skins. Black Hole keeps the Eventide save key, so anyone who owned or equipped Eventide retains it.

| In-game view | Coins | Sequence | Editable scene |
| --- | ---: | --- | --- |
| [Riptide](ScoreRiptide.jpg) | Free | A sea serpent coils up through a crest of foam, snaps forward and dives. | [Blender](../../art/score-v2/Riptide/Riptide.blend) |
| [Stormforge](ScoreStormforge.jpg) | 250 | A hammer strikes twice, scattering lightning along violet and gold fractures. | [Blender](../../art/score-v2/Stormforge/Stormforge.blend) |
| [Black Hole](ScoreBlackHoleFront.jpg) | 650 | Fragments fall through violet ribbons. The core collapses into a flash and releases a second wave. | [Blender](../../art/black-hole/BlackHole.blend) |
| [Solar Verdict](ScoreSolar.jpg) | 650 | A falling spear opens two wings in a staggered fan. The feather tips lift away before the scorch marks fade. | [Blender](../../art/score-v2/SolarVerdict/SolarVerdict.blend) |
| [Glacier Choir](ScoreGlacier.jpg) | 800 | A prism seeds a cascade of faceted ice. Smaller splinters tumble above two spreading frost fronts. | [Blender](../../art/score-v2/GlacierChoir/GlacierChoir.blend) |

## Replaying the shots

Start a Studio playtest, stay in the lobby and press **F8**. Select one of the first five entries on the dedicated test court. **R** replays and **Loop** repeats. **V** cycles through Sideline, Orbit, Overhead and Low. Press **C** for a clean view or use **Hide UI** and tap the court to restore the controls. Press **F8** to exit.

Each shot lasts 2.5 seconds. The server selects the last eligible hitter’s effect and sends the spherecast contact to that court. An untouched serve can use the sole eligible opponent. Solo practice uses the player's selection. Ambiguous drops use Riptide. Timeouts, out-of-bounds resets and ordinary bounces skip the score. The private training court plays it after a successful hit. The [red turn cue](YourTurn.jpg) belongs to the receiver and applies equally to both split decoys.

The ground footprint starts at 52% of the shorter court dimension. Ceiling clearance limits the vertical display. If the rally continues, the radius drops to 80%, intensity falls and players retain their cameras. Round-ending shots use a short camera accent with camera feedback enabled. VR and reduced motion skip camera movement. Reduced motion uses quiet floor marks. Zero intensity skips the shot.

## What runs in Roblox

[ScoreEffects](../../src/client/ScoreEffects.lua) handles synchronized game sounds, camera restoration and cleanup. [ScoreChoreography](../../src/client/ScoreChoreography.lua) plays the Blender transforms and vertex offsets, sharing one dynamic mesh across the wings, wake and hammer currents. [BlackHolePlayback](../../src/client/BlackHolePlayback.lua) and [VortexSurface](../../src/client/VortexSurface.lua) reconstruct the vortex from its evaluated Blender centerlines. [ScoreRig](../../src/client/ScoreRig.lua) and [ScoreSequences](../../src/client/ScoreSequences.lua) add native particles, trails, beams, lights and existing hosted supporting textures. Clients without editable mesh access use a simplified version with previously hosted meshes and curves.

The Blender reel uses the [original stereo mixes](../../art/score-v2/audio/). The Studio recording uses the existing in-game sound bank. The Blender films include compositing, procedural shading and denser debris than the real-time version. The new flipbooks and WAVs are saved locally. No new audio or image uploads were made.

## Tests

[Studio results](ScoreV2Checks.json) cover 80 scoring drops across Gym steps and terraces, every timeline at 151 sample points in four modes, all five inventory previews and 40 views across high and low graphics settings. The Studio recording shows the final in-game meshes. No physical phone or published multiplayer session was tested. [Current place verification](Verified.json) covers all 1,891 scripts in the local copy of Team Create draft 80.

See [asset sources and rebuild steps](../../art/score-v2/README.md) for the editable files, PNG frames and sprite sheets.
