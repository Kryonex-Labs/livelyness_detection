import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:livelyness_detection/index.dart';
// These are package-internal (not exported by the public barrel); tests import
// them directly via src/ paths.
import 'package:livelyness_detection/src/core/helpers/semantics_helpers.dart';
import 'package:livelyness_detection/src/screens/livelyness_detection_screen.dart'
    show
        GlassCircleButton,
        LivelynessProgressSemantics,
        LivelynessStepTitle,
        LivelynessCaptureButton;

void main() {
  Widget wrap(Widget child) =>
      MaterialApp(home: Scaffold(body: Center(child: child)));

  group('GlassCircleButton', () {
    testWidgets('exposes its label as an accessible button', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(wrap(
        GlassCircleButton(
          icon: Icons.close_rounded,
          semanticLabel: 'Close liveness check',
          onTap: () {},
        ),
      ));
      final node = tester.getSemantics(find.byType(GlassCircleButton));
      expect(node.label, 'Close liveness check');
      expect(node, isSemantics(isButton: true));
      handle.dispose();
    });

    testWidgets('meets the 48x48 minimum tap target', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(wrap(
        GlassCircleButton(
          icon: Icons.close_rounded,
          semanticLabel: 'Close liveness check',
          onTap: () {},
        ),
      ));
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      handle.dispose();
    });
  });

  group('LivelynessCaptureButton', () {
    testWidgets('exposes the configured label as a button', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(wrap(
        LivelynessCaptureButton(
          label: 'Take a snapshot',
          color: null,
          onPressed: () {},
        ),
      ));
      final node = tester.getSemantics(find.byType(LivelynessCaptureButton));
      expect(node.label, 'Take a snapshot');
      expect(node, isSemantics(isButton: true));
      handle.dispose();
    });

    testWidgets('meets the 48x48 minimum tap target', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(wrap(
        LivelynessCaptureButton(
          label: 'Take a snapshot',
          color: null,
          onPressed: () {},
        ),
      ));
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      handle.dispose();
    });
  });

  group('LivelynessProgressSemantics', () {
    testWidgets('reports default label and "done of total" value',
        (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(wrap(
        const LivelynessProgressSemantics(
          config: LivelynessSemanticsConfig(),
          done: 1,
          total: 3,
          child: SizedBox(width: 10, height: 10),
        ),
      ));
      final node =
          tester.getSemantics(find.byType(LivelynessProgressSemantics));
      expect(node.label, 'Liveness progress');
      expect(node.value, '1 of 3');
      handle.dispose();
    });

    testWidgets('honours config overrides and custom progressValue',
        (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(wrap(
        LivelynessProgressSemantics(
          config: LivelynessSemanticsConfig(
            progressLabel: 'Avance',
            progressValue: (done, total) => 'paso $done de $total',
          ),
          done: 2,
          total: 4,
          child: const SizedBox(width: 10, height: 10),
        ),
      ));
      final node =
          tester.getSemantics(find.byType(LivelynessProgressSemantics));
      expect(node.label, 'Avance');
      expect(node.value, 'paso 2 de 4');
      handle.dispose();
    });

    testWidgets('excludes the decorative child from the semantics tree',
        (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(wrap(
        const LivelynessProgressSemantics(
          config: LivelynessSemanticsConfig(),
          done: 0,
          total: 3,
          child: Text('decorative-ring', textDirection: TextDirection.ltr),
        ),
      ));
      expect(find.bySemanticsLabel('decorative-ring'), findsNothing);
      handle.dispose();
    });
  });

  group('LivelynessStepTitle', () {
    testWidgets('marks the title as a live region', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(wrap(
        const LivelynessStepTitle(
          title: 'Blink your eyes',
          style: TextStyle(),
        ),
      ));
      final node = tester.getSemantics(find.text('Blink your eyes'));
      expect(node, isSemantics(isLiveRegion: true));
      handle.dispose();
    });
  });

  group('livelynessHaptic', () {
    testWidgets('fires mediumImpact when enabled, no-op when disabled',
        (tester) async {
      final calls = <MethodCall>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'HapticFeedback.vibrate') calls.add(call);
          return null;
        },
      );

      livelynessHaptic(
          const LivelynessSemanticsConfig(hapticOnStepComplete: false));
      await tester.pump();
      expect(calls, isEmpty);

      livelynessHaptic(const LivelynessSemanticsConfig());
      await tester.pump();
      expect(calls, hasLength(1));
      expect(calls.single.arguments, 'HapticFeedbackType.mediumImpact');

      tester.binding.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null);
    });
  });

  group('livelynessAnnounce', () {
    testWidgets('sends an accessibility message only when announce is on',
        (tester) async {
      final messages = <ByteData?>[];
      tester.binding.defaultBinaryMessenger.setMockMessageHandler(
        SystemChannels.accessibility.name,
        (message) async {
          messages.add(message);
          return null;
        },
      );

      late BuildContext ctx;
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: Builder(builder: (c) {
            ctx = c;
            return const SizedBox();
          }),
        ),
      );

      livelynessAnnounce(
        ctx,
        const LivelynessSemanticsConfig(announce: false),
        'hidden',
      );
      await tester.pump();
      expect(messages, isEmpty);

      livelynessAnnounce(ctx, const LivelynessSemanticsConfig(), 'spoken');
      await tester.pump();
      expect(messages, hasLength(1));
      final decoded = const StandardMessageCodec()
          .decodeMessage(messages.single) as Map<Object?, Object?>;
      expect(decoded['type'], 'announce');
      expect((decoded['data'] as Map)['message'], 'spoken');

      tester.binding.defaultBinaryMessenger
          .setMockMessageHandler(SystemChannels.accessibility.name, null);
    });
  });
}
