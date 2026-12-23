# Don't Drop It! · Club playtest

Extract the [Studio ZIP](../../dist/DontDrop-Club.zip), open DontDrop-Club.rbxlx in Roblox Studio and press Play. See the [winter arena](Arena.md) for the current lobby and tests. The older screenshots below document earlier iterations.

[Studio build verification](Verified.json) · [Multiplayer results](Multiplayer.json) · [Club layout and model export](../CLUB.md)

[December 15 asset transfer and tests](HostedArt.md)

## Find a match

![Play menu in Studio](SharpPlay.jpg)

Open **Play** and choose a team size. Each mode has its own queue in the current server. Your card shows the number of players waiting. Close the menu to keep searching in the lobby, or select the active card again to cancel. The queue bar also has a cancel button. Each full group can start while other matches are underway. Practice has its own button so bots stay out of team matches.

After a menu match forms or a station countdown finishes, everyone in the group can vote on three arena previews. Votes can change until all are in or time runs out. The winning card highlights before the match starts. Each preview uses a hosted Blender render with a local fallback.

[Searching](FindQueue.jpg) · [Lobby queue](FindStatus.jpg) · [Voting](SharpVote.jpg) · [Selected map](MapWinner.jpg) · [Phone menu](SharpPlayPhone.jpg) · [Phone vote](SharpVotePhone.jpg) · [Phone queue](SearchPhone.jpg) · [Portrait menu](FindPortrait.jpg) · [Portrait vote](MapVotePortrait.jpg) · [Mode art and sources](../../art/matchmaking/README.md)

## Match hall

![The match hall in Studio](StationHall.jpg)

Choose a station and face the scoreboard. The left circle joins Blue and the right circle joins Red. A 3v3 match has three teammates in each circle. Both teams must fill on the same pad to start its three-second countdown. Stepping off before it ends cancels the start. Stations run independently. To play solo, open Play and choose practice or head to the practice room.

[Blue on the west wall](SidesWest.jpg) · [Red on the east wall](SidesEast.jpg) · [Native fallback](SidesNative.jpg) · [Blender render](../../art/club/TeamPads.png) · [Concourse](Concourse.jpg)

## Image quality

The [Play menu](SharpPlay.jpg) uses the full five Blender renders. The [voting cards](SharpVote.jpg) load their stills and 3D scenes in the lobby before voting. The [ability illustrations](SharpIcons.jpg) and results trophy use 256 × 256 source images. The [match HUD](SharpHUDPhone.jpg) fits the timer and team text to the screen, hiding the room name when space is tight.

When only editable meshes are unavailable, the client can still use the full artwork. The iPhone 13 simulator pass used that configuration for the [Play menu](SharpPlayPhone.jpg), [ballot](SharpVotePhone.jpg) and [portrait icons](SharpIconsPortrait.jpg). When Roblox also blocks editable images, the client draws [simpler icons](IconsNative.jpg) and uses 3D previews. Those images have less detail. The [art notes](../../art/matchmaking/README.md) list source dimensions and rebuild commands.

## After elimination

While play continues, **Spectate** follows a remaining player and **Next player** cycles through the others. Choose **Back to Lobby** on the elimination screen or while spectating to leave and queue again. An early exit from a team match counts as one loss. Stay until the end to share a team win. If the elimination ends the match, **Back to Lobby** appears on the results screen.

[Desktop loss screen](Eliminated.jpg) · [Spectator view](Spectating.jpg) · [Phone loss screen](EliminatedPhone.jpg) · [Phone spectator controls](SpectatingPhone.jpg) · [Desktop results](BackFromResults.jpg) · [Phone results](ResultsPhone.jpg)

## Swing recovery

Tap, normal and power swings share the hand contact at 0.13 seconds. Each uses its own follow-through length. The running cycle continues underneath the arm action. The server still validates the hit, and the acknowledgement leaves the local animation clock alone.

## Ability Lab

![The ability rolling station](Press.jpg)

