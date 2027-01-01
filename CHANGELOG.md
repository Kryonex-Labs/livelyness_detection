## 2.1.0

### New features

- **Opt-in motion heuristic** (advisory — **not** anti-spoofing / PAD): tells apart a moving face from a completely still one. Over a sliding frame window it measures the involuntary micro-movement a real, moving face has — head euler X/Y drift, eye-open-probability jitter and bounding-box wobble — and flags a near-zero-variance face as a suspected still image. Uses existing ML Kit signals only; **zero new dependencies**, no TFLite, no platform channels. **Disabled by default.**
- **`MotionHeuristicConfig`**: `enabled` (default `false`), window size (default 45 frames ≈ 1.5s at 30fps), per-signal variance thresholds, how many signals must pass (default 3 of 4), `blockOnStill` (default `false`), `blockOnInconclusive` (default `false`), a configurable `blockMessage` (English default) and an `onMotionHeuristicResult` callback. Wired into `DetectionConfig.motionHeuristicConfig`.
- **`MotionHeuristicResult`** + **`MotionHeuristicVerdict`** (`motion` / `still` / `inconclusive`): verdict plus signal values, readable on the object or via `toDetailedMap()`; do not log or persist unencrypted (behavioural biometrics). Attached to `CapturedImage.motionHeuristicResult` when enabled.
- When a block fires, the screen shows `blockMessage` (reusing the existing step-card UI) and announces it to screen readers, then lets the user retry.
- Privacy: the analyzer stores only extracted scalar doubles, never the biometric `Face` object. `MotionHeuristicResult.toString()` and `CapturedImage.toString()` print only the verdict — the raw variance signals are behavioral biometrics and are kept out of logs.

### Limitations — read before relying on the motion heuristic

- **Opt-in and non-blocking by default.** It is off unless `enabled: true`, and even then never rejects a capture unless you set `blockOnStill` / `blockOnInconclusive`.
- **Catches only a still, flat, non-moving image.** A hand-held photo, a screen/video replay, a deepfake and a printed/3D mask all move enough to pass it. It is **not a security gate**.
- **Inconclusive before the window fills.** Capturing before the analysis window is full yields `inconclusive`, which passes by default; signals the device never supplies are excluded rather than counted as failures.
- **Client-side and unauthenticated.** `MotionHeuristicResult` is produced on-device and is not signed or attested. Do **not** treat it as server-side proof of liveness; the server / downstream must independently re-verify the capture.

### Added

- `DetectionConfig.shuffleSteps` (default `false`): shuffles step order once per `detect()` call. UX friction, not replay defence.
- Accessibility (VoiceOver/TalkBack) support on the detection screen: labelled close/capture buttons (48x48 tap target), live-region step instructions, a single progress semantics node (label + "done of total" value), and spoken announcements for verification complete, face lost, timeout and capture-available (per-step completion is conveyed by the live-region step title + haptic).
- Haptic feedback on each completed step.
- New `LivelynessSemanticsConfig` (wired via `DetectionConfig.semanticsConfig`) to customise/localise all accessibility labels and announcements, override the progress-value text, and toggle announcements (`announce`) and haptics (`hapticOnStepComplete`).

### Docs

- README: replaced overclaiming intro with an honest description (on-device active challenge-response; no texture/depth/passive PAD) and added a "not certified anti-spoofing" callout.
- Added `docs/security-and-anti-spoofing.md`, `docs/privacy-and-consent.md` and `docs/server-side-verification.md`; linked from README and `docs/README.md`.
- Privacy section: clarified that the package's Dart code makes no network calls and that native dependencies are not audited here.
- Corrected the `allowAfterMaxSec` and `didCaptureAutomatically` descriptions (manual capture fallback after timeout).
- `docs/detection-flow.md` and `docs/README.md`: removed references to the V1/V2 screens removed in 2.0.0.
- Rewrote `docs/architecture.md`, `docs/api-reference.md`, `docs/known-issues.md` and `docs/versions.md` for the 2.x package (they still described the pre-2.0 V1/V2 screens, `camerawesome` and `configure()`); removed the pre-2.0 warning from `docs/README.md`.
- README: config tables and callback signatures now match the code (non-null config defaults, `onStepCompleted` 3 args, `onFaceDetected(Face)`, `onComplete(CapturedImage?)`, `StepCardStyle`/`InfoScreenConfig` types and defaults, `CapturedImage.motionHeuristicResult`); badges point at `Kryonex-Labs/livelyness_detection`.

### Maintenance

- Silenced the Flutter 3.47+ `package:flutter/material.dart` deprecation notice without raising the Flutter 3.22 floor; migration to `package:material_ui` is deferred until the floor moves to Flutter 3.47+. Dropped a redundant material re-export from the example app.

## 2.0.1

### Docs

- Rewrote README with full configuration reference (all `DetectionConfig`, `DetectionThreshold`, `OvalConfig`, `CameraConfig`, `StepCardStyle`, `InfoScreenConfig` parameters documented).
- Updated code example to v2 API (`LivelynessDetection.detect()`).
- Replaced broken Lottie iframes with clean platform support table.
- New demo gif.

