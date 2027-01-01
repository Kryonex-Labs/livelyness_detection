import 'package:livelyness_detection/index.dart';

/// Tunables for the opt-in motion heuristic.
///
/// This is an advisory motion check, **not** presentation attack detection
/// (PAD) and **not** anti-spoofing. It watches the involuntary micro-movements
/// a real, moving face has (tiny head drift, eye-open jitter, bounding-box
/// wobble) across a sliding window of frames. Only a perfectly still, flat,
/// non-moving image shows near-zero variance and is flagged as a suspected
/// still image.
///
/// ## What it does NOT do — read before relying on this
///
/// It catches **only** a still, flat, non-moving image held steady in front of
/// the camera. It does **not** catch:
///
/// - a hand-held photo (the hand's own jitter passes it),
/// - a screen / video replay,
/// - a deepfake,
/// - a printed or 3D mask.
///
/// It is therefore **not a security gate** and must never be treated as one.
///
/// **Disabled by default.** Pass `MotionHeuristicConfig(enabled: true)` to turn
/// it on. When enabled it still **fails open by default**: a `still` verdict
/// only blocks capture when [blockOnStill] is set, and an `inconclusive`
/// verdict only blocks when [blockOnInconclusive] is set. Nothing is
/// auto-rejected unless you opt in.
///
/// The resulting [MotionHeuristicResult] is produced **client-side and is
/// unauthenticated**. It must not be treated as server-side proof of liveness;
/// the server / downstream must independently re-verify the capture.
class MotionHeuristicConfig extends Equatable {
  /// Enable the motion heuristic. Default: `false` (opt-in).
  final bool enabled;

  /// Number of frames to collect before computing a verdict. Default: `45`.
  /// At 30fps this is ~1.5 seconds of data.
  final int windowSize;

  /// Minimum standard deviation of head euler Y angle across the window.
  /// Below this threshold the signal is considered too flat. Default: `0.3`.
  final double minHeadYVariance;

  /// Minimum standard deviation of head euler X angle. Default: `0.2`.
  final double minHeadXVariance;

  /// Minimum standard deviation of eye-open probability. Default: `0.02`.
  final double minEyeVariance;

  /// Minimum standard deviation magnitude of the bounding-box center, in
  /// pixels. Default: `1.5`.
  final double minBboxJitter;

  /// How many of the 4 signals must pass for a `motion` verdict. Default: `3`.
  final int minPassingSignals;

  /// Block capture on a `still` (suspected still image) verdict. Default:
  /// `false` — capture proceeds and the [MotionHeuristicResult] is attached to
  /// the [CapturedImage] for the caller to inspect. Set `true` to reject.
  final bool blockOnStill;

  /// Block capture on an `inconclusive` verdict (the window never filled, so no
  /// decision could be made). Default: `false`.
  ///
  /// The default is deliberately fail-open: inconclusive captures pass so slow
  /// devices / short sessions are not rejected. Set `true` for a fail-closed
  /// posture where a face that never produced enough frames is blocked.
  final bool blockOnInconclusive;

  /// Default English text for [blockMessage].
  static const String defaultBlockMessage =
      "Keep your face in frame and move naturally, then try again.";

  /// Message shown to the user (and announced to screen readers) when a capture
  /// is blocked by [blockOnStill] / [blockOnInconclusive]. English by default.
  final String blockMessage;

  /// Called with the motion heuristic result on every capture attempt —
  /// including blocked ones — so it can fire multiple times per session (each
  /// blocked attempt resets the flow and lets the user retry, firing again).
  ///
  /// The [MotionHeuristicResult] contains raw variance signals (behavioral biometrics).
  /// Do not log, persist, or transmit the result unencrypted. Use
  /// [MotionHeuristicResult.toMap] (verdict-only) for safe serialization, or
  /// [MotionHeuristicResult.toDetailedMap] when you accept the privacy implications.
  ///
  /// Not serialized (excluded from [toMap]/[fromMap]) and excluded from
  /// equality, matching how the detection callbacks are handled elsewhere.
  final void Function(MotionHeuristicResult result)? onMotionHeuristicResult;

  // Not const: the body validates in release too (asserts are stripped, and a
  // degenerate config with bad thresholds could misbehave). Sibling leaf
  // configs stay const; MotionHeuristicConfig is the one whose bad values
  // warrant a runtime check.
  MotionHeuristicConfig({
    this.enabled = false,
    this.windowSize = 45,
    this.minHeadYVariance = 0.3,
    this.minHeadXVariance = 0.2,
    this.minEyeVariance = 0.02,
    this.minBboxJitter = 1.5,
    this.minPassingSignals = 3,
    this.blockOnStill = false,
    this.blockOnInconclusive = false,
    this.blockMessage = defaultBlockMessage,
    this.onMotionHeuristicResult,
  }) {
    if (windowSize <= 1) {
      throw ArgumentError.value(windowSize, 'windowSize', 'must be > 1');
    }
    if (minPassingSignals < 1 || minPassingSignals > 4) {
      throw ArgumentError.value(
          minPassingSignals, 'minPassingSignals', 'must be in 1..4');
    }
    if (minHeadYVariance < 0 ||
        minHeadXVariance < 0 ||
        minEyeVariance < 0 ||
        minBboxJitter < 0) {
      throw ArgumentError(
          'min*Variance / minBboxJitter thresholds must be >= 0');
    }
  }

