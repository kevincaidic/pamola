# PALOMA verification

The application was built and exercised on the existing API 37 Android emulator. No physical device was connected.

## Automated checks

- Debug APK build: passed (`:app:assembleDebug`).
- JVM unit tests: 6 passed. Catalog search/saved filtering, demo result invariants, missing-image failure, bounded chat replies with exact step context, and labeled sample guides were checked.
- Android instrumentation: 7 passed before the final presentation adjustment. Checks covered first-launch navigation, search retention across tabs, empty search results, preview → unknown demo result → library → preparation-step chat, local persistence/deletion, GLB parsing, JPEG EXIF orientation and selected-photo preservation through activity recreation.
- The seven device tests also passed at 360×640 logical pixels with 150% system text scaling. The compact Home adjustment was then visually checked to ensure both photo actions remain visible.
- A separate device speech test passed after the final presentation adjustment. It exercises real TextToSpeech with actual guide text and requires a step-start callback when an offline English voice is available, or an actionable error when no voice is installed (8 instrumented checks passed in total across these runs).
- Android lint was attempted both offline and with approved network access. It could not finish because required lint artifacts (including `intellij-core` and `kotlin-compiler` 32.4.1) could not be downloaded from Google/Maven; DNS, timeout and connection-reset errors were reported. No lint pass is claimed. Retry `:app:lintDebug` when those dependencies are reachable.

## Device interaction checks

- Camera permission prompt appears on opening the camera; denial displays retry and gallery actions. Granting permission through retry opens the camera.
- Camera capture opens preview with a private JPEG copy; Retake reopens the camera; camera switching displays the emulator's alternate live camera feed.
- Platform photo picker opens from the app and from the camera shortcut. Selecting and confirming an image opens an orientation-correct preview. Provider images are copied into a stable temporary file before decoding; temporary import files are removed afterward.
- Unknown demo results and sample profile/preparation tabs were exercised through instrumentation. All demo scenarios are covered by the identification service tests; no classifier-derived prediction or confidence is fabricated.
- The bundled 3D model was loaded and visually checked. Drag rotation, zoom buttons, Reset View and fullscreen were exercised. See `screenshots/model.png`, `model-rotated.png` and `model-fullscreen.png`.
- Small-phone and tablet layouts were inspected. See `screenshots/small-screen.png`, `small-library.png` and `tablet.png`. Library keyboard dismissal and retained search state are covered by instrumentation.

## Remaining physical-device checks

1. Camera preview/capture/orientation on supported physical Android devices, with available flash and front/back cameras; background/resume recovery and permanently denied permission → App Settings → permission recovery.
2. Gallery selection from device and cloud providers, picker cancellation and image replacement on different supported Android versions.
3. Audible TTS narration, step highlighting, ordered playback, speed/voice changes, stop/replay and stopping on navigation/backgrounding. Device English voice availability varies.
4. Pinch gestures, automatic rotation and fullscreen 3D performance on physical devices. No species-specific models are bundled yet.
5. Multiline assistant input with the device's preferred keyboard at large text sizes; retry with a deliberately failing backend adapter when a backend is integrated.

This is an implemented prototype. The classifier and chatbot backend are not connected, preparation information is sample content awaiting review, and the 3D asset is a clearly labeled generic demonstration.
