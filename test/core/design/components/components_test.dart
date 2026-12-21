import 'dart:ui' show CheckedState, SemanticsAction;

import 'package:eisn/core/design/components/components.dart';
import 'package:eisn/core/design/theme.dart';
import 'package:eisn/core/design/tokens.dart';
import 'package:eisn/core/design/typography.dart';
import 'package:eisn/l10n/app_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Widget _host(Widget child, {double textScale = 1, ThemeData? theme}) =>
    MaterialApp(
      theme: theme ?? EisnTheme.dark(),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: MediaQuery(
        data: MediaQueryData(textScaler: TextScaler.linear(textScale)),
        child: Scaffold(body: Center(child: child)),
      ),
    );

void main() {
  group('EisnCard', () {
    testWidgets('shows its child and is static without onTap', (tester) async {
      await tester.pumpWidget(_host(const EisnCard(child: Text('hello'))));
      expect(find.text('hello'), findsOneWidget);
      expect(find.byType(InkWell), findsNothing);
    });

    testWidgets('taps through and keeps a 48 dp target', (tester) async {
      var taps = 0;
      await tester.pumpWidget(
        _host(EisnCard(onTap: () => taps++, child: const Text('x'))),
      );
      await tester.tap(find.byType(EisnCard));
      expect(taps, 1);
      expect(
        tester.getSize(find.byType(InkWell)).height,
        greaterThanOrEqualTo(Sizes.tapTarget),
      );
    });
  });

  group('EisnCard semantics', () {
    testWidgets('tappable card is one button with a merged label', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        _host(
          EisnCard(
            onTap: () {},
            child: const Column(
              mainAxisSize: MainAxisSize.min,
              children: [Text('easy run'), Text('40 min')],
            ),
          ),
        ),
      );
      final node = tester.getSemantics(
        find
            .descendant(
              of: find.byType(EisnCard),
              matching: find.byType(MergeSemantics),
            )
            .first,
      );
      final data = node.getSemanticsData();
      expect(data.flagsCollection.isButton, isTrue);
      expect(data.hasAction(SemanticsAction.tap), isTrue);
      expect(data.label, contains('easy run'));
      expect(data.label, contains('40 min'));
      handle.dispose();
    });

    testWidgets('static card is not a button', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(_host(const EisnCard(child: Text('easy run'))));
      final node = tester.getSemantics(find.text('easy run'));
      expect(node.getSemanticsData().flagsCollection.isButton, isFalse);
      handle.dispose();
    });
  });

  group('EisnMetricTile', () {
    testWidgets('shows number in the large style, unit and label', (
      tester,
    ) async {
      await tester.pumpWidget(
        _host(const EisnMetricTile(value: '4:15', unit: '/km', label: 'pace')),
      );
      final numbers = EisnTheme.dark().extension<NumberTheme>()!;
      expect(tester.widget<Text>(find.text('4:15')).style, numbers.large);
      expect(tester.widget<Text>(find.text('/km')).style, numbers.small);
      expect(find.text('pace'), findsOneWidget);
    });

    testWidgets('reads as one phrase', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        _host(const EisnMetricTile(value: '4:15', unit: '/km', label: 'pace')),
      );
      expect(find.bySemanticsLabel('pace, 4:15 /km'), findsOneWidget);
      handle.dispose();
    });

    testWidgets('does not overflow at 200 % text', (tester) async {
      await tester.pumpWidget(
        _host(
          const SizedBox(
            width: 180,
            child: EisnMetricTile(value: '12.4', unit: 'km', label: 'distance'),
          ),
          textScale: 2,
        ),
      );
      expect(tester.takeException(), isNull);
    });
  });

  group('EisnChip', () {
    testWidgets('toggles and reports selected semantics', (tester) async {
      final handle = tester.ensureSemantics();
      bool? received;
      await tester.pumpWidget(
        _host(EisnChip(label: 'easy', onSelected: (v) => received = v)),
      );
      expect(
        tester.getSemantics(find.text('easy')),
        matchesSemantics(
          label: 'easy',
          isButton: true,
          isEnabled: true,
          hasEnabledState: true,
          hasSelectedState: true,
          hasTapAction: true,
        ),
      );
      await tester.tap(find.text('easy'));
      expect(received, isTrue);
      handle.dispose();
    });

    testWidgets('is selected, 48 dp high and disabled without callback', (
      tester,
    ) async {
      await tester.pumpWidget(
        _host(const EisnChip(label: 'easy', selected: true)),
      );
      expect(
        tester.getSize(find.byType(InkWell)).height,
        greaterThanOrEqualTo(Sizes.tapTarget),
      );
      expect(tester.widget<InkWell>(find.byType(InkWell)).onTap, isNull);
    });
  });

  group('buttons', () {
    testWidgets('primary fires onPressed, uses the accent', (tester) async {
      var presses = 0;
      await tester.pumpWidget(
        _host(EisnPrimaryButton(label: 'start', onPressed: () => presses++)),
      );
      await tester.tap(find.text('start'));
      expect(presses, 1);
      final material = tester.widget<Material>(
        find.descendant(
          of: find.byType(EisnPrimaryButton),
          matching: find.byType(Material),
        ),
      );
      expect(material.color, EisnColors.darkAccent);
    });

    testWidgets('secondary fires onPressed', (tester) async {
      var presses = 0;
      await tester.pumpWidget(
        _host(EisnSecondaryButton(label: 'skip', onPressed: () => presses++)),
      );
      await tester.tap(find.text('skip'));
      expect(presses, 1);
    });

    testWidgets('disabled buttons ignore taps and are 48 dp high', (
      tester,
    ) async {
      await tester.pumpWidget(
        _host(
          const Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              EisnPrimaryButton(label: 'a', onPressed: null),
              EisnSecondaryButton(label: 'b', onPressed: null),
            ],
          ),
        ),
      );
      for (final inkWell in tester.widgetList<InkWell>(find.byType(InkWell))) {
        expect(inkWell.onTap, isNull);
      }
      for (final type in [EisnPrimaryButton, EisnSecondaryButton]) {
        expect(
          tester.getSize(find.byType(type)).height,
          greaterThanOrEqualTo(Sizes.tapTarget),
        );
      }
    });

    testWidgets('long labels wrap at 200 % text without overflow', (
      tester,
    ) async {
      await tester.pumpWidget(
        _host(
          const SizedBox(
            width: 200,
            child: EisnPrimaryButton(
              label: 'start the next session',
              onPressed: null,
            ),
          ),
          textScale: 2,
        ),
      );
      expect(tester.takeException(), isNull);
    });
  });

  group('EisnSessionRow', () {
    testWidgets('toggles the whole row and exposes checked semantics', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      var checked = false;
      await tester.pumpWidget(
        StatefulBuilder(
          builder: (context, setState) => _host(
            EisnSessionRow(
              title: 'easy run',
              subtitle: '40 min',
              checked: checked,
              onChanged: (v) => setState(() => checked = v),
            ),
          ),
        ),
      );
      final node = tester.getSemantics(find.byType(EisnSessionRow));
      expect(node.label, 'easy run, 40 min');
      expect(
        node.getSemanticsData().flagsCollection.isChecked,
        CheckedState.isFalse,
      );

      await tester.tap(find.text('easy run'));
      await tester.pump();
      expect(checked, isTrue);
      expect(
        tester
            .getSemantics(find.byType(EisnSessionRow))
            .getSemanticsData()
            .flagsCollection
            .isChecked,
        CheckedState.isTrue,
      );
      expect(
        tester.getSize(find.byType(EisnSessionRow)).height,
        greaterThanOrEqualTo(Sizes.tapTarget),
      );
      handle.dispose();
    });

    testWidgets('disabled row ignores taps', (tester) async {
      await tester.pumpWidget(
        _host(
          const EisnSessionRow(title: 'rest', checked: false, onChanged: null),
        ),
      );
      expect(tester.widget<InkWell>(find.byType(InkWell)).onTap, isNull);
    });

    testWidgets('does not overflow at 200 % text', (tester) async {
      await tester.pumpWidget(
        _host(
          const SizedBox(
            width: 220,
            child: EisnSessionRow(
              title: 'long easy run with strides',
              subtitle: '40 min',
              checked: true,
              onChanged: null,
            ),
          ),
          textScale: 2,
        ),
      );
      expect(tester.takeException(), isNull);
    });
  });

  group('showEisnBottomSheet', () {
    testWidgets('opens with its content and closes with a result', (
      tester,
    ) async {
      String? result;
      await tester.pumpWidget(
        _host(
          Builder(
            builder: (context) => EisnPrimaryButton(
              label: 'open',
              onPressed: () async {
                result = await showEisnBottomSheet<String>(
                  context: context,
                  builder: (sheet) => EisnSecondaryButton(
                    label: 'done',
                    onPressed: () => Navigator.of(sheet).pop('ok'),
                  ),
                );
              },
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      expect(find.text('done'), findsOneWidget);
      expect(find.byType(EisnSheetBody), findsOneWidget);

      await tester.tap(find.text('done'));
      await tester.pumpAndSettle();
      expect(find.text('done'), findsNothing);
      expect(result, 'ok');
    });

    testWidgets('dismisses by tapping the barrier', (tester) async {
      await tester.pumpWidget(
        _host(
          Builder(
            builder: (context) => EisnPrimaryButton(
              label: 'open',
              onPressed: () => showEisnBottomSheet<void>(
                context: context,
                builder: (_) => const Text('content'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();
      expect(find.text('content'), findsNothing);
    });
  });
}
