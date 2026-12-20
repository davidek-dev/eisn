import 'package:drift/native.dart';
import 'package:eisn/core/database/app_database.dart';
import 'package:eisn/features/plan/data/training_log_repository.dart';
import 'package:eisn/features/plan/data/training_session_repository.dart';
import 'package:eisn/features/plan/domain/training_log.dart';
import 'package:eisn/features/plan/domain/training_session.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;
  late TrainingLogRepository repository;
  late int sessionId;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    repository = TrainingLogRepository(db);
    sessionId = await TrainingSessionRepository(db).add(
      scheduledAt: DateTime(2026, 12, 20),
      kind: SessionKind.run,
      title: 'main run',
    );
  });

  tearDown(() => db.close());

  test('returns nothing for sessions without a log', () async {
    expect(await repository.logsFor([sessionId]), isEmpty);
    expect(await repository.logsFor(const []), isEmpty);
  });

  test('stores and reads back every field', () async {
    const log = TrainingLog(
      outcome: LogOutcome.done,
      feel: 7,
      sleepHours: 7.5,
      pain: PainLevel.amber,
      note: 'left calf tight',
      distanceMeters: 4200,
      durationMinutes: 39,
    );

    await repository.save(sessionId, log);

    expect(await repository.logsFor([sessionId]), {sessionId: log});
  });

  test('keeps a skipped log with no other fields', () async {
    const log = TrainingLog(outcome: LogOutcome.skipped);

    await repository.save(sessionId, log);

    expect((await repository.logsFor([sessionId]))[sessionId], log);
  });

  test('saving again replaces the log and clears removed fields', () async {
    await repository.save(
      sessionId,
      const TrainingLog(
        outcome: LogOutcome.done,
        feel: 4,
        pain: PainLevel.red,
        note: 'sharp pain',
      ),
    );

    const corrected = TrainingLog(outcome: LogOutcome.done, feel: 8);
    await repository.save(sessionId, corrected);

    expect((await repository.logsFor([sessionId]))[sessionId], corrected);
  });

  test('returns only the logs of the requested sessions', () async {
    final other = await TrainingSessionRepository(db).add(
      scheduledAt: DateTime(2026, 12, 21),
      kind: SessionKind.strength,
      title: 'full body',
    );
    await repository.save(
      sessionId,
      const TrainingLog(outcome: LogOutcome.done),
    );
    await repository.save(
      other,
      const TrainingLog(outcome: LogOutcome.skipped),
    );

    final logs = await repository.logsFor([other]);

    expect(logs.keys, [other]);
  });
}
