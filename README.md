# Fishing Game

A colorful, Roblox-inspired 3D fishing adventure built with Godot 4.3 for Android.

## Implemented gameplay
- Six destinations with distinct terrain footprints, shorelines, landmarks, and biome details: Starter Island, Crystal Lake, Tropical Paradise, Frozen Arctic, Deep Sea, and Ancient Ruins.
- Third-person character built from articulated body parts, with procedural idle, walk, cast, and reeling motion.
- Ground, dock, building, NPC, and boat collision shapes for a walkable world.
- A confirmed new-game flow and main menu with continue, settings, credits, and exit.
- Third-person movement, jumping, sprinting, a follow camera, and touchscreen joystick.
- Complete cast, bite, hook, and reeling state machine with fish resistance and line tension.
- Twenty-two data-driven fish species across six locations, with custom generated body silhouettes and fins, rarity effects, and ten mutation variants.
- Persistent inventory, equipped rod, bait inventory, coins, XP, level, bestiary, quests, records, and settings.
- Rod and bait shops, fish selling, inventory locks, collection progress, location unlocks, and travel.
- A controllable boat, day/night lighting, changing rain/fog weather, fishing events, ambient audio, music, and catch/cast cues.
- Mobile HUD and menus that scale from desktop to Android.
- Local JSON saving under Godot's `user://` storage.

## Art scope
Worlds and fish are generated at runtime from custom mesh geometry and stylized scene elements. They are not imported, hand-authored production art assets; the generated layouts now use distinct shapes and landmarks rather than repeating one island arrangement.

## Open the project
1. Install Godot 4.x on a desktop computer.
2. Clone or download this repository.
3. Open the folder containing `project.godot` in Godot.
4. Press Play.

## Controls
- Desktop: WASD to move, Shift to sprint, Space to jump, E to interact, left mouse for the fishing and menu buttons.
- Android: left joystick to move, drag the right side to rotate the camera, and use the on-screen action buttons.
- Move onto the dock, tap **CAST**, wait for a bite, tap **HOOK**, then hold **REEL** to complete the reeling minigame.