  MotionHeuristicConfig copyWith({
    bool? enabled,
    int? windowSize,
    double? minHeadYVariance,
    double? minHeadXVariance,
    double? minEyeVariance,
    double? minBboxJitter,
    int? minPassingSignals,
    bool? blockOnStill,
    bool? blockOnInconclusive,
    String? blockMessage,
    void Function(MotionHeuristicResult result)? onMotionHeuristicResult,
  }) {
    return MotionHeuristicConfig(
      enabled: enabled ?? this.enabled,
      windowSize: windowSize ?? this.windowSize,
      minHeadYVariance: minHeadYVariance ?? this.minHeadYVariance,
      minHeadXVariance: minHeadXVariance ?? this.minHeadXVariance,
      minEyeVariance: minEyeVariance ?? this.minEyeVariance,
      minBboxJitter: minBboxJitter ?? this.minBboxJitter,
      minPassingSignals: minPassingSignals ?? this.minPassingSignals,
      blockOnStill: blockOnStill ?? this.blockOnStill,
      blockOnInconclusive: blockOnInconclusive ?? this.blockOnInconclusive,
      blockMessage: blockMessage ?? this.blockMessage,
      onMotionHeuristicResult:
          onMotionHeuristicResult ?? this.onMotionHeuristicResult,
    );
  }

  /// The callback is intentionally omitted — it is not serializable.
  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'enabled': enabled,
      'windowSize': windowSize,
      'minHeadYVariance': minHeadYVariance,
      'minHeadXVariance': minHeadXVariance,
      'minEyeVariance': minEyeVariance,
      'minBboxJitter': minBboxJitter,
      'minPassingSignals': minPassingSignals,
      'blockOnStill': blockOnStill,
      'blockOnInconclusive': blockOnInconclusive,
      'blockMessage': blockMessage,
    };
  }

  /// Missing keys fall back to the constructor defaults (the callback can never
  /// be restored from a map, so it stays `null`). Every value is type-checked
  /// with `is` before use so a malformed dynamic map cannot throw a TypeError;
  /// well-typed but out-of-range values are still rejected by the constructor.
  factory MotionHeuristicConfig.fromMap(Map<String, dynamic> map) {
    // Non-finite (NaN / infinity) doubles fall back to the default: NaN slips
    // past the constructor's `< 0` guard and infinity is a nonsense threshold.
    double d(Object? v, double fallback) =>
        v is num && v.toDouble().isFinite ? v.toDouble() : fallback;
    int i(Object? v, int fallback) =>
        v is num && v.toDouble().isFinite ? v.toInt() : fallback;
    bool b(Object? v, bool fallback) => v is bool ? v : fallback;
    return MotionHeuristicConfig(
      enabled: b(map['enabled'], false),
      windowSize: i(map['windowSize'], 45),
      minHeadYVariance: d(map['minHeadYVariance'], 0.3),
      minHeadXVariance: d(map['minHeadXVariance'], 0.2),
      minEyeVariance: d(map['minEyeVariance'], 0.02),
      minBboxJitter: d(map['minBboxJitter'], 1.5),
      minPassingSignals: i(map['minPassingSignals'], 3),
      blockOnStill: b(map['blockOnStill'], false),
      blockOnInconclusive: b(map['blockOnInconclusive'], false),
      blockMessage: map['blockMessage'] is String
          ? map['blockMessage'] as String
          : defaultBlockMessage,
    );
  }

  String toJson() => json.encode(toMap());

  factory MotionHeuristicConfig.fromJson(String source) =>
      MotionHeuristicConfig.fromMap(json.decode(source));

  /// The callback is excluded: closures are not reliably comparable.
  @override
  List<Object?> get props => [
        enabled,
        windowSize,
        minHeadYVariance,
        minHeadXVariance,
        minEyeVariance,
        minBboxJitter,
        minPassingSignals,
        blockOnStill,
        blockOnInconclusive,
        blockMessage,
      ];

  @override
  String toString() =>
      'MotionHeuristicConfig(enabled: $enabled, windowSize: $windowSize, '
      'minHeadYVariance: $minHeadYVariance, minHeadXVariance: $minHeadXVariance, '
      'minEyeVariance: $minEyeVariance, minBboxJitter: $minBboxJitter, '
      'minPassingSignals: $minPassingSignals, blockOnStill: $blockOnStill, '
      'blockOnInconclusive: $blockOnInconclusive, blockMessage: $blockMessage)';
}
