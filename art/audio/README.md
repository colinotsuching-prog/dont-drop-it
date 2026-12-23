# Original sound pack

These 13 mono, 24 kHz WAV files were synthesized specifically for DON'T DROP IT!
using `tools/build_audio.py`. They contain no downloaded recordings, third-party
samples, or copied melodies. The deterministic generator is included for editing.

`HitSoft`, `HitMedium`, and `HitStrong` use short rubbery pitch envelopes;
`Bounce`, `Click`, `Charge`, `Danger`, and `Countdown` use quiet tonal cues.
`Footstep` and `Landing` use filtered synthetic noise. `Victory` and `Elimination`
are short original phrases; `Music` is a sparse 16-second original lobby loop.

Upload the WAVs through Roblox's Audio asset importer with the experience owner's
account and grant the experience permission to use them. After confirming each ID,
set `src/shared/Assets.lua` → `Audio` keys listed in `upload-manifest.json` to their
`rbxassetid://...` values. No cloud IDs have been fabricated or prefilled.

Until upload, AudioController uses verified installed Roblox `rbxasset://sounds/`
assets for feedback and a sparse original note sequence using the built-in UI tone.
These fallbacks play immediately. Roblox's existing character footsteps are routed
through the SFX group rather than duplicated. Separate MusicVolume/SoundVolume
settings control the two SoundGroups; Muted silences both.
