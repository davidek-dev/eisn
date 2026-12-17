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

  test('returns an empty list for a day without sessions', () async {
    expect(await repository.sessionsOn(DateTime(2026, 12, 18)), isEmpty);
  });
}
