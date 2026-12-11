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
1. Start the project and confirm Starter Island and the HUD load.
2. Move toward the wooden pier.
3. Tap **CAST**, wait for the bite prompt, then tap **HOOK**.
4. Hold **REEL** until the progress meter completes or tension is managed successfully.
5. Open Inventory and confirm the caught fish is present.
6. Sell an unlocked fish and confirm coins update.
7. Open Equipment or Bait and verify purchases/equipping update saved state.
8. Close and reopen the game and confirm progression persists.
