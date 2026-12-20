import 'package:drift/native.dart';
import 'package:eisn/core/database/app_database.dart';
import 'package:eisn/features/plan/data/training_session_repository.dart';
import 'package:eisn/features/plan/domain/training_session.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;
  late TrainingSessionRepository repository;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repository = TrainingSessionRepository(db);
  });

  tearDown(() => db.close());

  test(
    'returns only the sessions of the requested day, earliest first',
    () async {
      await repository.add(
        scheduledAt: DateTime(2026, 12, 18, 18),
        kind: SessionKind.strength,
        title: 'full body',
      );
      await repository.add(
        scheduledAt: DateTime(2026, 12, 18, 7),
        kind: SessionKind.run,
        title: 'easy run',
        plannedMinutes: 40,
      );
      await repository.add(
        scheduledAt: DateTime(2026, 12, 19),
        kind: SessionKind.run,
        title: 'long run',
      );
      await repository.add(
        scheduledAt: DateTime(2026, 12, 17, 23, 59),
        kind: SessionKind.mobility,
        title: 'stretching',
      );

      final sessions = await repository.sessionsOn(DateTime(2026, 12, 18, 12));

      expect(sessions.map((s) => s.title), ['easy run', 'full body']);
      expect(sessions.first.kind, SessionKind.run);
      expect(sessions.first.plannedMinutes, 40);
      expect(sessions.first.isCompleted, isFalse);
    },
  );

  test('sessionsBetween includes the start and excludes the end', () async {
    for (final at in [
      DateTime(2026, 12, 13, 23, 59),
      DateTime(2026, 12, 14),
      DateTime(2026, 12, 20, 22),
      DateTime(2026, 12, 21),
    ]) {
      await repository.add(
        scheduledAt: at,
        kind: SessionKind.run,
        title: at.toIso8601String(),
      );
    }

    final sessions = await repository.sessionsBetween(
      DateTime(2026, 12, 14),
      DateTime(2026, 12, 21),
    );

    expect(sessions.map((s) => s.scheduledAt), [
      DateTime(2026, 12, 14),
      DateTime(2026, 12, 20, 22),
    ]);
  });

  test('returns an empty list for a day without sessions', () async {
    expect(await repository.sessionsOn(DateTime(2026, 12, 18)), isEmpty);
  });

  group('completion', () {
    final day = DateTime(2026, 12, 19);

    test('add can store an already completed session', () async {
      final at = DateTime(2026, 12, 19, 8, 30);
      await repository.add(
        scheduledAt: day,
        kind: SessionKind.run,
        title: 'easy run',
        completedAt: at,
      );

      final session = (await repository.sessionsOn(day)).single;
      expect(session.completedAt, at);
      expect(session.isCompleted, isTrue);
    });

    test('markCompleted sets the time and markOpen clears it', () async {
      final id = await repository.add(
        scheduledAt: day,
        kind: SessionKind.run,
        title: 'easy run',
      );
      expect((await repository.sessionsOn(day)).single.isCompleted, isFalse);

      final at = DateTime(2026, 12, 19, 9);
      await repository.markCompleted(id, at);
      expect((await repository.sessionsOn(day)).single.completedAt, at);

      await repository.markOpen(id);
      expect((await repository.sessionsOn(day)).single.completedAt, isNull);
    });

    test('changes only the session with that id', () async {
      final first = await repository.add(
        scheduledAt: day,
        kind: SessionKind.run,
        title: 'a',
      );
      await repository.add(
        scheduledAt: day,
        kind: SessionKind.strength,
        title: 'b',
      );

      await repository.markCompleted(first, DateTime(2026, 12, 19, 9));

      final sessions = await repository.sessionsOn(day);
      expect(sessions.map((s) => s.isCompleted), [true, false]);
    });
  });
}
