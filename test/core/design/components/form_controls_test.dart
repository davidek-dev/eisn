import 'package:eisn/core/design/components/components.dart';
import 'package:eisn/core/design/tokens.dart';
import 'package:flutter/semantics.dart' show SemanticsAction;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'host.dart';

void main() {
  group('EisnSwitch', () {
    testWidgets('toggles, reports toggled semantics, is 48 dp', (tester) async {
      final handle = tester.ensureSemantics();
      var value = false;
      await tester.pumpWidget(
        StatefulBuilder(
          builder: (context, setState) => host(
            EisnSwitch(
              label: 'alerts',
              value: value,
              onChanged: (v) => setState(() => value = v),
            ),
          ),
        ),
      );
      expect(tester.getSemantics(find.byType(EisnSwitch)).label, 'alerts');
      await tester.tap(find.text('alerts'));
      await tester.pumpAndSettle();
      expect(value, isTrue);
      expect(
        tester.getSize(find.byType(EisnSwitch)).height,
        greaterThanOrEqualTo(Sizes.tapTarget),
      );
      handle.dispose();
    });

    testWidgets('disabled switch ignores taps', (tester) async {
      await tester.pumpWidget(
        host(const EisnSwitch(label: 'a', value: false, onChanged: null)),
      );
      expect(tester.widget<InkWell>(find.byType(InkWell)).onTap, isNull);
    });
  });

  group('EisnRadio', () {
    testWidgets('selects its value and marks the selected one', (tester) async {
      var group = 'a';
      await tester.pumpWidget(
        StatefulBuilder(
          builder: (context, setState) => host(
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final v in ['a', 'b'])
                  EisnRadio<String>(
                    value: v,
                    groupValue: group,
                    label: 'option $v',
                    onChanged: (x) => setState(() => group = x),
                  ),
              ],
            ),
          ),
        ),
      );
      await tester.tap(find.text('option b'));
      await tester.pumpAndSettle();
      expect(group, 'b');
      expect(
        tester.getSize(find.byType(EisnRadio<String>).first).height,
        greaterThanOrEqualTo(Sizes.tapTarget),
      );
    });
  });

  group('EisnSegmentedControl', () {
    testWidgets('changes the selected segment', (tester) async {
      String? picked;
      await tester.pumpWidget(
        host(
          EisnSegmentedControl<String>(
            selected: 'a',
            onChanged: (v) => picked = v,
            segments: const [
              EisnSegment(value: 'a', label: 'one'),
              EisnSegment(value: 'b', label: 'two'),
            ],
          ),
        ),
      );
      await tester.tap(find.text('two'));
      expect(picked, 'b');
    });

    testWidgets('does not overflow at 200 % text', (tester) async {
      await tester.pumpWidget(
        host(
          SizedBox(
            width: 300,
            child: EisnSegmentedControl<int>(
              selected: 1,
              onChanged: (_) {},
              segments: const [
                EisnSegment(value: 1, label: 'small'),
                EisnSegment(value: 2, label: 'regular'),
                EisnSegment(value: 3, label: 'large'),
              ],
            ),
          ),
          textScale: 2,
        ),
      );
      expect(tester.takeException(), isNull);
    });
  });

  group('slider semantics', () {
    testWidgets('speaks name and formatted value, and can be adjusted', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      var value = 7.0;
      await tester.pumpWidget(
        StatefulBuilder(
          builder: (context, setState) => host(
            EisnSlider(
              value: value,
              min: 1,
              max: 10,
              divisions: 9,
              semanticLabel: 'effort',
              semanticFormatter: (v) => v.round().toString(),
              onChanged: (v) => setState(() => value = v),
            ),
          ),
        ),
      );
      final node = tester.getSemantics(find.byType(Slider));
      final data = node.getSemanticsData();
      expect(data.label, contains('effort'));
      expect(data.value, '7');
      expect(data.hasAction(SemanticsAction.increase), isTrue);
      expect(data.hasAction(SemanticsAction.decrease), isTrue);
      node.owner!.performAction(node.id, SemanticsAction.increase);
      await tester.pump();
      expect(value, 8);
      handle.dispose();
    });

    testWidgets('range slider has a spoken name and two thumbs', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        host(
          EisnRangeSlider(
            values: const RangeValues(2, 7),
            max: 10,
            divisions: 10,
            semanticLabel: 'pace range',
            semanticFormatter: (v) => v.round().toString(),
            onChanged: (_) {},
          ),
        ),
      );
      expect(find.bySemanticsLabel('pace range'), findsOneWidget);
      final thumbs = find.semantics
          .byAction(SemanticsAction.increase)
          .evaluate()
          .toList();
      expect(thumbs.map((n) => n.getSemanticsData().value), ['2', '7']);
      handle.dispose();
    });
  });

  group('stepper semantics', () {
    testWidgets('is adjustable and announces the new value', (tester) async {
      final handle = tester.ensureSemantics();
      var value = 3;
      await tester.pumpWidget(
        StatefulBuilder(
          builder: (context, setState) => host(
            EisnStepper(
              label: 'sets',
              value: value,
              onChanged: (v) => setState(() => value = v),
            ),
          ),
        ),
      );
      final stepper = find.semantics.byAction(SemanticsAction.increase);
      final data = stepper.evaluate().single.getSemanticsData();
      expect(data.label, 'sets');
      expect(data.value, '3');
      expect(data.increasedValue, '4');
      expect(data.decreasedValue, '2');
      expect(data.hasAction(SemanticsAction.increase), isTrue);
      expect(data.hasAction(SemanticsAction.decrease), isTrue);
      expect(find.bySemanticsLabel('increase sets'), findsOneWidget);
      expect(find.bySemanticsLabel('decrease sets'), findsOneWidget);

      final node = stepper.evaluate().single;
      node.owner!.performAction(node.id, SemanticsAction.increase);
      await tester.pump();
      expect(value, 4);
      final live = tester.getSemantics(find.bySemanticsLabel('4').last);
      expect(live.getSemanticsData().flagsCollection.isLiveRegion, isTrue);
      handle.dispose();
    });

    testWidgets('no increase action at the maximum', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        host(EisnStepper(label: 'sets', value: 5, max: 5, onChanged: (_) {})),
      );
      final data = find.semantics
          .byLabel('sets')
          .evaluate()
          .single
          .getSemanticsData();
      expect(data.hasAction(SemanticsAction.increase), isFalse);
      handle.dispose();
    });
  });

  group('segmented control tap targets', () {
    testWidgets('segments are 48 dp and meet the guideline', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        host(
          EisnSegmentedControl<int>(
            selected: 1,
            onChanged: (_) {},
            segments: const [
              EisnSegment(value: 1, label: 'one'),
              EisnSegment(value: 2, label: 'two'),
            ],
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
  });

  group('sliders', () {
    testWidgets('slider reports changes', (tester) async {
      var value = 0.0;
      await tester.pumpWidget(
        StatefulBuilder(
          builder: (context, setState) => host(
            EisnSlider(
              value: value,
              onChanged: (v) => setState(() => value = v),
            ),
          ),
        ),
      );
      await tester.tap(find.byType(Slider));
      await tester.pump();
      expect(value, greaterThan(0));
    });

    testWidgets('range slider renders two thumbs', (tester) async {
      await tester.pumpWidget(
        host(
          EisnRangeSlider(
            values: const RangeValues(0.2, 0.8),
            onChanged: (_) {},
          ),
        ),
      );
      expect(find.byType(RangeSlider), findsOneWidget);
    });
  });

  group('EisnStepper', () {
    testWidgets('steps, clamps and disables at the bounds', (tester) async {
      var value = 1;
      await tester.pumpWidget(
        StatefulBuilder(
          builder: (context, setState) => host(
            EisnStepper(
              value: value,
              min: 0,
              max: 2,
              onChanged: (v) => setState(() => value = v),
            ),
          ),
        ),
      );
      final buttons = find.byType(EisnIconButton);
      await tester.tap(buttons.last);
      await tester.pump();
      expect(value, 2);
      expect(tester.widget<EisnIconButton>(buttons.last).onPressed, isNull);
      await tester.tap(buttons.first);
      await tester.pump();
      expect(value, 1);
      expect(find.text('1'), findsOneWidget);
    });
  });

  group('EisnTextField', () {
    testWidgets('shows label, hint, helper and takes input', (tester) async {
      final controller = TextEditingController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        host(
          EisnTextField(
            label: 'name',
            hint: 'type here',
            helper: 'helps',
            controller: controller,
          ),
        ),
      );
      expect(find.text('name'), findsOneWidget);
      expect(find.text('helps'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'abc');
      expect(controller.text, 'abc');
    });

    testWidgets('error replaces the helper and uses the accent', (
      tester,
    ) async {
      await tester.pumpWidget(
        host(const EisnTextField(label: 'n', helper: 'helps', error: 'bad')),
      );
      expect(find.text('bad'), findsOneWidget);
      expect(find.text('helps'), findsNothing);
      final decoration = tester
          .widget<TextField>(find.byType(TextField))
          .decoration!;
      expect(
        (decoration.errorBorder! as OutlineInputBorder).borderSide.color,
        EisnColors.darkAccent,
      );
    });

    testWidgets('focus draws the accent ring', (tester) async {
      await tester.pumpWidget(host(const EisnTextField(label: 'n')));
      final decoration = tester
          .widget<TextField>(find.byType(TextField))
          .decoration!;
      final ring = decoration.focusedBorder! as OutlineInputBorder;
      expect(ring.borderSide.color, EisnColors.darkAccent);
      expect(ring.borderSide.width, Sizes.focusOutline);
    });

    testWidgets('does not overflow at 200 % text', (tester) async {
      await tester.pumpWidget(
        host(
          const SizedBox(
            width: 260,
            child: EisnTextField(label: 'name', helper: 'shown under it'),
          ),
          textScale: 2,
        ),
      );
      expect(tester.takeException(), isNull);
    });
  });

  group('EisnSearchField', () {
    testWidgets('shows clear only with text and clears', (tester) async {
      String? last;
      await tester.pumpWidget(
        host(EisnSearchField(label: 'search', onChanged: (v) => last = v)),
      );
      expect(find.byType(EisnIconButton), findsNothing);
      await tester.enterText(find.byType(TextField), 'run');
      await tester.pump();
      expect(find.byType(EisnIconButton), findsOneWidget);
      await tester.tap(find.byType(EisnIconButton));
      await tester.pump();
      expect(last, '');
      expect(find.byType(EisnIconButton), findsNothing);
    });
  });
}
