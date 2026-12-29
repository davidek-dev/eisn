import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart'
    show ProviderSubscription;
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/database/database_provider.dart';
import '../../../core/design/tokens.dart';
import '../../../core/design/typography.dart';
import '../../../core/startup/preload.dart';
import '../../exercises/data/exercise_catalog_provider.dart';
import '../../plan/data/plan_changes_store.dart';
import '../../plan/data/plan_setup_store.dart';
import '../../plan/presentation/today_view_model.dart';
import '../../run/data/run_providers.dart';
import '../../run/data/run_repository.dart';
import '../../settings/presentation/theme_view_model.dart';

part 'startup_providers.g.dart';

/// Keeps preloaded providers alive until the home screen has taken over.
///
/// Most view models are `autoDispose`. Without a listener a provider that
/// a task only reads is disposed a frame later, its future completes with
/// an error, and the screen loads it a second time. A task therefore calls
/// [keep] first, then awaits the provider's `.future`. The gate calls
/// [release] once the home screen is mounted and listening itself.
class PreloadHold {
  final List<ProviderSubscription<Object?>> _held = [];
  bool _released = false;

  /// Listens to [provider] until [release], so it is not disposed. Does
  /// nothing once the hold is released: nothing would close the listener.
  void keep(Ref ref, ProviderListenable<Object?> provider) {
    if (_released) return;
    _held.add(ref.container.listen(provider, (_, _) {}));
  }

  /// Drops every listener and ignores later [keep] calls. Safe to call
  /// twice.
  void release() {
    _released = true;
    for (final sub in _held) {
      sub.close();
    }
    _held.clear();
  }
}

/// The [PreloadHold] of the startup gate.
@Riverpod(keepAlive: true)
PreloadHold preloadHold(Ref ref) {
  final hold = PreloadHold();
  ref.onDispose(hold.release);
  return hold;
}

/// Warm-up tasks the startup gate runs in parallel, behind the intro and
/// the loader, so the app is snappy afterwards.
///
/// Register new work here as features arrive. Candidates: first queries of
/// each section (run history, last strength session, sleep of last night),
/// preference reads, image precaching (`precacheImage`), the route table
/// of the shell (EIS-7), and any heavy provider the first screen of a section needs.
/// Keep every task short and independent: they all start at once, and the
/// gate gives up waiting after [preloadTimeout]. A task that loads an
/// `autoDispose` provider calls `hold.keep(ref, provider)` before awaiting
/// its `.future`, see [PreloadHold].
///
/// Tests override this provider with their own list.
@Riverpod(keepAlive: true)
List<PreloadTask> preloadTasks(Ref ref) {
  final hold = ref.watch(preloadHoldProvider);
  return [
    PreloadTask(
      'database',
      // Opens the file and runs the first statement, so the first real
      // query does not pay for it.
      () => ref.read(appDatabaseProvider).customSelect('SELECT 1').get(),
    ),
    // A run that was cut off by closing the app is stored now (EIS-109).
    PreloadTask('run recovery', () async {
      final id = await ref.read(runRepositoryProvider).recoverDraft();
      if (id != null) ref.read(recoveredRunProvider.notifier).show(id);
    }),
    // `main` has read the theme already; this keeps it loaded when the app
    // starts another way. The provider is `keepAlive`, so it needs no hold.
    PreloadTask('theme', () => ref.read(themeViewModelProvider.future)),
    // The stored plan, before the today view reads its settings. keepAlive,
    // so no hold is needed.
    PreloadTask('plan', () async {
      await ref.read(planSetupStoreProvider.future);
      await ref.read(planChangesStoreProvider.future);
    }),
    PreloadTask('today', () {
      hold.keep(ref, todayViewModelProvider);
      return ref.read(todayViewModelProvider.future);
    }),
    // keepAlive, so no hold is needed.
    PreloadTask('exercises', () => ref.read(exerciseCatalogProvider.future)),
    PreloadTask('fonts', () async {
      // Laying out a line loads the font into the engine, so the first
      // screen does not draw in the fallback font and then swap.
      for (final style in [
        DotMatrix.style(
          fontSize: TypeScale.step(2),
          weight: DotMatrix.largeWeight,
        ),
        TextStyle(
          fontSize: TypeScale.displayNumber,
          fontWeight: FontWeight.w200,
        ),
      ]) {
        TextPainter(
            text: TextSpan(text: '0123456789 eisn.', style: style),
            textDirection: TextDirection.ltr,
          )
          ..layout()
          ..dispose();
      }
    }),
  ];
}

/// Completes when the preload is over. The gate keeps the intro or the
/// loader up until then.
@riverpod
Future<PreloadReport> appReady(Ref ref) =>
    runPreload(ref.watch(preloadTasksProvider));