Approach the machine beside the showroom and use the prompt. The Abilities menu opens the same screen. Select a skill for details, odds and a practice trial. Practice changes stay in the practice room. A normal roll uses a free normal spin first, then 100 earned coins. The [four ability slots](Collection.md#codes-and-abilities) are free. Rolls can repeat and the odds stay fixed as your collection grows. The owner has unlimited coins and every ability.

[Lab](AbilityLoadout.jpg) · [Portrait](AbilityTall.jpg) · [Landscape](AbilityLabMobile.jpg) · [Preview](PracticePreview.jpg) · [Practice court](PracticeCourt.jpg) · [Portrait picker](PortraitCourt.jpg)

## Balloons and currency

![The new collection in the shop](BalloonShop.jpg)

Visit [Pip](Pip.jpg) to filter the 21 balloons by rarity. Select a balloon to preview, buy or equip it. Previously earned designs remain accessible. Select [Score Effects](ScoreEffects.md) to preview and equip your scoring animation. Cosmetic meshes, animated details and hit accents use the same gameplay collider and server simulation. The counter shows the current balance and responds to earned and spent coins.

[Collection render](../../art/court-balloons/Collection.png) · [Mythics](Mythics.jpg) · [Living Storm equipped](StormEquipped.jpg) · [Phone balance](PhoneBalance.jpg) · [Portrait shop](PhoneStore.jpg) · [Landscape shop](MobileShop.jpg)

## Editable art

| Asset | Blender source | Generator |
| --- | --- | --- |
| Club and pads | [Club.blend](../../art/club/Club.blend) | [club_lobby.py](../../tools/club_lobby.py) |
| Ability machine | [AbilityPress.blend](../../art/station/AbilityPress.blend) | [ability_press.py](../../tools/ability_press.py) |
| 21 balloons | [CourtCollection.blend](../../art/court-balloons/CourtCollection.blend) | [balloon_collection.py](../../tools/balloon_collection.py) |
| Embossed coin | [BalloonCoin.blend](../../art/balloon-coin/BalloonCoin.blend) | [mint_balloon_coin.py](../../tools/mint_balloon_coin.py) |

The place includes the Blender mesh data and the coin artwork. When Roblox cannot create editable assets, the game can use the native [station](LightPress.jpg), [lab](LightLab.jpg) and [shop](LightShop.jpg) rendering paths. The full Blender balloon collection uses 57,740 triangles across 21 models. The shop loads previews near the visible rows.

## What was tested

- [Swing test](SwingRecovery.json) recorded 11 moving arm frames after a server-confirmed hit while the avatar ran. The [clip checks](../../tests/CourtMotion.client.lua) covered 126 post-contact samples at 30, 60 and 120 Hz, plus nine contact timing checks. The [live rig probe](../../tests/SwingRecovery.client.lua) runs as a temporary Studio LocalScript.
- [Concurrent matches](Concurrent.json) passed with six simulated Studio clients. A 2v2 and a 1v1 voted separately and served on different maps. The [server test](../../tests/ConcurrentMatches.server.lua) checked spectator state, early exit, a new duel during the 2v2, rejection of stale controls and cleanup without moving or rewarding players in the new match.
- [Queue logic](../../tests/MatchQueue.lua) passed 219 checks for all five sizes, including FIFO order, full groups, invalid requests, switching and leaving.
- [Combined six-client test](QueueAndPads.json) covered 1v1, 2v2 and 3v3 entry, voting, spawning, rewards and return through both the Play menu and the physical pads.
- [Six-client menu tests](MenuQueue.json) covered 1v1 through 3v3, participant-only voting, replacement and stale votes, team spawns, rewards, returning to the lobby and explicit bot practice.
- [Eight-client Studio tests](EightClient.json) covered 1v1 through 4v4 and preserving a bystander’s queue ticket as the previous round ended. These tests exercised the server handlers with simulated players. [Test script](../../tests/QueueMultiplayer.server.lua)
- [Server ballot and spawn checks](TeamVote.json) passed 348 assertions, including 20 combinations of four maps and five team sizes. [The test](../../tests/TeamVote.server.lua) used mock participants for the ten-voter ballot. Studio limits multiplayer sessions to eight simulated clients, so a full 5v5 session still needs live testing.
- [64 client checks](MapVoteQA.json) exercised image dimensions, preloading, delayed previews, scene reuse, voting and the transition to gameplay. Desktop and iPhone 13 simulator checks covered opening Play, joining and cancelling, voting and the winner reveal. An unattended vote timed out and started play. Disabling editable images in a separate run confirmed [mode artwork](FindNative.jpg) and [map previews](VoteNative.jpg) still rendered and accepted selections.
- [Team pads](../../tests/ClubPads.lua) passed 653 isolated assertions, including station isolation, circle boundaries, team changes, capacity, countdown priority and three same-tick launches. The [Studio multiplayer run](../../tests/ClubMultiplayer.server.lua) started with two clients and added two between modes. All three team sizes passed cancellation, roster selection, targeting, scripted elimination, rewards and return to lobby. The test runner was removed before saving.
- All four maps had enough collision-checked spawn points for five players on each side. Each player got a unique location on their team’s half.
- [Ability slots](../../tests/AbilitySlots.server.lua) covers migration, profile isolation, slot persistence and owner access. [Carousel](../../tests/AbilityReveal.client.lua) checks that the landing card matches the equipped result. [Mythic reveals](../../tests/AbilityMythics.client.lua) checks both short animations and cancellation.
- [Balloons](../../tests/CourtBalloons.client.lua) passed 307 mesh checks and 1,367 native fallback checks. Studio interaction checks covered all six filters, buying Living Storm, equipping it and reopening the collection.
- [Coin HUD](../../tests/CoinCounter.client.lua) passed 67 checks with the rendered icon and 65 with the fallback across seven viewport sizes. Coverage included credits, spending, unlimited coins, cleanup, long map names and the space between shift lock, timer and balance. The [native rendering test](../../tests/NativeVisuals.client.lua) passed 1,165 checks across 28 skins.
- Offline tests checked the FBX exports, migration from 12 trails to five score effects, 11 high-tier visual accents, player isolation, ownership checks and inventory reload using mock storage. Live DataStore persistence still needs a separate live-server test.
- The [saved build report](Verified.json) lists script and asset checks. Studio also logged an asset type mismatch for ID `203785492`. No direct reference was found in the saved place or project source. Its origin remains unresolved.

### Performance sample

Each foreground Studio sample covered 80 frames. The iPhone 13 simulator checks the viewport and touch layout on the development computer. Physical phone performance and live-server latency remain unmeasured.

| Viewport | View | Average FPS | 95th percentile frame time |
| --- | --- | ---: | ---: |
| Desktop 1506 × 679 | Lobby | 59.99 | 17.84 ms |
| Desktop 1506 × 679 | Shop | 55.19 | 17.59 ms |
| Simulated phone 749 × 388 | Lobby | 59.95 | 17.58 ms |
| Simulated phone 749 × 388 | Shop | 59.99 | 17.21 ms |

### Repeat the local checks

Run from the `dont-drop` directory.

```sh
../tools/bin/luau tests/MatchQueue.lua tests/AbilityUnlocks.lua tests/CoinBalance.lua
python3 tests/trail_collection.py
python3 tests/court_balloons.py
python3 tools/sync_manifest.py
python3 tools/verify_arcade_build.py DontDrop-Club
```
