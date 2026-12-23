# Don't Drop It! · December 15 Studio build

Roblox Studio saved **Team Create version 13** for place `102318870343035` in universe `10782406070`. Players will see the changes after this place is published. Testing used local Studio servers, a simulated iPhone 13, and a content fetch from the actual Roblox place in Edit mode. No public-server gameplay was tested.

[Current Studio ZIP](../../dist/DontDrop-Club.zip) · [Roblox save and content checks](HostedAssets.json) · [Asset IDs and approval status](../../art/transfer/RobloxAssets.json) · [Build verification](Verified.json)

![Desktop lobby with the new sidebar and currency art](HostedDesktop.jpg)

For current team and FFA rules, see [Matches](Collection.md#matches).

## What changed in version 13

- The HUD, shop, mode picker and map vote use approved images. Small equipment checks and the offscreen arrow use native UI strokes. The shop, exhibit stands and flight effects share the same trail artwork.
- Version 13 used a fixed three-round format. The current version ends team matches after two wins. Players who remain in the match return each round. A team leaving entirely can end the match early. Results and progression settle once per match. Practice awards no progression.
- **Portal** pulls your incoming balloon from up to **30 studs** away. The server measures the real balloon from chest height. Going beyond 30 studs or blocking the exit prevents the teleport without starting cooldown.

[Play](PlayerPlay.jpg) · [Vote](PlayerVote.jpg) · [Portal in range](PortalRange.jpg) · [Round two](SeriesNext.jpg) · [Round three](FinalRound.jpg) · [Results](FinalScore.jpg)

## Visual checks

![Phone shop showing the published trail art](HostedTrails.jpg)

[Mobile lobby](HostedLobbyMobile.jpg) · [Landscape](HostedPlayMobile.jpg) · [Portrait](HostedPortrait.jpg) · [Shop](HostedStyles.jpg) · [Legendary filter](HostedLegendary.jpg)

| Scene | Mesh parts | Source art width × height × depth in studs | Playable width × depth |
| --- | ---: | --- | --- |
| [Club](HostedDesktop.jpg) | 59 | 170.51 × 37.09 × 177.8 | Hub origin at (0, 0, 2000) |
| [Classroom](GeometryClassroom.jpg) | 194 | 73 × 19.2 × 85 | 80.3 × 93.5 |
| [Living Room](GeometryLivingRoom.jpg) | 35 | 98.25 × 83 × 199 | 79.2 × 77 |
| [Gym](GeometryGym.jpg) | 30 | 120.18 × 36.01 × 114 | 112 × 100 |
| [Supermarket](GeometrySupermarket.jpg) | 43 | 108.45 × 35 × 159 | 88 × 84 |
| [Balloon collection](HostedLegendary.jpg) | 33 | 2.89–4.04 × 4.12–4.5 × 2.94–4.04 excluding the string | Shared gameplay hitbox |

Art bounds include scenery outside the arenas. Maps use each match's own origin. Classroom and Living Room scale art and collision together by 1.1. The balloon bodies and their animated details move relative to the same flight center.

## Verification

- [Six-client queues](HostedQueue.json) covered 1v1, 2v2 and 3v3 voting, team spawns, targeting, three rounds, rewards, lobby return and bot practice. [Concurrent matches](HostedConcurrent.json) exercised separate Supermarket and Gym sessions, spectating, leaving and joining a fresh game. The 4v4 and 5v5 queues passed logic checks only.
- [Four arenas](HostedRooms.json) passed checks for spawn locations, vaulting, wall response and floor contact. [All 21 current skins](CourtBalloons.json) passed 307 checks. [Coin counter](CoinCounter.json) passed seven layouts. The mobile shop showed 12 trail cards and all 11 locked item links led to their source balloon.
- [Visual preload](HostedVisuals.json) fetched 46 images, 12 particle textures and 33 balloon parts with editable visuals disabled. [Offline artwork fallback](NativeVisuals.json) tested the separate fallback path. Studio logged some transient texture warnings and an asset type mismatch for `203785492`. That ID does not appear in this place file or the approved art list. All 438 distinct hosted image and mesh references succeeded in the target place.
- The local and open Team Create scripts matched by SHA-256 across all 1,827 paths. Both local place copies are identical.

## Keeping future builds consistent

Use the saved Club place as the base. Keep all ten linked packages in `ServerStorage.DontDropSources`. A source-only Rojo build omits the packages. The public asset list contains the approved package IDs to restore them if needed. No manual imports are required for this place.

The packages retain their imported transforms. [PublishedArt](../../src/server/PublishedArt.lua) copies mesh parts and restores the authored pivot, dimensions, color, materials and half-turn around Y. Balloon clones also correct the importer's 100× unit conversion and use the balloon UV palette. These changes apply to runtime copies. Publishing the adjusted copies as replacement packages would change their source transforms. Keep the existing package links. The two reused Classroom mesh IDs account for the difference between 394 parts and 392 unique meshes.

Run these checks from the project directory after syncing Studio and saving the local place.

```sh
python3 tools/sync_manifest.py
python3 tools/verify_arcade_build.py DontDrop-Club
python3 tests/portal_range.py
../tools/bin/luau tests/MatchSeries.lua tests/MatchQueue.lua
python3 tests/court_balloons.py
python3 tests/trail_collection.py
```

Run [HostedAssets.edit.lua](../../tests/HostedAssets.edit.lua) in Studio Edit to check asset delivery for the current place. [HostedVisuals.client.lua](../../tests/HostedVisuals.client.lua) checks the loaded art in a local Play client. The file verifier checks package IDs, part names and mesh references without a network request.
