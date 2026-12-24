# ui3: career, daily, quests, levels, Winter Cup, party, lucky spins

Status: written, compiled and run offline. **Not run in Studio or seen in the game.** The lead was
using Studio. Treat every screen as untested until the list at the end is done.

## What changed
- **`CareerView.lua`**: shared tabs, then white cards. One card layout for daily tasks, hard quests
  and the milestone: goal and progress on the left, prize and claim on the right. Only something you
  can claim is a button; progress, Claimed and Locked are quiet tags. Career opens with three large
  numbers. Collectable hard quests sort to the top, finished ones to the bottom. The milestone sits
  first when coins are waiting, otherwise last. The favorite bonus button moved from the bottom of
  Career to the top. The world board has a sky header, red balloon and coin; names inside it are kept.
- **`ArenaParty.lua`**: now a normal Kit window with `Kit.backdrop`, shared header, one large Invite
  friends button and tinted rows for invites and party members. Notices show in a strip at the bottom.
- **`LuckyRewards.lua`**: ways to earn on the left, odds and codes on the right. Odds, guarantee and
  reset text are kept. `Lucky.button` has no callers; kept and restyled.
- **`ArenaFeed.lua`**: Winter Cup has a flake track (green done, yellow next) and one large button,
  red only for END RUN. News banner, direction arrow and checkpoint marker match. On phones the
  banner is narrower, because it ran under the coin chip.

## Checked offline
- `luau-compile --null`: 4 of 4 files, exit 0.
- `tests/*.py`: 14 pass; keybinds, portal_range, progression and score_cinematics fail. The same four
  fail on a copy of HEAD. Three give the identical message; keybinds gives the same error at a shifted
  line number (`Config`/fixture side, `invalid argument #1 to 'create'`).
- Old and new code pressed through a stand-in for the Roblox UI API: all four career tabs, favorite
  bonus, Winter Cup start and stop, party as host, member and alone, lucky quests and codes. Same
  remotes and payloads in all 12 scripts.
- Layouts drawn at 1489x622, 1280x720, 749x345, 667x345 (part) and 568x300:
  `renders/rebuild/ui3_offline_*.jpg` (git-ignored). These are **drawings**: wrong font, no icons, no
  rotation, so snowflakes look like bars.

## Not seen, weak spots
- Real fonts, icons, the cloned party icon, snowflakes, press motion and controller focus.
- The party Find marker, the Winter Cup arrow and beacon while moving, and the world board in 3D.
- At 568 px wide (first iPhone SE) the lucky quest descriptions cut off.
- The lucky sheet does not take controller focus when it opens. It did not before either.

## Requests for other files
- `ArcadeNavigation.lua`: on phones the CLAIM tag may cover the end of "Resets in ..." in the daily card.
  The level reward badge is red, and red is meant for close and danger; sun would fit.
- `ArcadeNavigation.lua` still places the level, daily and event cards. CareerView and ArenaFeed now
  build them from Kit parts, so its `chip` and `flat` calls for those three can go.
- `UI.lua` `panelIcons`: Winter Cup, Quests, Hard Quests and Levels all show the trophy.

## Left to do in Studio
Open each tab, claim one of each kind, run and stop a sprint, invite, accept, find and leave with two
players, redeem a code from the lucky sheet, then repeat on a notched phone preset.
