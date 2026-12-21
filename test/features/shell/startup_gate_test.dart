import 'dart:async';

import 'package:eisn/core/design/motion.dart';
import 'package:eisn/core/design/startup_mark.dart';
import 'package:eisn/core/design/theme.dart';
import 'package:eisn/core/startup/preload.dart';
import 'package:eisn/features/shell/presentation/startup_providers.dart';
import 'package:eisn/features/shell/startup_gate.dart';
import 'package:eisn/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import '../calendar/fake_calendar_gateway.dart';

final _refProvider = Provider<Ref>((ref) => ref);

var _homeTaps = 0;
final _home = GestureDetector(
  onTap: () => _homeTaps++,
  child: const SizedBox.expand(child: Text('home')),
);

Widget _gate({
  required List<PreloadTask> tasks,
  bool disableAnimations = false,
  Brightness brightness = Brightness.light,
}) => ProviderScope(
  overrides: [
    preloadTasksProvider.overrideWithValue(tasks),
    ...calendarTestOverrides(),
  ],
  child: MaterialApp(
    theme: brightness == Brightness.light
        ? EisnTheme.light()
        : EisnTheme.dark(),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(
        context,
      ).copyWith(disableAnimations: disableAnimations),
      child: child!,
    ),
    home: StartupGate(home: _home),
  ),
);

double _opacity(WidgetTester tester) => tester
    .widget<FadeTransition>(find.byKey(StartupGate.overlayKey))
    .opacity
    .value;

