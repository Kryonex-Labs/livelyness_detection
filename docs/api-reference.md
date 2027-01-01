# API reference

> **Summary (for AI):** Public contract of `package:livelyness_detection/livelyness_detection.dart`.
> One call: `LivelynessDetection.detect(context:, config:)` returns `Future<CapturedImage?>`
> (`null` = cancelled, timed out, or camera failure). Everything is set through `DetectionConfig`
> and its sub-configs; defaults below are copied from the code. The README is the quick start;
> this page is the complete reference.

Quick start and usage examples: [README](../README.md). How steps are decided:
[detection-flow.md](detection-flow.md).

```dart
import 'package:livelyness_detection/livelyness_detection.dart';
```

Import `livelyness_detection.dart`, not `index.dart` (`index.dart` does not export
`LivelynessDetection`). Third-party types (`Face`, `Color`, `BuildContext`, `ResolutionPreset`,
`CameraLensDirection`) are not re-exported from `livelyness_detection.dart`; import `flutter`,
`camera` and `google_mlkit_face_detection` in your app.

## `LivelynessDetection`

```dart
static Future<CapturedImage?> detect({
  required BuildContext context,
  required DetectionConfig config,
})
```

Pushes the full-screen detection route onto `Navigator.of(context)` and resolves to a
`CapturedImage`, or `null` if the user closes the screen, detection times out without a capture,
or the camera fails (no camera, permission denied). A second `detect()` while one is on screen
returns `null` immediately. There is no `instance`, `configure()` or `detectLivelyness()`.

## `DetectionConfig`

| Field | Type | Default | Meaning |
|---|---|---|---|
| `steps` | `List<LivelynessStepItem>` | required, non-empty | Challenges to pass. Empty list throws `ArgumentError`. |
| `shuffleSteps` | `bool` | `false` | Shuffle step order once per `detect()`. UX friction, not replay defence. |
| `thresholds` | `List<DetectionThreshold>` | `const []` | Per-step sensitivity. The first entry of a matching type is used; missing types use built-in defaults. |
| `startWithInfoScreen` | `bool` | `false` | Show the intro screen before the camera starts. |
| `maxSecToDetect` | `int` | `15` | Timeout in seconds. Must be `> 0` or `ArgumentError`. |
| `allowAfterMaxSec` | `bool` | `false` | On timeout show a manual capture button instead of popping `null`. |
| `showFacialVertices` | `bool` | `false` | Draw ML Kit contours on the preview. Also turns on contour and landmark detection. |
| `captureButtonColor` | `Color?` | `null` | Icon color of the manual capture button. |
| `contourLineColor` | `Color` | `0xFFEAEAEA` | Contour line color. |
| `contourDotColor` | `Color` | `0xFFEAEAEA` | Contour dot color. |
| `contourDotRadius` | `double` | `2.0` | Contour dot radius. |
| `contourLineWidth` | `double` | `1.6` | Contour line stroke width. |
| `displayLines` | `bool` | `true` | Draw contour lines. |
| `displayDots` | `bool` | `true` | Draw contour dots. |
| `dashValues` | `List<double>?` | `null` | `[dashLength, dashGap]`; must have length 2 (assert). `null` = solid lines. |
| `overlayColor` | `Color` | `0xCC000000` | Scrim outside the oval guide. |
| `progressColor` | `Color` | `0xFF4CD964` | Progress ring color. |
| `stepCardStyle` | `StepCardStyle` | `const StepCardStyle()` | Bottom instruction card style. |
| `infoScreenConfig` | `InfoScreenConfig` | `const InfoScreenConfig()` | Intro screen content. |
| `ovalConfig` | `OvalConfig` | `const OvalConfig()` | Oval guide and ring geometry. |
| `cameraConfig` | `CameraConfig` | `const CameraConfig()` | Resolution, lens, detection FPS. |
| `motionHeuristicConfig` | `MotionHeuristicConfig` | `MotionHeuristicConfig()` (disabled) | Opt-in motion heuristic. |
| `semanticsConfig` | `LivelynessSemanticsConfig` | `const LivelynessSemanticsConfig()` | Accessibility labels, announcements, haptics. |
| `onStepCompleted` | `void Function(LivelynessStep, int completedCount, int totalSteps)?` | `null` | After each step passes. |
| `onFaceDetected` | `void Function(Face)?` | `null` | Every frame with a face. Biometric data; see [privacy-and-consent.md](privacy-and-consent.md). |
| `onTimeout` | `void Function()?` | `null` | When the timer expires, before the capture-button or pop logic. |
| `onComplete` | `void Function(CapturedImage?)?` | `null` | Final result just before the route pops. |
| `routeBuilder` | `Route<CapturedImage?> Function(Widget)?` | `null` | Custom route; `null` = `MaterialPageRoute`. |

Getters: `displayDash` (`true` when `dashValues` has length 2), `dashLength` and `dashGap`
(default `5` each). Callbacks are wrapped: a throw is reported with `FlutterError.reportError`
and does not break the flow.

