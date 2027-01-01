# Architecture

> **Summary (for AI):** Pure-Dart Flutter package, one screen for iOS and Android. Entry:
> `LivelynessDetection.detect(context:, config:)` pushes `LivelynessDetectionScreen`, which reads
> `camera` frames, runs `google_mlkit_face_detection`, decides each step inline in `_detect()`,
> captures with `takePicture()` and pops a `CapturedImage`. The optional motion heuristic and the
> accessibility layer (semantics, announcements, haptics) hook into that same screen. Everything
> is configured through one `DetectionConfig`.

## What runs where

Pure-Dart Flutter package. The pubspec has no `flutter: plugin:` block, so it is a plain package
with no native code of its own. Native work comes from pub plugins:

- `google_mlkit_face_detection` - the face detector (eye-open and smile probabilities, head
  Euler angles, optional contours).
- `camera` - camera preview, image stream and `takePicture()`.

The same screen and the same detection logic run on iOS and Android. The only per-platform
branches are the camera image format and the rotation / coordinate maths (see
[Platform differences](#platform-differences)).

## Module map

```
lib/
  livelyness_detection.dart   CONSUMER ENTRY. LivelynessDetection.detect(); re-exports src/.
  index.dart                  internal barrel: re-exports third-party deps + src/ + the two
                              platform-interface files. Does NOT export LivelynessDetection.
  livelyness_detection_platform_interface.dart  ┐ unused plugin template (getPlatformVersion);
  livelyness_detection_method_channel.dart       ┘ no native side registers it
  src/
    index.dart                exports core/ and screens/
    core/
      constants/        AssetConstants, StringConstants
      enums/            LivelynessStep { blink, turnLeft, turnRight, smile }
      models/           DetectionConfig (+ StepCardStyle), DetectionThreshold (+ Smile / Blink /
                        HeadTurn), LivelynessStepItem, CapturedImage, OvalConfig, CameraConfig,
                        InfoScreenConfig (+ GuidanceItem), LivelynessSemanticsConfig,
                        MotionHeuristicConfig, MotionHeuristicResult (+ Verdict),
                        FaceDetectionModel
      motion_heuristic/ MotionHeuristicAnalyzer, shouldBlock()
      helpers/          MathHelper (overlay coordinate mapping), Utils, semantics_helpers.dart
                        (livelynessAnnounce / livelynessHaptic; NOT exported)
      extensions/       small int / double / List<Point> helpers
      custom_painters/  FaceDetectorPainter (contour vertices), OvalOverlayPainter +
                        InvertedOvalClipper + livelynessOvalRect (scrim, frosted surround, ring)
    screens/
      livelyness_detection_screen.dart   LivelynessDetectionScreen + state; also the
                                         @visibleForTesting widgets (hidden from the barrel)
      components/   detection_widget.dart (FaceVerticesOverlay), info_widget.dart
                    (LivelynessInfoWidget, the intro screen)
    assets/         Lottie JSON, mesh png, demo gifs
```

What a consumer sees: `livelyness_detection.dart` exports `LivelynessDetection` and everything
under `src/` except the `hide`n screen widgets and `semantics_helpers.dart`. It does not
re-export third-party packages, so import `camera` / `google_mlkit_face_detection` / `flutter`
yourself for types such as `Face` or `Color`. The supported contract is listed in
[api-reference.md](api-reference.md); other exported symbols (painters, `MathHelper`, the
screen itself) are implementation detail.

## Data flow

```
LivelynessDetection.detect(context, config)
  guard: a second call while one is on screen returns null
  Navigator.push (config.routeBuilder, else MaterialPageRoute) -> LivelynessDetectionScreen
    optional info screen (startWithInfoScreen) -> user taps start
    CameraController.startImageStream           camera, front lens by default, NV21 / BGRA8888
      _processCameraImage                       drops frames above cameraConfig.maxDetectionFps
        _inputImageFromCamera                   CameraImage -> ML Kit InputImage
          FaceDetector.processImage             accurate mode, classification + tracking on
            no face:  reset motion window, reset all steps, face-lost announcement
            face:     onFaceDetected(face)
                      MotionHeuristicAnalyzer.addSample(face)   (only if enabled)
                      _detect(face, currentStep)                blink / turn / smile thresholds
                        step passed: haptic, onStepCompleted, ring animation, next step
                        last step passed: _takePicture(didCaptureAutomatically: true)
    _takePicture
      motion heuristic gate (only if enabled): computeVerdict -> onMotionHeuristicResult
        blocked (shouldBlock): show + announce blockMessage, reset steps, keep feed, no capture
      stopImageStream -> takePicture() -> XFile
    _onDetectionCompleted -> onComplete(result) -> Navigator.pop(CapturedImage?)
```

Timeout runs beside this: one `Timer(maxSecToDetect)` per camera start. On expiry it calls
`onTimeout`, then either shows the manual capture button (`allowAfterMaxSec`) or pops `null`.
Closing the screen, or an unrecoverable camera error (no camera, permission denied, more than
two failed capture retries), also pops `null`.

How each gesture is decided is in [detection-flow.md](detection-flow.md).

## Where the optional layers plug in

**Motion heuristic** (`core/motion_heuristic/`). The screen creates one `MotionHeuristicAnalyzer`
only when `motionHeuristicConfig.enabled` is true. It receives scalar signals from each detected
face (never the `Face` object), is reset when the face is lost, and is asked for a verdict at
capture time. The verdict is attached to `CapturedImage.motionHeuristicResult` and can block the
capture through `shouldBlock()`. It is advisory and not anti-spoofing; see
[security-and-anti-spoofing.md](security-and-anti-spoofing.md).

**Semantics and accessibility** (`LivelynessSemanticsConfig`, `semantics_helpers.dart`). Labels
for the close button, capture button and progress node come from the config. Announcements go
through `livelynessAnnounce` (gated on `announce`) on state transitions: verification complete,
face lost, timeout, capture button available, and the motion block message. `livelynessHaptic`
fires on each completed step (gated on `hapticOnStepComplete`).

**Privacy handling in the pipeline.** Consumer callbacks are wrapped so a throw is reported via
`FlutterError.reportError` and never breaks the flow. A capture that finishes after the flow has
already closed is deleted by the screen. See [privacy-and-consent.md](privacy-and-consent.md).

## Platform differences

These are code-level branches, not known behavioural bugs:

- Image format: Android requests `nv21`, iOS `bgra8888`; other formats are dropped
  (`livelyness_detection_screen.dart`, `_startLiveFeed` and `_inputImageFromCamera`).
- Rotation: iOS uses the sensor orientation; Android combines sensor orientation with device
  orientation, and the lens direction decides the sign.
- Overlay mapping: `MathHelper.translateX/translateY` divide by a different image dimension on
  iOS than on Android.

## Dependencies (`pubspec.yaml`)

| Package | Constraint | Used for |
|---|---|---|
| `camera` | `^0.12.2` | preview, image stream, capture |
| `google_mlkit_face_detection` | `^0.15.1` | face detection |
| `animate_do` | `^5.1.0` | step-complete check animation (`ZoomIn`); re-exported by `index.dart` |
| `lottie` | `^3.8.2` | info-screen animation |
| `equatable` | `^3.0.0` | `DetectionThreshold`, `MotionHeuristicConfig`, `MotionHeuristicResult` equality |
| `collection` | `^1.19.1` | `firstWhereOrNull` |
| `uuid` | `^4.6.0` | `Utils.generate()`; re-exported by `index.dart` |
| `plugin_platform_interface` | `^2.1.8` | only the unused platform-interface template |

Dev: `flutter_lints ^6.0.0`, `flutter_test`. Environment: Dart `>=3.4.3 <4.0.0`, Flutter
`>=3.22.0`. Version history is in [versions.md](versions.md).
