# Flutter conversion validation

Date: 2026-10-13. Workspace: `C:\Flutter\Paloma`.

The active application is Flutter/Dart. The preserved native application's results remain under `legacy/android-native/VALIDATION.md` and are not counted as Flutter checks.

## Automated checks

| Check | Result |
| --- | --- |
| `flutter analyze --no-pub` | Passed, no issues |
| `flutter test --no-pub` | Passed, 18 tests |
| `flutter build apk --debug --no-pub` | Passed with Java 17 |

Tests cover catalog search, saved filtering, each demo identification outcome, absent-image errors, exact assistant plant/step context, unsupported questions, persisted history/bookmarks, private-photo cleanup, traversal rejection, GLB integrity, sample-content flags, one-time native data migration, onboarding/navigation, preserved library search, bookmark controls, step-to-assistant navigation, and a 360×640 logical screen with 1.5× text and keyboard insets.

Android build output: `build/app/outputs/flutter-apk/app-debug.apk`. Java 25 failed CameraX Java compilation; switching Flutter to the installed Java 17 resolved that issue. Android NDK 28.2.13676358 was installed by the build. The first successful plugin build took approximately 12 minutes.

## Android emulator smoke checks

Device: `Resizable_Experimental`, API 37, 1080×2400, density 420. Installed the Flutter APK over the previous development app with `adb install -r`.

- Flutter Home renders with reference photo, scan actions, and four bottom tabs.
- Live camera initializes; capture returns a private imported photo to Flutter preview.
- Default unknown demo result opens with actionable retake/gallery/library controls.
- Android system gallery picker opens and selecting an existing image returns to Flutter preview.
- Selecting the example Lagundi outcome opens its profile with explicit demo labels.
- Local WebView renders the bundled generic GLB; zoom-in and reset controls respond without a loading/error overlay.
- Preparation controls open; the emulator has no offline English voice, and Listen displays the installation guidance. Audible narration has not been verified on a device with installed English voice data.
- Ask-about-step opens the assistant with Lagundi and the exact Step 1 text; the suggested explanation returns a contextual demo reply.

Flutter captures are under `screenshots/flutter-*.png`. The virtual camera supplies an emulator test pattern rather than a real plant photograph. The host briefly showed a System UI memory warning; stopping idle Gradle daemons allowed smoke checks to proceed.

## Android Studio Run follow-up

The IDE's failed attempt selected `--device-id=windows` while no Android emulator was connected. Started `Resizable_Experimental` and verified `flutter run -d emulator-5554 --no-pub`: build, installation, app launch, and Dart VM Service connection succeeded. The emulator and app were left running for the user.

Corrected stale IDE configuration: `.idea/gradle.xml` now links `android/` and `android/app` and selects the registered JDK 17; project language/bytecode settings use Java 17. Reopen the project to reload IDE configuration, then select the connected Android device for the Flutter `main.dart` run configuration.

## Physical vivo Y93 follow-up

Device: vivo Y93, Android 8.1 / API 27, ARM64. ADB authorized the device and installation succeeded. The failing IDE command targeted this phone correctly.

Independent `adb logcat -g` and log reads failed. `init.svc.logd` repeatedly reported `restarting`; `persist.sys.log.ctrl` initially reported `no`. This prevents Flutter from discovering its debug VM service through Android logs. A direct launch without the IDE debugger rendered PALOMA's profile/preparation UI, captured in `screenshots/flutter-vivo-debug.png`.

Temporarily enabled local ADB logging through the phone's Log Collection controls, selecting a custom ADB-only capture and Test user profile. No upload action was invoked. The logging property became `yes`, but `logd` still failed after the user rebooted the phone. Stopped the temporary capture afterwards and restored the Normal user profile; the logging switch returned to its original `no` value. Regular debug/hot reload remains blocked by the phone's system logging service.

Release checks found and fixed an unused `integration_test` plugin registration and required explicit `includeSubdomains="false"` on the localhost security domains. `flutter build apk --release --target-platform android-arm64 --no-pub` passed, producing a 21.1MB APK. Installed it using `tools/run-phone.ps1 -Mode release -UseBuiltApk` and launched it successfully on the phone; package flags confirm it is not debuggable. Flutter's 10 tests and analyzer passed after the dependency cleanup.

