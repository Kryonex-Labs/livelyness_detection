# Known issues and limitations

> **Summary (for AI):** Current limitations of 2.x. Main ones: the motion heuristic is advisory
> with untuned defaults; the detection screen and block banner have no widget tests (camera);
> `SemanticsService.announce` is deprecated but kept for the SDK floor; iOS and Android only;
> the captured JPEG is unencrypted (#38). Open GitHub issues: #30 (Android contour on thin
> faces, awaiting retest), #35 (passive PAD, blocked), #38 (encrypted capture), #42 (macOS). The
> pre-2.0 V1/V2 bugs (`turnRight` auto-pass, ignored thresholds, `configure()` asserts) no longer
> exist; the screens and `configure()` were removed in 2.0.0.

Checked against the source on the 2.1.0 branch. For what the check does and does not defend
against, see [security-and-anti-spoofing.md](security-and-anti-spoofing.md).

## Limitations

- **Not certified anti-spoofing.** Active challenge-response only; no texture, depth or
  passive PAD. A screen replay or deepfake can pass the steps.
- **Motion heuristic is advisory and its defaults are untuned.** It is off by default and
  fails open. It catches only a still, flat, non-moving image; a hand-held photo, replay,
  deepfake or mask passes. The default thresholds (`minHeadYVariance 0.3`, `minHeadXVariance
  0.2`, `minEyeVariance 0.02`, `minBboxJitter 1.5`, 3 of 4 signals, 45-frame window) are
  starting values, and nothing in the repo records calibration against real devices or attacks.
  Test on your target devices before enabling `blockOnStill` or `blockOnInconclusive`.
  The result is client-side and unauthenticated.
- **Manual capture can be step-less.** With `allowAfterMaxSec: true` the capture button can
  produce an image with partial or empty `completedSteps` (`didCaptureAutomatically: false`).
- **Any frame with no face resets all steps** to step 0.
- **The timer restarts when the camera restarts.** `maxSecToDetect` starts on each camera start
  and is cancelled when the app goes inactive, so returning from the background gives a fresh
  timeout.
- **`thresholdToCheck` and `detectionColor` on `LivelynessStepItem` are not read.** They are
  stored and serialized but the detection screen ignores them. Use `DetectionConfig.thresholds`.
- **Only the first threshold of each type is used.** If `thresholds` holds two
  `BlinkDetectionThreshold`s, the second is ignored.
- **Threshold range checks are `assert`s.** They do not run in release builds. Also
  `SmileDetectionThreshold.fromMap` / `BlinkDetectionThreshold.fromMap` default a missing key to
  `0.0` (not `0.75` / `0.25`), while `HeadTurnDetectionThreshold.fromMap` defaults to `45.0`.
- **Captured image is an unencrypted JPEG** in the app's temp directory. The package deletes it
  only when the capture is orphaned; otherwise you must call `CapturedImage.delete()`. See
  [privacy-and-consent.md](privacy-and-consent.md) and #38 below.
- **Platforms:** iOS and Android. Web, desktop and macOS are not supported (#42).
- **Lens:** the flow pops `null` if no camera matches `cameraConfig.preferredLens`; there is no
  fallback to another lens.

## Testing gaps

- **`LivelynessDetectionScreen` is not widget-tested.** It drives a real `CameraController` and
  an ML Kit detector, which need a device. `test/` covers the config models, the motion analyzer
  (including `shouldBlock`), semantics config, and the small accessibility widgets that are
  hidden from the public barrel.
- **The motion-heuristic block banner** (`_buildBlockBanner`, shown when `blockOnStill` or
  `blockOnInconclusive` rejects a capture) is part of that screen and is likewise not widget-tested.
  Only the decision logic behind it is.

## Platform notes

- **`SemanticsService.announce` is deprecated in newer Flutter.** The package keeps it because
  its replacement, `sendAnnouncement`, postdates the SDK floor (`flutter >=3.22.0`). It is
  wrapped in one helper with an `ignore: deprecated_member_use`
  (`lib/src/core/helpers/semantics_helpers.dart`). Switch when the floor moves past the
  release that added the new API.
- **iOS and Android take different camera paths.** Android streams `nv21`, iOS `bgra8888`;
  rotation is computed differently; `MathHelper` divides by a different image dimension on iOS.
  These are deliberate, but they are why on-device verification on both platforms matters.
  Whether they change detection quality is not recorded in this repo.

## Open GitHub issues

- **#30 - Android face contour lines too wide on a thin face.** Reported against the pre-2.0 API. 2.0.1 rewrote
  the screen so the overlay shares the preview's `BoxFit.cover` transform, which should fix
  scale mismatch, but it has not been confirmed on a real Android device. Awaiting a retest on
  2.0.1 or later. If it still reproduces, report device model, Android version, package
  version and a recording with `showFacialVertices: true`.
- **#35 - Passive anti-spoofing (MiniFASNet).** The original proposal was a bundled TFLite
  model with a `spoofScore`. 2.1.0 (unreleased) adds the opt-in motion heuristic instead, which is not PAD.
  The MiniFASNet approach is blocked on the licence of the model weights.
- **#38 - Encrypted capture option.** Proposed `encryptionKey` on `DetectionConfig`, AES-256-GCM
  before writing, `CapturedImage.decrypt(key)`. Not implemented.
- **#42 - macOS support.** Blocked on two things: `google_mlkit_face_detection` has no macOS
  build, and the official `camera` plugin has no macOS support. The issue proposes Apple Vision
  plus a macOS camera layer. Not started.

## Housekeeping

- **Unused code** (safe to delete, none of it is part of the supported API):
  - `livelyness_detection_platform_interface.dart` and `livelyness_detection_method_channel.dart`
    are the untouched plugin template (`getPlatformVersion`). There is no `flutter: plugin:`
    block, so the channel has no native side. `plugin_platform_interface` is only there for them.
  - `FaceDetectionModel`, `Utils`, `StringConstants` and the `LD*Extension` helpers are not
    referenced by the screen (`InfoScreenConfig` inlines the same strings).
  - The `livelyness-success` and `step_completed` Lottie files and `final-mesh.png` are declared
    as assets but never rendered. Only `livelyness-start` is used (the info screen).
- **Naming is permanent.** "Livelyness" is a misspelling of "liveliness" baked into the pub
  package name and every public symbol. Renaming is a breaking change. Do not fix it casually.
- **README config tables can lag the code.** Where the README and [api-reference.md](api-reference.md)
  disagree, the API reference and the source win.
