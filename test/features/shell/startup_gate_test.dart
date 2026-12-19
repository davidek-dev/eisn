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

const _home = Text('home');

Widget _gate({
  required List<PreloadTask> tasks,
  bool disableAnimations = false,
  Brightness brightness = Brightness.light,
}) => ProviderScope(
  overrides: [preloadTasksProvider.overrideWithValue(tasks)],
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
    home: const StartupGate(home: _home),
  ),
);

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

  testWidgets('stays on the loader while a task is running', (tester) async {
    final slow = Completer<void>();
    await tester.pumpWidget(
      _gate(tasks: [PreloadTask('slow', () => slow.future)]),
    );

    await tester.pump(Motion.startup);
    await tester.pump(Motion.startupLoaderPeriod);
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
    slow.complete();
    await tester.pump();
    await tester.pump();
    await tester.pump(Motion.base * 2);
    expect(find.text('home'), findsOneWidget);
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
