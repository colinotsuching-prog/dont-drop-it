# Indoor club

Extract [the Studio archive](../dist/DontDrop-Club.zip), open the place and press Play. The saved edit view contains the static version of the building. Play mode loads the Blender meshes, live boards, cosmetic displays, and doors.

## Layout and rules

The rotunda is centered at (0, 0, 2000). Players face the match hall when they spawn. There are two independent stations for each pad mode. At either wall, face a station's board and stand in the circle under the desired team. Blue is on the left and Red is on the right. Each circle holds a whole team. Only players on the same deck can play each other. Each station has its own roster, counter and three-second countdown. Stepping away or switching teams releases the original seat.

**Play** opens [Find Match](atelier/SharpPlay.jpg). Each mode from 1v1 through 5v5 has a separate queue of human players in this server. Seats alternate between Blue and Red in join order. Selecting another size moves you to the end of its line. Choose the same card again or use × on the lobby queue bar to leave. Closing the menu keeps your place. The team circles stay independent of these queues.

Several matches can run at once in the same server. Each completed pad countdown or full menu group starts an independent vote and gets its own arena, balloon and timer. Other stations keep their seats and countdowns. Use the practice button or training room to play alone.

**Map vote** opens after matchmaking. Only the selected group sees the ballot. Both sides get the same three unique choices, sampled from the four active maps. Players can change their picks until all votes arrive or 12 seconds pass. Ties and empty ballots use a random choice among the top maps. The winning card appears for 1.5 seconds before loading. If a player leaves during the vote, remaining menu players recover their original tickets. A cancelled pad match releases its circles.

## Playing and spectating

Blue starts on the negative X half of its arena and Red on the positive X half. The server checks spawn positions against the loaded map. A shot targets the opposing side. A team wins when all opponents are out. At timeout the server compares survivors, then total hits. A remaining tie is a draw.

If you're eliminated while the match continues, choose **Spectate** and use **Next player** to switch views. Staying through the end keeps you eligible for a team win. Choosing **Back to Lobby** before the team match ends records one loss and removes you from the roster. You can queue again immediately. Once a match ends, including a 1v1, everyone can leave from the results screen.

## Art

The [Blender file](../art/club/Club.blend) includes five preview cameras and modular scenery. The [GLB](../art/club/Club.glb) contains the architecture. Preview stand-ins are excluded. Client-side exhibits reuse the game's balloon models and effect assets. Pads, signs, doors and collision proxies run independently of the 59 mesh batches. A native fallback shares the same anchors and colliders.

Run these from the project directory to regenerate the club from the generator. The first command replaces the generated Blender file, so save any hand edits separately. After hand edits, run only the export step for the static mesh batches. Keep gameplay anchors and colliders in sync in the generator.

```sh
/Applications/Blender.app/Contents/MacOS/Blender --background --factory-startup --python-exit-code 1 --python tools/club_lobby.py
/Applications/Blender.app/Contents/MacOS/Blender --background --factory-startup --python-exit-code 1 --python tools/export_arcade.py -- --club
python3 tools/sync_manifest.py
```

After syncing the project modules into Studio, rebuild the edit view with World.init() and save. Run `python3 tools/verify_arcade_build.py DontDrop-Club` to compare source, compile Luau, check assets, and validate the archived place.

## Verification

- [Six simulated Studio clients](atelier/Concurrent.json) ran a 2v2 and a 1v1 simultaneously. Two players left their matches and started a new duel while the 2v2 continued. Cleaning up the earlier matches left both players in the new duel with their rewards unchanged.
- [Menu queues in Studio](atelier/EightClient.json) passed up to 4v4. [Mock ballots and collision-checked spawns](atelier/TeamVote.json) covered up to 5v5. See [the menu and voting screens](atelier/README.md).
- Studio ran [the isolated pad tests](../tests/ClubPads.lua) with 653 passing assertions. The [multiplayer suite](../tests/ClubMultiplayer.server.lua) used two, then four, then six local Studio clients. It exercised cancellations, roster selection, targeting, scripted eliminations, team rewards, and the return to the lobby for all three sizes. The test runner was removed before saving.
- A solo Studio pass checked pad entry and departure, the leaderboard, glass doors, training entry and exit, separate practice with three bots, Pip, and the showroom prompts. A floor check sampled 164 points along the four main paths.
- Studio reported an asset type mismatch for 203785492, identified as Pop Close Sound. No direct reference was found in the saved place or project sources. See the [current Studio checks](atelier/README.md) for test conditions and limitations.

[Station](atelier/Press.jpg) · [Hall](atelier/StationHall.jpg) · [Active circle](atelier/SidesWest.jpg) · [Blender render](../art/club/TeamPads.png) · [Lab](atelier/AbilityLab.jpg) · [Collection](atelier/Mythics.jpg) · [Pip](visual-overhaul/Club-Showroom.jpg) · [Doors](visual-overhaul/Club-Training.jpg) · [Training](visual-overhaul/Club-Court.jpg) · [Leaderboards](visual-overhaul/Club-Boards.jpg)
