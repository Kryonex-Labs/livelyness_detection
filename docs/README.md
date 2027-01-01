# livelyness_detection — docs

> **Summary (for AI):** Docs index for a Flutter **face-liveness** package (blink/turn/smile
> gestures → capture a selfie). Pure Dart; camera + face detection come from the `camera` and
> `google_mlkit_face_detection` plugins. Entry point:
> `LivelynessDetection.detect(context:, config:)`. One screen for all platforms since 2.0.0.
> Not certified anti-spoofing: see the security page.

Flutter package for **face-liveness detection**: ask the user to complete gestures (blink /
turn left / turn right / smile) before a selfie is captured. Pure-Dart package — no native
code of its own; camera + face detection come from the `camera` and
`google_mlkit_face_detection` plugins. This is an on-device, active challenge-response check,
not certified anti-spoofing; see [security-and-anti-spoofing.md](security-and-anti-spoofing.md).

> Note: "livelyness" is a permanent misspelling of *liveliness*, baked into the pub package
> name and every public symbol. Don't "fix" it — it's a breaking rename. See
> [known-issues.md](known-issues.md).

## 30-second usage

```dart
import 'package:livelyness_detection/livelyness_detection.dart';

final CapturedImage? result = await LivelynessDetection.detect(
  context: context,
  config: DetectionConfig(
    steps: [
      LivelynessStepItem(step: LivelynessStep.blink, title: 'Blink', isCompleted: false),
      LivelynessStepItem(step: LivelynessStep.smile, title: 'Smile', isCompleted: false),
    ],
    startWithInfoScreen: true,
    maxSecToDetect: 30,
  ),
);
if (result != null) {
  // null = user cancelled / timed out. Upload, then delete the biometric file.
  await result.delete();
}
```

Import `package:livelyness_detection/livelyness_detection.dart` — **not** `index.dart` (that's
the internal barrel and does not export the `LivelynessDetection` class).

## Doc map

| File | Answers |
|------|---------|
| [architecture.md](architecture.md) | How the code is organised; the frame→detect→capture pipeline; iOS (V1) vs Android (V2). |
| [api-reference.md](api-reference.md) | Every consumer-facing symbol, param, and default. |
| [detection-flow.md](detection-flow.md) | How each gesture is actually decided (thresholds, blink two-phase, timeout, painters). |
| [known-issues.md](known-issues.md) | Confirmed bugs, dead code, and footguns to work around. |
| [security-and-anti-spoofing.md](security-and-anti-spoofing.md) | What the check does and does not defend against; how to read the result. |
| [privacy-and-consent.md](privacy-and-consent.md) | Biometric data inventory, consent before `detect()`, retention. |
| [server-side-verification.md](server-side-verification.md) | Server-issued challenges and image verification; why a client HMAC is not security. |
| [versions.md](versions.md) | SDK / Flutter / FVM pins, dependency table, version-bump history. |

## The one thing to know

The result is a client-side signal and can be forged. Do not use it as the sole gate for KYC,
payments or authentication; verify server-side
([server-side-verification.md](server-side-verification.md)).

> Some pages below (architecture, api-reference, known-issues, versions) still describe the
> pre-2.0 design (V1/V2 screens, `instance.detectLivelyness`, `camerawesome`). The source in
> `lib/src/screens/livelyness_detection_screen.dart` and the root README are authoritative.
