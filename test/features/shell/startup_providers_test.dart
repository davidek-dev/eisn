import 'package:drift/native.dart';
import 'package:eisn/core/database/app_database.dart';
import 'package:eisn/core/database/database_provider.dart';
import 'package:eisn/core/design/palette.dart';
import 'package:eisn/core/time/clock.dart';
import 'package:eisn/features/plan/data/training_session_repository.dart';
import 'package:eisn/features/plan/domain/training_session.dart';
import 'package:eisn/features/plan/presentation/today_view_model.dart';
import 'package:eisn/features/settings/data/settings_repository.dart';
import 'package:eisn/features/settings/presentation/theme_view_model.dart';
import 'package:eisn/features/shell/presentation/startup_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../plan/fake_training_session_repository.dart';
import '../settings/fake_settings_repository.dart';

class _CountingRepository extends FakeTrainingSessionRepository {
  int loads = 0;

  @override
  Future<List<TrainingSession>> sessionsOn(DateTime day) {
    loads++;
    return super.sessionsOn(day);
  }
}

void main() {
  // The exercise preload reads the asset bundle.
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppDatabase db;
  late _CountingRepository repository;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repository = _CountingRepository();
  });
  tearDown(() => db.close());

  ProviderContainer container() => ProviderContainer.test(
    overrides: [
      appDatabaseProvider.overrideWithValue(db),
      trainingSessionRepositoryProvider.overrideWithValue(repository),
      nowProvider.overrideWithValue(DateTime(2026, 12, 19, 8)),
    ],
  );

  test(
    'the saved theme is loaded by the preload, before the first screen',
    () async {
      final settings = FakeSettingsRepository(Palettes.apricot);
      final c = ProviderContainer.test(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          trainingSessionRepositoryProvider.overrideWithValue(repository),
          nowProvider.overrideWithValue(DateTime(2026, 12, 19, 8)),
          settingsRepositoryProvider.overrideWithValue(settings),
        ],
      );

      final report = await c.read(appReadyProvider.future);

      expect(report.isClean, isTrue, reason: report.describe());
      // Already there, no loading state left for the app to show.
      expect(c.read(themeViewModelProvider).value, Palettes.apricot);
    },
  );

  test('the real preload tasks finish cleanly', () async {
    final c = container();
    final report = await c.read(appReadyProvider.future);
    expect(report.isClean, isTrue, reason: report.describe());
  });

  test(
    'the today view model is loaded once and not rebuilt by the screen',
    () async {
      final c = container();
      await c.read(appReadyProvider.future);
      expect(repository.loads, 1);

      // The screen mounts after the preload: it must find the finished state.
      final screen = c.listen(todayViewModelProvider, (_, _) {});
      expect(screen.read().hasValue, isTrue);
      await c.read(todayViewModelProvider.future);

      // Releasing the hold must not dispose it while the screen listens.
      c.read(preloadHoldProvider).release();
      await Future<void>.delayed(Duration.zero);
      expect(screen.read().hasValue, isTrue);
      expect(repository.loads, 1);
    },
  );

  test('releasing the hold lets an unused view model go', () async {
    final c = container();
    await c.read(appReadyProvider.future);
    c.read(preloadHoldProvider).release();
    await Future<void>.delayed(Duration.zero);
    // Nobody listens any more: reading builds it again.
    await c.read(todayViewModelProvider.future);
    expect(repository.loads, 2);
  });
}
