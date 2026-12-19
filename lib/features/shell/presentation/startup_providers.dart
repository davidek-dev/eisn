import 'package:flutter/widgets.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/database/database_provider.dart';
import '../../../core/design/typography.dart';
import '../../../core/startup/preload.dart';
import '../../plan/presentation/today_view_model.dart';

part 'startup_providers.g.dart';

/// Warm-up tasks the startup gate runs in parallel, behind the intro and
/// the loader, so the app is snappy afterwards.
///
/// Register new work here as features arrive. Candidates: first queries of
/// each section (run history, last strength session, sleep of last night),
/// preference reads, image precaching (`precacheImage`), the route table
/// of EIS-7, and any heavy provider the first screen of a section needs.
/// Keep every task short and independent: they all start at once, and the
/// gate gives up waiting after [preloadTimeout].
///
/// Tests override this provider with their own list.
@Riverpod(keepAlive: true)
List<PreloadTask> preloadTasks(Ref ref) => [
  PreloadTask(
    'database',
    // Opens the file and runs the first statement, so the first real
    // query does not pay for it.
    () => ref.read(appDatabaseProvider).customSelect('SELECT 1').get(),
  ),
  PreloadTask('today', () => ref.read(todayViewModelProvider.future)),
  PreloadTask('fonts', () async {
    // Laying out a line loads the font into the engine, so the first
    // screen does not draw in the fallback font and then swap.
    for (final style in [
      DotMatrix.style(fontSize: 16, weight: DotMatrix.largeWeight),
      const TextStyle(fontSize: 16, fontWeight: FontWeight.w200),
    ]) {
      TextPainter(
        text: TextSpan(text: '0123456789 eisn.', style: style),
        textDirection: TextDirection.ltr,
      ).layout();
    }
  }),
];

/// Completes when the preload is over. The gate keeps the intro or the
/// loader up until then.
@riverpod
Future<PreloadReport> appReady(Ref ref) =>
    runPreload(ref.watch(preloadTasksProvider));
