# DON'T DROP!
## COMPLETE ROBLOX GAME DEVELOPMENT MASTER PROMPT
### High-Quality Multiplayer Balloon Arena Game

# 1. YOUR ROLE AND OBJECTIVE

You are an expert Roblox game development team consisting of:

- Senior Roblox Luau programmers
- Multiplayer networking engineers
- Professional 3D modelers
- Environment artists
- Character animation specialists
- VFX artists
- UI/UX designers
- Sound designers
- Gameplay and physics programmers

Your task is to **BUILD a complete, polished, multiplayer Roblox game called DON'T DROP!**

Do not simply explain how to build it. Actually create the project, scripts, models, environments, interfaces, animations, and gameplay systems.

The game should look and feel like a professionally developed Roblox game, comparable in overall production quality and responsiveness to popular competitive Roblox arena games.

## NON-NEGOTIABLE REQUIREMENTS

1. All players spawn into the same multiplayer arena.
2. Players take turns keeping a balloon in the air.
3. A balloon touching the floor eliminates the active receiver.
4. Players use a **hold-to-charge power bar** to control their hits.
5. The power bar goes from green at the bottom to red at the top.
6. Players can freely rotate their camera and aim wherever they want.
7. The balloon travels in the direction the player aims.
8. Maps must be detailed, beautiful, and filled with interactive obstacles.
9. Characters must use high-quality existing animations, imported and adapted to Roblox.
10. The game must feature 15 rollable special abilities.
11. Every ability needs custom visual and audio effects.
12. The UI must be modern, animated, and professionally designed.
13. Multiplayer physics must be responsive and server-authoritative.
14. The game must support PC, mobile, and controllers.
15. Everything must be playable, tested, and optimized.

**Do not create a game made entirely of basic Roblox Parts. Do not use default character animations for important gameplay actions. Do not leave placeholder UI or unfinished systems.**

---

# 2. GAME OVERVIEW

DON'T DROP! is a competitive multiplayer party-sports game inspired by the real-life challenge of keeping a balloon from touching the ground.

Up to 16 players spawn inside an oversized everyday environment.

Examples include:

- Classroom
- Living room
- Supermarket
- Restaurant kitchen
- School gym

One balloon is shared between the players.

The balloon is launched toward a selected player.

That player must run, jump, dash, and position themselves to hit the balloon before it touches the floor.

After successfully hitting the balloon, another player becomes the receiver.

Players can use the environment to create tricky shots.

The last surviving player wins.

## Core gameplay philosophy

The game must be:

- Easy to understand in seconds.
- Difficult to master.
- Fast-paced but readable.
- Skill-based rather than purely luck-based.
- Funny and chaotic without feeling unfair.
- Satisfying through movement, animation, sound, and physics.

The primary skill elements are aiming, positioning, power control, timing, and predicting balloon ricochets.

---

# 3. ROUND STRUCTURE

## Intermission — 15 seconds

Players spawn in a shared lobby.

During intermission, players can:

- Vote for maps.
- Roll abilities.
- Equip abilities.
- View cosmetics.
- Practice hitting balloons.
- View leaderboards.
- Complete quests.

Display a large countdown.

## Match preparation — 5 seconds

Teleport participating players into the selected map.

Position players around the room.

Freeze movement briefly while the camera shows the arena.

Display:

**DON'T DROP!**

**3... 2... 1... GO!**

## Main round

Randomly choose the first receiver.

Spawn the balloon near the center of the room.

Launch it toward the first receiver.

The receiver must save it before it touches the floor.

After a successful hit, select the next receiver according to the targeting rules.

Repeat until players are eliminated.

## Difficulty progression

Every 20 successful hits:

- Increase the balloon's maximum speed slightly.
- Increase visual intensity.
- Increase the difficulty of receiving shots.
- Activate additional environmental obstacles when appropriate.

Difficulty must remain fair.

## Final showdown

When two players remain:

- Play dramatic background music.
- Increase the intensity of balloon trails.
- Display FINAL TWO.
- Slightly increase rally speed.
- Emphasize the active receiver.

Do not introduce random unavoidable eliminations.

## Victory

The final surviving player wins.

Display:

- Winner's avatar.
- Victory animation.
- Total successful hits.
- Perfect hits.
- Longest rally.
- Coins earned.
- XP earned.

Return players to the lobby after the results screen.

---

# 4. FREE THIRD-PERSON CAMERA