Verified `flutter run --release` on the physical phone with the built APK: installation and launch succeeded without a debug-connection error. Release Home is captured in `screenshots/flutter-vivo-release.png`; the app was left open on the phone. Added the shared **PALOMA Phone (release)** Android Studio run configuration and the physical-phone launcher with a Logcat preflight, which reports the actual phone Logcat failure before attempting a debug launch. Release mode does not support hot reload. Release signing still uses the development key.

## Welcome-screen reference update

Replaced the first-use welcome layout with the supplied reference composition: centered PALOMA leaf wordmark, generated transparent botanical sprig, sage circle, exact headline/subtitle, and one Get Started action. Added Settings → Welcome Screen to reopen the page without clearing onboarding or saved data.

The illustration is 1024×1536 with alpha transparency, bundled at `assets/branding/welcome-herb.png`. Its built-in image generation prompt is recorded in `assets/branding/README.md`. It is decorative rather than a catalog identification reference. Flutter draws the brand, circle, text, and button.

Widget checks cover onboarding-to-Home, bookmarks through Library, and a 360×640 screen with 1.5× text and safe-area padding keeping Get Started visible. A leaked simulated keyboard inset from an older test was corrected in its teardown.

The ARM64 release APK rebuilt successfully (23.3MB) and was installed on the vivo Y93. The new Welcome Screen was opened on the phone and captured in `screenshots/flutter-vivo-landing.png`. Welcome replay and returning to Home also pass widget checks. The page explicitly uses dark system-bar icons against its light background.

## Camera, Library, and floating assistant update

Removed the camera frame painter and its framing instruction; the live preview retains only edge gradients for control contrast. Removed catalog photos from Library entries and plant profiles. Library's View in 3D opens the existing interactive bundled viewer, with explicit generic-demo labeling because species-specific assets are unavailable.

Replaced the Home chat icon and Library scan FAB with a transparent Flutter-drawn leaf-antenna robot on all four shell tabs. It bobs vertically over a changing oval shadow, opens the assistant when tapped, respects reduced-motion accessibility settings, and hides when the keyboard is open. The Library header still offers camera access. Scroll padding allows bottom content to clear the character. The chat greeting displays the same robot.

All 16 service/widget checks and the analyzer passed. New checks cover text-only Library/profile UI with 3D actions, robot-to-chat navigation and message submission, floating versus reduced-motion behavior, valid/damaged GLB geometry, and Library-to-3D navigation with rotate, zoom, and reset. An explicit keyboard-hide assertion verifies the character clears the search keyboard. No remote assistant backend or species-specific 3D models were added.

