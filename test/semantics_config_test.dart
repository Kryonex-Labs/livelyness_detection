import 'package:flutter_test/flutter_test.dart';
import 'package:livelyness_detection/index.dart';

void main() {
  group('LivelynessSemanticsConfig.progressValueFor', () {
    test('defaults to "done of total" format when no builder is given', () {
      const config = LivelynessSemanticsConfig();
      expect(config.progressValueFor(0, 3), '0 of 3');
      expect(config.progressValueFor(2, 3), '2 of 3');
    });

    test('uses the custom progressValue builder when provided', () {
      final config = LivelynessSemanticsConfig(
        progressValue: (done, total) => '$done/$total done',
      );
      expect(config.progressValueFor(1, 4), '1/4 done');
    });

    test('ships accessible English defaults', () {
      const config = LivelynessSemanticsConfig();
      expect(config.closeLabel, 'Close liveness check');
      expect(config.captureLabel, 'Capture photo');
      expect(config.announce, isTrue);
      expect(config.hapticOnStepComplete, isTrue);
    });
  });
}
