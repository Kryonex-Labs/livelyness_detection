/// Accessibility (screen-reader / haptic) configuration for the detection flow.
///
/// Every default reproduces sensible English behaviour, so passing a bare
/// `const LivelynessSemanticsConfig()` gives a fully accessible flow. Override
/// any label/announcement to localise, or flip [announce] / [hapticOnStepComplete]
/// to opt out.
class LivelynessSemanticsConfig {
  /// Semantics label for the close button.
  final String closeLabel;

  /// Semantics label for the manual capture button.
  final String captureLabel;

  /// Semantics label for the oval / progress-ring node.
  final String progressLabel;

  /// Builds the semantics value spoken for the progress node. When `null`,
  /// `"$done of $total"` is used (see [progressValueFor]).
  final String Function(int done, int total)? progressValue;

  /// Announced when every step is completed and verification succeeds.
  final String verificationCompleteAnnouncement;

  /// Announced once when a previously-detected face is lost and steps reset.
  final String faceLostAnnouncement;

  /// Announced when detection times out (no manual-capture fallback).
  final String timeoutAnnouncement;

  /// Announced when the manual-capture fallback button becomes available.
  final String captureAvailableAnnouncement;

  /// Whether to emit [SemanticsService.announce] announcements at all.
  final bool announce;

  /// Whether to fire [HapticFeedback.mediumImpact] when a step completes.
  final bool hapticOnStepComplete;

  const LivelynessSemanticsConfig({
    this.closeLabel = 'Close liveness check',
    this.captureLabel = 'Capture photo',
    this.progressLabel = 'Liveness progress',
    this.progressValue,
    this.verificationCompleteAnnouncement = 'Liveness verification complete',
    this.faceLostAnnouncement =
        'Face not detected. Position your face inside the oval.',
    this.timeoutAnnouncement = 'Liveness detection timed out.',
    this.captureAvailableAnnouncement =
        'Capture button available. Double tap to take a photo.',
    this.announce = true,
    this.hapticOnStepComplete = true,
  });

  /// Semantics value for the progress node: [progressValue] when provided,
  /// otherwise `"$done of $total"`.
  String progressValueFor(int done, int total) =>
      progressValue?.call(done, total) ?? '$done of $total';
}