## 2.0.0

### Breaking changes

- **API**: Dropped singleton pattern. `LivelynessDetection.detect(context:, config:)` replaces `LivelynessDetection.instance.detectLivelyness()` + `configure()`.
- **Config**: All configuration (thresholds, contour styling, UI colors) moved into `DetectionConfig`. The `configure()` method no longer exists.
- **Unified screen**: Removed platform-specific V1 (iOS) and V2 (Android) screens. One screen for both platforms using the `camera` plugin.
- **Dependencies dropped**: `camerawesome`, `rxdart`, `path_provider`, `image` removed.
- **Model rename**: `caputred_image.dart` → `captured_image.dart`.
- **Result type**: `CapturedImage` now includes `completedSteps` and a `delete()` method for biometric data cleanup.

### New features

- **Modern UI**: Full-bleed camera with frosted oval face guide, animated progress ring, glassmorphic step cards, dark info screen with gradient CTA.
- **`InfoScreenConfig`**: Customise title, subtitle, guidance items, button text, background/button gradients, and Lottie asset.
- **`OvalConfig`**: Control oval width fraction, aspect ratio, vertical offset, blur sigma, ring stroke width, ring track color, and ring padding.
- **`CameraConfig`**: Set resolution preset, preferred lens direction, and max detection FPS for low-end devices.
- **`StepCardStyle`**: Style the glassmorphic step card (background, border, radius, text style, icon color).
- **Callbacks**: `onStepCompleted`, `onFaceDetected`, `onTimeout`, `onComplete` for analytics and telemetry.
- **`routeBuilder`**: Supply a custom `PageRoute` for the detection flow (e.g. slide-up, bottom sheet).
- **Double-launch guard**: Concurrent calls to `detect()` return `null` instead of pushing duplicate routes.

### Fixes

- **Face mesh alignment**: Contour vertices now render inside the same coordinate transform as the camera preview, fixing drift caused by `BoxFit.cover` scaling.
- **Blink detection**: Changed from single-threshold to close-then-reopen state machine, eliminating false positives and deadlocks.
- **Turn right detection**: Fixed sign bug that triggered on neutral head position.
- **Camera lifecycle**: Proper `WidgetsBindingObserver` handling — pauses timer and disposes controller on inactive, restarts on resume.
- **Re-entrancy guard**: Generation-token pattern prevents permission-dialog / app-lifecycle races from clobbering the camera controller.
- **Capture retry**: Up to 2 retries on `CameraException` during `takePicture`, with graceful fallback to pop.
- **Callback safety**: All consumer callbacks wrapped in `_safeInvoke` — a throw never breaks the detection flow or hangs `detect()`.
- **Steps deep-copied**: Caller's step list is no longer mutated; a second `detect()` with the same config starts fresh.

### Dependencies updated

- `google_mlkit_face_detection`: `^0.11.0` → `^0.15.1`
- `camera`: `^0.11.0+1` → `^0.12.2`
- `animate_do`: `^3.3.4` → `^5.1.0`
- `equatable`: `^2.0.5` → `^3.0.0`
- `lottie`: `^3.1.2` → `^3.8.2`
- `collection`: `^1.17.0` → `^1.19.1`
- `uuid`: `^4.4.2` → `^4.6.0`
- `plugin_platform_interface`: `^2.1.3` → `^2.1.8`
- `flutter_lints`: `^4.0.0` → `^6.0.0`

### Example app

- Redesigned: dark futuristic theme with collapsible config sections.
- Interactive controls for every configuration option (sliders, color chips, text fields, dropdowns).
- Real-time event log panel showing callback firings.

### Housekeeping

- Android build tooling: Gradle 9.3.1, AGP 9.1.0, Kotlin 2.4.0.
- SDK constraint: `flutter: '>=3.22.0'`, `sdk: '>=3.4.3 <4.0.0'`.
- Repository URLs updated to `Kryonex-Labs/livelyness_detection`.
- Removed dead `MeshPainter` code and unused barrel exports.
- Biometric privacy dartdocs on `onFaceDetected`, `onComplete`, and `CapturedImage`.

## 0.0.1+5

Updates:

- Updated versions of the below-mentioned dependencies:
  - `camerawesome: ^2.0.1` -> `camerawesome: ^2.1.0`
  - `rxdart: ^0.27.7` -> `rxdart: ^0.28.0`

## 0.0.1+4

Updates:

- Renamed classes
- Re-do gif demo
- Added show facial vertices to example app

## 0.0.1+3

- Updates:

  - Updated README.md
  - Added `SECURITY.md` to report security vulnerabilities
  - Added `CODE_OF_CONDUCT.md` to maintain a healthy community
  - Added `CONTRIBUTING.md` to guide contributors
  - Added `PULL_REQUEST_TEMPLATE.md` to guide contributors

- Issues Addressed/Fixed:
  - [Head Turn Right](https://github.com/GhagSagar23/livelyness_detection/issues/8)

## 0.0.1+2

- hideFacialVertices config, front-camera, demo and updated README.md

## 0.0.1+1

- Updated README.md

## 0.0.1

Initial Release.