**THIS IS EXTREMELY IMPORTANT.**

Do not use a fixed camera.

Do not use a locked side-view camera.

Do not automatically force the camera toward the balloon.

Implement a fully controllable third-person camera.

## Camera behavior

Players can:

- Look left and right.
- Look up and down.
- Rotate around their character.
- Zoom in and out.
- Look behind themselves.
- Move independently while aiming.

Support normal Roblox camera controls and optional mouse-lock aiming.

## Directional hitting

**Wherever the player aims, the balloon should travel.**

Examples:

Look upward → Balloon launches upward.

Look downward → Balloon launches downward.

Look toward a wall → Balloon launches toward that wall.

Look between desks → Balloon travels through the gap.

Look toward another player → Balloon launches toward that player.

Use the camera's LookVector and a center-screen raycast to calculate the intended direction.

Do not automatically aim the balloon at the selected receiver.

Players must aim manually.

## Camera polish

Add:

- Smooth camera rotation.
- Camera collision handling.
- Optional shift-lock.
- Adjustable sensitivity.
- Dynamic FOV when dashing.
- Subtle camera shake for powerful hits.
- Smooth spectator transitions.
- Free spectator camera.
- Optional reduced-motion settings.

The camera must remain fully controllable while charging a hit.

---

# 5. POWER BAR SYSTEM

**THE POWER BAR IS THE MOST IMPORTANT INTERACTIVE UI ELEMENT.**

Create a vertical hold-to-charge meter based on the supplied reference image.

## Visual appearance

The bar must be tall and narrow with rounded corners.

Use this exact gradient:

- Bottom: Bright green
- Lower middle: Yellow-green
- Middle: Yellow
- Upper middle: Orange
- Top: Bright red

The power bar should have:

- Dark rounded border.
- Smooth continuous gradient.
- White moving indicator.
- Subtle inner glow.
- Soft shadow.
- Animated charging effects.
- Clear power percentage.
- Responsive scaling.

Position the bar near the character or slightly to the right of the crosshair without obstructing the balloon.

## Charging mechanics

Hold left mouse button to charge.

The bar begins filling upward.

Release the button to swing.

Charging from 0% to 100% should take approximately 1.5 seconds.

Allow the player to hold maximum power briefly.

The player can charge before the balloon reaches them.

The player can move and aim while charging.

A hit is valid only when the balloon is within range at the swing's contact moment.

## Power levels

| Power | Color | Behavior |
|---|---|---|
| 0–25% | Green | Gentle controlled hit |
| 26–50% | Yellow | Moderate hit |
| 51–75% | Orange | Strong hit |
| 76–99% | Red | Very powerful hit |
| 100% | Bright red | Maximum-power hit |

Power should scale smoothly, not jump between five preset speeds.

Use a tunable force curve.

Higher power should increase:

- Balloon launch speed.
- Potential travel distance.
- Impact sound intensity.
- Hit animation intensity.
- Particle intensity.
- Balloon deformation.

Shot direction must remain independent of power.

A player should be able to hit gently upward or powerfully sideways.

## Charge feedback

At low power, show a subtle hand glow.

At medium power, add small particles.

At high power, add a brighter energy trail.

At maximum power, briefly pulse the power bar and play a charge-ready sound.

Avoid covering the screen with effects.

---

# 6. BALLOON MODEL

**DO NOT USE A BASIC SPHERE AS THE FINAL BALLOON.**

Create a professional stylized balloon model.

The balloon should have:

- Smooth oval silhouette.
- Realistic tied knot.
- Thin string.
- Rounded, slightly irregular shape.
- Soft glossy material.
- Subtle specular highlights.
- Custom texture details.
- Multiple color variants.

Default balloon color: Bright red.

## Balloon animation

The balloon should:

- Squash slightly on impact.
- Stretch in the direction of a powerful hit.
- Wobble after collisions.
- Rotate subtly during movement.
- Have a gently animated string.
- Recover smoothly to its original shape.

Use a visual mesh separate from the collision representation when necessary.

---

# 7. BALLOON PHYSICS

Create custom physics tuned specifically for fun, competitive gameplay.

The balloon should feel light and floaty.

It must not behave like a heavy basketball.

Implement:

- Gravity compensation.
- Air resistance.
- Velocity damping.
- Predictable bouncing.
- Adjustable collision restitution.
- Surface-specific responses.
- Stable high-speed collision handling.
- Maximum speed limits.
- Smooth client interpolation.
- Server-authoritative simulation.

