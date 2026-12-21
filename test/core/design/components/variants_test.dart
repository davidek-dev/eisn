import 'dart:ui' show CheckedState, Tristate;

import 'package:eisn/core/design/components/components.dart';
import 'package:eisn/core/design/glyphs.dart';
import 'package:eisn/core/design/icons.dart';
import 'package:eisn/core/design/tokens.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'host.dart';

Material _materialOf(WidgetTester tester, Finder of) => tester.widget<Material>(
  find.descendant(of: of, matching: find.byType(Material)).first,
);

void main() {
  group('EisnButton variants', () {
    testWidgets('every variant and size renders, taps and is 48 dp', (
      tester,
    ) async {
      var presses = 0;
      for (final variant in EisnButtonVariant.values) {
        for (final size in EisnButtonSize.values) {
          await tester.pumpWidget(
            host(
              EisnButton(
                label: 'go',
                variant: variant,
                size: size,
                onPressed: () => presses++,
              ),
            ),
          );
          await tester.tap(find.text('go'));
          expect(
            tester.getSize(find.byType(EisnButton)).height,
            greaterThanOrEqualTo(Sizes.tapTarget),
            reason: '$variant $size',
          );
        }
      }
      expect(presses, EisnButtonVariant.values.length * 3);
    });

    testWidgets('fills differ: accent, dim, none', (tester) async {
      Future<Color?> fill(EisnButtonVariant v) async {
        await tester.pumpWidget(
          host(EisnButton(label: 'x', variant: v, onPressed: () {})),
        );
        return _materialOf(tester, find.byType(EisnButton)).color;
      }

      expect(await fill(EisnButtonVariant.filled), EisnColors.darkAccent);
      expect(await fill(EisnButtonVariant.tonal), EisnColors.darkDim);
      expect(await fill(EisnButtonVariant.text), Colors.transparent);
      expect(await fill(EisnButtonVariant.destructive), Colors.transparent);
    });

    testWidgets('loading reports the button as not enabled', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        host(EisnButton(label: 'save', loading: true, onPressed: () {})),
      );
      final flags = tester
          .getSemantics(find.byType(EisnButton))
          .getSemanticsData()
          .flagsCollection;
      expect(flags.isEnabled, Tristate.isFalse);
      handle.dispose();
    });

    testWidgets('shows a leading icon', (tester) async {
      await tester.pumpWidget(
        host(EisnButton(label: 'add', icon: EisnGlyphs.plus, onPressed: () {})),
      );
      expect(find.byType(EisnIcon), findsOneWidget);
    });

    testWidgets('loading keeps the width, shows the loader, ignores taps', (
      tester,
    ) async {
      var presses = 0;
      await tester.pumpWidget(
        host(EisnButton(label: 'save', onPressed: () => presses++)),
      );
      final width = tester.getSize(find.byType(EisnButton)).width;
      await tester.pumpWidget(
        host(
          EisnButton(label: 'save', loading: true, onPressed: () => presses++),
        ),
      );
      expect(find.byType(EisnDotLoader), findsOneWidget);
      expect(tester.getSize(find.byType(EisnButton)).width, width);
      await tester.tap(find.byType(EisnButton));
      expect(presses, 0);
    });

    testWidgets('large text wraps without overflow at 200 %', (tester) async {
      await tester.pumpWidget(
        host(
          const SizedBox(
            width: 220,
            child: EisnButton(
              label: 'start the next session',
              size: EisnButtonSize.large,
              icon: EisnGlyphs.plus,
              onPressed: null,
            ),
          ),
          textScale: 2,
        ),
      );
      expect(tester.takeException(), isNull);
    });
  });

  group('EisnChip variants', () {
    testWidgets('filter shows a check when selected and toggles', (
      tester,
    ) async {
      bool? received;
      await tester.pumpWidget(
        host(
          EisnChip.filter(
            label: 'road',
            selected: true,
            onSelected: (v) => received = v,
          ),
        ),
      );
      expect(find.byType(EisnIcon), findsOneWidget);
      await tester.tap(find.text('road'));
      expect(received, isFalse);
    });

    testWidgets('input chip removes through the cross and is 48 dp', (
      tester,
    ) async {
      var removed = 0;
      await tester.pumpWidget(
        host(EisnChip.input(label: 'knee', onDeleted: () => removed++)),
      );
      await tester.tap(find.byType(EisnRemoveButton));
      expect(removed, 1);
      expect(
        tester.getSize(find.byType(EisnRemoveButton)).shortestSide,
        greaterThanOrEqualTo(Sizes.tapTarget),
      );
    });

    testWidgets('input chip offers a remove action to screen readers', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        host(EisnChip.input(label: 'knee', onDeleted: () {})),
      );
      final data = tester.getSemantics(find.text('knee')).getSemanticsData();
      expect(data.customSemanticsActionIds, isNotEmpty);
      handle.dispose();
    });

    testWidgets('assist chip fires onPressed and is not selectable', (
      tester,
    ) async {
      var taps = 0;
      await tester.pumpWidget(
        host(
          EisnChip.assist(
            label: 'timer',
            icon: EisnGlyphs.plus,
            onPressed: () => taps++,
          ),
        ),
      );
      await tester.tap(find.text('timer'));
      expect(taps, 1);
      expect(find.byType(EisnIcon), findsOneWidget);
    });
  });

  group('EisnCard variants', () {
    testWidgets('glass card blurs, filled has no outline', (tester) async {
      await tester.pumpWidget(
        host(const EisnCard(variant: EisnCardVariant.glass, child: Text('a'))),
      );
      expect(find.byType(BackdropFilter), findsOneWidget);

      await tester.pumpWidget(
        host(const EisnCard(variant: EisnCardVariant.filled, child: Text('a'))),
      );
      expect(find.byType(BackdropFilter), findsNothing);
      final shape =
          _materialOf(tester, find.byType(EisnCard)).shape!
              as RoundedRectangleBorder;
      expect(shape.side, BorderSide.none);
    });

    testWidgets('a static selected card exposes selected', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        host(const EisnCard(selected: true, child: Text('plan a'))),
      );
      final flags = tester
          .getSemantics(find.text('plan a'))
          .getSemanticsData()
          .flagsCollection;
      expect(flags.isSelected, Tristate.isTrue);
      handle.dispose();
    });

    testWidgets('selected outlines in the accent and reports selected', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        host(EisnCard(selected: true, onTap: () {}, child: const Text('a'))),
      );
      final shape =
          _materialOf(tester, find.byType(EisnCard)).shape!
              as RoundedRectangleBorder;
      expect(shape.side.color, EisnColors.darkAccent);
      final data = tester
          .getSemantics(
            find
                .descendant(
                  of: find.byType(EisnCard),
                  matching: find.byType(MergeSemantics),
                )
                .first,
          )
          .getSemanticsData();
      expect(data.flagsCollection.isSelected, Tristate.isTrue);
      handle.dispose();
    });
  });

  group('EisnMetricTile variants', () {
    testWidgets('sizes use small, large and display number styles', (
      tester,
    ) async {
      var last = 0.0;
      for (final size in EisnMetricSize.values) {
        await tester.pumpWidget(
          host(EisnMetricTile(value: '42', label: 'x', size: size)),
        );
        final fontSize = tester.widget<Text>(find.text('42')).style!.fontSize!;
        expect(fontSize, greaterThan(last));
        last = fontSize;
      }
    });

    testWidgets('trend and delta are in the spoken phrase', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        host(
          const EisnMetricTile(
            value: '4:15',
            unit: '/km',
            label: 'pace',
            trend: EisnTrend.down,
            delta: '0:05',
            progress: 0.5,
          ),
        ),
      );
      expect(
        find.bySemanticsLabel('pace, 4:15 /km, down 0:05'),
        findsOneWidget,
      );
      expect(find.byType(EisnDottedProgress), findsOneWidget);
      handle.dispose();
    });
  });

  group('EisnSessionRow states', () {
    testWidgets('planned, done, skipped and rest draw differently', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      for (final (state, expected) in [
        (EisnSessionState.planned, CheckedState.isFalse),
        (EisnSessionState.done, CheckedState.isTrue),
        (EisnSessionState.skipped, CheckedState.mixed),
      ]) {
        await tester.pumpWidget(
          host(EisnSessionRow(title: 'run', state: state, onChanged: (_) {})),
        );
        final flags = tester
            .getSemantics(find.byType(EisnSessionRow))
            .getSemanticsData()
            .flagsCollection;
        expect(flags.isChecked, expected, reason: '$state');
      }
      await tester.pumpWidget(
        host(
          EisnSessionRow(
            title: 'rest',
            state: EisnSessionState.rest,
            onChanged: (_) {},
          ),
        ),
      );
      expect(find.byType(EisnCheckMark), findsNothing);
      expect(tester.widget<InkWell>(find.byType(InkWell)).onTap, isNull);
      handle.dispose();
    });

    testWidgets('skipped and rest state words are spoken', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        host(
          Column(
            children: [
              EisnSessionRow(
                title: 'long run',
                subtitle: '90 min',
                state: EisnSessionState.skipped,
                onChanged: (_) {},
              ),
              EisnSessionRow(
                title: 'recovery',
                state: EisnSessionState.rest,
                onChanged: (_) {},
              ),
            ],
          ),
        ),
      );
      expect(
        find.bySemanticsLabel('long run, 90 min, skipped'),
        findsOneWidget,
      );
      expect(find.bySemanticsLabel('recovery, rest day'), findsOneWidget);
      handle.dispose();
    });

    testWidgets('skipped title is struck through; trailing is shown', (
      tester,
    ) async {
      await tester.pumpWidget(
        host(
          EisnSessionRow(
            title: 'long run',
            state: EisnSessionState.skipped,
            trailing: const Text('90 min'),
            onChanged: (_) {},
          ),
        ),
      );
      expect(
        tester.widget<Text>(find.text('long run')).style!.decoration,
        TextDecoration.lineThrough,
      );
      expect(find.text('90 min'), findsOneWidget);
    });
  });

  group('EisnCheckbox', () {
    testWidgets('toggles through every state and keeps 48 dp', (tester) async {
      bool? value = false;
      await tester.pumpWidget(
        StatefulBuilder(
          builder: (context, setState) => host(
            EisnCheckbox(
              value: value,
              label: 'warm up',
              onChanged: (v) => setState(() => value = v),
            ),
          ),
        ),
      );
      await tester.tap(find.text('warm up'));
      await tester.pump();
      expect(value, isTrue);
      expect(
        tester.getSize(find.byType(EisnCheckbox)).height,
        greaterThanOrEqualTo(Sizes.tapTarget),
      );
      await tester.pumpWidget(
        host(EisnCheckbox(value: null, label: 'mixed', onChanged: (_) {})),
      );
      final handle = tester.ensureSemantics();
      final flags = tester
          .getSemantics(find.byType(EisnCheckbox))
          .getSemanticsData()
          .flagsCollection;
      expect(flags.isChecked, CheckedState.mixed);
      expect(find.byType(EisnIcon), findsOneWidget);
      handle.dispose();
    });
  });

  group('EisnDotLoader and EisnIconButton', () {
    testWidgets('loader pulses, and stands still under reduced motion', (
      tester,
    ) async {
      await tester.pumpWidget(host(const EisnDotLoader()));
      await tester.pump(const Duration(milliseconds: 500));
      expect(tester.hasRunningAnimations, isTrue);

      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      await tester.pumpWidget(host(const EisnDotLoader()));
      await tester.pump();
      expect(tester.hasRunningAnimations, isFalse);
    });

    testWidgets('icon button has a label, 48 dp and fires', (tester) async {
      final handle = tester.ensureSemantics();
      var taps = 0;
      await tester.pumpWidget(
        host(
          EisnIconButton(
            icon: EisnGlyphs.close,
            label: 'close',
            onPressed: () => taps++,
          ),
        ),
      );
      await tester.tap(find.byType(EisnIconButton));
      expect(taps, 1);
      expect(find.bySemanticsLabel('close'), findsOneWidget);
      expect(
        tester.getSize(find.byType(EisnIconButton)).shortestSide,
        greaterThanOrEqualTo(Sizes.tapTarget),
      );
      handle.dispose();
    });
  });

  group('EisnDottedProgress', () {
    testWidgets('fills the right number of dots and speaks the percent', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        host(
          const EisnDottedProgress(
            value: 0.5,
            count: 10,
            semanticLabel: 'week',
          ),
        ),
      );
      expect(find.byType(AnimatedContainer), findsNWidgets(10));
      expect(find.bySemanticsLabel('week'), findsOneWidget);
      expect(tester.getSemantics(find.bySemanticsLabel('week')).value, '50%');
      handle.dispose();
    });
  });
}
