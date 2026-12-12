# Testing the Android prototype

Every push to `main` runs the Android validation workflow.

1. Open the repository's **Actions** tab.
2. Select **Validate and build Android test APK**.
3. Wait for the workflow to finish successfully.
4. Open the completed run and download the `FishingGame-Android-debug` artifact.
5. Extract the ZIP and install `FishingGame-debug.apk` on your Android device. You may need to allow installs from your browser or file manager.

This is a debug/testing APK, not a Play Store release. The workflow also checks that Godot can import the project before exporting.

## Local validation
The project can be validated with the matching Godot 4.3 container:

```sh
docker run --rm -v "$PWD:/project" -w /project barichello/godot-ci:4.3 godot --headless --editor --path . --quit
```

## Gameplay smoke test
1. Start the project and confirm the title menu and Starter Island load.
2. Move toward the wooden pier.
3. Tap **CAST**, wait for the bite prompt, then tap **HOOK**.
4. Hold **REEL** until the progress meter completes or tension is managed successfully.
5. Open Inventory and confirm the location's caught fish is present.
6. Sell an unlocked fish and confirm coins update.
7. Open Equipment or Bait and verify purchases/equipping update saved state.
8. Open Map, unlock a destination when eligible, and use **Travel** to visit it.
9. Board the boat near the pier, steer across the water, and return near shore to exit.
10. Close and reopen the game and confirm progression persists.

## Automated tests
```sh
godot --headless --path . --script res://tests/test_game_data.gd   # database, rarity odds, fish models, save/backup/hydration, terrain
godot --headless --path . --script res://tests/test_controls.gd    # simulated multi-touch joystick, look, buttons, blockers, release
godot --headless --path . --script res://tests/test_progression.gd # achievements, daily streaks, upgrade effects, inventory sort/filter
godot --headless --path . --script res://tests/test_stress.gd      # every menu, menu spam, interrupted fishing, all worlds walked, boat, save round trip, 26 species x 10 mutations
godot --headless --path . --script res://tests/test_game_flow.gd   # real main scene: move, camera, cast, bite, hook, reel, catch, lighting, boat
```
All three run in CI before the APK export. In headless mode Godot's dummy renderer prints "Parameter m is null" messages for meshes; these are harmless there. MultiMesh scenery is skipped when headless.

## Not covered
Simulated touch events are not a physical touchscreen. Frame rate, safe-area insets, haptics and gesture conflicts must still be checked on a real Android device.
