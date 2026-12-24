# Street court rebuild: handoff

Branch `rebuild/street-court`. Nothing here is live: the published game was not changed.

## Start here
1. Download `DontDrop-Club.rbxlx` from the `studio-v81-review` release and open it in Studio. It is the real build. A source-only `rojo build` drops linked packages, so don't replace it with one.
2. Press Play. The lobby, four match maps, effects and menus are all in it.
3. Check `docs/rebuild/PLAN.md` for the plan and `docs/rebuild/reports/` for notes on each area.

## What changed
- Lobby: an outdoor street court replaces the indoor club. FFA ring in the middle, starlight fountain for abilities, training court, Match Street, market stall, tree, tall floodlight masts.
- Living Room, Classroom, Gym and Supermarket remodelled and relit.
- Menus, HUD, loading screen, hit/save/dash/pop/elimination/win effects and running motion rebuilt.
- Intended to stay the same: match rules, abilities, coins, saves, ball physics, matchmaking. Winter Cup can still be removed.

## Editing
- Code: edit `src/`, then sync into the open place (`python3 tools/rebuild/sync_list.py`, serve the repo on port 8791, run `tools/rebuild/sync.luau` in Studio), save, `python3 tools/sync_manifest.py`, `python3 tools/verify_arcade_build.py DontDrop-Club`.
- Layout: edit `art/rebuild/layout/*.json`, run `python3 tools/rebuild/layouts.py`.
- Models: Blender scripts in `art/rebuild/src`. Textures come from `art/rebuild/materials/gen.py`; the finished images are in `rebuild-materials.zip` on the release.
- Uploaded asset IDs: `tools/rebuild/asset_ids.json`. They are already uploaded and shared with the game.

## Before publishing
- `python3 tools/rebuild/pack_report.py` must exit 0. A surface without a texture pack looks fine in Studio but can be blank for players. It passes in the release file; see PLAN.md for the fix.
- Publish to a private test place first and join from a phone. The texture packs have only been seen loading in Studio.

## Not tested
- Controller, tablet, a real phone, load time for a new player on a live server.
- Several real players: FFA ring, Party, matchmaking.
- Buying, spinning, Reduced motion, vaulting over the new obstacles.

## Known
- `tests/keybinds.py`, `portal_range.py`, `progression.py` and `score_cinematics.py` fail. They failed on v80 too.
- Asset 203785492 logs "Asset type does not match requested type" on join. Not investigated.

## Open idea
Turn the centre ring into a glowing "lobby maker" where players step in to create or join a match. Not started.
