# Testing the Android prototype

Every push to `main` runs the Android validation workflow.

1. Open the repository's **Actions** tab.
2. Select **Validate and build Android test APK**.
3. Wait for the workflow to finish successfully.
4. Open the completed run and download the `FishingGame-Android-debug` artifact.
5. Extract the ZIP and install `FishingGame-debug.apk` on your Android device. You may need to allow installs from your browser or file manager.

This is a debug/testing APK, not a Play Store release. The workflow also checks that Godot can import the project before exporting.
