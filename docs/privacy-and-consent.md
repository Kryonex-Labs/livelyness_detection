# Privacy and consent

A face image is biometric data. This page lists what the package touches and what you, the integrating app, must do. It is not legal advice; check with counsel for your jurisdictions.

## Roles

You are the data controller. The package is a client-side library with no server and no consent UI. Purpose, lawful basis, consent, retention and disclosure are your responsibility.

## Data inventory

| Data | Where it lives | Who cleans it up |
|---|---|---|
| Selfie JPEG | Written by the `camera` plugin's `takePicture()` (`livelyness_detection_screen.dart:583`) unencrypted, in the app's temporary directory (per the `CapturedImage.delete()` doc comment; the exact location is chosen by the plugin). Path returned as `CapturedImage.imgPath`. | You. On success the package does not delete it; call `await capturedImage.delete()` (`captured_image.dart`, `delete()`). |
| Orphaned captures | A capture finished after the screen closed, or after the flow already completed. | The package deletes these itself (`livelyness_detection_screen.dart:584-591`, `:627-637`). |
| `Face` objects | Passed to your `DetectionConfig.onFaceDetected` callback on every detected frame (`livelyness_detection_screen.dart:381`). | You. Do not store, log or transmit them, or keep a reference past the callback. |
| Path to the JPEG | `CapturedImage.imgPath`, also emitted by `toJson()` and `toMap()` (`captured_image.dart`). `toString()` prints `<redacted>` instead. | You. Do not log the path, the JSON, or the map. |
| Motion-variance signals | `MotionHeuristicResult` (scalar head/eye/bbox standard deviations) — behavioural biometrics. Produced only when the opt-in motion heuristic is enabled, passed to your `MotionHeuristicConfig.onMotionHeuristicResult` callback on every capture attempt, and attached to `CapturedImage.motionHeuristicResult`. Not persisted by the package. `toMap()`/`toString()` are verdict-only; the raw signals surface only via `toDetailedMap()` or direct field reads (`motion_heuristic_result.dart`). | You. Do not log, persist or transmit the raw signals unencrypted. |

The package's Dart code makes no network calls. The `camera` and `google_mlkit_face_detection` native dependencies are not audited here; ML Kit face detection runs on-device.

## Consent

- Obtain consent in your app before calling `LivelynessDetection.detect()`. Do not rely on the camera permission prompt: it is not consent to biometric processing.
- `InfoScreenConfig` / `startWithInfoScreen` shows instructions (how to position your face). It is not a consent mechanism and records nothing.
- There is no built-in consent widget. That is intentional and out of scope (#39): consent wording, record-keeping and withdrawal depend on your legal basis and product.

Illustrative gating (your dialog, your storage):

```dart
Future<void> startVerification(BuildContext context) async {
  // Your own consent UI and record keeping.
  final bool consented = await showBiometricConsentDialog(context);
  if (!consented || !context.mounted) return;

  final CapturedImage? result = await LivelynessDetection.detect(
    context: context,
    config: DetectionConfig(
      steps: [
        LivelynessStepItem(
          step: LivelynessStep.blink,
          title: 'Blink',
          isCompleted: false,
        ),
      ],
    ),
  );
  if (result == null) return; // cancelled or timed out

  try {
    await uploadForVerification(File(result.imgPath)); // your code
  } finally {
    await result.delete();
  }
}
```

`showBiometricConsentDialog` and `uploadForVerification` are placeholders for your code.

## Retention

- Delete the JPEG as soon as it has been uploaded or verified. Use `try/finally` so an upload failure does not leave it behind.
- Also delete it if the user abandons your flow after `detect()` returns.
- Do not log `imgPath`, `toJson()` output, the image, or `Face` data. Crash reporters and analytics SDKs count as logs.
- Do not copy the image into backups, galleries or shared storage.
- On the server, keep the image only as long as verification needs it, and state that period in your privacy notice.

## Laws that may apply

Examples only, not a checklist and not legal advice:

- e.g. EU/UK GDPR, where biometric data used to identify a person is special-category data (Art. 9) and usually needs explicit consent or another Art. 9 condition.
- e.g. Illinois BIPA, and other US state biometric or consumer privacy laws, which often require written notice and consent and a retention policy.
- e.g. India's Digital Personal Data Protection Act, 2023, which requires notice and consent for processing personal data.
- e.g. sector rules such as HIPAA biometric identifiers, or local KYC regulations that set their own retention rules.

Also see app-store requirements (privacy labels, Data safety section, camera usage strings).
