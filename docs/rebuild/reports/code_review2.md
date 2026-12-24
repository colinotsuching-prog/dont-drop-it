# Code review 2: effects, loading, lobby preload

Source review only. Nothing was run in Studio, so no fix below has been seen on screen.

## Fixed
1. **Loading screen could open on an unloaded lobby.** `src/client/LobbyPreload.lua` (`Preload.start`). The 20 s limit and the wait for
   the lobby model both started when the client started. If the server took longer than 20 s (first player in a new server), the art step
   was marked ready early, the lobby pass gave up, and the screen left as soon as the server was up. Both now count from `DDServerReady`,
   which the screen waits for anyway. An asset outage still opens the screen 20 s after server ready.
2. **Rings flash as a big square on the first frame (from a recording).** `src/client/VFXRuntime.lua` (`setRing`, `ring`, `halo`, `spikes`).
   The code already set positions and curves before parenting, so the likely cause is the engine drawing one frame with the pooled
   attachments' last positions. That is an inference. Every reused ring, halo and spike is now hair thin (.001) until one frame
   has been drawn with its new geometry. Cost: shapes appear one frame later.
3. **No balloon trail in the VFX Lab (from a recording).** `src/client/VFXLab.lua` (`stepBall`). The lab does call `trackBall`, but its
   preview arc is slow: about 11 studs/s for a medium hit and 13.5 for a maximum hit, against the trail's start speed of 12. The lab now passes the real
   shot speed. The ribbon is still shorter there because its length follows actual movement. Real rallies launch at 18 to 66 and Bootstrap
   passes that speed every frame, so the trail code is reached and enabled there; that it draws on screen was not seen.
4. **Elimination X behind the head.** `src/client/Effects.lua` (`FX:eliminate`). Raised from 1.4 to 4.7 studs above the root; tall hats may still touch it.

## Confirmed, not fixed
- **Lobby surface pictures are not preloaded.** The ContentProvider docs say PreloadAsync does nothing for SurfaceAppearance. Only meshes are
  sure to be in, and the progress bar counts the surfaces as done at once. Surfaces may still pop in after the screen opens.
  No small fix exists: fewer or smaller textures near the spawn would help. The comment in LobbyPreload now says this.

## Suspected, not proven
- Indoor fallback lobby has no `PartCount`, so preload may start before all its parts arrive. Only matters if the street kit is missing.
- If the lobby pass takes over 60 s, all waiting map previews load at once, as they did before this branch. Voting still works, with stills.

## Checked, no defect found
- Votes do not wait for previews: cards stay clickable, stills load separately, each preview waits at most 60 s per attempt.
- `warming` is cleared on success, error and removed model. LobbyPreload and MapPreviewCache start in either order safely.
- Charge ring is released on hit, cancel, death, round change and Time Stop. Pools return their counts. No new connection per effect.
- One-shot effects last 1.5 s at most; ball effects end with the flight. Star shapes start outside the balloon.
- New shapes, scraps and dash streaks respect Reduced motion. The loading screen follows only the system setting (known, review 1).
- Loading driver: same readiness signals and error handling as HEAD. DistrictLobby: hook names, pads, boards and training floor match their readers.

## Checks run
- `luau-compile --null`: exit 0 for all 12 files in scope.
- `python3 tests/loading_balloon.py`: exit 0. `python3 tests/trail_collection.py`: exit 0.
- Scratch tests with a fake engine (not in the repo): shape reuse and release, exit 0; preload timing in six cases, exit 0.

## Not covered
- Looks, frame rate, real streaming order, real asset outage, phones, multiplayer. Studio tests (`*.client.lua`, `*.server.lua`) were not run.
- District coordinates against the art, and kit model contents.
- The older ability and score effects were only checked where this branch touched them.