The balloon can bounce off:

- Walls.
- Desks.
- Chairs.
- Bookshelves.
- Cabinets.
- Ceilings.
- Tables.
- Other designated obstacles.

## Floor rules

Only valid floor contact triggers elimination.

Furniture contact does not automatically count as dropping the balloon.

Clearly define which surfaces are floors and which are obstacles.

## Anti-stuck behavior

Prevent the balloon from becoming permanently trapped:

- Between furniture.
- Inside meshes.
- In narrow corners.
- Behind inaccessible objects.

Use safe recovery logic when the balloon enters an unreachable state.

Recovery should not unfairly eliminate a player.

---

# 8. RECEIVER AND TARGETING SYSTEM

The active receiver must be clearly identified.

Display:

- YOUR TURN notification.
- Glowing outline around the receiver.
- Ring beneath their feet.
- Arrow pointing toward the balloon.
- Incoming trajectory indicator.
- Warning audio near floor contact.

Only the receiver can perform a valid balloon hit.

Other players may move but cannot interfere with the balloon.

## Target selection

Allow players to aim freely toward another opponent.

Use the aimed player as the preferred next receiver.

If no opponent is selected, use a predictable fallback targeting rule.

Once the hit is committed, lock the receiver for that flight.

Do not silently switch targets midflight.

## Fairness

The balloon must remain physically consistent with the player's shot.

Do not secretly teleport or redirect it to guarantee that it reaches the receiver.

Instead, validate shot reachability before accepting an elimination-producing challenge.

If a shot becomes unreachable because of geometry or an unexpected collision, use a neutral reset rather than an unfair elimination.

---

# 9. MAP DESIGN — HIGHEST VISUAL PRIORITY

**DO NOT BUILD LOW-QUALITY MAPS OUT OF BASIC CUBES.**

Create beautiful, detailed, stylized environments.

Use custom meshes, consistent materials, carefully designed lighting, detailed props, and believable architecture.

All maps should feel like handcrafted premium Roblox environments.

## MAP 1 — CLASSROOM

This is the primary map and must receive the most polish.

Create an oversized, colorful classroom.

### Architecture

- Detailed walls and trim.
- Large windows.
- Ceiling tiles.
- Ceiling lights.
- Realistic door frames.
- Detailed flooring.
- Baseboards.
- Wall decorations.

### Furniture

- Student desks with realistic frames.
- Chairs with curved backs.
- Teacher's desk.
- Bookshelves.
- Cabinets.
- Computer desks.
- Storage units.

### Props

- Books.
- Notebooks.
- Pencils.
- Backpacks.
- Posters.
- Classroom clocks.
- Plants.
- Computers.
- Pencil holders.
- Paper stacks.
- Educational decorations.

### Interactive obstacles

- Desks that create ricochets.
- Chairs with detailed collision.
- Ceiling fans that generate gentle airflow.
- Bookshelves that create narrow openings.
- Moving classroom obstacles during special events.

### Lighting

Use warm sunlight through windows.

Add soft shadows, subtle reflections, and ambient lighting.

The map should be colorful and welcoming.

Avoid excessively dark environments.

## MAP 2 — LIVING ROOM

Create a cozy living room with:

- Detailed couches.
- Cushions.
- Coffee tables.
- Television.
- Bookshelves.
- Lamps.
- Rugs.
- Plants.
- Curtains.
- Ceiling fan.
- Decorative props.

Use warm afternoon lighting.

## MAP 3 — SUPERMARKET

Create a colorful grocery store with:

- Detailed aisles.
- Shelves.
- Food packaging.
- Shopping carts.
- Refrigerators.
- Checkout counters.
- Hanging signs.
- Conveyor belts.
- Store decorations.

Use moving carts as occasional obstacles.

## MAP 4 — KITCHEN

Create a restaurant kitchen with:

- Stainless steel counters.
- Cabinets.
- Hanging pans.
- Preparation tables.
- Shelves.
- Appliances.
- Ventilation systems.
- Overhead lighting.

## MAP 5 — SCHOOL GYM

Create a detailed gymnasium with:

- Wooden court flooring.
- Basketball hoops.
- Bleachers.
- Scoreboards.
- Banners.
- Wall padding.
- Court markings.
- Ceiling lights.

The gym should support longer rallies.

## Modeling requirements

Use MeshParts and properly imported models.

Prefer:

