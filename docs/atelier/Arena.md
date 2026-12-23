# Winter arena · Don’t Drop It

[Studio ZIP](../../dist/DontDrop-Club.zip) · [Match hall](ArenaCourts.jpg) · [Friends](ArenaFriends.jpg) · [Winter Cup](ArenaSprint.jpg) · [Build verification](Verified.json)

![Studio playtest at the lobby spawn](ArenaFront.jpg)

## In the lobby

Choose **Play** above the eight shortcuts or walk to the original [match pads](ArenaCourts.jpg). The central pad still runs Free for All. Lobby bulletins show competitive matches starting and ending on this server.

- **Shop** opens Pip’s shop. The spinning Frozen Balloon stand opens its matching item directly. Opening the display never spends coins.
- **Daily Tasks** shows quest progress and a countdown to midnight UTC. Select the card to claim rewards. Use the trophy to claim level rewards. Completion, level and cosmetic notifications come from changes to the player’s profile.
- **Winter Cup** starts a five-checkpoint sprint. Follow the snowflake from the training doors to the west tree, match arch, Ability Lab and balloon stand. Finish within five minutes to show a gold snowflake by your name. The medal and best time last until you leave the server. Training or a match ends the run.
- **Friends** opens the server roster. Invite a player, respond to a request or use **Find** to locate a party member. Invitations expire after 45 seconds. The next member takes over if the host leaves. Roblox’s own friend invite prompt is available when the account and device allow it. Parties help friends meet in this lobby. Each player still joins a pad or queue individually.

## Art and implementation

[Blender lineup](../../art/lobby-arena/Lineup.png) · [Editable project](../../art/lobby-arena/ArenaSculptures.blend) · [Blender generator](../../art/lobby-arena/build.py) · [Mesh counts](../../art/lobby-arena/dimensions.json)

The balloon crest, wreath, tree and gift set total 9,678 triangles across four unique designs. The Blender generator rebuilds the editable scene and embedded mesh data. Save edits separately before regenerating. The client reuses templates for repeated placements and uses native geometry if mesh creation is unavailable. The decorative layer appears in Play mode and leaves the lobby collision geometry alone.

The client modules live in [src/client](../../src/client). ArenaFinish and ArenaSculptures build the lobby dressing. ArcadeNavigation, ArenaFeed, ArenaParty and ArenaNames handle the interface. The server modules [WinterCircuit](../../src/server/WinterCircuit.lua) and [ArenaParty](../../src/server/ArenaParty.lua) keep temporary state in this server. MatchSession sends lobby news. The existing profile storage, reward handlers and matchmaking rules remain in place.

## Verification

Team Create version 80 is saved as a draft. Both local place files match byte for byte. All 1,891 scripts compiled and matched the saved source set. Earlier local backups are excluded from Git.

- In Studio, checked the Play menu, Shop, Frozen Balloon prompt, roster, daily and level claims with temporary test data, pad occupancy, Free for All timer, all five sprint markers, finishing, replay and stopping. Checked the announcement display with a test bulletin.
- Checked the [phone](ArenaMobile.jpg), [mobile event](ArenaSeasonMobile.jpg) and [Xbox](ArenaConsole.jpg) layouts with Studio simulation. These captures precede the final adjustment that raises the Free for All sign. The desktop capture above shows that adjustment.
- Tested party logic with simulated players. Live friend delivery, a full multiplayer match and physical phone and console hardware remain unverified. Studio showed an existing asset-type warning for 203785492. No errors from the changed scripts appeared during the final playtest.
