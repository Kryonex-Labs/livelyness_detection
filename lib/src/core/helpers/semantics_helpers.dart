import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:livelyness_detection/index.dart';

/// Announces [message] to screen readers via the accessibility channel, gated
/// on [LivelynessSemanticsConfig.announce]. No-op when announcements are off.
///
/// Callers are responsible for `mounted`/transition guards so the same message
/// is not announced repeatedly (e.g. face-lost every frame).
void livelynessAnnounce(
  BuildContext context,
  LivelynessSemanticsConfig config,
  String message,
) {
  if (!config.announce) return;
  // ponytail: announce() is deprecated in newer Flutter in favour of
  // sendAnnouncement(View), but that API postdates our pubspec floor (Flutter
  // 3.22 / Dart 3.4.3). Stay on announce() until the floor passes the version
  // that added sendAnnouncement; both send on SystemChannels.accessibility.
  // ignore: deprecated_member_use
  SemanticsService.announce(message, Directionality.of(context));
}

/// Fires a medium-impact haptic, gated on
/// [LivelynessSemanticsConfig.hapticOnStepComplete]. No-op when disabled.
void livelynessHaptic(LivelynessSemanticsConfig config) {
  if (!config.hapticOnStepComplete) return;
  HapticFeedback.mediumImpact();
}
