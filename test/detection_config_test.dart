import 'package:flutter_test/flutter_test.dart';
import 'package:livelyness_detection/index.dart';

DetectionConfig _config({bool? shuffle}) {
  final steps = [
    LivelynessStepItem(
      step: LivelynessStep.blink,
      title: 'Blink',
      isCompleted: false,
    ),
  ];
  return shuffle == null
      ? DetectionConfig(steps: steps)
      : DetectionConfig(steps: steps, shuffleSteps: shuffle);
}

void main() {
  test('shuffleSteps defaults to false', () {
    expect(_config().shuffleSteps, isFalse);
  });

  test('shuffleSteps true is stored', () {
    expect(_config(shuffle: true).shuffleSteps, isTrue);
  });
}