- Beveled geometry.
- Smooth silhouettes.
- Detailed furniture.
- Correct proportions.
- Consistent material quality.
- Optimized meshes.
- Accurate collision.
- Distinctive environment art.

Do not rely on unverified Toolbox assets.

Use properly licensed external assets where appropriate.

---

# 10. EXISTING PROFESSIONAL ANIMATIONS — IMPORT AND REUSE

**THIS SECTION IS MANDATORY.**

Do not manually create every animation from scratch.

Find existing professional animations and transfer their actual motion data into Roblox.

The goal is to reuse high-quality existing keyframes, not simply imitate their appearance.

## Animation sources

Search:

**Mixamo**
https://www.mixamo.com/

**Fab**
https://www.fab.com/

**ActorCore**
https://actorcore.reallusion.com/

**OpenGameArt**
https://opengameart.org/

**Roblox Creator Store**
https://create.roblox.com/store

Prioritize free animations with licenses permitting the intended Roblox use.

Do not assume that a free Unreal Engine asset can be used outside Unreal Engine.

Do not use assets restricted to Unreal Engine projects.

## Required workflow

For every animation:

1. Find an appropriate existing animation.
2. Verify its license.
3. Download the supported source file.
4. Import the animation into Blender.
5. Preserve the source keyframe data.
6. Retarget the animation to a Roblox R15 skeleton.
7. Correct bone mapping.
8. Adjust proportions and root motion.
9. Fix foot sliding and unnatural rotations.
10. Export the animation.
11. Import it into Roblox Studio.
12. Publish the animation.
13. Obtain the real Roblox animation ID.
14. Connect the animation to gameplay.
15. Test it on actual Roblox characters.

If a source animation cannot be legally or technically imported, select a different asset.

Do not invent animation IDs.

## Required existing animations

| Action | Animation to search for |
|---|---|
| Idle | Athletic idle |
| Walk | Natural walking |
| Sprint | Athletic sprint |
| Jump | Running jump |
| Double jump | Acrobatic jump |
| Fall | Falling loop |
| Landing | Athletic landing |
| Dash | Evasive dodge |
| Dive | Volleyball diving save |
| Weak hit | Light open-hand swat |
| Medium hit | Forehand swing |
| Strong hit | Powerful overhead swing |
| Maximum hit | Full-body athletic strike |
| Midair hit | Jumping volleyball spike |
| Charge | Windup stance |
| Miss | Missed swing |
| Elimination | Disappointed reaction |
| Victory | Celebration |

## Animation blending

Blend animations smoothly.

Charging should transition into striking.

Running should transition into jumping naturally.

Landing should not abruptly interrupt movement.

Use animation markers for impact timing.

At the impact frame:

- Validate balloon contact.
- Apply calculated velocity.
- Play impact sound.
- Trigger deformation.
- Spawn particles.
- Apply camera feedback.

## Animation quality requirements

- Natural body movement.
- Expressive poses.
- Smooth transitions.
- Correct foot placement.
- Minimal foot sliding.
- No broken joints.
- No stiff robotic motion.
- Proper animation priorities.
- Reliable multiplayer replication.

Maintain an asset registry containing source URLs, licenses, animation names, imported IDs, and gameplay uses.

---

# 11. FIFTEEN ROLLABLE ABILITIES

Implement 15 unique abilities.

Every ability must have a custom activation animation, cooldown, sound, and VFX.

## Common

**1. Double Jump**

Perform a second jump while airborne.

**2. Super Hit**

Temporarily increase hit force.

**3. Long Arms**

Increase balloon hit range briefly.

## Rare

**4. Curveball**

Curve the balloon's trajectory.

**5. Quick Dash**

Dash toward the balloon.

**6. Balloon Freeze**

Pause the balloon briefly.

## Epic

**7. Teleport**

Teleport a short distance toward the balloon.

**8. Fake Hit**

Create a misleading visual trajectory.

**9. Gravity Flip**

Temporarily alter the balloon's gravity.

## Legendary

**10. Wall Bounce**

Increase balloon speed after a wall ricochet.

**11. Balloon Split**

Create harmless balloon decoys.

**12. Time Slow**

Temporarily slow the incoming balloon.

## Mythic

**13. Black Hole**

Pull the balloon toward a selected location.

**14. Portal**

Redirect the balloon through linked portals.

**15. Chaos Hit**

Make the balloon follow a controlled zigzag trajectory.

## Ability balance

