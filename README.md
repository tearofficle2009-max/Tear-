# Game Voice Changer — Redmi 15C starter source

This is a Flutter **source project**, not an APK. It implements an Android floating panel with:

- microphone permission requested in the main app before the overlay starts;
- draggable floating panel over other apps;
- maximum 10-second WAV microphone recording (auto-stop);
- selectable Chipmunk/high, Deep Voice, Robot and Radio presets;
- offline processing of the recording;
- playback of the processed file through the phone's normal audio output (use the built-in speaker; disconnect wired/Bluetooth headsets).

## Critical audio limitation

The app does not inject audio into a game's microphone input. Android normally allows only one ordinary app to receive microphone audio at a time. While this app records, the game may receive silence. After recording stops, this app plays the processed clip through the phone speaker; the game may acoustically pick it up if its microphone is active and the game/device permits it. This is speaker-to-microphone playback, not digital routing. Results depend on game voice-chat behavior, speaker volume, mic sensitivity, echo cancellation and room noise. Test with a friend before relying on it.

Xiaomi's REDMI 15C FAQ says its built-in Floating windows feature is not supported. This app uses Android's separate "Display over other apps" overlay permission, which may still be restricted by the firmware. If Android does not grant the overlay permission or the overlay is blocked, the floating panel cannot appear on that phone/firmware build.

## Build

1. Install Flutter (Dart 3.5+) and Android Studio with Android SDK.
2. In this folder run:
   ```sh
   flutter create --platforms=android .
   flutter pub get
   ```
3. The `flutter_overlay_window` package requires its Android service declaration and permissions. Merge the following into `android/app/src/main/AndroidManifest.xml` (do not replace your existing activity):
   ```xml
   <manifest xmlns:android="http://schemas.android.com/apk/res/android">
       <uses-permission android:name="android.permission.RECORD_AUDIO" />
       <uses-permission android:name="android.permission.SYSTEM_ALERT_WINDOW" />
       <uses-permission android:name="android.permission.FOREGROUND_SERVICE" />
       <uses-permission android:name="android.permission.FOREGROUND_SERVICE_SPECIAL_USE" />
       <application>
           <service
               android:name="flutter.overlay.window.flutter_overlay_window.OverlayService"
               android:exported="false"
               android:foregroundServiceType="specialUse">
               <property
                   android:name="android.app.PROPERTY_SPECIAL_USE_FGS_SUBTYPE"
                   android:value="Displaying the user's explicitly enabled floating voice control panel over other apps" />
           </service>
       </application>
   </manifest>
   ```
4. Use Java 17 / a compatible recent Android Gradle Plugin as required by `flutter_overlay_window 1.0.2`.
5. Run `flutter pub get`, then `flutter run` on the Redmi 15C. Test native plugin compatibility on the real phone.
6. Open the app, grant Microphone and Display over other apps permissions, start the floating panel, then open the game.

## Use

1. Keep the built-in phone speaker active; disconnect wired/Bluetooth earphones.
2. Tap `10s Record` in the floating panel and speak. It stops automatically after 10 seconds.
3. Select an effect and tap `Change Voice`.
4. Tap `Speaker ကနေ Play`. Check whether the game voice chat hears the sound.

## Known limitations / test status

- This source has not been compiled or tested on a Redmi 15C in this environment.
- The `flutter_audio_fx` native effect plugin is relatively new; verify that its native binaries and presets build on the chosen Flutter/Android toolchain.
- Presets are stylized pitch/effect changes, not guaranteed realistic child/female voices.
- This package is Android-only for floating overlay. iOS does not allow ordinary third-party apps to draw a system-wide overlay over games.