`StepCardStyle` (const): `backgroundColor` `0x33FFFFFF`, `borderColor` `0x4DFFFFFF`,
`borderRadius` `20`, `textStyle` white 20 px w600, `iconColor` white.

## `LivelynessStep` and `LivelynessStepItem`

```dart
enum LivelynessStep { blink, turnLeft, turnRight, smile }
```

| `LivelynessStepItem` field | Type | Default | Meaning |
|---|---|---|---|
| `step` | `LivelynessStep` | required | The challenge. |
| `title` | `String` | required | Instruction shown on the step card. |
| `isCompleted` | `bool` | required | Pass `false`; the screen works on a copy and resets it per `detect()`. |
| `thresholdToCheck` | `double?` | `null` | Stored and serialized, but not read by the detection screen. Use `DetectionThreshold`. |
| `detectionColor` | `Color?` | `null` | Stored and serialized, but not read by the detection screen. |

Also: `copyWith`, `toMap` / `fromMap`, `toJson` / `fromJson`, `==`.

## `DetectionThreshold`

Abstract base (`Equatable`, `toMap`, `fromDict`). Put instances in `DetectionConfig.thresholds`.
Range checks are `assert`s, so they do not run in release builds.

| Class | Field | Default | Meaning |
|---|---|---|---|
| `SmileDetectionThreshold` | `probability` | `0.75` | Smile passes when `smilingProbability` is above this. Range 0..1. |
| `BlinkDetectionThreshold` | `leftEyeProbability` | `0.25` | Left eye counts as closed below this. Range 0..1. |
| | `rightEyeProbability` | `0.25` | Right eye counts as closed below this. Range 0..1. |
| `HeadTurnDetectionThreshold` | `rotationAngle` | `45.0` | Yaw in degrees, pass a positive value: turn-left passes above `+angle`, turn-right below `-angle`. Range `0 < x < 180`. |

Each also has `copyWith`, `fromMap`, `toJson` / `fromJson`.

## `CapturedImage`

| Member | Type | Meaning |
|---|---|---|
| `imgPath` | `String` | Path of the captured JPEG. Unencrypted biometric file; you must delete it. |
| `didCaptureAutomatically` | `bool` | `true` = captured after all steps passed; `false` = manual capture button after timeout. |
| `completedSteps` | `List<LivelynessStep>` | Steps passed before capture (default `const []`). May be partial on manual capture. |
| `motionHeuristicResult` | `MotionHeuristicResult?` | Set only when the heuristic is enabled. Advisory. |
| `delete()` | `Future<bool>` | Deletes the file; `false` if nothing was there. |

Also `copyWith`, `toMap` / `fromMap`, `toJson` / `fromJson`. `toString()` redacts the path and
prints only the motion verdict. `toMap()` serializes the verdict only; `fromMap(toMap())` is not
equal to the original when a variance was non-zero. `==` compares `imgPath`,
`didCaptureAutomatically` and `motionHeuristicResult` (not `completedSteps`).

## `MotionHeuristicConfig`

Advisory only, not anti-spoofing; read [security-and-anti-spoofing.md](security-and-anti-spoofing.md)
first. Constructor validates in release too (`ArgumentError`): `windowSize > 1`,
`minPassingSignals` in 1..4, no negative thresholds.

| Field | Type | Default | Meaning |
|---|---|---|---|
| `enabled` | `bool` | `false` | Turn the heuristic on. |
| `windowSize` | `int` | `45` | Frames per analysis window (about 1.5 s at 30 fps). |
| `minHeadYVariance` | `double` | `0.3` | Min std dev of head Y angle. |
| `minHeadXVariance` | `double` | `0.2` | Min std dev of head X angle. |
| `minEyeVariance` | `double` | `0.02` | Min std dev of eye-open probability. |
| `minBboxJitter` | `double` | `1.5` | Min std dev magnitude of the bounding-box center, pixels. |
| `minPassingSignals` | `int` | `3` | Signals that must pass for a `motion` verdict. |
| `blockOnStill` | `bool` | `false` | Reject capture on a `still` verdict. |
| `blockOnInconclusive` | `bool` | `false` | Reject capture on an `inconclusive` verdict. |
| `blockMessage` | `String` | `MotionHeuristicConfig.defaultBlockMessage` | Shown and announced when a capture is blocked. |
| `onMotionHeuristicResult` | `void Function(MotionHeuristicResult)?` | `null` | Every capture attempt, including blocked ones. Not serialized, not part of equality. |

`copyWith`, `toMap` / `fromMap`, `toJson` / `fromJson` also exist.

`MotionHeuristicResult`: `verdict` (`MotionHeuristicVerdict { motion, still, inconclusive }`),
`headYVariance`, `headXVariance`, `eyeVariance`, `bboxJitter`, `passingSignals`,
`framesAnalyzed`. `toMap()` is verdict-only, `toDetailedMap()` includes the raw signals
(behavioural biometrics, do not log or persist unencrypted). `MotionHeuristicResult.inconclusive()`
builds an empty result.

