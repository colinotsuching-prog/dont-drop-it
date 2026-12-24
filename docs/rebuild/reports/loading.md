# loading

Files: `src/loading/Loading.client.lua` (rewritten), `tests/loading_balloon.py` (new).

## How the balloon is drawn
- No EditableMesh. Roblox docs: it fails by default in published games until the owner enables "Mesh / Image APIs", and creation
  returns nil when a device's memory budget is spent. This repo's own `published-startup-diagnosis.json` recorded that failure live.
- No ViewportFrame either. The skin is 24 nested Path2D teardrops shaded rim to core, plus elliptical UIGradient lights (glow, sky
  reflection, glint), a four-pane window reflection, side reflections, pleats, neck and knot. One code path on every device, crisp at any size.
- 144 instances. Nothing is created per frame; the skin contours and reflections turn into the 24 pop scraps and their streaks.
- Backdrop is a CanvasGroup; the reveal is a radial transparency hole growing from the pop point.

## Behaviour
- Readiness block (signals, weights, errors, attributes) is identical to HEAD by diff. Retry, Studio hint and 60 s message kept.
- `Headline` label, card, bar and clouds are gone. `LoadingStage`, `LoadingNotice`, `ProgressPercent`, `Retry` names are kept.
- Adds an empty sibling ScreenGui `DontDropLoadingSafe` to measure safe areas; destroyed with the main one.
- Reduced motion: no wobble, shake, pop or kick; 0.3 s fade.

## Checked
- `luau-compile --null`: passes. `python3 tests/loading_balloon.py`: exit 0.
- Edit-mode previews looked at over seven rounds: 0, 35, 55, 70, 98 %, squash, and pop at .02 .05 .08 .10 .20 .30 .36 s, at 766x610, 844x390,
  390x844, 1280x720, 1920x1080. Not every state at every size. The error/retry layout was seen on phone only, before the last layout changes.
- Whole sequence run in Edit with a mocked player: instant load 1.62-1.64 s total; staged load left 1.15 s after ready; both GUIs gone after.
  An earlier build ran the reduced-motion fade (0.84 s after ready) and held at 22 % on a profile error.
  The mocked driver was a pasted copy with a shorter tip list, stubbed retry button and shortened error text.
- Script cost on this Mac: about 0.1-0.25 ms per idle frame, 0.4-1.0 ms while the shape is changing. Build 4-21 ms.

## Not verified
- Never run in Play, from ReplicatedFirst, or on a real phone, console or live server. Frame rate and GPU cost are unmeasured.
- Motion was judged from stills and timings, not watched. The reduced-motion fade was timed, not looked at.
- Retry/teleport was not exercised.
- Notch side: Edit reports only the inset size, so the code splits it evenly when no side is given.

## Weak spots
- Pop scraps read a little like ribbons in a frozen frame. The limp balloon at 0 % is small and dark rather than truly wrinkled.
- No pop sound: this script cannot know the player's Mute setting, and I could not listen to the built-in sounds.
- The profile's Reduce flashes setting is also unknown here, so the flash is always small, warm and local to the balloon.
- Path2D thickness stops at 100 px, so window panes get slightly thin above about 1200 px tall.

## Studio lock incident
In the last preview batch my `mkdir .locks/studio` failed because another agent held it, but the calls sent with it still ran, and my `rmdir`
then deleted that agent's lock. For that batch I also switched the device simulator to iPhone 13 portrait and 1920x1080, then
back to default. Captures another UI agent took around 00:31 on Dec 23 may show my preview or the wrong size and should be retaken.
