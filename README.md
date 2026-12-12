# Fishing Game

A colorful, Roblox-inspired 3D fishing adventure built with Godot 4.3 for Android.

## Implemented gameplay
- Six destinations with distinct terrain footprints and landmarks: Starter Island, Crystal Lake, Tropical Paradise, Frozen Arctic, Deep Sea, Ancient Ruins. Starter Island has been checked visually in rendered screenshots; the other five were not individually reviewed after the model overhaul.
- Third-person player using an animated CC0 character model (idle, walk, run, jump, cast and victory clips) holding a tiered fishing rod model.
- Multi-touch controls: bottom-left joystick, right-side camera drag, and action buttons (cast/hook, reel, jump, sprint, interact, boat). Verified with simulated touch events in `tests/test_controls.gd`; not yet verified on a physical device.
- Complete cast, bite, hook and reel state machine with line tension, cancellable bite timers and bait.
- 26 fish species across six locations; 22 use imported CC0 fish models (tinted, with visible mutation overlays). Snow crab, rock crab, jellyfish and swordfish use generated meshes. Rarity weights 60/25/10/4/0.9/0.1 percent.
- Inventory with lock, sell, sort (weight, value, rarity, name) and filter (rarity, locked, mutated), bestiary, quests, XP, rods, bait, location unlocks and travel.
- Shop button on the HUD (key H) reaching fish buyer, rods, bait, special items, boat shop, daily reward and achievements from anywhere. NPCs on Starter Island have short dialogue before opening their shop.
- Special items with real effects: Tackle Box (+4 slots), Lucky Charm (faster bites), Line Reinforcer (slower tension), Outboard Motor (faster boat). Boat paints are cosmetic.
- Ten achievements with coin rewards and a 7-step daily reward streak.
- Sound effects are synthesised WAV files in `assets/audio`; music and ambience are generated at runtime.
- Drivable boat with acceleration, steering, shore and pier collision.
- Time of day (morning, midday, sunset, night), clear/rain/fog/storm weather, Low/Medium/High graphics, animated translucent water with shore foam. Bloom is disabled.
- Settings for camera sensitivity, joystick size, button size and control opacity.
- JSON saves with atomic writes and a backup.

## Art scope
Models are CC0 assets from Quaternius and Kenney; see [assets/CREDITS.md](assets/CREDITS.md). Coral and crystals are still generated primitives. Fish models are static meshes with a runtime tail wag. The character pack has no fishing clips, so casting reuses a shoot clip and the rod pose is procedural. There are no jellyfish, crab, swordfish or true pufferfish models in the packs used.

## Open the project
1. Install Godot 4.x on a desktop computer.
2. Clone or download this repository.
3. Open the folder containing `project.godot` in Godot.
4. Press Play.

## Controls
- Desktop: WASD to move, Shift to sprint, Space to jump, E to interact, left mouse for the fishing and menu buttons.
- Android: left joystick to move, drag the right side to rotate the camera, and use the on-screen action buttons.
- Move onto the dock, tap **CAST**, wait for a bite, tap **HOOK**, then hold **REEL** to complete the reeling minigame.