void main() {
  testWidgets('plays the intro, then fades to the home screen', (tester) async {
    await tester.pumpWidget(_gate(tasks: const []));
    expect(find.byType(StartupMark), findsOneWidget);

    await tester.pump(Motion.startup ~/ 2);
    expect(find.byType(StartupMark), findsOneWidget);

    await tester.pumpAndSettle();
    expect(find.text('home'), findsOneWidget);
    expect(find.byType(StartupMark), findsNothing);
  });

  testWidgets('home is not ready before the intro is over', (tester) async {
    await tester.pumpWidget(_gate(tasks: const []));
    await tester.pump(Motion.startup - const Duration(milliseconds: 50));
    // Still covered: the overlay is fully opaque.
    final fade = tester.widget<FadeTransition>(
      find.byKey(StartupGate.overlayKey),
    );
    expect(fade.opacity.value, 1);
  });

  testWidgets('holds the finished wordmark before the cross-fade', (
    tester,
  ) async {
    await tester.pumpWidget(_gate(tasks: const []));
    await tester.pump(Motion.startup);
    // Step in frames until the fade begins: that must take the full hold.
    const step = Duration(milliseconds: 16);
    var held = Duration.zero;
    while (_opacity(tester) == 1 && held < Motion.startupHold * 3) {
      await tester.pump(step);
      held += step;
    }
    expect(held, greaterThanOrEqualTo(Motion.startupHold));
    expect(held, lessThan(Motion.startupHold + step * 4));

    await tester.pumpAndSettle();
    expect(find.byType(StartupMark), findsNothing);
    expect(find.text('home'), findsOneWidget);
  });

  testWidgets('a hold never starts before the preload is done', (tester) async {
    final slow = Completer<void>();
    await tester.pumpWidget(
      _gate(tasks: [PreloadTask('slow', () => slow.future)]),
    );
    // Long past intro + hold: still covered, no hold was counted.
    await tester.pump(Motion.startup);
    await tester.pump(Motion.startupHold * 2);
    expect(_opacity(tester), 1);
    expect(find.text('home'), findsNothing);
    slow.complete();
    await tester.pumpAndSettle();
  });

  testWidgets('no hold after a slow preload: the loader was shown', (
    tester,
  ) async {
    final slow = Completer<void>();
    await tester.pumpWidget(
      _gate(tasks: [PreloadTask('slow', () => slow.future)]),
    );
    await tester.pump(Motion.startup);
    await tester.pump(Motion.startupLoaderPeriod);

    slow.complete();
    await tester.pump();
    await tester.pump();
    // The fade starts at once and is visible well before the hold would end.
    await tester.pump(Motion.startupFade ~/ 2);
    expect(_opacity(tester), inExclusiveRange(0, 1));
    await tester.pumpAndSettle();
    expect(find.text('home'), findsOneWidget);
  });

  testWidgets('keeps the hold when the preload ends during the intro', (
    tester,
  ) async {
    final slow = Completer<void>();
    await tester.pumpWidget(
      _gate(tasks: [PreloadTask('slow', () => slow.future)]),
    );
    await tester.pump(Motion.startup ~/ 2);
    slow.complete();
    await tester.pump();
    await tester.pump(Motion.startup);
    await tester.pump(Motion.startupHold - const Duration(milliseconds: 100));
    expect(_opacity(tester), 1);
    await tester.pumpAndSettle();
    expect(find.text('home'), findsOneWidget);
  });

  testWidgets('stays on the loader while a task is running', (tester) async {
    final slow = Completer<void>();
    await tester.pumpWidget(
      _gate(tasks: [PreloadTask('slow', () => slow.future)]),
    );

    await tester.pump(Motion.startup);
    await tester.pump(Motion.startupLoaderPeriod ~/ 2);
    expect(find.byType(StartupMark), findsOneWidget);
    expect(find.text('home'), findsNothing);

    slow.complete();
    await tester.pumpAndSettle();
    expect(find.text('home'), findsOneWidget);
    expect(find.byType(StartupMark), findsNothing);
  });

  testWidgets('a failing task does not keep the app on the loader', (
    tester,
  ) async {
    await tester.pumpWidget(
      _gate(tasks: [PreloadTask('bad', () async => throw StateError('x'))]),
    );
    await tester.pumpAndSettle();
    expect(find.text('home'), findsOneWidget);
  });

  testWidgets('a task that never ends cannot hang the app', (tester) async {
    await tester.pumpWidget(
      _gate(tasks: [PreloadTask('never', () => Completer<void>().future)]),
    );
    await tester.pump(preloadTimeout + const Duration(milliseconds: 100));
    await tester.pumpAndSettle();
    expect(find.text('home'), findsOneWidget);
  });

  testWidgets('reduced motion: static e. then a short fade', (tester) async {
    final slow = Completer<void>();
    await tester.pumpWidget(
      _gate(
        tasks: [PreloadTask('slow', () => slow.future)],
        disableAnimations: true,
      ),
    );
    await tester.pump();
    // Nothing moves while loading, so this settles at once.
    await tester.pumpAndSettle();
    expect(find.byType(StartupMark), findsOneWidget);

    slow.complete();
    await tester.pump();
    await tester.pump();
    await tester.pump();
    final fade = tester.widget<FadeTransition>(
      find.byKey(StartupGate.overlayKey),
    );
    // No hold under reduced motion.
    await tester.pump(Motion.fast ~/ 2);
    expect(fade.opacity.value, inExclusiveRange(0, 1));
    await tester.pump(Motion.fast);
    await tester.pumpAndSettle();
    expect(find.byType(StartupMark), findsNothing);
    expect(find.text('home'), findsOneWidget);
  });

  testWidgets('tapping skips the intro', (tester) async {
    final slow = Completer<void>();
    await tester.pumpWidget(
      _gate(tasks: [PreloadTask('slow', () => slow.future)]),
    );
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.byType(StartupMark));
    // The skip alone ends the intro: the overlay is still there and opaque.
    expect(find.byKey(StartupGate.overlayKey), findsOneWidget);
    expect(_opacity(tester), 1);
    slow.complete();
    await tester.pump();
    await tester.pump();
    // No hold after a skip: the fade starts at once.
    await tester.pump(Motion.startupFade ~/ 2);
    expect(_opacity(tester), inExclusiveRange(0, 1));
    await tester.pump(Motion.startupFade);
    expect(find.text('home'), findsOneWidget);
    expect(find.byType(StartupMark), findsNothing);
  });

  testWidgets('a tap during the hold does not reach home and skips it', (
    tester,
  ) async {
    _homeTaps = 0;
    await tester.pumpWidget(_gate(tasks: const []));
    await tester.pump(Motion.startup);
    const step = Duration(milliseconds: 16);
    // Let the hold start: ready, intro done, fade running but still opaque.
    await tester.pump(step);
    await tester.pump(step);
    expect(_opacity(tester), 1);

    await tester.tapAt(const Offset(100, 100));
    expect(_homeTaps, 0);
    await tester.pump(step);
    await tester.pump(Motion.startupFade ~/ 2);
    expect(_opacity(tester), inExclusiveRange(0, 1));
    await tester.pumpAndSettle();
    expect(find.byType(StartupMark), findsNothing);
    expect(_homeTaps, 0);

    await tester.tap(find.text('home'));
    expect(_homeTaps, 1);
  });

  testWidgets('home is hidden from screen readers until the fade', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(_gate(tasks: const []));
    await tester.pump(Motion.startup);
    const step = Duration(milliseconds: 16);
    await tester.pump(step);
    await tester.pump(step);
    expect(_opacity(tester), 1);
    // During the hold only the wordmark is reachable.
    expect(find.bySemanticsLabel('home'), findsNothing);
    expect(find.bySemanticsLabel('eisn.'), findsOneWidget);

    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('home'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('PreloadHold ignores keep once released', (tester) async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final provider = Provider.autoDispose<int>((ref) => 1);
    final hold = PreloadHold();
    final ref = container.read(_refProvider);
    hold.release();
    hold.keep(ref, provider);
    expect(container.read(provider.exists), isFalse);
  });

  testWidgets('draws on the theme background in both modes', (tester) async {
    for (final brightness in Brightness.values) {
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(_gate(tasks: const [], brightness: brightness));
      final box = tester.widget<ColoredBox>(
        find
            .descendant(
              of: find.byKey(StartupGate.overlayKey),
              matching: find.byType(ColoredBox),
            )
            .first,
      );
      expect(
        box.color,
        brightness == Brightness.dark
            ? EisnTheme.dark().scaffoldBackgroundColor
            : EisnTheme.light().scaffoldBackgroundColor,
      );
      await tester.pumpAndSettle();
    }
  });

  testWidgets('is labelled eisn. for screen readers', (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      _gate(tasks: [PreloadTask('x', () => Completer<void>().future)]),
    );
    await tester.pump();
    expect(find.bySemanticsLabel('eisn.'), findsOneWidget);
    semantics.dispose();
    await tester.pump(preloadTimeout * 2);
    await tester.pumpAndSettle();
  });

  testWidgets('logs failed and timed out tasks in debug builds', (
    tester,
  ) async {
    final logs = <String>[];
    final original = debugPrint;
    debugPrint = (message, {wrapWidth}) => logs.add(message ?? '');
    addTearDown(() => debugPrint = original);

    await tester.pumpWidget(
      _gate(tasks: [PreloadTask('bad', () async => throw StateError('x'))]),
    );
    await tester.pumpAndSettle();
    expect(logs.single, contains('bad failed'));
  });

  testWidgets('logs nothing when the preload is clean', (tester) async {
    final logs = <String>[];
    final original = debugPrint;
    debugPrint = (message, {wrapWidth}) => logs.add(message ?? '');
    addTearDown(() => debugPrint = original);

    await tester.pumpWidget(_gate(tasks: [PreloadTask('ok', () async {})]));
    await tester.pumpAndSettle();
    expect(logs, isEmpty);
  });
}
