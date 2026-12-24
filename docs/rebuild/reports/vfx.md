# Effects pass

**None of this has been seen running.** Studio was in use, so looks, colours in sunlight, sizes and frame rate are untested.
Files: src/client/{Effects,VFXRuntime,VFXCompositions,BalloonTrailController,StyleEffects,VFXLab}.lua, src/shared/VFXConfig.lua.

## Who fires what (before)
| Moment | Source | Old state |
|---|---|---|
| Charge start/hold/full | Bootstrap render loop -> FX:charge (local player only) | pale orbit lines, no clear "full" |
| Hit | server "Effect" Kind=Hit -> FX:hit, plus StyleFX -> StyleEffects | same white/additive burst at three sizes |
| Dash | Kind=Dash -> FX:dash | white, 3 ghost bodies (about 45 parts) |
| Vault, landing, sprint | FX:updateMovement, client side | thin ribbon, pale smoke |
| Landing marker, near-floor danger | Bootstrap only (not my file) | flat ring turning pink; plain, unchanged |
| Pop/drop | Kind=BalloonLanding -> FX:pop | whole balloon clone shrinking, white smoke |
| Drop cinematic | Scores.transition / Scores.play | the five score effects; unchanged |
| Elimination | Kind=Elimination -> FX.play | four pink wisps |
| Round or match win | Kind=Victory, once a winner is set -> FX.play | plain confetti |
| Ability start/end | unknown Kinds -> VFXCompositions.activate | additive bursts |
| Coin gain | CoinCounter (menu sprites, not world effects) | not my file, unchanged |

BalloonTrailController was required by nothing: the balloon had no everyday trail at all.
## What changed
New pooled shapes in VFXRuntime: `ring`, `halo`, `spikes`, `scraps`. Solid brand colour with a dark rim, no texture, normal blending.
They fade by thinning. Limits per quality are in VFXConfig.Quality (Shapes, Scraps); dashes give way first so hits still draw.
- **Hit:** weak = small sky ring; medium = sun ring + 5 short spikes; strong = red ring over twice as wide + 8-spike star, direction streaks, floor dust; overcharge = larger, grape. The star has a hollow centre on the balloon.
- **Perfect:** five long gold points held for a beat, gold ring, teal floor ring. No other hit has that star.
- **Charge:** one ring closes on the hand in the colour of the coming hit (sky, sun, red, grape), ticks at each step, pops when full.
- **Trail:** new, wired through FX:trackBall. One short ribbon in the balloon's colour, wider with speed. High-tier skin wake accents stay off, as before.
- **Dash:** start ring, five streaks that follow the real body, dust at both ends. Ghost bodies now only on QuickDash.
- **Pop:** 7 latex scraps in the skin colour plus the white string, one shock ring, short burst. Matches the loading screen.
- **Elimination:** red X above the player, red floor ring, dust, scraps. **Win:** gold crown of spikes, floor ring, two brand-colour confetti volleys.
- Also: bounce, landing, vault, a ring at the start of armed abilities and Overcharge; style-hit rings use the shared ring in the style's colour.
- Reduced motion: no scraps, streaks or trail widening, rings do not grow. Reduced flashes: hit and pop stars are skipped.
- VFX Lab: brand colours, panel outline, shape and scrap counts. Mythic cinematics untouched.

## How to trigger (Play, client side, from the lobby)
Sync the seven files first; dist was not rebuilt. F8 opens the lab, or run in the client:
```lua
local lab=game.Players.LocalPlayer.PlayerScripts.DontDropClient.DontDropVFXLabQA
lab:Invoke("Open"); lab:Invoke("Quality","High") -- "Low", "Medium"
lab:Invoke("Play","Maximum hit"); lab:Invoke("Loop",true); lab:Invoke("Close")
```
Names: `Normal hit`, `Medium hit`, `Maximum hit`, `Perfect save`, `Charge`, `Overcharge`, `Dash`, `QuickDash`, `Balloon pop`,
`Defeat` (elimination), `Victory`, `Enhanced bounce`, `Vault`, `Landing`, `SuperHit`. Trail: any hit. A plain wall bounce has no entry; play a rally.
## Checks
- luau-compile --null: exit 0 for all seven files.
- tests/*.py: 14 exit 0. keybinds, portal_range, progression, score_cinematics exit 1, as in my run before editing. Only trail_collection reads a touched file: exit 0.
- Headless run of the real modules with a fake engine (scratch script, not in the repo): exit 0, with and without custom art. It covered 17 effects at 4 settings: everything released, no new beams after 60 more hits.
  Peaks on High: win 36 particles and 11 parts, pop 5 and 11, perfect hit 12 and 7. It caught and fixed a crash in the trail. It cannot judge looks or speed.
  Not run: the Studio tests (VisualEffects, NativeVisuals, OverhaulMultiplayer).

## Weak spots
- The real balloon is hidden by Bootstrap when the next snapshot arrives, so it may show inside the pop for a few frames.
- Look first at: strong-hit ring size on a phone, floor rings sinking into slopes, trail width when the ball flies away from the camera, and doubled rings on styles that add their own.
- One-shot effects finish on their own (1.5 s at most) instead of being cut at round change, because Bootstrap resets on every non-playing state and would erase the pop and the win. Charge and trail do stop at once.
- Other players' charging still has no effect; only the local player's charge is sent to FX.
- Score cinematics still use their own bloom. Older ability effects are still partly additive and may look pale in the sun.
- Landing marker: suggest red FF3B4E at .15 transparency when in danger, ink otherwise, in Bootstrap's `danger` block.
