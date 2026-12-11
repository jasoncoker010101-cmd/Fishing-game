# Fishing Game

A colorful, Roblox-inspired 3D fishing adventure built with Godot 4.3 for Android.

## Implemented gameplay
- Procedural Starter Island with animated ocean, dock, shops, trees, palms, NPC figures, and fishing areas.
- Third-person CharacterBody3D player with smooth movement, jumping, sprinting, a follow camera, and touchscreen joystick.
- Complete cast, bite, hook, and reeling state machine with fish resistance and line tension.
- Twelve data-driven fish species across all rarity tiers, weight ranges, rarity effects, and ten mutation variants.
- Persistent inventory, equipped rod, bait inventory, coins, XP, level, bestiary, quests, records, and settings.
- Rod and bait shops, fish selling, inventory locks, collection progress, and location unlock UI.
- Mobile HUD and menus that scale from desktop to Android.
- Local JSON saving under Godot's `user://` storage.

## Open the project
1. Install Godot 4.x on a desktop computer.
2. Clone or download this repository.
3. Open the folder containing `project.godot` in Godot.
4. Press Play.

## Controls
- Desktop: WASD to move, Shift to sprint, Space to jump, E to interact, left mouse for the fishing and menu buttons.
- Android: left joystick to move, drag the right side to rotate the camera, and use the on-screen action buttons.
- Move onto the dock, tap **CAST**, wait for a bite, tap **HOOK**, then hold **REEL** to complete the reeling minigame.
