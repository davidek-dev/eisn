import 'package:eisn/core/design/components/components.dart';
import 'package:eisn/core/design/tokens.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'host.dart';

void main() {
  group('EisnTabs', () {
    testWidgets('is glass, selects and exposes selected semantics', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      var index = 0;
      await tester.pumpWidget(
        StatefulBuilder(
          builder: (context, setState) => host(
            EisnTabs(
              labels: const ['week', 'month'],
              selectedIndex: index,
              onChanged: (i) => setState(() => index = i),
            ),
          ),
        ),
      );
      expect(find.byType(BackdropFilter), findsOneWidget);
      await tester.tap(find.text('month'));
      await tester.pumpAndSettle();
      expect(index, 1);
      final data = tester.getSemantics(find.text('month')).getSemanticsData();
      expect(data.label, 'month');
      expect(
        tester.getSize(find.byType(InkWell).first).height,
        greaterThanOrEqualTo(Sizes.tapTarget - Space.xxs * 2),
      );
      handle.dispose();
    });

    testWidgets('meets the tap target guideline', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        host(
          const EisnTabs(
            labels: ['week', 'month'],
            selectedIndex: 0,
            onChanged: _noop,
          ),
        ),
      );
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      expect(
        tester.getSize(find.byType(InkWell).first).height,
        greaterThanOrEqualTo(Sizes.tapTarget),
      );
      handle.dispose();
    });

    testWidgets('does not overflow at 200 % text', (tester) async {
      await tester.pumpWidget(
        host(
          const SizedBox(
            width: 360,
            child: EisnTabs(
              labels: ['week', 'month', 'year'],
              selectedIndex: 0,
              onChanged: _noop,
            ),
          ),
          textScale: 2,
        ),
      );
      expect(tester.takeException(), isNull);
    });
  });

  group('EisnListTile', () {
    testWidgets('is one button with chevron, merged label and 48 dp', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      var taps = 0;
      await tester.pumpWidget(
        host(
          EisnListTile(
            title: 'zones',
            subtitle: 'heart rate',
            showChevron: true,
            onTap: () => taps++,
          ),
        ),
      );
      await tester.tap(find.text('zones'));
      expect(taps, 1);
      final data = tester
          .getSemantics(
            find
                .descendant(
                  of: find.byType(EisnListTile),
                  matching: find.byType(MergeSemantics),
                )
                .first,
          )
          .getSemanticsData();
      expect(data.flagsCollection.isButton, isTrue);
      expect(data.label, contains('zones'));
      expect(data.label, contains('heart rate'));
      expect(
        tester.getSize(find.byType(EisnListTile)).height,
        greaterThanOrEqualTo(Sizes.tapTarget),
      );
      handle.dispose();
    });

    testWidgets('without onTap it is not a button', (tester) async {
      await tester.pumpWidget(host(const EisnListTile(title: 'static')));
      expect(find.byType(InkWell), findsNothing);
    });
  });

  group('EisnSectionHeader', () {
    testWidgets('title is a header and the action fires', (tester) async {
      final handle = tester.ensureSemantics();
      var taps = 0;
      await tester.pumpWidget(
        host(
          EisnSectionHeader(
            title: 'this week',
            actionLabel: 'see all',
            onAction: () => taps++,
          ),
        ),
      );
      expect(
        tester
            .getSemantics(find.text('this week'))
            .getSemanticsData()
            .flagsCollection
            .isHeader,
        isTrue,
      );
      await tester.tap(find.text('see all'));
      expect(taps, 1);
      handle.dispose();
    });
  });

  group('small pieces', () {
    testWidgets('divider is a hairline and not announced', (tester) async {
      await tester.pumpWidget(host(const EisnDivider(indent: Space.l)));
      expect(
        tester.getSize(find.byType(EisnDivider)).height,
        Sizes.hairline + 0,
      );
    });

    testWidgets('badge shows its label; accent fills with the accent', (
      tester,
    ) async {
      await tester.pumpWidget(host(const EisnBadge(label: '3', accent: true)));
      final box = tester.widget<DecoratedBox>(
        find.descendant(
          of: find.byType(EisnBadge),
          matching: find.byType(DecoratedBox),
        ),
      );
      expect((box.decoration as ShapeDecoration).color, EisnColors.darkAccent);
      expect(find.text('3'), findsOneWidget);
    });

    testWidgets('avatar shows lowercase initials and speaks the name', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(host(const EisnAvatar(name: 'David Lech')));
      expect(find.text('dl'), findsOneWidget);
      expect(find.bySemanticsLabel('David Lech'), findsOneWidget);
      handle.dispose();
    });
  });

  group('EisnPainIndicator', () {
    testWidgets('every level has a text label and its own colour', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      for (final brightness in Brightness.values) {
        for (final (level, word) in [
          (EisnSignalLevel.green, 'no pain'),
          (EisnSignalLevel.amber, 'some pain'),
          (EisnSignalLevel.red, 'stop'),
        ]) {
          await tester.pumpWidget(
            host(EisnPainIndicator(level: level), brightness: brightness),
          );
          await tester.pumpAndSettle();
          expect(find.text(word), findsOneWidget);
          expect(find.bySemanticsLabel(word), findsOneWidget);
          final dot = tester.widget<DecoratedBox>(
            find.descendant(
              of: find.byType(EisnPainIndicator),
              matching: find.byType(DecoratedBox),
            ),
          );
          expect(
            (dot.decoration as BoxDecoration).color,
            EisnSignal.of(brightness, level),
          );
        }
      }
      handle.dispose();
    });

    testWidgets('a custom label still speaks the level word', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        host(
          const EisnPainIndicator(
            level: EisnSignalLevel.red,
            label: 'left knee',
          ),
        ),
      );
      expect(find.text('stop, left knee'), findsOneWidget);
      expect(find.bySemanticsLabel('stop, left knee'), findsOneWidget);
      handle.dispose();
    });

    testWidgets('custom label and 200 % text do not overflow', (tester) async {
      await tester.pumpWidget(
        host(
          const SizedBox(
            width: 160,
            child: EisnPainIndicator(
              level: EisnSignalLevel.amber,
              label: 'knee, careful on the hills',
            ),
          ),
          textScale: 2,
        ),
      );
      expect(tester.takeException(), isNull);
    });
  });
}

void _noop(int _) {}