Phone captures verify the floating character, opening the assistant, text-only Library, and camera controls without a framing box. The initial 3D WebView failed; the device reports Chrome 70.0.3538.110 as its WebView provider. The renderer supports modern evergreen browsers ([model-viewer browser support](https://github.com/google/model-viewer/blob/master/packages/model-viewer/README.md)), so this old provider is a compatibility concern. The generic demo now reads its actual GLB positions, normals, and material colors and renders depth-sorted, shaded triangles directly with Flutter Canvas. Drag, pinch/button zoom, reset, and optional automatic rotation work without a browser. The native loader rejects invalid headers, truncated data, unsupported geometry, and other model generators. Future species reference assets retain the original WebView renderer.

The final ARM64 release built successfully (23.2MB), installed over the existing app, and launched on the vivo Y93. Library's View in 3D now displays actual model geometry without a loading/error overlay. Physical-phone drag rotation, button zoom, and reset visibly change/restore the model; captures are `screenshots/flutter-vivo-library-model.png`, `flutter-vivo-model-rotated.png`, `flutter-vivo-model-zoomed.png`, and `flutter-vivo-model-reset.png`. Robot/chat, Library, and camera captures are `flutter-vivo-robot.png`, `flutter-vivo-robot-chat.png`, `flutter-vivo-library-3d.png`, and `flutter-vivo-camera-no-frame.png`. The final model viewer was left open on the phone. Multi-touch pinch, automatic rotation, and sustained rendering performance have not been manually measured on this device.

## Combined plant-page reference update

Library row taps and View in 3D now open the same combined plant page. Replaced the old Overview/Preparation/3D tabs with an interactive sage hero, Plant Library toolbar and bookmark, plant name/scientific name, About this plant, compact expandable numbered guide steps, and a fixed voice-guide dock with play, stop, and speed selection. Full guide text, individual narration, exact-step chat context, materials, precautions, and reference links remain accessible. The hero's 3D View opens the larger model viewer. The floating robot also appears on this page and opens chat with the selected plant context. Its position near the upper preview leaves the guide and voice controls accessible.

The hero reuses the actual bundled generic GLB and remains labeled Demo model; a species-specific flowering model matching the artwork has not been supplied. Added an embedded layout to the existing native renderer. Decoded geometry is cached separately so reopened previews complete immediately. All expandable sections have unique page-storage keys, avoiding a scroll-offset/expanded-state type collision found during testing.

All 17 checks passed. Updated navigation checks verify the unified plant page and fullscreen viewer, robot-to-plant chat context, exact expanded-step context, and 360×640 layout at 1.5× text with accessible robot, voice controls, and bookmarks. The final 10 widget checks and analyzer passed after spacing and robot-placement changes.

The ARM64 release rebuilt successfully (23.2MB), installed, and launched on the vivo Y93. The combined Lagundi page renders the interactive hero, floating robot, plant information, preparation guide, and persistent voice controls; captured in `screenshots/flutter-vivo-plant-detail.png`. Tapping its robot opens the assistant with `Lagundi • plant context`, captured in `screenshots/flutter-vivo-plant-robot-chat.png`. Returned to the plant page afterwards. Audible narration was not newly verified in this UI update.

## Compact Library with rotating 3D previews

Replaced the large text/action cards with the supplied Library row composition: small shaded 3D preview on the left, common/scientific names, bookmark at the upper right, and a navigation chevron. The chevron opens the plant page; no rotation arrow or ring is drawn around a model. Search, All/Saved filters, camera access, and combined plant-page navigation remain functional. The heading, search field, filters, and spacing are more compact.

Previews render actual low-detail GLB geometry using Flutter Canvas. The new original generic preview asset has 968 triangles and 69,696 geometry bytes, generated with `node tools/generate-demo-model.cjs --preview`; the larger existing model is unchanged. All catalog species still lack species-specific reference models, and the Library labels its previews as generic demos.

One shared 20Hz rotation clock drives the small previews. It stops when the Library route is covered, another tab is selected, the application is backgrounded, the keyboard opens, or accessibility requests reduced motion. A regression check caught the route-cover pause issue; subscribing to the route's current-state dependency fixed it. The lifecycle check uses Android's inactive/hidden/paused and hidden/inactive/resumed transitions.

All 18 tests pass, including rotation changes in real mesh painters and pause/resume checks for tabs, covering routes, backgrounding, and reduced motion. Tests also verify the lightweight asset decodes and has fewer than one fifth of the full model's triangles, and confirm compact rows open the combined plant page. Analyzer reports no issues.

Initial physical-phone captures confirm the three model previews rotate automatically: `screenshots/flutter-vivo-library-rotating.png` and `flutter-vivo-library-rotating-next.png` show different orientations. That review also found the Library's floating robot obscured the third row's bookmark. The Library now offers contextual chat through the robot on the selected plant page; its list has no floating character covering row controls. All final 11 widget checks and the analyzer pass after this adjustment.

The final ARM64 release rebuilt (23.2MB), installed, and launched on the vivo Y93. Replaced the two Library captures with the final unobstructed layout; all three previews, scientific names, and bookmark controls are visible, and the captures show changing model orientations. Tapping the Lagundi row opens the combined plant page with its floating robot, interactive hero, guide, and voice dock. Returned to Library afterwards and left it open. No photograph, curved arrow, or rotation-ring overlay appears in the thumbnails; the right-side chevron remains a navigation indicator.

## Remaining validation and production inputs

iOS is scaffolded/configured, including permissions, Podfile, and PALOMA launcher assets, but was not built on Windows. Real-device camera orientation, background/resume, permission denial/settings recovery, gallery process-death recovery, audible speech completion/cancellation, and iOS behavior still need device checks.

The classifier and assistant are explicit local demos. A production backend, supported-species classifier, botanically/pharmacist-reviewed content, and species-specific GLBs have not been supplied. No production identification, medical-content review, or remote assistant capability is claimed.
