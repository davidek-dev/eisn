import 'package:eisn/core/design/glyphs.dart';
import 'package:eisn/core/design/tokens.dart';
import 'package:eisn/core/widgets/live/live.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../design/components/host.dart';

void main() {
  group('LiveNumber', () {
    testWidgets('shows value, unit and label as one spoken phrase', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        host(const LiveNumber(value: '5:42', unit: '/km', label: 'pace')),
      );
      expect(find.text('5:42'), findsOneWidget);
      expect(find.text('/km'), findsOneWidget);
      expect(find.bySemanticsLabel('pace, 5:42, /km'), findsOneWidget);
      handle.dispose();
    });

    testWidgets('uses the dot-matrix face', (tester) async {
      await tester.pumpWidget(host(const LiveNumber(value: '1', label: 'x')));
      final style = tester.widget<Text>(find.text('1')).style!;
      expect(style.fontFamily, 'Doto');
    });

    testWidgets('does not overflow in a narrow cell at 200 % text', (
      tester,
    ) async {
      await tester.pumpWidget(
        host(
          const SizedBox(
            width: 90,
            child: LiveNumber(
              value: '12:34:56',
              unit: 'km',
              label: 'moving time',
              size: LiveNumberSize.hero,
            ),
          ),
          textScale: 2,
        ),
      );
      expect(tester.takeException(), isNull);
    });
  });

  group('LiveTimingRing', () {
    Widget ring(double progress, {bool reduced = false}) => MediaQuery(
      data: MediaQueryData(disableAnimations: reduced),
      child: host(
        LiveTimingRing(progress: progress, child: const Text('0:30')),
      ),
    );

    testWidgets('shows its child and the requested size', (tester) async {
      await tester.pumpWidget(ring(0.25));
      expect(find.text('0:30'), findsOneWidget);
      final box = tester.getSize(
        find.descendant(
          of: find.byType(LiveTimingRing),
          matching: find.byType(CustomPaint),
        ),
      );
      expect(box.width, Sizes.liveRing);
    });

    testWidgets('settles on the new progress and survives a reset', (
      tester,
    ) async {
      await tester.pumpWidget(ring(0.2));
      await tester.pumpWidget(ring(0.4));
      await tester.pump(const Duration(milliseconds: 500));
      expect(tester.binding.hasScheduledFrame, isTrue);
      await tester.pumpAndSettle();
      // A new block: back to empty without an animation.
      await tester.pumpWidget(ring(0.0));
      expect(tester.binding.hasScheduledFrame, isFalse);
    });

    testWidgets('does not animate with reduced motion', (tester) async {
      await tester.pumpWidget(ring(0.2, reduced: true));
      await tester.pumpWidget(ring(0.4, reduced: true));
      expect(tester.binding.hasScheduledFrame, isFalse);
    });
  });

  testWidgets('LiveBlockStrip draws one segment per block', (tester) async {
    await tester.pumpWidget(
      host(
        const SizedBox(
          width: 300,
          child: LiveBlockStrip(
            blocks: [
              LiveBlock(weight: 300, state: LiveBlockState.done),
              LiveBlock(weight: 90, state: LiveBlockState.current),
              LiveBlock(weight: 120),
            ],
          ),
        ),
      ),
    );
    expect(find.byType(AnimatedContainer), findsNWidgets(3));
  });

  group('LiveBlockHeader', () {
    testWidgets('shows block, time left and next block', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        host(
          const LiveBlockHeader(
            title: 'run',
            remaining: '1:30',
            progress: 0.5,
            next: 'next: walk 2:00',
          ),
        ),
      );
      expect(find.text('run'), findsOneWidget);
      expect(find.text('1:30'), findsOneWidget);
      expect(find.text('next: walk 2:00'), findsOneWidget);
      expect(find.bySemanticsLabel('run, 1:30'), findsOneWidget);
      handle.dispose();
    });

    testWidgets('hides the next line without one', (tester) async {
      await tester.pumpWidget(
        host(
          const LiveBlockHeader(title: 'walk', remaining: '0:10', progress: 1),
        ),
      );
      expect(find.textContaining('next'), findsNothing);
    });

    testWidgets('fits at 200 % text on a narrow screen', (tester) async {
      await tester.pumpWidget(
        host(
          const SizedBox(
            width: 280,
            child: LiveBlockHeader(
              title: 'run',
              remaining: '10:00',
              progress: 0.1,
              next: 'next: walk 2:00',
            ),
          ),
          textScale: 2,
          scroll: true,
        ),
      );
      expect(tester.takeException(), isNull);
    });
  });

  group('LiveControls', () {
    testWidgets('calls both actions and meets the tap target', (tester) async {
      final handle = tester.ensureSemantics();
      var primary = 0;
      var secondary = 0;
      await tester.pumpWidget(
        host(
          LiveControls(
            primaryLabel: 'pause',
            primaryIcon: EisnGlyphs.pause,
            onPrimary: () => primary++,
            secondaryLabel: 'finish',
            secondaryIcon: EisnGlyphs.stop,
            onSecondary: () => secondary++,
          ),
        ),
      );
      await tester.tap(find.text('pause'));
      await tester.tap(find.text('finish'));
      expect(primary, 1);
      expect(secondary, 1);
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      handle.dispose();
    });

    testWidgets('shows only the main action without a second one', (
      tester,
    ) async {
      await tester.pumpWidget(
        host(LiveControls(primaryLabel: 'start', onPrimary: () {})),
      );
      expect(find.text('start'), findsOneWidget);
      expect(find.byType(Expanded), findsOneWidget);
    });
  });

  testWidgets('LiveSummaryCard lays out the stats in two columns', (
    tester,
  ) async {
    await tester.pumpWidget(
      host(
        const LiveSummaryCard(
          title: 'run done',
          subtitle: 'well done',
          stats: [
            LiveStat(label: 'distance', value: '5.02', unit: 'km'),
            LiveStat(label: 'time', value: '31:20'),
            LiveStat(label: 'pace', value: '6:14', unit: '/km'),
          ],
          footer: Text('actions'),
        ),
        scroll: true,
      ),
    );
    expect(find.text('run done'), findsOneWidget);
    expect(find.byType(LiveNumber), findsNWidgets(3));
    expect(find.text('actions'), findsOneWidget);
    final a = tester.getTopLeft(find.text('5.02')).dy;
    final b = tester.getTopLeft(find.text('31:20')).dy;
    expect(a, b);
  });
}
