# DON'T DROP IT! — Complete Gameplay and Visual Overhaul

Act as a senior Roblox game developer, 3D environment artist, animator, UI designer, and gameplay engineer. Completely improve my existing Roblox game, DON'T DROP IT!, without removing its core gameplay or unnecessarily rebuilding working systems.

Inspect the existing project before making changes. Identify unfinished mechanics, poor-quality assets, inconsistent interfaces, animation problems, and performance issues.

The goal is to make this feel like a professionally developed Roblox party game rather than an early-stage prototype.

## 1. Art Direction

Create a premium, bubbly, stylized 3D cartoon aesthetic.

- Rounded edges and smooth silhouettes.
- Soft, slightly exaggerated proportions.
- Glossy balloons and plastic-like materials.
- Vibrant but carefully coordinated colors.
- Soft shadows and ambient lighting.
- Chunky, rounded typography.
- Playful environmental details.
- Squash-and-stretch animations.
- Smooth transitions throughout the game.

Take visual inspiration from Fall Guys, Stumble Guys, and polished Nintendo party games while maintaining an original identity.

Avoid generic rectangular interfaces, excessively realistic textures, harsh lighting, empty environments, and models that look like unfinished collections of basic Roblox parts.

## 2. Lighting Overhaul

Completely redesign the lighting to make environments feel warm, colorful, and dimensional.

Use the following as initial settings and adjust them based on actual gameplay appearance:

- GlobalShadows: Enabled
- Brightness: 2.5
- ClockTime: 14
- ExposureCompensation: 0.1
- EnvironmentDiffuseScale: 0.6
- EnvironmentSpecularScale: 0.8
- ShadowSoftness: 0.4

Use Roblox's highest appropriate supported lighting quality.

Add carefully tuned post-processing effects:

- Subtle bloom on bright objects.
- Warm color correction.
- Slightly increased saturation.
- Soft atmospheric lighting.
- Natural-looking sunlight through windows.
- Gentle reflections on balloons and polished surfaces.

Avoid excessive bloom, heavy fog, overly dark shadows, and depth-of-field effects that interfere with gameplay.

Every map should have its own lighting atmosphere while maintaining a consistent art style.

## 3. Balloon Redesign

The balloon is the most important visual object in the entire game. Make it exceptionally polished.

Create a balloon with:

- Smooth, rounded geometry.
- A slightly exaggerated inflated shape.
- Glossy highlights.
- Subtle material reflections.
- A small tied knot.
- A gently animated string.
- Slight deformation when struck.
- Smooth rotation and wobbling during flight.
- Multiple unlockable colors and patterns.

When struck, the balloon should briefly squash before returning to its original shape.

Add a subtle outline or visibility indicator when the balloon is obscured by environmental objects.

The balloon should never look like a plain floating sphere.

## 4. Gameplay Improvements

Preserve the core mechanic of players taking turns hitting a balloon and preventing it from touching the ground.

Improve the gameplay so it feels responsive, skill-based, unpredictable, and satisfying.

Players should be able to:

- Freely control their camera.
- Move around the environment naturally.
- Aim using their camera direction.
- Hold the hit button to charge their hit.
- Release the button to strike the balloon.
- Perform soft taps, medium hits, and powerful strikes.
- Navigate obstacles using smooth movement and vaulting.

Make balloon movement feel light and floaty while remaining predictable enough for skilled players.

Include subtle air resistance, momentum, natural deceleration, and believable environmental bounces.

Prevent excessive randomness, unreliable hit detection, and frustrating network-related misses.

Gradually increase round difficulty as the match progresses.

## 5. Power Meter

Create a polished, animated power meter that appears when the player charges a hit.

The meter should have:

- A thick pill-shaped container.
- Green for gentle hits.
- Yellow for medium hits.
- Orange for strong hits.
- Red for maximum power.
- A smoothly animated indicator.
- A subtle glowing effect.
- A satisfying pulse when fully charged.
- Clear labels or icons that communicate power.

Position it near the bottom-center of the screen without obstructing the balloon.

Make it responsive to desktop, mobile, and controller inputs.

## 6. Character Animations

Replace stiff or generic animations with expressive, high-quality movement.

Create or integrate properly licensed, rig-compatible animations for:

- Idle
- Walking
- Running
- Sprinting
- Jumping
- Landing
- Vaulting over furniture
- One-handed balloon taps
- Underhand balloon hits
- Overhead balloon hits
- Powerful charged hits
- Victory celebrations
- Disappointed reactions

Use animation blending and procedural adjustments where appropriate.

Characters should lean slightly when changing directions, naturally follow through after hits, and react to the strength of their swings.

Synchronize the balloon impact with the correct animation frame.

Do not invent animation asset IDs or claim an animation has been imported if it has not.

## 7. Map and Environment Design

Redesign the existing classroom map into a colorful, oversized cartoon environment.

Include:

