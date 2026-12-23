# Tear Game Voice

Flutter Android app prototype: 10-second microphone recording, simple playback pitch/speed presets, and a draggable floating panel.

## Build APK with GitHub Actions
1. Create a new GitHub repository.
2. Upload the contents of this folder to the repository root (not the parent folder).
3. Open **Actions** → **Build Android APK** → **Run workflow**.
4. Download `tear-game-voice-debug-apk` from the completed workflow artifacts.

The workflow generates the Android platform folder with `flutter create`, fetches dependencies, analyzes the code, and builds a debug APK.

## Current limitations
- Normal / Deep / Baby are playback speed presets. They change playback speed and perceived pitch; they are not AI voice cloning or studio-grade voice conversion.
- Play outputs through the phone's selected audio output (normally speaker). It does **not** inject audio directly into MLBB's microphone. MLBB may or may not pick up speaker playback depending on the phone, game audio processing, and environment.
- Android overlay permission and microphone permission are required. The overlay must be tested on the target phone; Android versions and vendor restrictions can affect it.
- This is a first functional prototype, not a guarantee of compatibility with every phone.