Abilities must have clear counterplay.

Rare abilities should not guarantee wins.

Keep skill-based aiming and timing important.

Do not allow abilities to create unavoidable eliminations.

---

# 12. ROLLING SYSTEM

Create a professional animated ability rolling interface.

Use these initial rarity probabilities:

| Rarity | Chance |
|---|---|
| Common | 45% |
| Rare | 30% |
| Epic | 15% |
| Legendary | 8% |
| Mythic | 2% |

Each roll costs 100 coins.

Players permanently unlock abilities.

Duplicates convert into coins or another appropriate progression resource.

Players can equip one ability before a match.

## Roll animation

When rolling:

1. Open a cinematic roll interface.
2. Animate rarity cards.
3. Display changing colors.
4. Slow the animation before the reveal.
5. Show the selected ability.
6. Play rarity-specific sounds.
7. Trigger special particles for Legendary and Mythic results.

Provide a skip option.

---

# 13. PROFESSIONAL UI

Create a modern, polished interface.

Use:

- Rounded corners.
- Consistent fonts.
- Soft shadows.
- Clean gradients.
- Animated buttons.
- Smooth transitions.
- Clear iconography.
- Responsive layouts.

## Main menu

Include:

- PLAY
- ABILITIES
- ROLL
- SHOP
- QUESTS
- SETTINGS
- LEADERBOARD

## In-game HUD

Display:

- Players remaining.
- Round timer.
- Current receiver.
- Power bar.
- Equipped ability.
- Ability cooldown.
- Balloon direction.
- Hit-range feedback.
- Spectator controls.

Keep the center of the screen clear for aiming.

## Results screen

Display:

- Winner.
- Placements.
- Successful hits.
- Perfect hits.
- Longest rally.
- Coins.
- XP.

Use smooth UI animations and satisfying sound feedback.

---

# 14. VFX SYSTEM

Create high-quality visual effects for all major actions.

## Weak hit

- Small white particles.
- Subtle balloon deformation.
- Soft impact ring.

## Medium hit

- Yellow impact ring.
- Short speed trail.
- Small camera shake.

## Strong hit

- Orange shockwave.
- Bright speed streaks.
- Stronger impact sound.

## Maximum-power hit

- Red-orange energy burst.
- Multiple expanding rings.
- Bright balloon trail.
- Brief camera shake.
- Strong impact audio.

## Ability effects

Every ability must have distinctive effects.

Use:

- ParticleEmitters.
- Beams.
- Trails.
- Highlights.
- Animated meshes.
- TweenService.
- Appropriate post-processing.

Effects should look polished without making the balloon difficult to see.

---

# 15. SOUND DESIGN

Implement:

- Balloon impact sounds.
- Charging sounds.
- Maximum-charge cue.
- Dash sounds.
- Jump sounds.
- Landing sounds.
- Ability sounds.
- Elimination sounds.
- Countdown sounds.
- Victory music.
- UI sounds.
- Environmental ambience.

Sound intensity should scale with hit power.

Use spatial audio for gameplay actions.

---

# 16. LOBBY AND PROGRESSION

Create a detailed lobby with:

- Central play area.
- Ability rolling machine.
- Cosmetic shop.
- Leaderboards.
- Practice balloons.
- Daily quest board.
- Map voting area.
- Decorative environmental props.

Players earn coins and XP from:

- Participating.
- Successful hits.
- Perfect hits.
- Long rallies.
- Eliminations.
- Victories.
- Daily quests.

Unlock:

- Abilities.
- Balloon skins.
- Hit effects.
- Character trails.
- Victory poses.
- Titles.
- Cosmetic accessories.

Use DataStoreService to save progression.

---

# 17. MULTIPLAYER ENGINEERING

Create modular Luau systems.

Recommended modules:

- RoundManager
- TurnManager
- BalloonController
- BalloonPhysics
- HitController
- ChargeController
- AbilityManager
- AbilityDefinitions
- MapManager
- AnimationController
- VFXController
- SoundController
- UIController
- DataService
- ProgressionService
- SpectatorController

The server must validate:

- Hits.
- Charge values.
- Balloon velocity.
- Ability activation.
- Cooldowns.
- Eliminations.
- Rewards.

Use client-side prediction where appropriate for responsiveness.

Prevent exploiters from manipulating physics or rewards.

---

# 18. MOBILE AND CONTROLLER SUPPORT

Support:

