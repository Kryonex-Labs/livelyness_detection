import 'package:livelyness_detection/index.dart';

/// Overall verdict reached by the motion heuristic.
enum MotionHeuristicVerdict {
  /// Enough micro-movement signals passed — the face was moving.
  motion,

  /// Too little variance across the window — a suspected still image (a flat,
  /// non-moving image). Advisory only; this is not proof of a spoof.
  still,

  /// Not enough frames were collected to decide (window never filled).
  inconclusive,
}

/// Result of a motion heuristic analysis pass.
///
/// Carries the overall [verdict] plus signal values, readable on the object or
/// via [toDetailedMap]; do not log or persist unencrypted (behavioural
/// biometrics). All variance fields are standard deviations measured across the
/// collected frame window.
class MotionHeuristicResult extends Equatable {
  /// Overall verdict.
  final MotionHeuristicVerdict verdict;

  /// Standard deviation of the head euler Y angle across the window (degrees).
  final double headYVariance;

  /// Standard deviation of the head euler X angle across the window (degrees).
  final double headXVariance;

  /// Standard deviation of eye-open probability across the window.
  final double eyeVariance;

  /// Standard deviation magnitude of the bounding-box center (pixels).
  final double bboxJitter;

  /// How many of the signals passed their threshold.
  final int passingSignals;

  /// Number of frames analyzed to produce this result.
  final int framesAnalyzed;

  const MotionHeuristicResult({
    required this.verdict,
    required this.headYVariance,
    required this.headXVariance,
    required this.eyeVariance,
    required this.bboxJitter,
    required this.passingSignals,
    required this.framesAnalyzed,
  });

  /// A result for when the window never filled: no decision could be made.
  factory MotionHeuristicResult.inconclusive({int framesAnalyzed = 0}) {
    return MotionHeuristicResult(
      verdict: MotionHeuristicVerdict.inconclusive,
      headYVariance: 0.0,
      headXVariance: 0.0,
      eyeVariance: 0.0,
      bboxJitter: 0.0,
      passingSignals: 0,
      framesAnalyzed: framesAnalyzed,
    );
  }

  /// Verdict-only serialization: omits raw variance signals (behavioral
  /// biometrics) so they do not leak when the caller persists or uploads
  /// CapturedImage.toMap(). Use [toDetailedMap] when you need the full
  /// telemetry and accept the privacy implications.
  ///
  /// Lossy round trip by design: because the variance signals are dropped,
  /// `fromMap(toMap())` returns them as `0.0`, so it is NOT equal to the
  /// original when any variance was non-zero. Use [toDetailedMap] for a
  /// value-preserving round trip.
  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'verdict': verdict.index,
      'passingSignals': passingSignals,
      'framesAnalyzed': framesAnalyzed,
    };
  }

  /// Full serialization including raw variance signals. These are behavioral
  /// biometric telemetry: do not persist or transmit unencrypted.
  Map<String, dynamic> toDetailedMap() {
    return <String, dynamic>{
      'verdict': verdict.index,
      'headYVariance': headYVariance,
      'headXVariance': headXVariance,
      'eyeVariance': eyeVariance,
      'bboxJitter': bboxJitter,
      'passingSignals': passingSignals,
      'framesAnalyzed': framesAnalyzed,
    };
  }

  /// Restores from a map. Variance signals absent from a verdict-only
  /// [toMap] come back as `0.0` (see [toMap] — the round trip is lossy by
  /// design). Non-finite (`NaN` / infinity) doubles are treated as absent and
  /// read as `0.0` so they cannot sneak past downstream range checks or crash
  /// `toInt()`.
  factory MotionHeuristicResult.fromMap(Map<String, dynamic> map) {
    final verdictIndex = map['verdict'];
    final verdict = (verdictIndex is int &&
            verdictIndex >= 0 &&
            verdictIndex < MotionHeuristicVerdict.values.length)
        ? MotionHeuristicVerdict.values[verdictIndex]
        : MotionHeuristicVerdict.inconclusive;
    double d(Object? v) =>
        v is num && v.toDouble().isFinite ? v.toDouble() : 0.0;
    int i(Object? v) => v is num && v.toDouble().isFinite ? v.toInt() : 0;
    return MotionHeuristicResult(
      verdict: verdict,
      headYVariance: d(map['headYVariance']),
      headXVariance: d(map['headXVariance']),
      eyeVariance: d(map['eyeVariance']),
      bboxJitter: d(map['bboxJitter']),
      passingSignals: i(map['passingSignals']),
      framesAnalyzed: i(map['framesAnalyzed']),
    );
  }

  /// Encodes the verdict-only [toMap]; same lossy round trip (variances drop to
  /// `0.0`).
  String toJson() => json.encode(toMap());

  factory MotionHeuristicResult.fromJson(String source) =>
      MotionHeuristicResult.fromMap(json.decode(source));

  @override
  List<Object?> get props => [
        verdict,
        headYVariance,
        headXVariance,
        eyeVariance,
        bboxJitter,
        passingSignals,
        framesAnalyzed,
      ];

  // Verdict-only: the raw variance signals are behavioral biometrics and must
  // not leak into logs. Read the fields directly when you need the detail.
  @override
  String toString() => 'MotionHeuristicResult(verdict: $verdict)';
}
