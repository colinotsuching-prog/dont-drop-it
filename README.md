# DON'T DROP IT!

[Winter arena](docs/atelier/Arena.md) · [Styles](docs/atelier/Styles.md) · [Score previews](docs/atelier/ScoreEffects.md) · [Studio recording](docs/atelier/ScoreStudioV2.mp4) · [Blender reel](art/score-v2/ScoreReel.mp4) · [Collection and Career](docs/atelier/Collection.md) · [Hosted asset IDs](art/transfer/RobloxAssets.json)

![Winter arena in Roblox Studio](docs/atelier/ArenaFront.jpg)

## Play in Roblox Studio

Download the **[Studio v80 place](https://github.com/colinotsuching-prog/dont-drop-it/releases/download/studio-v80/DontDrop-Club.rbxlx)** or extract [dist/DontDrop-Club.zip](dist/DontDrop-Club.zip) from a clone. Open `DontDrop-Club.rbxlx` in Roblox Studio and press **Play**. This is the saved Winter Cup draft. The place preserves the linked Roblox packages and uses the existing experience’s asset permissions.

The [release](https://github.com/colinotsuching-prog/dont-drop-it/releases/tag/studio-v80) also includes the full-resolution score animations. Unzip the optional PNG sequences at the project root to work with the individual frames. The playable build and embedded Luau modules work without them.

## Find a match

The indoor club has a circular hub, a north match hall, a west training room and [Pip’s counter beside the Ability Lab](docs/atelier/EastLobby.jpg).

- Face a pad's scoreboard. Stand in the left blue circle for Blue or the right red circle for Red. Both teams must be on that same pad. Each circle holds one, two or three players depending on the mode. A full pad starts a three-second countdown. Step outside your circle to leave before it ends.
- Choose **Play** above the bottom navigation bar and select 1v1, 2v2, 3v3, 4v4 or 5v5. The server groups players looking for that size. Close the menu to walk around while searching. The × on the bottom queue bar leaves the queue.
- Once a group fills or a pad countdown finishes, everyone in that match sees the same three random map previews. Vote on a card. Voting closes after 12 seconds or when everyone has voted. The highest vote count wins, with ties broken at random.
- Team matches are best of three on the voted map. Win twice to finish. A tied round is replayed. Between rounds, the scoreboard shows each side’s names and portraits, the round winner and the next round.
- Walk onto the center **Free for all** pad for a single elimination game. The first player starts the 20-second countdown. At zero, everyone still on the pad joins if there are at least two players. The whole server can join. While an FFA is running, use **Spectate** at the pad to watch. The last player standing wins.
- FFA arenas are 20% larger and 3v3 arenas are 12% larger. Other sizes keep the standard maps. Match rewards settle once, with 75 coins for a win and 25 for a loss.
- Portal works on your incoming balloon at up to 30 studs from chest height. An out-of-range attempt preserves your cooldown.
- Several matches can run at once in the same server. Each group gets its own vote, arena and balloon.
- If you're out while play continues, choose **Spectate** to watch the remaining players or **Back to Lobby** to leave and queue again. Leaving a team match early counts as a loss. If your elimination ends the match, the results screen offers **Back to Lobby** immediately.
- Use **Bot Practice** in Studio for a separate match with three bots and no progression rewards. When bots are disabled, the same button offers solo practice.
- Approach the sliding doors to enter training. The private practice balloon and temporary loadout clear when you leave.
- Visit Pip for 21 balloon designs across six rarities. Open **Inventory → Score Effects** to buy, preview or equip an effect independently of your balloon. Everyone starts with Riptide. Previously unlocked balloons and effects carry over.
- Open [Styles](docs/atelier/Styles.md) in the lobby to choose among 12 styles. You start with Kairo in one slot and earn a free second slot at level 15. A spin costs 100 earned coins, replaces the style in the selected slot, and equips the result. Repeats are possible.
- Open **Career → Hard Quests** for seven challenges worth 50–100 coins each. Claim a milestone reward of 100 coins every five levels.
- Visit the Ability Lab or use **Abilities**. A roll costs 100 earned coins by default. It always unlocks a new skill. Choose **Try in practice** on any skill to use it without changing your saved choice.

See [Club layout and export steps](docs/CLUB.md) and [Studio screenshots and test results](docs/atelier/README.md).

Classroom now follows the latest photo in `art/Classroom-Reference.blend`: paired maple desks, dark chairs, front whiteboard, suspended lights, gray carpet, cabinets, blinds and colorful cubbies. All 39 intended furniture items are checked for safe any-facing vault routes. The December 4 art updates remove classroom lettering and improve pencils and binders with sharpened tips, erasers, layered covers/pages, divider tabs and an open three-ring binder.

Living Room uses the modern loft from `art/LivingRoom-Loft.blend`. Step onto the [bounce pad](docs/atelier/LoftLaunch.jpg) to reach the mezzanine. It replaces the stairs. Vault over the balcony rail to return to the main floor. The standalone Kitchen arena is retired. The active maps are Classroom, Living Room, Supermarket, and Gym.

Supermarket is now a warm produce market with nine low wooden display islands, fruit and vegetables, refrigerated shelves and overhead track lights. When a balloon lands slowly on a flat prop, it drifts toward an open edge. Gym is now a school basketball court with maple flooring, navy bleachers, blue wall padding, suspended hoops and exposed roof trusses. Both were authored in Blender from the supplied references. Classroom preview geometry is rebuilt each session and retries interrupted loads.

## Visual overhaul

The current build includes 21 balloon designs, server-priced purchases, independently equipped balloons and score effects, a 3D collection and shop, and an animated gold coin counter with a black balance. The HUD uses charcoal, off-white and muted blue. The balloon turns slightly red on your turn. When an opponent drops the balloon, the last hitter’s chosen 2.5-second effect plays at the contact point. The five editable Blender scenes and exports are in [Score Effects](docs/atelier/ScoreEffects.md). Settings include VFX quality/intensity, reduced flashes, reduced motion and camera feedback.

The VFX library is in `art/vfx/`: six optimized FBX meshes, four transparent 4×4 flipbooks, supporting PNGs, editable Blender source, a manifest and import instructions. Press **F8** or **VFX LAB** from the Studio lobby to preview scores, abilities and movement. The lab never sends combat or economy actions. See `art/vfx/IMPORT.md` for publication steps and `docs/visual-overhaul/` for test evidence. The Club place has approved IDs for the lobby, rooms, balloon collection, UI and [score assets](art/score/RobloxAssets.json). Additional effects still use the embedded VFX library and built-in fallbacks.

## Controls

- Standard Roblox movement and free camera orbit/zoom.
- Hold left mouse / right trigger / the touch HIT button to charge; release to hit toward the camera aim. The avatar turns toward the shot. Only the receiver can strike, within server-checked range and line of sight.
- Shift or the on-screen LOCK button toggles optional shift lock.
- Base run speed is 30 studs per second. Q / X dashes about 25.8 studs on open ground. With Volt, hold and release to extend the dash. E / Y uses the equipped ability during a round.
- Space / A (or F / B) vaults furniture and rails from up to 6.5 studs away. Approach from any direction with a clear route. Tables and their chairs share a vault target. Glancing dashes can catch a ledge while keeping a safe landing on top. Normal jumping stays disabled.
- C / left-stick click slides under a nearby table with enough clearance.
- Touch traversal buttons appear only when a safe route exists. The desktop keybind strip is removed.
- At the leaderboards, use E, the left bumper, or touch.

Players keep clothing and accessories but use a standard R15 body normalized to 5.6 studs. Desktop height is 3.33 studs and chair-seat height is 2.03 studs. The selected Quaternius SafetyVault clip is retargeted from its actual source; native locomotion is blended with gameplay action poses.

The overhaul brief (`OVERHAUL_BRIEF.md`) establishes the party interface and camera aiming. The later map photographs supersede its classroom and living-room geometry; the interface retains its rounded pastel style. The elimination rules remain; the reference image's decorative lives/score values were not inserted as fake game state.

## Project files

| Directory | Contents |
| --- | --- |
| [src](src) | Client, server, shared Luau modules and loading screen |
| [art](art) | Editable Blender projects, exported models, audio, flipbooks and generators |
| [dist](dist) | Compressed Studio place and script manifest |
| [docs](docs/atelier/Arena.md) | Screenshots, [verification](docs/atelier/Verified.json), [asset credits](docs/ASSET_CREDITS.md) and historical notes |
| [tests](tests) and [tools](tools) | Studio scenarios, checks and build utilities |

To check a fresh clone, use Python 3 and the Luau CLI with `luau-compile` on the path. The second command compares the Studio place with the source tree, compiles the scripts and checks the packaged assets.

```sh
python3 -m zipfile -e dist/DontDrop-Club.zip dist
python3 tools/verify_arcade_build.py DontDrop-Club
```

Older build names in historical notes refer to local snapshots. Backups, duplicate place files and build logs stay out of Git.

## Build

For the current Club build, keep the linked packages in the saved Studio place. The older source-only workflow below omits those packages. See [Keeping future builds consistent](docs/atelier/HostedArt.md#keeping-future-builds-consistent).

Run `python3 tools/prepare_local_build.py`, then:

```sh
rojo build default.project.json -o dist/DontDrop-VisualOverhaul.rbxlx
```

For art regeneration, run `tools/build_art.py` then `tools/build_island.py` in Blender, followed by `tools/build_stylized_art.py`, `tools/build_living_room.py`, `tools/build_reference_classroom.py`, `tools/build_produce_market.py`, and `tools/build_school_gym.py`. The reference generators must run last to preserve the latest photographed room layouts while keeping the stylized balloon. Then regenerate embedded geometry with `prepare_local_build.py`; only active maps are embedded.

## Handoff

See `docs/OVERHAUL_HANDOFF.md` for changes, validation, modified files, imports and limitations. Public release, live persistence testing and a 16-player hardware test remain separate.
