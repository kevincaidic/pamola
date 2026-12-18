# PALOMA

A native Android botanical learning prototype, implemented in Kotlin with Android Views, AppCompat and Material Components. The existing project was native Android, so its framework and Gradle architecture were retained. No account is required.

## Run

1. Open this directory in Android Studio and let Gradle sync.
2. Use the existing Gradle 9.6.0 wrapper and Android Gradle Plugin 9.4.1. The daemon JVM criteria in `gradle/gradle-daemon-jvm.properties` select Java 25; a matching JDK must be installed or resolvable through the configured Foojay toolchain resolver. The Java/Kotlin application bytecode targets Java 11.
3. Install Android SDK platform 37 and the build tools requested by Gradle. Set `sdk.dir` in your local `local.properties` (do not commit machine-specific paths).
4. Select the `app` run configuration and an Android 7.0+ device (API 24+) or emulator. Run.

From PowerShell at the project root:

```powershell
.\gradlew.bat :app:assembleDebug
.\gradlew.bat :app:testDebugUnitTest :app:lintDebug
.\gradlew.bat :app:connectedDebugAndroidTest
```

The debug APK is generated at `app/build/outputs/apk/debug/app-debug.apk`. Instrumented tests require a running emulator or connected device and use temporary sample photos.

If Gradle's unified test-platform dependencies are unavailable, build `:app:assembleDebugAndroidTest`, install both APKs with the SDK's `adb install -r`, and run `adb shell am instrument -w com.example.paloma.test/androidx.test.runner.AndroidJUnitRunner`. This is the standard Android instrumentation runner, and was used for the local device checks.

## Dependencies and permissions

- AppCompat, Core KTX and Material Components: existing version catalog.
- Activity KTX 1.11.0: platform photo picker with automatic document-picker fallback.
- CameraX 1.6.2: lifecycle-aware camera preview, capture, flash and lens switching.
- ExifInterface 1.4.2: orientation handling on API 24–27. ImageDecoder handles orientation and supported formats on API 28+.
- Android TextToSpeech: real ordered narration, individual steps, stop/replay, device English voices and persisted playback speed.
- Android OpenGL ES 2.0: bundled GLB static mesh rendering. No web/CDN viewer dependency.

Camera permission is declared in `AndroidManifest.xml` and requested only when opening the camera. Camera hardware is optional; denied/unavailable states offer the gallery. No broad storage permission is needed. TTS engine discovery is declared in `<queries>`. No internet permission or API keys are embedded. Cloud backup is disabled for app data.

## Screens and behavior

- First-run welcome, then Home / Library / History / Settings tabs.
- Tab views are retained, including library query and filters. Nested screens have predictable back navigation; rotation restores the selected tab, route stack, selected photo, detail tab and chat draft/history.
- Camera and gallery → orientation-correct private copy → preview → demo state → result → plant details.
- The default demo outcome is unknown. Users explicitly select an example result, uncertain result or error to explore those states. No image pixels are classified and no fake confidence is shown.
- Plant profiles contain Overview, Preparation and 3D View tabs, bookmarks, sources and context-aware chat entry points.
- Narration speaks only the actual numbered guide text. Leaving a guide, starting new narration, switching a tab or backgrounding the app stops speech. Pause/resume is deliberately omitted.
- Chat preserves the plant and exact preparation step in its service context. The demo has a finite reply set; retry and interrupted-response handling are implemented.
- History and bookmarks persist in private SharedPreferences. Imported JPEGs live in `files/scans`; deleting a scan removes its photo when no other entry uses it. Explicitly leaving an unused preview deletes the abandoned photo. Process death can leave orphan preview files; removing app storage removes all local data.

## Bundled 3D asset

`app/src/main/assets/models/botanical-demo.glb` is an original, CC0, generic botanical study. Every sample plant currently has `modelAsset = null`, so the app states that its species model is unavailable and labels the control demonstration as a demo model. It is not a species-identification reference and is never reconstructed from a user photograph.

Drag rotates; pinch and buttons zoom within limits; Reset View resets the pose; fullscreen and automatic rotation are available. Assets load in the background with loading and retry/error states.

To regenerate the demo (Node.js, no packages needed):

```powershell
node tools/generate-demo-model.cjs
```

The small native loader supports static glTF 2.0 GLB triangle meshes with float `POSITION`/`NORMAL` attributes, optional unsigned indices and material base colors. Export with baked node transforms, no skinning, animation, textures or compression. The loader rejects unsupported features rather than silently misrendering them. For production photorealistic assets, replace this adapter with a full mobile glTF renderer. Add reviewed species assets under `assets/models/` and set `Plant.modelAsset` to their relative asset paths (for example `models/lagundi.glb`).

## Architecture and future integrations

`models/`: plant, guide, source, scan result and chat context models. `data/`: searchable sample catalog. `widgets/`: shared tokens/components, line icons and GLB renderer. `screens/`: welcome, main tabs, camera, preview/results, plant profile, model and assistant. `services/`: camera/gallery, identification, speech, asset lookup, chat, image import and local storage. `MainActivity` owns tab retention, back stack and activity-result contracts.

Still required for a production release:

1. **Classifier:** implement `PlantIdentificationService` and replace the demo instance in `MainActivity`. Return genuine recognized/uncertain/unknown/failure states, a supported plant ID and only model-derived confidence. Add cancellation/timeouts to a network adapter.
2. **Reviewed content:** replace sample descriptions, visual characteristics, preparation guides and precautions with botanical/pharmacist-reviewed source content. Populate review dates. Taxonomy source links do not validate the sample medicinal content; no doses or treatment claims are supplied.
3. **Species 3D assets:** acquire and review accurate models with appropriate licenses, then wire them through `ModelAssetService`/`Plant.modelAsset`.
4. **Assistant backend:** implement `ChatService`; configure a public HTTPS backend endpoint through `BackendConfiguration`. Keep secret credentials on the server. Send plant/step context and answer only from reviewed content; handle unavailable information without inventing instructions.
5. **Hardware verification:** camera capture/flash/switching, permanently denied permission recovery and TTS voices must also be checked on supported physical devices. Emulator tests do not establish hardware compatibility.

See `THIRD_PARTY_NOTICES.md` for image attribution and `VALIDATION.md` for verification results and the manual device checklist.
