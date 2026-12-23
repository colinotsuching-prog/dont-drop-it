# Styles in Don't Drop It

[Lobby](ArenaFront.jpg) · [Winter Cup](Arena.md) · [Practice room](LargerPractice.jpg) · [Styles menu](StylesArc.jpg) · [Abilities](AbilityLoadout.jpg) · [Codes](CodesStore.jpg) · [Lucky rewards](LuckyQuestView.jpg) · [Daily tasks](LuckyQuestButton.jpg) · [Hard quests](HardQuests.jpg)

The [zipped place](../../dist/DontDrop-Club.zip) matches the scripts in Team Create draft 80. [Build verification](Verified.json) covers 1,891 scripts. This draft has not been published.

The eight lobby shortcuts sit below Play. Tap the trophy for level rewards or Daily Tasks for quests. Short screens show [compact tasks and the daily reset timer](ArenaMobile.jpg).

The [slot cards](StylesArc.jpg) follow a shallow arc and cast shadows. The selected card has a brighter outline. The cyan tag marks the equipped style. The name and stats sit above the avatar. See the [landscape](StylesArcMobile.jpg) and [portrait](StylesArcTall.jpg) layouts.

Select [Phantom](PhantomFlames.jpg) to see the rising green flames around your avatar. In matches the aura appears only during Phantom State. [Volt](VoltArcs.jpg) has animated blue-white lightning and an electric dash trail.

Use **Styles** in the lobby. Kairo starts in slot 1. Level 15 opens slot 2 automatically. Up to four slots can be stored. Select a filled slot and choose **Equip** to switch. On an empty slot, spin to fill it.

**A normal style spin uses one normal style grant when available. Otherwise it costs 100 earned coins.** Both buttons replace only the selected slot and immediately equip the result. Common styles can be replaced in one tap. For Rare or higher, tap again within four seconds to confirm. A repeat is possible and costs the same. Earlier rolls are recorded as history. Only saved slots can be equipped. Training and matches lock the selection.

## Owner access

Only Roblox user ID `2552259454` (Vomplair) receives the game's owner privileges. On join, the server grants access to every ability and unlocks all four style slots for that account regardless of level or purchases. It places [Volt](OwnerVolt.jpg) and [Phantom](OwnerPhantom.jpg) into empty slots, preferring slots 3 and 4. Existing rolls and the equipped slot stay intact. If all slots are full, no saved roll is overwritten. This exception does not change Roblox team permissions or grant paid passes to an account.

### Giving spins

Type `/givespins Username lucky style 3` in chat. Use the exact Roblox username of a player in your server or `me` for your own account. The command accepts whole numbers from 1 to 10,000 and checks the sender’s account on the server.

| Command | Adds |
| --- | --- |
| `/givespins Username lucky style 3` | 3 Lucky Style Spins |
| `/givespins Username lucky ability 3` | 3 Lucky Ability Spins |
| `/givespins Username normal style 3` | 3 normal Style Spins |
| `/givespins Username normal ability 3` | 3 normal Ability Spins |

## Lucky Spins

Open **Inventory → Codes** or **Pip’s Shop → Codes**. Enter `dontdropitrelease` and press **Redeem** for 15 Lucky Style Spins and 15 Lucky Ability Spins once per account.

Tap **+** beside the purple button in either menu, or open **Daily → Lucky quests & codes**. The sheet also appears after the last Lucky Spin. The four balances are separate. Normal grants are spent before coins. Coins and normal grants cannot buy Lucky Spins.

| Source | Reward | Reset |
| --- | --- | --- |
| Win 5 multiplayer matches | 2 Lucky Style Spins | Midnight UTC |
| Win 20 multiplayer matches | 3 Lucky Ability Spins | Monday at midnight UTC |
| Claim level 5, 10, 15 and each subsequent fifth level | 3 of each Lucky Spin | Once per level |
| Redeem a developer code | Configured amount of one or both Lucky Spin types | Once per account per code |

The server draws Rare 70%, Epic 20%, Legendary 8% and Mythic 2%. Lucky draws exclude Common. Both types of spins can repeat. Ownership never changes the chances for any individual ability or rarity. A repeat costs the usual spin and equips the ability in the selected slot.

To enable a promotion, add a unique uppercase key to `codes` in [SpinRewards.lua](../../src/server/SpinRewards.lua). Set `Currency` to `"Style"`, `"Ability"` or `"Both"` and `Amount` to a positive integer up to 10,000. An optional `Expires` field takes a Unix timestamp. Both example codes are commented out. A new promotion needs its own key because previous redemptions stay saved.

## Ratings

Each point away from 6 changes reach and power by 4%, movement speed by 3% and hit charge rate by 5%. A rating of 6 keeps the original value. The server applies the ratings from the equipped style at the start of play.

| Style | Rarity | Reach | Speed | Power | Charge |
| --- | --- | ---: | ---: | ---: | ---: |
| Kairo | Common | 6 | 6 | 6 | 6 |
| Flint | Common | 7 | 4 | 8 | 5 |
| Zen | Common | 7 | 7 | 3 | 7 |
| Aero | Rare | 4 | 8 | 5 | 7 |
| Echo | Rare | 8 | 4 | 4 | 8 |
| Mako | Rare | 8 | 8 | 4 | 4 |
| Dash | Epic | 4 | 9 | 4 | 7 |
| Rook | Epic | 5 | 5 | 9 | 5 |
| Atlas | Legendary | 9 | 4 | 6 | 5 |
| Nova | Legendary | 4 | 5 | 8 | 7 |
| Volt | Mythic | 5 | 6 | 3 | 9 |
| Phantom | Mythic | 4 | 8 | 6 | 5 |

