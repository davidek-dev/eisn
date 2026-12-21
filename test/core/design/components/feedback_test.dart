import 'package:eisn/core/design/components/components.dart';
import 'package:eisn/core/design/icons.dart';
import 'package:eisn/core/design/motion.dart';
import 'package:eisn/core/design/tokens.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'host.dart';

void main() {
  group('EisnBanner', () {
    testWidgets('every kind shows an icon and speaks its kind', (tester) async {
      final handle = tester.ensureSemantics();
      for (final (kind, word) in [
        (EisnBannerKind.info, 'info'),
        (EisnBannerKind.success, 'success'),
        (EisnBannerKind.warning, 'warning'),
        (EisnBannerKind.error, 'error'),
      ]) {
        await tester.pumpWidget(host(EisnBanner(kind: kind, message: 'hello')));
        expect(find.byType(EisnIcon), findsOneWidget, reason: '$kind');
        expect(find.bySemanticsLabel('$word, hello'), findsOneWidget);
      }
      handle.dispose();
    });

    testWidgets('warning and error are outlined in the accent only', (
      tester,
    ) async {
      Color edge(WidgetTester t) {
        final box = t.widget<DecoratedBox>(
          find
              .descendant(
                of: find.byType(EisnBanner),
                matching: find.byType(DecoratedBox),
              )
              .first,
        );
        return ((box.decoration as ShapeDecoration).shape
                as RoundedRectangleBorder)
            .side
            .color;
      }

      await tester.pumpWidget(
        host(const EisnBanner(kind: EisnBannerKind.error, message: 'x')),
      );
      expect(edge(tester), EisnColors.darkAccent);
      await tester.pumpWidget(
        host(const EisnBanner(kind: EisnBannerKind.info, message: 'x')),
      );
      expect(edge(tester), EisnColors.darkDim);
    });

    testWidgets('dismiss button fires and long text wraps at 200 %', (
      tester,
    ) async {
      var dismissed = 0;
      await tester.pumpWidget(
        host(
          SizedBox(
            width: 400,
            child: EisnBanner(
              kind: EisnBannerKind.info,
              title: 'title',
              message: 'a long message that wraps',
              onDismiss: () => dismissed++,
            ),
          ),
          textScale: 2,
        ),
      );
      expect(tester.takeException(), isNull);
      await tester.tap(find.byType(EisnIconButton));
      expect(dismissed, 1);
    });
  });

  group('EisnEmptyState', () {
    testWidgets('shows icon, header title, body and action', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        host(
          EisnEmptyState(
            icon: EisnIcons.plan,
            title: 'nothing',
            body: 'add one',
            action: EisnButton(label: 'add', onPressed: () {}),
          ),
        ),
      );
      expect(find.byType(EisnIcon), findsOneWidget);
      expect(find.text('add one'), findsOneWidget);
      expect(find.byType(EisnButton), findsOneWidget);
      expect(
        tester
            .getSemantics(find.text('nothing'))
            .getSemanticsData()
            .flagsCollection
            .isHeader,
        isTrue,
      );
      handle.dispose();
    });
  });

  group('progress', () {
    testWidgets('linear progress speaks percent and fills proportionally', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        host(
          const SizedBox(
            width: 200,
            child: EisnLinearProgress(value: 0.5, semanticLabel: 'week'),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.getSemantics(find.bySemanticsLabel('week')).value, '50%');
      final fill = tester.getSize(find.byType(FractionallySizedBox));
      expect(fill.width, closeTo(100, 0.5));
      handle.dispose();
    });

    testWidgets('dotted remainder keeps semantics and fill width', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        host(
          const SizedBox(
            width: 200,
            child: EisnLinearProgress(
              value: 0.25,
              dottedRemainder: true,
              semanticLabel: 'weeks',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.getSemantics(find.bySemanticsLabel('weeks')).value, '25%');
      expect(
        tester.getSize(find.byType(FractionallySizedBox)).width,
        closeTo(50, 0.5),
      );
      expect(
        find.descendant(
          of: find.byType(EisnLinearProgress),
          matching: find.byType(CustomPaint),
        ),
        findsWidgets,
      );
      handle.dispose();
    });

    testWidgets('ring paints and shows its child', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        host(
          const EisnProgressRing(
            value: 0.25,
            semanticLabel: 'goal',
            child: Text('5'),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('5'), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp('goal')), findsWidgets);
      expect(
        tester.getSize(find.byType(EisnProgressRing)).shortestSide,
        Sizes.ringSize,
      );
      handle.dispose();
    });
  });

  group('EisnSkeleton', () {
    testWidgets('breathes, and stands still under reduced motion', (
      tester,
    ) async {
      await tester.pumpWidget(host(const EisnSkeleton(width: 80)));
      await tester.pump(const Duration(milliseconds: 300));
      expect(tester.hasRunningAnimations, isTrue);

      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      await tester.pumpWidget(host(const EisnSkeleton(width: 80)));
      await tester.pump();
      expect(tester.hasRunningAnimations, isFalse);
    });
  });

  group('EisnTooltip', () {
    testWidgets('shows its message on tap', (tester) async {
      await tester.pumpWidget(
        host(const EisnTooltip(message: 'hint', child: Text('target'))),
      );
      await tester.tap(find.text('target'));
      await tester.pumpAndSettle();
      expect(find.text('hint'), findsOneWidget);
    });
  });

  group('showEisnToast', () {
    testWidgets('shows a glass toast whose action fires and hides it', (
      tester,
    ) async {
      var undone = 0;
      await tester.pumpWidget(
        host(
          Builder(
            builder: (context) => EisnButton(
              label: 'go',
              onPressed: () => showEisnToast(
                context,
                message: 'saved',
                actionLabel: 'undo',
                onAction: () => undone++,
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('go'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('saved'), findsOneWidget);
      expect(find.byType(BackdropFilter), findsOneWidget);
      await tester.tap(find.text('undo'));
      await tester.pumpAndSettle();
      expect(undone, 1);
      expect(find.text('saved'), findsNothing);
    });

    testWidgets('hides itself after the toast duration', (tester) async {
      await tester.pumpWidget(
        host(
          Builder(
            builder: (context) => EisnButton(
              label: 'go',
              onPressed: () => showEisnToast(context, message: 'hi'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('go'));
      await tester.pumpAndSettle();
      expect(find.text('hi'), findsOneWidget);
      await tester.pump(Motion.toast);
      await tester.pumpAndSettle();
      expect(find.text('hi'), findsNothing);
    });
  });

  group('showEisnToast with a screen reader', () {
    testWidgets('stays visible past the toast duration', (tester) async {
      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(accessibleNavigation: true),
          child: host(
            Builder(
              builder: (context) => EisnButton(
                label: 'go',
                onPressed: () => showEisnToast(context, message: 'hi'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('go'));
      await tester.pumpAndSettle();
      await tester.pump(Motion.toast * 2);
      await tester.pump();
      expect(find.text('hi'), findsOneWidget);
    });

    testWidgets('an action keeps the toast until used', (tester) async {
      await tester.pumpWidget(
        host(
          Builder(
            builder: (context) => EisnButton(
              label: 'go',
              onPressed: () => showEisnToast(
                context,
                message: 'saved',
                actionLabel: 'undo',
                onAction: () {},
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('go'));
      await tester.pumpAndSettle();
      await tester.pump(Motion.toast * 2);
      await tester.pump();
      expect(find.text('saved'), findsOneWidget);
    });
  });

  group('showEisnDialog', () {
    Future<void> open(
      WidgetTester tester,
      void Function(bool?) onResult, {
      bool destructive = false,
    }) async {
      await tester.pumpWidget(
        host(
          Builder(
            builder: (context) => EisnButton(
              label: 'go',
              onPressed: () async => onResult(
                await showEisnDialog(
                  context: context,
                  title: 'sure',
                  body: 'really',
                  confirmLabel: 'yes',
                  cancelLabel: 'no',
                  destructive: destructive,
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('go'));
      await tester.pumpAndSettle();
    }

    testWidgets('confirm returns true, cancel returns false', (tester) async {
      bool? result;
      await open(tester, (v) => result = v);
      expect(find.text('sure'), findsOneWidget);
      await tester.tap(find.text('yes'));
      await tester.pumpAndSettle();
      expect(result, isTrue);

      await tester.tap(find.text('go'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('no'));
      await tester.pumpAndSettle();
      expect(result, isFalse);
    });

    testWidgets('destructive confirm uses the destructive variant', (
      tester,
    ) async {
      await open(tester, (_) {}, destructive: true);
      final button = tester.widget<EisnButton>(
        find.widgetWithText(EisnButton, 'yes'),
      );
      expect(button.variant, EisnButtonVariant.destructive);
    });

    testWidgets('buttons stay reachable at 200 % text on small screens', (
      tester,
    ) async {
      for (final size in const [Size(320, 480), Size(800, 360)]) {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(
          host(
            Builder(
              builder: (context) => EisnButton(
                label: 'go',
                onPressed: () => showEisnDialog(
                  context: context,
                  title: 'delete this session',
                  body:
                      'This removes the session and its notes. '
                      'It cannot be undone, so be sure.',
                  confirmLabel: 'delete',
                  cancelLabel: 'cancel',
                  destructive: true,
                ),
              ),
            ),
            textScale: 2,
          ),
        );
        await tester.tap(find.text('go'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: '$size');
        final confirm = tester.getRect(
          find.widgetWithText(EisnButton, 'delete'),
        );
        final screen = Offset.zero & size;
        expect(
          screen.contains(confirm.topLeft) &&
              screen.contains(confirm.bottomRight),
          isTrue,
          reason: 'confirm on screen at $size',
        );
        await tester.tap(find.text('delete'));
        await tester.pumpAndSettle();
      }
    });

    testWidgets('dismissing by the barrier returns null', (tester) async {
      var called = false;
      bool? result = true;
      await open(tester, (v) {
        called = true;
        result = v;
      });
      await tester.tapAt(const Offset(5, 5));
      await tester.pumpAndSettle();
      expect(called, isTrue);
      expect(result, isNull);
    });
  });

  testWidgets('glyph icon button inside a banner keeps 48 dp', (tester) async {
    await tester.pumpWidget(
      host(
        EisnBanner(
          kind: EisnBannerKind.info,
          message: 'm',
          onDismiss: () {},
          dismissLabel: 'x',
        ),
      ),
    );
    expect(
      tester.getSize(find.byType(EisnIconButton)).shortestSide,
      greaterThanOrEqualTo(Sizes.tapTarget),
    );
  });
}
