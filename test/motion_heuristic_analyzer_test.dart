import 'package:flutter_test/flutter_test.dart';
import 'package:livelyness_detection/index.dart';

/// Builds a minimal [Face] carrying only the scalar signals the motion heuristic reads.
/// Pass `null` for a signal to simulate a device/mode that omits it.
Face _face({
  double? headY = 0.0,
  double? headX = 0.0,
  double? leftEye = 1.0,
  double? rightEye = 1.0,
  double centerX = 100.0,
  double centerY = 100.0,
}) {
  return Face(
    boundingBox: Rect.fromCenter(
      center: Offset(centerX, centerY),
      width: 50,
      height: 50,
    ),
    landmarks: const <FaceLandmarkType, FaceLandmark?>{},
    contours: const <FaceContourType, FaceContour?>{},
    headEulerAngleY: headY,
    headEulerAngleX: headX,
    leftEyeOpenProbability: leftEye,
    rightEyeOpenProbability: rightEye,
  );
}

void main() {
  final config = MotionHeuristicConfig(windowSize: 10);

  group('MotionHeuristicAnalyzer', () {
    test('constant values across the window => still', () {
      final analyzer = MotionHeuristicAnalyzer(config);
      for (var i = 0; i < config.windowSize; i++) {
        analyzer.addSample(_face()); // identical every frame (no motion)
      }
      expect(analyzer.isReady, isTrue);

      final result = analyzer.computeVerdict();
      expect(result.verdict, MotionHeuristicVerdict.still);
      expect(result.passingSignals, 0);
      expect(result.framesAnalyzed, config.windowSize);
      expect(result.headYVariance, 0.0);
      expect(result.bboxJitter, 0.0);
    });

    test('noisy/varied values across the window => motion', () {
      final analyzer = MotionHeuristicAnalyzer(config);
      for (var i = 0; i < config.windowSize; i++) {
        analyzer.addSample(_face(
          headY: i.toDouble(), // large spread
          headX: i * 0.5,
          leftEye: i.isEven ? 0.3 : 0.9, // eye jitter
          rightEye: i.isEven ? 0.4 : 0.8,
          centerX: 100.0 + i * 5, // bbox drift
          centerY: 100.0 + i * 3,
        ));
      }
      final result = analyzer.computeVerdict();
      expect(result.verdict, MotionHeuristicVerdict.motion);
      expect(result.passingSignals, 4);
    });

    test('partial window => not ready', () {
      final analyzer = MotionHeuristicAnalyzer(config);
      for (var i = 0; i < config.windowSize - 1; i++) {
        analyzer.addSample(_face(headY: i.toDouble()));
      }
      expect(analyzer.isReady, isFalse);
    });

    test('reset clears the buffer and the cached verdict', () {
      final analyzer = MotionHeuristicAnalyzer(config);
      // Fill with constant data => still, and cache it.
      for (var i = 0; i < config.windowSize; i++) {
        analyzer.addSample(_face());
      }
      expect(analyzer.computeVerdict().verdict, MotionHeuristicVerdict.still);

      analyzer.reset();
      expect(analyzer.isReady, isFalse);

      // A fresh window of varied data must yield a NEW verdict, proving the
      // cached still result and the old samples were cleared.
      for (var i = 0; i < config.windowSize; i++) {
        analyzer.addSample(_face(
          headY: i.toDouble(),
          headX: i * 0.5,
          leftEye: i.isEven ? 0.3 : 0.9,
          rightEye: i.isEven ? 0.4 : 0.8,
          centerX: 100.0 + i * 5,
          centerY: 100.0 + i * 3,
        ));
      }
      expect(analyzer.computeVerdict().verdict, MotionHeuristicVerdict.motion);
    });

    test('ring buffer wraps: verdict reflects recent samples, not initial ones',
        () {
      final analyzer = MotionHeuristicAnalyzer(config);
      // Fill the window with varied data => motion.
      void feedVaried() {
        for (var i = 0; i < config.windowSize; i++) {
          analyzer.addSample(_face(
            headY: i.toDouble(),
            headX: i * 0.5,
            leftEye: i.isEven ? 0.3 : 0.9,
            rightEye: i.isEven ? 0.4 : 0.8,
            centerX: 100.0 + i * 5,
            centerY: 100.0 + i * 3,
          ));
        }
      }

      feedVaried();
      expect(analyzer.computeVerdict().verdict, MotionHeuristicVerdict.motion);

      // Now overwrite the whole window with constant frames. Because the buffer
      // slides (wraps), the stale varied samples are gone and the verdict must
      // recompute to still — proving no fill-once freeze and no cached verdict.
      for (var i = 0; i < config.windowSize; i++) {
        analyzer.addSample(_face()); // constant
      }
      expect(analyzer.computeVerdict().verdict, MotionHeuristicVerdict.still);
    });

    test('computeVerdict before ready is inconclusive and is not cached', () {
      final analyzer = MotionHeuristicAnalyzer(config);
      for (var i = 0; i < config.windowSize - 1; i++) {
        analyzer.addSample(_face(headY: i.toDouble()));
      }
      // Window not full yet.
      expect(analyzer.isReady, isFalse);
      expect(analyzer.computeVerdict().verdict,
          MotionHeuristicVerdict.inconclusive);

      // One more frame fills it; the earlier inconclusive must NOT be cached —
      // a real verdict is produced over the (varied) window.
      analyzer.addSample(_face(
        headY: 99,
        headX: 50,
        leftEye: 0.2,
        rightEye: 0.9,
        centerX: 999,
        centerY: 999,
      ));
      expect(analyzer.isReady, isTrue);
      expect(analyzer.computeVerdict().verdict,
          isNot(MotionHeuristicVerdict.inconclusive));
    });

    test('null signals are excluded, not counted as failing (no false reject)',
        () {
      final analyzer = MotionHeuristicAnalyzer(config);
      // Device returns null head angles and null eye probabilities every frame,
      // but the bbox center jitters like a real face. Only 1 signal (bbox) is
      // evaluable, which is < minPassingSignals (3), so the verdict must be
      // inconclusive — NOT still (the old 0.0/1.0 fallback false-rejected here).
      for (var i = 0; i < config.windowSize; i++) {
        analyzer.addSample(_face(
          headY: null,
          headX: null,
          leftEye: null,
          rightEye: null,
          centerX: 100.0 + i * 5,
          centerY: 100.0 + i * 3,
        ));
      }
      final result = analyzer.computeVerdict();
      expect(result.verdict, MotionHeuristicVerdict.inconclusive);
      expect(result.verdict, isNot(MotionHeuristicVerdict.still));
    });

    test('MotionHeuristicResult.inconclusive factory', () {
      final r = MotionHeuristicResult.inconclusive(framesAnalyzed: 5);
      expect(r.verdict, MotionHeuristicVerdict.inconclusive);
      expect(r.framesAnalyzed, 5);
      expect(r.passingSignals, 0);
    });
  });

  group('MotionHeuristicConfig', () {
    test('blockOnInconclusive defaults to false (fail open)', () {
      expect(MotionHeuristicConfig().blockOnInconclusive, isFalse);
    });

    test('blockOnInconclusive survives copyWith / round-trips through a map',
        () {
      final cfg = MotionHeuristicConfig().copyWith(blockOnInconclusive: true);
      expect(cfg.blockOnInconclusive, isTrue);
      expect(MotionHeuristicConfig.fromMap(cfg.toMap()).blockOnInconclusive,
          isTrue);
    });

    test('constructor validates in release (throws on degenerate values)', () {
      expect(() => MotionHeuristicConfig(windowSize: 1), throwsArgumentError);
      expect(() => MotionHeuristicConfig(minPassingSignals: 0),
          throwsArgumentError);
      expect(() => MotionHeuristicConfig(minPassingSignals: 5),
          throwsArgumentError);
      expect(
          () => MotionHeuristicConfig(minBboxJitter: -1), throwsArgumentError);
    });

    test('fromMap sanitizes malformed dynamic values without TypeError', () {
      final cfg = MotionHeuristicConfig.fromMap(<String, dynamic>{
        'enabled': 'yes', // wrong type -> default false
        'windowSize': '30', // wrong type -> default 45
        'blockOnInconclusive': 1, // wrong type -> default false
      });
      expect(cfg.enabled, isFalse);
      expect(cfg.windowSize, 45);
      expect(cfg.blockOnInconclusive, isFalse);
    });

    test('defaults are all off: opt-in, no auto-reject', () {
      final cfg = MotionHeuristicConfig();
      expect(cfg.enabled, isFalse);
      expect(cfg.blockOnStill, isFalse);
      expect(cfg.blockOnInconclusive, isFalse);
    });

    test('blockMessage has an English default and round-trips', () {
      final cfg = MotionHeuristicConfig();
      expect(cfg.blockMessage, MotionHeuristicConfig.defaultBlockMessage);
      final custom = cfg.copyWith(blockMessage: 'Please hold still');
      expect(custom.blockMessage, 'Please hold still');
      expect(
        MotionHeuristicConfig.fromMap(custom.toMap()).blockMessage,
        'Please hold still',
      );
    });
  });

  group('MotionHeuristicResult serialization', () {
    final detailed = MotionHeuristicResult(
      verdict: MotionHeuristicVerdict.motion,
      headYVariance: 1.5,
      headXVariance: 0.7,
      eyeVariance: 0.3,
      bboxJitter: 4.2,
      passingSignals: 4,
      framesAnalyzed: 45,
    );

    test('toMap round trip is lossy by design: variances come back as 0', () {
      final restored = MotionHeuristicResult.fromMap(detailed.toMap());
      expect(restored.verdict, MotionHeuristicVerdict.motion);
      expect(restored.passingSignals, 4);
      expect(restored.framesAnalyzed, 45);
      // Variance signals are dropped by the verdict-only toMap.
      expect(restored.headYVariance, 0.0);
      expect(restored.bboxJitter, 0.0);
      expect(restored, isNot(detailed));
    });

    test('toDetailedMap round trip preserves variance signals', () {
      final restored = MotionHeuristicResult.fromMap(detailed.toDetailedMap());
      expect(restored, detailed);
    });

    test('fromMap ignores non-finite doubles (NaN/infinity) without crashing',
        () {
      final restored = MotionHeuristicResult.fromMap(<String, dynamic>{
        'verdict': MotionHeuristicVerdict.motion.index,
        'headYVariance': double.nan,
        'headXVariance': double.infinity,
        'bboxJitter': double.negativeInfinity,
        'passingSignals': double.nan, // must not crash toInt()
        'framesAnalyzed': 10,
      });
      expect(restored.headYVariance, 0.0);
      expect(restored.headXVariance, 0.0);
      expect(restored.bboxJitter, 0.0);
      expect(restored.passingSignals, 0);
      expect(restored.framesAnalyzed, 10);
    });
  });

  group('MotionHeuristicConfig fromMap NaN hardening', () {
    test('NaN threshold falls back to default, never slips past the guard', () {
      // NaN < 0 is false, so without the isFinite guard a NaN threshold would
      // survive the constructor. It must fall back to the default instead.
      final cfg = MotionHeuristicConfig.fromMap(<String, dynamic>{
        'minHeadYVariance': double.nan,
        'minBboxJitter': double.infinity,
      });
      expect(cfg.minHeadYVariance, 0.3); // default
      expect(cfg.minBboxJitter, 1.5); // default
      expect(cfg.minHeadYVariance.isFinite, isTrue);
    });
  });

  group('shouldBlock', () {
    const motion = MotionHeuristicVerdict.motion;
    const still = MotionHeuristicVerdict.still;
    const inconclusive = MotionHeuristicVerdict.inconclusive;

    test('disabled config never blocks', () {
      final cfg = MotionHeuristicConfig(
        enabled: false,
        blockOnStill: true,
        blockOnInconclusive: true,
      );
      expect(shouldBlock(still, cfg), isFalse);
      expect(shouldBlock(inconclusive, cfg), isFalse);
      expect(shouldBlock(motion, cfg), isFalse);
    });

    test('enabled defaults never block (fail open)', () {
      final cfg = MotionHeuristicConfig(enabled: true);
      expect(shouldBlock(still, cfg), isFalse);
      expect(shouldBlock(inconclusive, cfg), isFalse);
      expect(shouldBlock(motion, cfg), isFalse);
    });

    test('still + blockOnStill blocks only on still', () {
      final cfg = MotionHeuristicConfig(enabled: true, blockOnStill: true);
      expect(shouldBlock(still, cfg), isTrue);
      expect(shouldBlock(inconclusive, cfg), isFalse);
      expect(shouldBlock(motion, cfg), isFalse);
    });

    test('inconclusive + blockOnInconclusive blocks only on inconclusive', () {
      final cfg =
          MotionHeuristicConfig(enabled: true, blockOnInconclusive: true);
      expect(shouldBlock(inconclusive, cfg), isTrue);
      expect(shouldBlock(still, cfg), isFalse);
      expect(shouldBlock(motion, cfg), isFalse);
    });
  });

  group('CapturedImage.copyWith', () {
    test('can clear motionHeuristicResult to null', () {
      final img = CapturedImage(
        imgPath: '/tmp/x.jpg',
        didCaptureAutomatically: true,
        motionHeuristicResult:
            MotionHeuristicResult.inconclusive(framesAnalyzed: 3),
      );
      expect(img.motionHeuristicResult, isNotNull);
      // Explicit null must clear the field (a plain `?? this.x` could not).
      final cleared = img.copyWith(motionHeuristicResult: null);
      expect(cleared.motionHeuristicResult, isNull);
      // Omitting the argument keeps the existing value.
      final kept = img.copyWith(imgPath: '/tmp/y.jpg');
      expect(kept.motionHeuristicResult, isNotNull);
    });

    test('fromMap(toMap()) keeps verdict/signals/frames, zeroes variances', () {
      final original = CapturedImage(
        imgPath: '/tmp/x.jpg',
        didCaptureAutomatically: true,
        motionHeuristicResult: MotionHeuristicResult(
          verdict: MotionHeuristicVerdict.motion,
          passingSignals: 3,
          framesAnalyzed: 45,
          headYVariance: 1.5,
          headXVariance: 2.5,
          eyeVariance: 0.5,
          bboxJitter: 4.0,
        ),
      );
      final r = CapturedImage.fromMap(original.toMap()).motionHeuristicResult!;
      expect(r.verdict, MotionHeuristicVerdict.motion);
      expect(r.passingSignals, 3);
      expect(r.framesAnalyzed, 45);
      expect(r.headYVariance, 0);
      expect(r.headXVariance, 0);
      expect(r.eyeVariance, 0);
      expect(r.bboxJitter, 0);
    });
  });
}