- Rounded desks and chairs.
- Colorful backpacks.
- Detailed bookshelves.
- Oversized pencils and school supplies.
- Bulletin boards with playful original graphics.
- Large windows with warm sunlight.
- Smooth flooring.
- Rounded doorframes.
- Plants and small decorative objects.
- Vaultable furniture.
- Clearly readable collision boundaries.

The environment should feel intentionally designed rather than randomly filled with props.

Maintain open movement routes while introducing obstacles that create interesting balloon trajectories.

Additional map concepts:

- Toy bedroom
- Indoor playground
- Colorful cafeteria
- Supermarket
- Arcade
- Backyard party
- Giant playroom

Each map should introduce different layouts and gameplay opportunities without sacrificing readability.

## 8. Complete UI Redesign

Create a cohesive, bubbly UI design system.

Use:

- Rounded pill-shaped buttons.
- Thick, friendly typography.
- Soft drop shadows.
- Subtle gradients.
- White highlights.
- Colorful icons.
- Layered panels.
- Generous spacing.
- Smooth button animations.

Use a rounded font such as Fredoka or an appropriate supported equivalent.

Suggested color palette:

- Sky blue: #70CFFF
- Bubblegum pink: #FF86B7
- Lavender: #AD91FF
- Lemon yellow: #FFE477
- Mint green: #79E6B2
- Cream white: #FFF8EC
- Dark purple text: #34304F

Avoid making every element equally colorful. Use a consistent neutral base with accent colors for important actions.

Redesign the following interfaces:

- Main menu
- Play button
- Currency display
- Shop
- Balloon inventory
- Ability inventory, if supported
- Settings
- Round timer
- Turn indicator
- Power meter
- Player leaderboard
- Spectator interface
- Victory screen
- Elimination screen
- Rewards screen

Keep the gameplay HUD minimal. Players should be looking at the balloon, not constantly reading interface elements.

## 9. UI Animations

Every important interaction should have satisfying feedback.

- Buttons expand slightly when hovered.
- Buttons compress when clicked.
- Menus appear with spring-like transitions.
- Currency counters animate when increased.
- Reward cards bounce into position.
- Turn indicators slide smoothly into view.
- Victory text appears with a playful pop.
- Notifications disappear smoothly.

Use TweenService and reusable animation utilities. Avoid excessive movement or effects that distract during competitive gameplay.

## 10. Visual Effects and Game Feel

Add polished visual feedback to balloon interactions.

Gentle hit:
- Small white impact ring.
- Soft pop sound.
- Minimal particles.

Medium hit:
- Larger impact ring.
- Brief balloon deformation.
- Small colorful particles.

Powerful hit:
- Stylized starburst.
- Short motion trail.
- Stronger impact sound.
- Very subtle camera feedback.

Balloon approaching the ground:
- Visible danger indicator.
- Gradually intensifying audio cue.
- Clear ground shadow.

Round victory:
- Confetti.
- Bouncing victory text.
- Celebratory character animations.
- Animated rewards.

Keep effects short and readable. Never allow particles to completely obscure the balloon.

## 11. Audio Design

Create a cohesive playful soundscape.

Include soft rubbery balloon impacts, charging sounds, button clicks, footsteps, landing sounds, victory jingles, countdown sounds, and subtle environmental ambience.

Make powerful hits sound different from gentle taps.

Add separate volume controls for music and sound effects.

Use only original or appropriately licensed audio.

## 12. Camera and Movement

Maintain a freely controllable third-person camera.

Improve camera smoothing, collision handling, zoom behavior, and movement responsiveness.

Do not lock the camera to the balloon or force players into a fixed viewing angle.

Add optional subtle camera feedback for powerful hits, with an option to disable it.

Ensure players can move around desks, chairs, and other obstacles without getting unnecessarily stuck.

## 13. Multiplayer and Performance

Make the game feel consistent across different devices and network conditions.

- Use server-authoritative hit validation.
- Smoothly interpolate balloon movement.
- Prevent duplicate hits and invalid remote requests.
- Optimize particle emitters.
- Reuse assets where appropriate.
- Avoid unnecessary per-frame calculations.
- Optimize map geometry and collision meshes.
- Support mobile, desktop, and controller controls.
- Ensure UI scales correctly across screen sizes.

Target smooth gameplay at 60 FPS on capable devices while maintaining playable performance on lower-end devices.

## 14. Implementation Requirements

Do not simply describe improvements. Implement them in the existing project wherever possible.

Before modifying files, inspect the existing architecture and identify reusable systems.

Use the supplied reference images as the visual quality target, not as flat backgrounds or substitutes for actual 3D assets.

Do not use basic placeholder geometry for important finished assets.

If a high-quality asset requires external modeling, animation authoring, or manual Roblox Studio work, clearly identify that limitation and provide the necessary implementation instructions.

Test all accessible systems after modifying them.

At completion, provide:

- A summary of implemented changes.
- A list of modified files.
- Any assets requiring manual import.
- Any remaining bugs or limitations.
- Testing results.
- Instructions for opening and testing the updated game.

The finished game should feel colorful, energetic, polished, responsive, and instantly recognizable as DON'T DROP IT!