# Don't Drop It: full visual rebuild

**Look:** chunky, stylized shapes with real materials (worn paint, wood grain, metal, chain-link) and strong warm/cool light, closest to your HEO arena picture. The court pictures guide mood and layout only; no copied logos or art.

**Why it looks flat now:** the game's code uses no texture maps, every room has bright even light, and the menus come in at least three different styles (white, black/red, navy/purple).

**Stays the same:** match rules, abilities, coins, saved progress, balloon physics and matchmaking. Work happens on a new branch, not Colin's `main`.

## Build order
1. **Access check.** Open the game in Studio, confirm your developer access, and test one upload. New models must load in Colin's game, so this decides which account or group owns them.
2. **Brand and style guide.** Logo, colors, one font pair, icon style, spacing and button rules, built around a glossy red balloon and street-court paint. One Blender material set for everything.
3. **Sample for your OK.** Finish one corner of the lobby (FFA ring, ability workbench, a plant, the tree), one menu and the loading screen. **I stop here and show you before building the rest.**
4. **Loading screen.** A shiny balloon inflates with real loading progress, strains, then pops into the game. No bar, no cloud card. Errors and the rejoin button still work.
5. **Lighting and sky.** Low sun, long shadows, colored bounce light and a cinematic cloud sky, with a different mood for each map.
6. **Open-world lobby.** Replace the indoor club with an outdoor court district: colorful buildings, murals, rooftops and a skyline, with a parkour route of ramps, crates, rails and rooftops.
7. **Lobby landmarks.** Walled FFA ring with barriers, gates and floodlights; a proper fenced training ground with targets; an ability workbench with real tools; new shop, match pads, plants and Christmas tree.
8. **All four maps in Blender.** Classroom, Living Room, Supermarket and Gym, remodeled one at a time. Furniture positions and collision stay close to today's so vaults and shots still work.
9. **Menus.** One system for every screen, in the bold outlined style of your Teleport picture: big Play button, clear order of importance, equal icon sizes and spacing. Your current icons stay, cleaned up to match. Checked on phone and controller too.
10. **Effects and animation.** Rebuild hit, charge, dash, pop, win and ability effects, then menu motion, then walking, running and vaulting.

## Agent teams
- At most 5 agents at once: style/materials, world, maps, menus, effects/animation. Ten at once hit your usage limit on Steezy Slopes.
- Only 2 Blender jobs and 1 Studio window at a time, because this Mac has 16 GB of memory.
- A separate review agent checks each step against your pictures using in-game screenshots and sends weak work back. I check its findings and run the existing tests before each commit.
- Speed target: 60 fps on this Mac and 30+ on a simulated phone. Only a real phone can confirm the second one.

## Risks
- About 13 GB of disk is free. I'd like 30 GB or more before the Blender work; you choose what to delete.
- Publishing is separate. Nothing goes live until you say so.

## Questions for you
1. Should the outdoor district **replace** the indoor lobby? I assume yes.
2. Is stylized with realistic materials right? Your notes ask for both "stylized" and "super realistic".
3. Your notes end mid-sentence at "the animations of the working". I read that as walking. Was there more?
4. Keep the Winter Cup and Christmas theme? I assume yes, as decorations that can be switched off later.

## Texture packs: check before every publish
Studio turns each SurfaceAppearance into its own uploaded TexturePack. Uploads are rate limited, and a surface without a pack can be blank for players although it looks right in Studio. After any kit rebuild: save, run `python3 tools/rebuild/pack_report.py` (must exit 0). If it does not, run `pack_skins.luau` with "retry", save and report again, then "share", save and report again.