The top-right panel shows each tier’s share across all the styles in that tier. The styles in the same tier are equally likely.

| Common | Rare | Epic | Legendary | Mythic |
| ---: | ---: | ---: | ---: | ---: |
| 62.495% | 35% | 2% | 0.495% | 0.01% |

**Volt** has a special dash rating of 10. Tap for the ordinary dash or hold for up to 1.5 seconds, then release. [Thunder Dash](ThunderCharge.jpg) charges from 1× to 2× distance. Running slows by 20% during the hold. The cooldown increases from 3 to 4.8 seconds. White and cyan trails follow the dash and fade at the actual stopping point.

**Phantom** starts in [normal form](PhantomChances.jpg). Six validated hits fill the meter. Press **G** (rebindable), press the right bumper on a controller, or tap the ready meter to enter Phantom State. Speed rises to 10 and power to 11 for the next four hits. The black silhouette, green eyes and full green aura end when the meter empties. Those four hits do not count toward the next activation. Reach stays at 4.

## Mythic reveals

Watch the Studio recordings of [Phantom](PhantomReveal.mp4) and [Volt](VoltReveal.mp4). The client plays the corresponding scene before showing a Mythic spin result. The server has already saved the result in the current profile. Skip with Space, controller B, or the on-screen button. Closing the menu or entering a match cancels the scene and restores the camera, audio, input and lighting.

The [controller](../../src/client/MythicCinema.lua) uses [uploaded assets](../../art/phantom/RobloxAssets.json) and can rebuild missing meshes from the embedded Blender export when editable meshes are available. The original [captain](../../art/phantom/captain/Captain.blend), [ship](../../art/phantom/ship/BriarOfNight.blend), and [Volt rig](../../art/phantom/volt/Volt.blend) each have FBX exports alongside the Blender source. The [Effekseer projects](../../art/phantom/fx/effekseer) produce the [flipbooks](../../art/phantom/fx/flipbooks). [Original sound mixes](../../art/phantom/audio/mix.json) run for ten and nine seconds respectively.

## Rewards and saves

Hard quests track multiplayer progress across days. Unstoppable and Powerhouse each pay 50 coins. Clutch Master, Never Drop It, Comeback King and Team Player each pay 75. Veteran pays 100. A five-level milestone adds 100 coins to claim under **Hard Quests** or **Levels**. Both tabs use the same claim record. These rewards are independent of ordinary level rewards.

The [shared configuration](../../src/shared/StyleConfig.lua) defines the roster, odds and pass IDs. Slot 2 can be purchased early and becomes free at level 15. Slots 3 and 4 each require a separate permanent pass. Each pass unlocks its matching storage slot for 99 Robux. Slot 2 uses `2128815248`, slot 3 uses `2129365263`, and slot 4 uses `2132627112`. Slot 1 is free and its separate Roblox listing grants no extra slots. The [local badge artwork](../../art/style-passes) is ready for review. The server checks ownership with Roblox on join and after purchase. Retire older servers when releasing this profile format so an older save writer cannot discard newly added fields.

## Studio checks

- [ServeWindow](../../tests/ServeWindow.server.lua) passed 18 checks. The untouched toss lasted 2.91 seconds. [The first hit goes straight up](UpwardServe.jpg) and aim chooses the receiver. The next shot uses regular directional aiming.
- [CoinCounter](../../tests/CoinCounter.client.lua) passed 74 checks across seven HUD sizes. Studio also showed the dock hiding for map voting and practice and returning in the lobby.

- [SpinRewards](../../tests/SpinRewards.server.lua) passed 51 checks using isolated profiles and an in-memory save store. All four owner commands were also exercised through Studio chat.

- [OwnerStyles](../../tests/OwnerStyles.server.lua) passed 23 checks, including owner identification, regular player restrictions, saved rolls and rejoining with a Mythic equipped.
- [StylePlay](../../tests/StylePlay.server.lua) passed 104 checks, including the six-hit readiness threshold, four-hit expiration and Veteran credit when returning to the lobby after elimination.
- [ThunderDash](../../tests/ThunderDash.server.lua) passed 25 checks. One Studio run measured 30.95 studs on tap, 51.73 at 64% charge and 62.13 at full charge. A wall at 14 studs stopped the dash at 11.70.
- [StyleRewards](../../tests/StyleRewards.server.lua) passed 119 checks on isolated profiles.
- [Eight Studio vaults](VaultMomentum.json) kept moving forward through landing, including four with 45 ms of added delay each way. [VaultStride](../../tests/VaultStride.client.lua) checked 240 pose frames and 18 running landings. [Route coverage](../../tests/Routes.server.lua) passed 138 checks. The worktop is reachable under the upper cabinets. The refrigerator and upper cupboards have insufficient overhead clearance for a standing avatar.
- [Living Room on desktop](LoftFinalVote.jpg) and [on a simulated phone](LoftVotePhone.jpg) show one bouncer and one balcony opening on each side. The [Blender card generator](../../tools/loft_card.py) uses the same launch positions and opening widths as the game.
- Both scenes ran to completion via the Studio-only reveal test. Skipping, menu closure, and a transition to voting restored the camera and controls. The recordings use a test avatar. Real-device performance and live match balance remain unverified.
