import 'package:drift/native.dart';
import 'package:eisn/core/database/app_database.dart';
import 'package:eisn/core/database/database_provider.dart';
import 'package:eisn/core/time/clock.dart';
import 'package:eisn/features/plan/data/training_session_repository.dart';
import 'package:eisn/features/plan/domain/training_session.dart';
import 'package:eisn/features/plan/presentation/today_view_model.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final thursday = DateTime(2026, 12, 17, 9);

  ProviderContainer containerWith(AppDatabase db, {DateTime? now}) {
    return ProviderContainer.test(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        nowProvider.overrideWithValue(now ?? thursday),
      ],
    );
  }

  late AppDatabase db;

  setUp(() => db = AppDatabase(NativeDatabase.memory()));
  tearDown(() => db.close());

  test('loads the date and the sessions planned for today', () async {
    final repository = TrainingSessionRepository(db);
    await repository.add(
      scheduledAt: DateTime(2026, 12, 17, 7),
      kind: SessionKind.run,
      title: 'easy run',
      plannedMinutes: 40,
    );
    await repository.add(
      scheduledAt: DateTime(2026, 12, 18, 7),
      kind: SessionKind.strength,
      title: 'tomorrow',
    );
    final container = containerWith(db);
    container.listen(todayViewModelProvider, (_, _) {});

    final state = await container.read(todayViewModelProvider.future);

    expect(state.date, thursday);
    expect(state.sessions.map((s) => s.title), ['easy run']);
    expect(state.isRestDay, isFalse);
  });

  test('marks friday as rest day', () async {
    final container = containerWith(db, now: DateTime(2026, 12, 18));
    container.listen(todayViewModelProvider, (_, _) {});

    final state = await container.read(todayViewModelProvider.future);

    expect(state.isRestDay, isTrue);
    expect(state.sessions, isEmpty);
  });

  test('refresh picks up sessions added later', () async {
    final container = containerWith(db);
    container.listen(todayViewModelProvider, (_, _) {});
    expect(
      (await container.read(todayViewModelProvider.future)).sessions,
      isEmpty,
    );

    await TrainingSessionRepository(
      db,
    ).add(scheduledAt: thursday, kind: SessionKind.mobility, title: 'mobility');
    await container.read(todayViewModelProvider.notifier).refresh();

    expect(
      container.read(todayViewModelProvider).value?.sessions.single.title,
      'mobility',
    );
  });
}