## `OvalConfig`

| Field | Type | Default | Meaning |
|---|---|---|---|
| `widthFraction` | `double` | `0.72` | Oval width as a fraction of canvas width. |
| `aspectRatio` | `double` | `1.32` | Height = width x this. |
| `verticalOffsetFraction` | `double` | `-0.06` | Vertical offset as a fraction of height; negative moves up. |
| `blurSigma` | `double` | `8.0` | Blur of the frosted area outside the oval. |
| `ringStrokeWidth` | `double` | `5.0` | Progress ring stroke. |
| `ringTrackColor` | `Color` | `0x33FFFFFF` | Unfilled ring track. |
| `ringPadding` | `double` | `6.0` | Gap between oval edge and ring. |

## `CameraConfig`

| Field | Type | Default | Meaning |
|---|---|---|---|
| `resolution` | `ResolutionPreset` | `ResolutionPreset.high` | Camera resolution. |
| `preferredLens` | `CameraLensDirection` | `CameraLensDirection.front` | Lens to select; the flow pops `null` if none matches. |
| `maxDetectionFps` | `int` | `30` | Frames per second fed to the detector. `<= 0` or `>= 30` = unthrottled. |

## `InfoScreenConfig` and `GuidanceItem`

Used when `startWithInfoScreen` is `true`.

| Field | Type | Default | Meaning |
|---|---|---|---|
| `title` | `String` | `"Verify it's really you"` | Screen title. |
| `subtitle` | `String` | `"Follow the on-screen prompts to confirm you're a real, live person."` | Subtitle. |
| `guidanceItems` | `List<GuidanceItem>` | two items: "Good Lighting", "Look Straight" | Guidance rows. |
| `buttonText` | `String` | `"Begin Verification"` | Start button label. |
| `backgroundGradient` | `List<Color>` | `[0xFF14161B, 0xFF1F2330]` | Background, top to bottom. |
| `buttonGradient` | `List<Color>` | `[0xFF00E5A0, 0xFF00B4D8]` | Button fill. |
| `lottieAsset` | `String?` | `null` | Custom Lottie asset key; `null` = bundled animation. Bundled keys only, never user or remote input. |
| `lottieFromPackage` | `bool` | `false` | Resolve `lottieAsset` from this package's assets instead of the app's. |

`GuidanceItem(icon: IconData, title: String, description: String)`, all required.

## `LivelynessSemanticsConfig`

| Field | Type | Default | Meaning |
|---|---|---|---|
| `closeLabel` | `String` | `'Close liveness check'` | Close button label. |
| `captureLabel` | `String` | `'Capture photo'` | Manual capture button label. |
| `progressLabel` | `String` | `'Liveness progress'` | Progress node label. |
| `progressValue` | `String Function(int done, int total)?` | `null` | Progress value text; `null` = `"$done of $total"`. |
| `verificationCompleteAnnouncement` | `String` | `'Liveness verification complete'` | On success. |
| `faceLostAnnouncement` | `String` | `'Face not detected. Position your face inside the oval.'` | Once when a seen face is lost. |
| `timeoutAnnouncement` | `String` | `'Liveness detection timed out.'` | On timeout with no capture fallback. |
| `captureAvailableAnnouncement` | `String` | `'Capture button available. Double tap to take a photo.'` | When the manual capture button appears. |
| `announce` | `bool` | `true` | Emit screen-reader announcements. |
| `hapticOnStepComplete` | `bool` | `true` | Medium haptic on each completed step. |

`progressValueFor(done, total)` returns the text that will be used.

## Exported but not part of the supported contract

Exported through the `src` barrel, but implementation detail, not documented as stable:

- `LivelynessDetectionScreen(config:)`: the route's screen; use `detect()` instead.
- `LivelynessInfoWidget({onStartTap, config})` and `FaceVerticesOverlay`: screen building blocks.
- `FaceDetectorPainter`, `OvalOverlayPainter`, `InvertedOvalClipper`, `livelynessOvalRect()`.
- `MotionHeuristicAnalyzer` and `shouldBlock()`.
- `FaceDetectionModel`, `MathHelper`, `Utils`, `AssetConstants`, `StringConstants`, and the
  `LDIntExtension` / `LDDoubleExtension` / `LDListExtension` helpers.
- `LivelynessDetectionPlatform` / `MethodChannelLivelynessDetection`: unused plugin template,
  exported by `index.dart` only.

Hidden from the barrel on purpose (`@visibleForTesting`, tests import the file directly):
`GlassCircleButton`, `LivelynessProgressSemantics`, `LivelynessStepTitle`,
`LivelynessCaptureButton`. `livelynessAnnounce` / `livelynessHaptic` are likewise not exported.
