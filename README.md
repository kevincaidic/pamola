# PALOMA — Flutter mobile application

PALOMA is now a Flutter/Dart application. Open this project root and run `lib/main.dart`. Android and iOS share the Dart screens. The previous native Android project is preserved in `legacy/android-native/`.

Features include onboarding, Home, camera capture, gallery selection, image preview, identification result states, a searchable sample plant library, profiles, preparation narration, contextual assistant conversations, interactive bundled 3D viewing, bookmarks, history, and settings. Reference photos, Roboto fonts, and the generic GLB are bundled locally.

The camera shows an unobstructed preview without a framing box. Library entries are compact rows with a small rotating 3D preview on the left, plant name and italic scientific name in the middle, and bookmark/navigation controls on the right. Preview geometry renders directly in Flutter; no photograph or rotation arrow is used. A shared animation clock pauses when the Library is covered, another tab is selected, the app goes into the background, the keyboard opens, or reduced motion is enabled. The bundled previews are labeled generic demos because species-specific models are not supplied.

Selecting a Library row opens its combined detail page: an interactive 3D preview, About this plant, compact numbered preparation steps, bookmark control, and persistent voice-guide controls. Tap a step to read its complete content and ask the assistant about that step. The hero's **3D View** opens the larger viewer with zoom/reset controls.

A leaf-antenna robot floats on Home, History, Settings, and the plant detail page. Tapping it on a plant page opens the assistant with that plant's context. The character is drawn in Flutter, honors reduced-motion settings, and hides while the keyboard is open. Library rows keep their names and bookmark controls unobstructed; select a plant to open its contextual chat robot.

The welcome screen follows the supplied landing reference: a centered leaf wordmark, transparent botanical artwork over a sage circle, “Discover herbal plants.”, a short subtitle, and one pill-shaped Get Started button. Existing users can reopen it from **Settings → Welcome Screen**. Artwork and its generation prompt are under `assets/branding/`; Flutter renders the layout and logo.

## Run and build

Toolchain: Flutter 3.38.2 / Dart 3.10.0, Java 17, Android SDK, Android API 24 or later. This machine's Flutter JDK setting was changed to `C:\Program Files\Java\jdk-17` because Java 25 failed to compile the CameraX plugin. Flutter installs its required NDK when needed. Dependency versions are locked in `pubspec.lock`.

```powershell
flutter pub get
flutter analyze
flutter test
flutter devices
flutter emulators --launch Resizable_Experimental
flutter run -d emulator-5554
flutter build apk --debug
```

Debug APK: `build/app/outputs/flutter-apk/app-debug.apk`. Configure your own release signing before distribution. The Android package remains `com.example.paloma` with a higher build number, allowing an upgrade over the previous development build signed with the same key.

In Android Studio, open the project root `C:\Flutter\Paloma`, select the Flutter `main.dart` run configuration, start the Android emulator, and select the connected Android device as the Flutter target. A configured AVD that is switched off is not a connected device. If Run chooses Windows, select the running Android device or use the explicit `flutter run -d emulator-5554` command above. After changing IDE project settings, reopen the project to reload them. The linked Gradle project is `android/`, using JDK 17.

### Physical Android phone

Unlock the phone, connect USB, and approve the USB debugging prompt. The helper selects a single connected physical phone and checks Logcat before starting a debug session:

```powershell
.\tools\run-phone.ps1
```

On the vivo Y93 tested here, system logging was disabled (`persist.sys.log.ctrl=no`), and `adb logcat` failed independently of PALOMA. The app rendered when launched directly without the IDE debugger. Temporarily enabling logging and rebooting did not recover `logd`, which remained in `restarting` state. The temporary recording was stopped and the Normal user logging profile restored. Debug/hot reload needs a working phone logging service; release launch was verified on this phone.

To run a standalone application without a debug connection:

```powershell
.\tools\run-phone.ps1 -Mode release
```

If a compatible release APK is already built, add `-UseBuiltApk` to install and open it immediately. `build/app/outputs/flutter-apk/app-release.apk` is the release output; the phone validation build targets ARM64. Release mode has no hot reload. Development signing is still used.

In Android Studio, choose **PALOMA Phone (release)** from the run configuration list, select the connected phone, then press Run. This shared configuration passes `--release`, so a failed phone Logcat service does not block launch while waiting for the Dart debugger. Use the regular `main.dart` configuration for debug/hot reload after the phone's logging service works again.

iOS 13 or later is configured, including camera/photo usage descriptions and permission setup. Building iOS requires macOS, Xcode, CocoaPods, and development signing. The iOS target has not been built on this Windows machine.

