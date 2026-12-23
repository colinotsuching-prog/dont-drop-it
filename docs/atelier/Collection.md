# Don't Drop It! · Collection and Career

See [Styles](Styles.md) for the roster and [Score effects](ScoreEffects.md) for prices and preview controls. This guide covers the Club place `102318870343035`.

[Studio ZIP](../../dist/DontDrop-Club.zip) · [Build verification](Verified.json) · [Lobby](FreeForAllLobby.jpg) · [Phone](FreeForAllPhone.jpg) · [Portrait](ClubNavigationPortrait.jpg)

## Codes and abilities

The [Codes tab](CodesStore.jpg) is in both Inventory and Pip’s Shop. Enter `dontdropitrelease` to claim 15 Lucky Style Spins and 15 Lucky Ability Spins once per account.

The [Ability Lab](AbilityLoadout.jpg) saves four free slots, with one active at a time. Select a slot, choose an owned ability, then press **Equip**. Choosing an ability saved elsewhere moves it into an empty slot or swaps the two shortcuts. All previously unlocked abilities stay in your collection. See the phone layout in [portrait](AbilityTall.jpg) and [landscape](AbilityLabMobile.jpg).

A roll puts the [final center card](AbilityCarousel.jpg) in your selected slot and activates it. Normal and Lucky spins can repeat with the same odds at any collection size. The percentages on the cards show normal odds. [Chaos Hit](ChaosHitReveal.jpg) and [Black Hole](BlackHoleReveal.jpg) have short reveals, including on repeats. [Time Stop](TimeStopUnlock.jpg) gets a clock animation on first unlock. Reduced Motion skips these sequences.

**Time Stop** replaces Time Slow. Existing owners keep the upgrade. Use it on an incoming balloon to [stop time](TimeStopPulse.jpg) for four seconds. Only you can move. [Hits are disabled](TimeStopPractice.jpg) during the freeze. Click again after time resumes to hit. The cooldown is 24 seconds.

**Portal** is Legendary. With **Balloon Split**, the real balloon is always in the middle at the split.

## Like and favorite

Open the gold **Like and favorite** button in the lobby or use the board above the bench. **Favorite on Roblox** requests a native Roblox confirmation. **Already a favorite? Check** requests inventory read permission and looks up this place only. Players can decline either prompt and try again later.

The bonus is **100 coins once per account**. A previous welcome gift counts toward that limit. The server pairs the response with a pending request for that player, expires it, and saves the grant and claim flag together. The Roblox prompt and favorite lookup run on the client. A modified client can misreport the result, so this is unsuitable for high-value or transferable rewards. The game never asks players for account credentials.

