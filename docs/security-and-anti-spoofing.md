# Security and anti-spoofing

This package runs an active challenge-response liveness check on the device. It is a usability and friction layer, not a certified presentation attack detection (PAD) system. Read this page before using it in any flow where a wrong "live" decision has a cost.

## What it does

- Asks the user to complete the `LivelynessStep`s you configure, one at a time in the order you give them (unless `shuffleSteps` is set): `blink`, `turnLeft`, `turnRight`, `smile` (`lib/src/core/enums/livelyness_step.dart`).
- Decides each step from ML Kit face-detection output (eye-open probability, head yaw, smile probability) in `_detect()` (`lib/src/screens/livelyness_detection_screen.dart`).
- Resets all steps if the face is lost for a frame.
- Captures a selfie JPEG once every step has passed, and returns it with `completedSteps` and `didCaptureAutomatically`.

## What it does not do

- No texture, moire, reflection, or depth analysis.
- No passive PAD and no model trained on attack data.
- No camera-integrity check: it cannot tell a real camera from a virtual camera or injected frames.
- No protection of the result. `CapturedImage` is a plain Dart object and the JPEG is a plain file.
- No ISO/IEC 30107-3 (or iBeta, or any other) evaluation. Do not describe it as certified anti-spoofing.

## Attacks versus what the package does

| Attack | What the package does | Practical risk |
|---|---|---|
| Printed photo | Head-turn and smile steps are hard for a flat print. A blink step can be faked by a short video. | Reduced for photos, but not a defence. |
| Screen replay (video of the victim) | A video can contain blinks, smiles and head turns, and the steps are checked only by face-detector output. | Not defended. |
| Deepfake, virtual camera, frame injection | Nothing. The package consumes whatever the camera plugin delivers. | Not defended. Requires server-side controls and device attestation. |
| 3D mask | Nothing specific to depth or material. | Not defended. |
| Tampered result (forged `completedSteps`, swapped JPEG, patched app) | Nothing. Everything runs in the client. | Not defended. The server must not trust the client. |

## Reading the result

- `completedSteps` lists the steps that passed before capture. It is a client-side claim.
- `didCaptureAutomatically == true` means capture was triggered after all steps passed. The automatic path only fires when every step is complete (`livelyness_detection_screen.dart:507`).
- `didCaptureAutomatically == false` means the user tapped the manual capture button (`livelyness_detection_screen.dart:810`, calling `_takePicture(didCaptureAutomatically: false)`). That button only appears after `maxSecToDetect` elapses, and only when `allowAfterMaxSec` is `true` (default `false`, `detection_config.dart:137`; timer handling at `livelyness_detection_screen.dart:268`). In that case the picture may have been taken without completing the steps, so `completedSteps` may be partial or empty. Treat it as a weaker result, or leave `allowAfterMaxSec` off.
- Both values can be forged by anyone controlling the app or device.

## Randomising steps

You choose the step list. Randomising it on the client makes a casual replay slightly harder, but an attacker who controls the client can read the list or record every variant. It is friction, not replay defence. Real replay resistance needs a challenge issued by the server, see [server-side-verification.md](server-side-verification.md).

The `DetectionConfig.shuffleSteps` flag does this client-side shuffle (default `false`); it carries the same caveat.

## Motion heuristic (#41)

An optional motion heuristic is under development (#41); it is not presentation attack detection and should be treated as an advisory signal.

## Recommended use

- Use the package for UX: guide the user to a usable, front-facing selfie and deter trivial attempts.
- Do not use it as the only control for KYC, payments, account recovery, or authentication.
- Verify server-side with a server-issued challenge and server-side analysis of the image: [server-side-verification.md](server-side-verification.md).
- If you need a defensible anti-spoofing claim, use a PAD product that has been independently evaluated against ISO/IEC 30107-3.
- Handle the captured image as biometric data: [privacy-and-consent.md](privacy-and-consent.md).