```sh
flutter pub get
flutter run -d <ios-device-id>
flutter build ios --no-codesign
```

## Current services and content

- Identification is explicitly a demo. Default output is unknown; the preview offers recognized, uncertain, unknown, and failure examples. It does not analyze pixels or invent confidence.
- The assistant uses the Gemini backend when `PALOMA_BACKEND_URL` is configured, preserving selected plant/step context and recent conversation history. Without a URL it retains the local demo. See [backend setup, tests and deployment preparation](paloma-backend/README.md).
- Chat supports one gallery image per message, an optional caption, a removable preview, sent-image bubbles, and retry with the original attachment. Images are normalized in memory and belong only to the current conversation; they are cleared on New Conversation or when leaving chat. No image is uploaded or visually analyzed by the demo assistant. Android picker recovery returns chat attachments to their plant/step conversation rather than the scan flow.
- Lagundi, Sambong, and Akapulko have sample catalog entries and credited photographs. Preparation text is unreviewed observation guidance; no treatment doses are supplied.
- The GLB is a generic botanical demonstration. Species-specific models are unavailable and labeled accordingly. Flutter renders the demo geometry directly, with drag rotation, pinch/button zoom, reset, and optional automatic rotation. Future species reference assets use the bundled WebView renderer; Android permits cleartext only for localhost.
- Sample voice guides offer English, Tagalog and Cebuano text, with language selection in Settings and on the plant page. Audio uses a matching offline device voice, including Filipino/Tagalog locale aliases. Languages without a matching voice remain readable and show an audio availability message; the app does not substitute another language's voice. After installing voice data in device settings, use **Refresh voice list**. Listen-to-all follows step order; stop, speech speed, voice selection, and speaking-step highlighting are supported. The remaining app interface is in English.

Replace `PlantIdentificationService` and the catalog's reviewed content/model references to connect their production services. `PALOMA_BACKEND_URL` activates the chatbot backend via `--dart-define`. Provider secrets belong exclusively in backend environment variables. Follow [paloma-backend/README.md](paloma-backend/README.md) to configure a replacement API key, start the backend, forward the Android development port and connect Flutter. Public deployment still needs review of anonymous access protections.

## Storage and permissions

PALOMA works without an account or sign-in. First launch shows a welcome page; Get Started opens Home, and later launches open Home directly. Home, Library, History, and Settings are available without registration. The welcome copy describes sample guides, and Home labels the current scan flow as a demo before a photo is selected.

Saved plants, scans, and settings belong to this installation and are not synced between devices by PALOMA. Clearing application data or uninstalling can remove the local collection. Gallery actions use “Choose from Gallery” because selecting an image does not upload it.

Selected photos are decoded, normalized, resized to at most 1600px, and copied into private application documents. History uses relative filenames to survive sandbox path changes. Bookmarks, onboarding, history, and speech preferences persist locally. Deleting scans removes unreferenced private photos.

Camera permission is requested when opening the camera. Gallery selection uses the system picker without broad storage permission; cancellation and Android picker process-death recovery are handled. No audio is captured. No account or analytics is connected. When the chatbot backend is configured, pressing Send transmits that question, recent text history, selected plant context and any attached photo to the backend and Google Gemini. Selecting an image alone does not upload it.

On an Android upgrade, the small `paloma/legacy_migration` platform channel reads previous native preferences and scans once, copies photos, and preserves history, bookmarks, and speech settings. Application UI and feature logic live in Dart.

## Files

| Path | Purpose |
| --- | --- |
| `lib/main.dart`, `lib/app_state.dart` | Bootstrap, navigation shell, application state |
| `lib/screens/` | Mobile screens and 3D viewer |
| `lib/services/` | Media, storage, speech, identification, chat, model adapters |
| `lib/data/`, `lib/models/` | Catalog and typed data |
| `assets/` | Photos, GLB, fonts, font license |
| `android/`, `ios/` | Flutter platform hosts |
| `test/` | Service, upgrade, navigation, context, small-screen tests |
| `legacy/android-native/` | Original project and its original validation |
| `tools/emulator-ui.ps1` | Android emulator inspection/capture helper |
| `tools/generate-demo-model.cjs` | Rebuilds `assets/models/botanical-demo.glb` |
| `tools/generate-ios-icons.ps1` | Regenerates the PALOMA leaf launcher assets for iOS |
| `tools/run-phone.ps1` | Physical-phone debug preflight or standalone release installation |

See `VALIDATION.md` for Flutter checks and `THIRD_PARTY_NOTICES.md` for credits. Screenshots prefixed `flutter-` belong to the conversion; earlier screenshots belong to the preserved native version.