A thumbs-up is optional. [Roblox's voting API](https://create.roblox.com/docs/cloud/reference/features/interactions) requires the voter's authenticated session for a personal vote. The game cannot verify a player's like. [Roblox's favorite prompt and lookup](https://create.roblox.com/docs/reference/engine/classes/AvatarEditorService) are separate from voting.

[Lobby board](LikeBoard.jpg) · [Bonus popup](LikeFavorite.jpg) · [Phone dialog](FavoritePhone.jpg) · [Portrait dialog](FavoritePortrait.jpg) · [Simulated responses](FavoritePrompt.json)

## Career and daily tasks

Open **Career** to see playtime, wins, hits, perfect hits, best rally, streaks and match history. **Daily tasks** reset at midnight UTC. Claim completed tasks and level rewards from the corresponding tabs. Level rewards start at 100 coins for level 2, increase by 25 up to 300, and include an extra 100 on every fifth level.

| Difficulty | Multiplayer objective | Coins | XP |
| --- | --- | ---: | ---: |
| Easy | Finish 3 matches | 50 | 100 |
| Medium | Make 20 successful hits | 75 | 75 |
| Hard | Win 3 matches | 100 | 125 |

Quest coins follow difficulty with a maximum of 100 per quest. XP stays tied to the individual task. Each match pays once, with 75 coins for a win or 25 for a loss or a draw. An eliminated player choosing Lobby takes a loss and leaves the match. A disconnect during play forfeits the payout. Practice has no match payout.

[Career](CareerStats.jpg) · [Daily tasks](CareerDaily.jpg) · [Levels](CareerLevels.jpg) · [Profile checks](Progression.json) · [Multiplayer](MatchPayouts.json)

## Hard quests and styles

**Career → Hard Quests** tracks seven one-time challenges across matches. They persist through the daily reset. Each completed challenge pays 50, 75 or 100 coins. The milestone row pays 100 coins for every five levels reached. The server records claims so each reward pays once.

Open [Styles](Styles.md) in the lobby to see your saved styles on your own avatar. You start with one slot containing Kairo. Level 15 unlocks a second slot for free. Each spin costs 100 earned coins and can repeat a style. **Spinning replaces the selected slot and equips the result.** Choose an empty slot to keep the style you already have.

Volt builds electricity while charging Thunder Dash. Phantom alone gains a full green glow during Phantom State. Style changes are available between matches. Your balloon skin and score effect stay equipped separately.

## Controls and collection

[Left click to hit](LeftClickHit.jpg). Hold to charge, then release. The hit cooldown lasts one second. Right click remains available for camera control. [Settings](HitKeybinds.jpg) lists H as the alternate hit key. Other keyboard defaults are Q to dash, E to use the equipped ability, F to vault, C to slide, Shift to toggle shift lock, R for practice abilities and T for practice reset. **Settings → Keybinds** changes the keyboard shortcuts. The lower-center buttons support touch.

Base run speed is 30 studs per second. A regular dash travels about 25.8 studs on level ground and has a three-second cooldown. Dash toward a climbable obstacle to land on it. A glancing dash can catch a ledge up to 0.8 studs farther to either side, with a maximum correction of 25 degrees.

Run toward furniture or a rail and vault to carry your horizontal speed over it. Keep moving to run straight out of the landing. From a standstill, the vault uses your running speed. The wider vault check reaches 6.5 studs from the nearest edge. Tables and their chairs share a vault target. Slides still reach 4.5 studs beneath open tables. The server checks the body path, headroom and landing support.

In Living Room the [bounce pad](LoftLaunch.jpg) replaces the stairs. Step onto it to reach the mezzanine and vault the balcony rail to descend. Slow balloons drift off shelves and other flat props. The 1v1 Gym is 20% shorter and narrower than the standard Gym. Its court, collision boundaries and spawn spacing scale together. Other formats retain their usual size. The [lobby](LargerLobby.jpg) now measures 82.8 × 82.8 studs. The [practice room](LargerPractice.jpg) measures 34.5 × 54.05 studs, with 33.35 × 52.9 studs of playable space. Both gained about 32% more floor space. Balloon Split sends two decoys along separate bouncing paths. Only the original balloon scores.

[Inventory](SkyInventory.jpg) · [Score effects](IndependentEffects.jpg) · [Pip and Ability Lab](EastLobby.jpg) · [Keybinds](SkyKeybinds.jpg) · [Controls](DeckPractice.jpg) · [Phone](DeckPhone.jpg) · [Dash tests](DashMount.json) · [Maps](LargerArenas.json) · [Split test](BouncingSplitClient.json)

## Validation scope

Roblox Studio exercised map physics, traversal, multiplayer payouts, desktop controls and the phone emulator. The profile tests use an isolated in-memory store. Favorite tests simulate Roblox account responses. They leave the tester's real favorites unchanged. A local place with no Roblox place ID cannot grant a live favorite bonus.


## Matches

Step onto the central balloon pad to start a 20-second countdown. Players can enter and leave until it reaches zero. At least two people must be present, and every eligible player on the pad can join. A lone player stays queued for the next countdown. After the vote, FFA continues until one player remains. Spectators can join or leave from the lobby during play without receiving match credit. FFA scales all four arenas and their collision geometry by 1.20. 3v3 uses a factor of 1.12.

Team games finish as soon as either team wins twice. A tied timeout replays the same round. Overcharge sits with the other Rare abilities. Chaos Hit makes seven sharp turns. With a clear path, it leaves the zigzag 57° to the left or right of its original direction. Retired Fake Hit loadouts switch to Quick Vault.

[FFA pad](FreeForAllLobby.jpg) · [Countdown](FreeForAllQueue.jpg) · [Phone lobby](FreeForAllPhone.jpg) · [Round winner](RoundScore.jpg) · [Next round](RoundNext.jpg) · [FFA session](FreeForAll.json) · [Arenas](FFAArenas.json) · [Ability checks](MatchAbilities.json)

## Lobby and scoreboard

The [control sheet](../../art/ui-generated/navigation/ClubControls-1024.png) provides the four new button illustrations. Each tile uses a 512-pixel square from the sheet. The [arena navigation](Arena.md) now groups eight actions at the bottom of the screen and shortens captions on small displays. VFX Lab remains a Studio preview tool.

The [round screen](completeRoundDesktop.jpg) slides in and the winning side’s score pulses once. The [background squares](RoundSquares.mp4) drift independently on each side through the title change. Reduced motion keeps the same information and skips the movement. [Landscape](RoundSquaresPhone.jpg) · [Portrait](RoundSquaresPortrait.jpg) The [checks](ControlChecks.json) cover the winning side, duplicate updates, reduced motion, FFA, HUD fit and dash distance.
