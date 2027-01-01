# livelyness_detection

![](https://img.shields.io/pub/publisher/livelyness_detection) ![](https://img.shields.io/github/issues-raw/Kryonex-Labs/livelyness_detection) ![](https://img.shields.io/github/languages/count/Kryonex-Labs/livelyness_detection)
![](https://img.shields.io/pub/likes/livelyness_detection) ![](https://img.shields.io/pub/points/livelyness_detection) ![](https://img.shields.io/pub/popularity/livelyness_detection) ![](https://img.shields.io/pub/v/livelyness_detection)
![](https://img.shields.io/github/directory-file-count/Kryonex-Labs/livelyness_detection) ![](https://img.shields.io/github/repo-size/Kryonex-Labs/livelyness_detection) ![](https://img.shields.io/github/commit-activity/w/Kryonex-Labs/livelyness_detection) ![](https://img.shields.io/github/contributors/Kryonex-Labs/livelyness_detection)

## Index

- [What is Livelyness Detection?](#what-is-livelyness-detection)
- [Platform Support](#platform-support)
- [Installation](#installation)
- [Usage](#usage)
- [Configuration](#configuration)
  - [DetectionConfig](#detectionconfig)
  - [LivelynessStep & LivelynessStepItem](#livelynessstep--livelynessstepitem)
  - [DetectionThreshold](#detectionthreshold)
  - [OvalConfig](#ovalconfig)
  - [CameraConfig](#cameraconfig)
  - [StepCardStyle](#stepcardstyle)
  - [InfoScreenConfig](#infoscreenconfig)
  - [LivelynessSemanticsConfig](#livelynesssemanticsconfig)
- [Accessibility](#accessibility)
- [Privacy & Biometric Data](#privacy--biometric-data)
- [Documentation](#documentation)
- [Contributors](#contributors)

## What is Livelyness Detection?

A Flutter package that runs an active challenge-response liveness check on the device: the user is asked to blink, smile, or turn their head left or right (`LivelynessStep`), each step is verified from ML Kit face-detection output, and a selfie is captured once all steps pass. It uses no texture analysis, depth sensing, or passive presentation attack detection.

> **Not certified anti-spoofing.** This package has not been evaluated against ISO/IEC 30107-3 and does not claim to stop printed photos, screen replays, deepfakes, virtual cameras, or masks. Do not use it as the sole gate for KYC, payments, or authentication. Treat the result as an untrusted client-side signal and verify server-side. See [Security & anti-spoofing](docs/security-and-anti-spoofing.md), [Server-side verification](docs/server-side-verification.md), and [Privacy & consent](docs/privacy-and-consent.md).

## Platform Support

| iOS | Android | MacOS | Web | Linux | Windows |
| :-: | :-----: | :---: | :-: | :---: | :-----: |
| ✅  |   ✅    |  ❌   | ❌  |  ❌   |   ❌    |

## Installation

#### Flutter Setup

Add `livelyness_detection` to your `pubspec.yaml` dependencies.

```sh
flutter pub add livelyness_detection
```

#### Native Setup

<details>
  <summary>iOS</summary>

1. Open the `ios/Runner/Info.plist` file and add the camera usage description inside the `<dict>` tag:

```xml
<key>NSCameraUsageDescription</key>
<string>Used to verify you are a live person.</string>
```

> The camera runs with audio disabled, so no `NSMicrophoneUsageDescription` is required. Use a purpose-specific string: App Review rejects vague copy.

2. Open the `ios/Runner/Podfile` and set the platform:

```ruby
platform :ios, '14.0'
```

3. Set the deployment target in the Xcode project accordingly.

</details>

<details>
  <summary>Android</summary>

1. Set `minSdkVersion` to `21` in `android/app/build.gradle`.
2. Add the camera permission to `android/app/src/main/AndroidManifest.xml`:

```xml
<uses-permission android:name="android.permission.CAMERA" />
```

</details>

## Usage

```dart
final CapturedImage? result = await LivelynessDetection.detect(
  context: context,
  config: DetectionConfig(
    steps: [
      LivelynessStepItem(
        step: LivelynessStep.blink,
        title: "Blink",
        isCompleted: false,
      ),
      LivelynessStepItem(
        step: LivelynessStep.smile,
        title: "Smile",
        isCompleted: false,
      ),
    ],
    startWithInfoScreen: true,
  ),
);
```

The returned `CapturedImage` contains:
- `imgPath` - path to the captured JPEG
- `didCaptureAutomatically` - `true` if captured after all steps passed, `false` if the user used the manual capture fallback after timeout
- `completedSteps` - list of steps the user completed
- `motionHeuristicResult` - `MotionHeuristicResult?`; `null` unless `motionHeuristicConfig.enabled` is `true`. Advisory only

Call `await result.delete()` when you are done with the file (see [Privacy & Biometric Data](#privacy--biometric-data)).

### Demo

<img width="320" alt="Livelyness Detection Demo" src="https://github.com/Kryonex-Labs/livelyness_detection/raw/develop/lib/src/assets/demo/liveliness_example.gif" />

## Configuration

### DetectionConfig

The main configuration object passed to `LivelynessDetection.detect()`.

| Parameter | Type | Default | Description |
|-----------|------|---------|-------------|
| `steps` | `List<LivelynessStepItem>` | **required** | Liveness challenges the user must complete. Run in list order unless `shuffleSteps` is set. |
| `shuffleSteps` | `bool` | `false` | Shuffle step order once per `detect()` call. UX friction only, not replay defence; for that, have your server issue a one-time random step sequence and pass it as `steps` (see [server-side-verification](docs/server-side-verification.md)). Must stay `false` with a server-issued sequence, since shuffling breaks the server check that `completedSteps` matches the issued order. |
| `thresholds` | `List<DetectionThreshold>` | `const []` | Custom sensitivity thresholds per detection type. Built-in defaults apply when empty. |
| `startWithInfoScreen` | `bool` | `false` | Show an instructional screen before detection begins. |
| `maxSecToDetect` | `int` | `15` | Timeout in seconds. Detection ends after this duration. |
| `allowAfterMaxSec` | `bool` | `false` | If `true`, a manual capture button appears on timeout and a tap returns a `CapturedImage` with `didCaptureAutomatically: false` (steps not necessarily completed). If `false`, timeout returns `null`. |
| `showFacialVertices` | `bool` | `false` | Render raw face mesh vertices on the camera preview (debug). |
| `displayLines` | `bool` | `true` | Draw face contour lines on the preview. |
| `displayDots` | `bool` | `true` | Draw face contour dots on the preview. |
| `contourLineColor` | `Color` | `#EAEAEA` | Color of the face contour lines. |
| `contourDotColor` | `Color` | `#EAEAEA` | Color of the face contour dots. |
| `contourLineWidth` | `double` | `1.6` | Width of contour lines. |
| `contourDotRadius` | `double` | `2.0` | Radius of contour dots. |
| `dashValues` | `List<double>?` | `null` | Dash pattern for contour lines. Solid line when `null`. |
| `captureButtonColor` | `Color?` | `null` | Color of the manual capture button. |
| `overlayColor` | `Color` | `0xCC000000` | Color of the area outside the face oval. |
| `progressColor` | `Color` | `0xFF4CD964` | Color of the progress ring around the oval. |
| `stepCardStyle` | `StepCardStyle` | `const StepCardStyle()` | Styling for the step instruction card. |
| `ovalConfig` | `OvalConfig` | `const OvalConfig()` | Shape and size of the face oval guide. |
| `cameraConfig` | `CameraConfig` | `const CameraConfig()` | Camera resolution, lens, and FPS. |
| `motionHeuristicConfig` | `MotionHeuristicConfig` | `MotionHeuristicConfig()` (disabled) | Opt-in advisory motion heuristic (`enabled: false` by default). Flags a still, flat, non-moving image; it is **not** anti-spoofing and does not catch hand-held photos, screen replays, deepfakes, or masks. See [Security & anti-spoofing](docs/security-and-anti-spoofing.md). |
| `semanticsConfig` | `LivelynessSemanticsConfig` | `const LivelynessSemanticsConfig()` | Screen-reader labels/announcements and haptics. See [Accessibility](#accessibility). |
| `infoScreenConfig` | `InfoScreenConfig` | `const InfoScreenConfig()` | Content for the info screen (when `startWithInfoScreen` is `true`). |
| `routeBuilder` | `Route<CapturedImage?> Function(Widget screen)?` | `null` | Custom route transition. Uses `MaterialPageRoute` when `null`. |

#### Callbacks

| Callback | Signature | Description |
|----------|-----------|-------------|
| `onStepCompleted` | `void Function(LivelynessStep step, int completedCount, int totalSteps)?` | Fired each time a step is completed, with the number of steps done so far and the total. |
| `onFaceDetected` | `void Function(Face face)?` | Fired on every frame where a face is detected. `Face` is ML Kit's type and is biometric data: do not log or persist it. |
| `onTimeout` | `void Function()?` | Fired when `maxSecToDetect` is reached. |
| `onComplete` | `void Function(CapturedImage? result)?` | Fired with the final result just before the screen closes. `null` if no image was captured. |

### LivelynessStep & LivelynessStepItem

`LivelynessStep` is an enum defining the available challenges:

| Step | Description |
|------|-------------|
| `blink` | User must blink both eyes. |
| `turnLeft` | User must turn head to the left. |
| `turnRight` | User must turn head to the right. |
| `smile` | User must smile. |

Wrap each step in a `LivelynessStepItem`:

```dart
LivelynessStepItem(
  step: LivelynessStep.blink,
  title: "Blink your eyes",  // displayed to the user
  isCompleted: false,         // always start as false
  detectionColor: Colors.green, // optional: color when this step completes
)
```

`step`, `title` and `isCompleted` are required. `thresholdToCheck` (`double?`) is stored but not read by the detection screen; use `DetectionThreshold` instead.

### DetectionThreshold

Fine-tune sensitivity per detection type. Pass these in `DetectionConfig.thresholds`.

#### SmileDetectionThreshold

| Parameter | Default | Range | Description |
|-----------|---------|-------|-------------|
| `probability` | `0.75` | 0.0 - 1.0 | Minimum smile probability to register. Lower = more sensitive. |

#### BlinkDetectionThreshold

| Parameter | Default | Range | Description |
|-----------|---------|-------|-------------|
| `leftEyeProbability` | `0.25` | 0.0 - 1.0 | Left eye open probability **below** which a blink is registered. |
| `rightEyeProbability` | `0.25` | 0.0 - 1.0 | Right eye open probability **below** which a blink is registered. |

#### HeadTurnDetectionThreshold

| Parameter | Default | Range | Description |
|-----------|---------|-------|-------------|
| `rotationAngle` | `45.0` | above 0, below 180 | Minimum head rotation angle (degrees) to register a turn. |

```dart
DetectionConfig(
  steps: [...],
  thresholds: [
    SmileDetectionThreshold(probability: 0.6),
    BlinkDetectionThreshold(
      leftEyeProbability: 0.3,
      rightEyeProbability: 0.3,
    ),
    HeadTurnDetectionThreshold(rotationAngle: 30.0),
  ],
)
```

### OvalConfig

Controls the face guide oval overlay.

| Parameter | Default | Description |
|-----------|---------|-------------|
| `widthFraction` | `0.72` | Oval width as fraction of screen width. |
| `aspectRatio` | `1.32` | Height-to-width ratio of the oval. |
| `verticalOffsetFraction` | `-0.06` | Vertical offset (-1.0 to 1.0). Negative = up. |
| `blurSigma` | `8.0` | Blur intensity of the area outside the oval. |
| `ringStrokeWidth` | `5.0` | Width of the progress ring stroke. |
| `ringTrackColor` | `0x33FFFFFF` | Color of the unfilled ring track. |
| `ringPadding` | `6.0` | Padding between the oval and the ring. |

### CameraConfig

| Parameter | Default | Description |
|-----------|---------|-------------|
| `resolution` | `ResolutionPreset.high` | Camera resolution preset. |
| `preferredLens` | `CameraLensDirection.front` | Which camera to use. |
| `maxDetectionFps` | `30` | Max frames per second for face detection processing. Lower = less CPU. |

### StepCardStyle

Customize the instruction card shown during each step.

| Parameter | Type | Default | Description |
|-----------|------|---------|-------------|
| `backgroundColor` | `Color` | `0x33FFFFFF` | Card background color. |
| `borderColor` | `Color` | `0x4DFFFFFF` | Card border color. |
| `borderRadius` | `double` | `20` | Card corner radius. |
| `textStyle` | `TextStyle` | white, size 20, `w600` | Text style for the step title. |
| `iconColor` | `Color` | `Colors.white` | Color of the step icon. |

### InfoScreenConfig

Shown when `startWithInfoScreen: true`. Lets you display preparation instructions before detection.

| Parameter | Type | Default | Description |
|-----------|------|---------|-------------|
| `title` | `String` | `"Verify it's really you"` | Screen title. |
| `subtitle` | `String` | `"Follow the on-screen prompts to confirm you're a real, live person."` | Subtitle / description. |
| `guidanceItems` | `List<GuidanceItem>` | two built-in tips (lighting, look straight) | Guidance tips. Each `GuidanceItem` has a required `icon` (`IconData`), `title` and `description` (`String`). |
| `buttonText` | `String` | `"Begin Verification"` | CTA button text. |
| `backgroundGradient` | `List<Color>` | `[0xFF14161B, 0xFF1F2330]` | Background gradient colors. |
| `buttonGradient` | `List<Color>` | `[0xFF00E5A0, 0xFF00B4D8]` | Button gradient colors. |
| `lottieAsset` | `String?` | `null` | Lottie animation asset path. |
| `lottieFromPackage` | `bool` | `false` | Whether the Lottie asset is from a package. |

### LivelynessSemanticsConfig

Screen-reader labels, live announcements and haptics. A bare
`const LivelynessSemanticsConfig()` gives an accessible flow with English
defaults; override any field to localise or opt out.

| Parameter | Type | Default | Description |
|-----------|------|---------|-------------|
| `closeLabel` | `String` | `'Close liveness check'` | Semantics label for the close button. |
| `captureLabel` | `String` | `'Capture photo'` | Semantics label for the manual capture button. |
| `progressLabel` | `String` | `'Liveness progress'` | Semantics label for the oval/progress node. |
| `progressValue` | `String Function(int done, int total)?` | `null` | Builds the spoken progress value. Defaults to `"$done of $total"`. |
| `verificationCompleteAnnouncement` | `String` | `'Liveness verification complete'` | Announced when all steps pass. |
| `faceLostAnnouncement` | `String` | `'Face not detected. …'` | Announced once when a detected face is lost. |
| `timeoutAnnouncement` | `String` | `'Liveness detection timed out.'` | Announced on timeout (no manual fallback). |
| `captureAvailableAnnouncement` | `String` | `'Capture button available. …'` | Announced when the manual-capture fallback appears. |
| `announce` | `bool` | `true` | Emit live announcements to screen readers. |
| `hapticOnStepComplete` | `bool` | `true` | Fire a medium-impact haptic on step completion. |

## Accessibility

The detection screen supports VoiceOver (iOS) and TalkBack (Android) out of the
box:

- The close and manual-capture controls are exposed as labelled buttons with a
  minimum 48x48 tap target.
- The current step instruction is a live region, so screen readers re-announce
  it whenever the challenge changes.
- The oval/progress ring reports a single `progressLabel` + `"done of total"`
  value; decorative blur, the face-mesh overlay and the success check icon are
  hidden from the semantics tree.
- State transitions are announced (verification complete, face lost, timeout,
  capture available) and a haptic fires on each completed step. Per-step
  completion is conveyed by the next step's live-region title plus the haptic,
  so there is no separate "step completed" announcement.

All labels, announcements and the progress-value text are configurable via
[`LivelynessSemanticsConfig`](#livelynesssemanticsconfig); set `announce: false`
or `hapticOnStepComplete: false` to opt out.

## Privacy & Biometric Data

A captured face is **biometric data**. Depending on your jurisdiction it may be regulated as a special category of personal data (e.g. GDPR Art. 9) or under biometric privacy laws (e.g. BIPA). This is not legal advice.

- This package's Dart code makes no network calls. The `camera` and `google_mlkit_face_detection` native dependencies are not audited here; ML Kit face detection runs on-device.
- A single unencrypted JPEG is written to the app's temporary/cache directory by the camera plugin. Call `await capturedImage.delete()` when you are done; the package does not delete it on success.
- You (the app) are the data controller. Obtain consent **before** calling `detect()`. The optional info screen is instructional, not a consent flow, and the package ships no consent widget.
- Do not log `CapturedImage` naively: `toString()` redacts the path, but `imgPath`, `toJson()` and `toMap()` expose it.
- `completedSteps` and `didCaptureAutomatically` are client-side signals only and can be forged. Verify server-side for any authentication decision.

Details: [Privacy & consent](docs/privacy-and-consent.md) and [Server-side verification](docs/server-side-verification.md).

## Documentation

- [Security & anti-spoofing](docs/security-and-anti-spoofing.md)
- [Privacy & consent](docs/privacy-and-consent.md)
- [Server-side verification](docs/server-side-verification.md)
- [Docs index](docs/README.md)

## Contributors

<a href="https://github.com/Kryonex-Labs/livelyness_detection/graphs/contributors"><img src="https://contrib.rocks/image?repo=Kryonex-Labs/livelyness_detection" width="128" height="128" /></a>
