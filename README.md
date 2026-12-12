# Fishing Game

A colorful, Roblox-inspired 3D fishing adventure built with Godot 4.3 for Android.

## Implemented gameplay
- Six destinations with distinct terrain footprints and landmarks: Starter Island, Crystal Lake, Tropical Paradise, Frozen Arctic, Deep Sea, Ancient Ruins. Starter Island has been checked visually in rendered screenshots; the other five were not individually reviewed after the model overhaul.
- Third-person player using an animated CC0 character model (idle, walk, run, jump, cast and victory clips) holding a tiered fishing rod model.
- Multi-touch controls: bottom-left joystick, right-side camera drag, and action buttons (cast/hook, reel, jump, sprint, interact, boat). Verified with simulated touch events in `tests/test_controls.gd`; not yet verified on a physical device.
- Complete cast, bite, hook and reel state machine with line tension, cancellable bite timers and bait.
- 22 fish species across six locations; 21 use imported CC0 fish models (tinted, with visible mutation overlays) and snow crab uses a generated mesh. Rarity weights 60/25/10/4/0.9/0.1 percent.
- Inventory with locking and selling, bestiary, quests, XP, rods, bait, shops, NPCs, location unlocks and travel.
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