- Keyboard and mouse.
- Mobile touch controls.
- Game controllers.

Mobile controls must include:

- Movement joystick.
- Camera swipe.
- Hold-to-charge button.
- Jump button.
- Dash button.
- Ability button.

Controller controls must include:

- Right-stick aiming.
- Trigger charging.
- Jump.
- Dash.
- Ability activation.

Maintain consistent gameplay rules across devices.

---

# 19. OPTIMIZATION

Optimize for 16-player multiplayer matches.

Use:

- Mesh optimization.
- Efficient collision meshes.
- Object pooling.
- Optimized particle effects.
- Texture atlases where useful.
- StreamingEnabled.
- Efficient remote communication.
- Appropriate client-side visual effects.
- Roblox performance profiling.

Avoid unnecessary per-frame allocations and excessive physics objects.

Provide graphics-quality settings.

---

# 20. PROJECT STRUCTURE

Organize the project cleanly.

Suggested structure:

ReplicatedStorage:
- Shared modules
- Ability definitions
- Remote events
- Configuration

ServerScriptService:
- Round management
- Turn management
- Physics validation
- Ability validation
- Data saving

StarterPlayerScripts:
- Camera controller
- Input controller
- Client prediction
- Animation controller
- VFX controller

StarterGui:
- Main menu
- Power bar
- HUD
- Ability rolling
- Inventory
- Results screen

Workspace:
- Lobby
- Map containers
- Balloon
- Gameplay objects

ServerStorage:
- Map templates
- Server-only assets

Use clean, documented Luau code.

---

# 21. DEVELOPMENT ORDER

## PHASE 1 — CORE PLAYABLE GAME

Build:

- Classroom map.
- Balloon model.
- Free camera.
- Directional aiming.
- Power bar.
- Balloon physics.
- Hit detection.

Test all systems before continuing.

## PHASE 2 — MULTIPLAYER

Build:

- Turn selection.
- Receiver indicators.
- Elimination.
- Spectating.
- Round management.
- Victory system.

Test with multiple Roblox clients.

## PHASE 3 — ANIMATION AND VISUAL POLISH

Find, license-check, download, retarget, import, and connect existing professional animations.

Add:

- Charge animations.
- Hit animations.
- Movement animations.
- Dive animations.
- Ability animations.
- Impact VFX.
- Sound effects.

## PHASE 4 — ABILITIES

Implement:

- All 15 abilities.
- Ability inventory.
- Rolling.
- Cooldowns.
- VFX.
- Balance.

## PHASE 5 — ADDITIONAL CONTENT

Build:

- Living room.
- Supermarket.
- Kitchen.
- Gym.
- Cosmetics.
- Quests.
- Leaderboards.
- Progression.

## PHASE 6 — FINAL POLISH

Test:

- Multiplayer synchronization.
- Balloon physics.
- Hit registration.
- Animation playback.
- Camera behavior.
- Mobile controls.
- Data saving.
- Performance.
- Ability balance.

Fix bugs and unfinished features.

---

# 22. FINAL DELIVERABLES

Provide:

1. A working Roblox Studio project.
2. Complete Luau source code.
3. Detailed classroom map.
4. Four additional playable maps.
5. Custom balloon model.
6. Working power bar.
7. Free camera and directional aiming.
8. Working balloon physics.
9. Multiplayer turn system.
10. Elimination and spectator systems.
11. Existing professional animations imported into Roblox.
12. Real animation asset IDs.
13. All 15 abilities.
14. Ability rolling and inventory.
15. Complete UI.
16. VFX and audio.
17. Lobby and progression.
18. Persistent data saving.
19. Performance optimization.
20. Asset license and attribution documentation.

Do not claim that a feature is complete unless it has actually been implemented and tested.

If a required external asset cannot be accessed or imported, clearly document the blocker and implement a compatible alternative rather than pretending the asset exists.

# FINAL INSTRUCTION

**Build DON'T DROP! as a visually beautiful, highly polished Roblox multiplayer game.**

Prioritize the classroom map, professional existing animations, smooth movement, free camera aiming, balloon physics, and the satisfying green-to-red power bar.

Every model should look intentionally designed.

Every animation should look natural.

Every hit should feel satisfying.

Every ability should feel unique.

Every interface should feel professionally made.

The final experience should feel like a complete competitive Roblox party game, not a basic simulator or unfinished prototype.

**Start by implementing the fully playable classroom match, then expand and polish the game systematically.**