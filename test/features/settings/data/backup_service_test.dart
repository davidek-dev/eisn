import 'dart:convert';

import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:eisn/core/database/app_database.dart';
import 'package:eisn/features/settings/data/backup_service.dart';
import 'package:eisn/features/settings/domain/backup_document.dart';
import 'package:flutter_test/flutter_test.dart';

final _now = DateTime.utc(2026, 12, 21, 9);

/// Fills [db] with invented data. The coordinates are made up.
Future<void> _seed(AppDatabase db) async {
  await db
      .into(db.trainingSessions)
      .insert(
        TrainingSessionsCompanion.insert(
          id: const Value(1),
          scheduledAt: DateTime(2026, 12, 22, 7),
          kind: 'run',
          title: 'easy run',
          plannedMinutes: const Value(30),
        ),
      );
  await db
      .into(db.trainingSessions)
      .insert(
        TrainingSessionsCompanion.insert(
          id: const Value(2),
          scheduledAt: DateTime(2026, 12, 23, 7),
          kind: 'strength',
          title: 'legs',
          completedAt: Value(DateTime(2026, 12, 23, 8)),
        ),
      );
  await db
      .into(db.trainingLogs)
      .insert(
        TrainingLogsCompanion.insert(
          sessionId: const Value(2),
          outcome: 'done',
          feel: const Value(4),
          pain: const Value('amber'),
          note: const Value('knee felt tight'),
        ),
      );
  await db
      .into(db.morningRoutineChecks)
      .insert(
        MorningRoutineChecksCompanion.insert(
          day: DateTime(2026, 12, 21),
          exercise: 'catCow',
        ),
      );
  await db
      .into(db.appSettings)
      .insert(AppSettingsCompanion.insert(key: 'theme.palette', value: 'sea'));
  await db
      .into(db.appSettings)
      .insert(
        AppSettingsCompanion.insert(key: 'calendar.calendarId', value: '77'),
      );
  await db
      .into(db.runRecords)
      .insert(
        RunRecordsCompanion.insert(
          id: const Value(1),
          trainingSessionId: const Value(1),
          startedAt: DateTime.utc(2026, 12, 20, 7),
          finishedAt: DateTime.utc(2026, 12, 20, 7, 30),
          movingSeconds: 1700,
          distanceMeters: 4200.5,
        ),
      );
  await db
      .into(db.runRoutePoints)
      .insert(
        RunRoutePointsCompanion.insert(
          runId: 1,
          seq: 0,
          latitude: 10.0,
          longitude: 20.0,
          timeMs: 1000,
          altitudeMeters: const Value(5.5),
        ),
      );
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  late AppDatabase db;
  late BackupService service;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    service = BackupService(db);
  });

  tearDown(() => db.close());

  test('a restore on a fresh database gives back what was exported', () async {
    await _seed(db);
    final bytes = await service.export(now: _now, includeRoutes: true);

    final other = AppDatabase(NativeDatabase.memory());
    addTearDown(other.close);
    final target = BackupService(other);
    final prepared = target.prepare(bytes);
    await target.restore(prepared);

    expect(prepared.preview.sessions, 2);
    expect(prepared.preview.logs, 1);
    expect(prepared.preview.runs, 1);
    expect(prepared.preview.includesRoutes, isTrue);
    expect(await other.select(other.trainingSessions).get(), hasLength(2));
    final log = await other.select(other.trainingLogs).getSingle();
    expect(log.note, 'knee felt tight');
    expect(log.pain, 'amber');
    expect(await other.select(other.morningRoutineChecks).get(), hasLength(1));
    final point = await other.select(other.runRoutePoints).getSingle();
    expect(point.latitude, 10.0);
    expect(point.altitudeMeters, 5.5);
    final run = await other.select(other.runRecords).getSingle();
    expect(run.distanceMeters, 4200.5);
    expect(run.routeDeletedAt, isNull);
    final done = await (other.select(
      other.trainingSessions,
    )..where((s) => s.id.equals(2))).getSingle();
    expect(done.completedAt, DateTime(2026, 12, 23, 8));
  });

  test('the file has its own format version and no calendar data', () async {
    await _seed(db);

    final json =
        jsonDecode(
              utf8.decode(await service.export(now: _now, includeRoutes: true)),
            )
            as Map<String, Object?>;

    expect(json['app'], 'eisn.backup');
    expect(json['formatVersion'], BackupDocument.currentFormatVersion);
    final settings =
        (json['tables'] as Map<String, Object?>)['app_settings'] as List;
    expect(settings.map((s) => (s as Map)['key']), ['theme.palette']);
  });

  test('without routes the points stay out and runs say so', () async {
    await _seed(db);

    final bytes = await service.export(now: _now, includeRoutes: false);

    expect(utf8.decode(bytes), isNot(contains('latitude')));
    final prepared = service.prepare(bytes);
    expect(prepared.preview.includesRoutes, isFalse);
    await service.restore(prepared);
    expect(await db.select(db.runRoutePoints).get(), isEmpty);
    final run = await db.select(db.runRecords).getSingle();
    expect(run.routeDeletedAt, _now);
  });

  test('a restore replaces the data but keeps the phone settings', () async {
    await _seed(db);
    final bytes = await service.export(now: _now, includeRoutes: true);
    await db.delete(db.runRoutePoints).go();
    await db.delete(db.trainingLogs).go();
    await db
        .into(db.trainingSessions)
        .insert(
          TrainingSessionsCompanion.insert(
            id: const Value(9),
            scheduledAt: DateTime(2026, 12, 30),
            kind: 'run',
            title: 'extra',
          ),
        );
    await (db.update(db.appSettings)
          ..where((s) => s.key.equals('calendar.calendarId')))
        .write(const AppSettingsCompanion(value: Value('88')));

    await service.restore(service.prepare(bytes));

    final ids = (await db.select(db.trainingSessions).get()).map((s) => s.id);
    expect(ids, unorderedEquals([1, 2]));
    expect(await db.select(db.trainingLogs).get(), hasLength(1));
    expect(await db.select(db.runRoutePoints).get(), hasLength(1));
    final calendar = await (db.select(
      db.appSettings,
    )..where((s) => s.key.equals('calendar.calendarId'))).getSingle();
    expect(calendar.value, '88');
  });

  group('a file that cannot be restored changes nothing', () {
    Future<void> expectRefused(String text, BackupProblem problem) async {
      await _seed(db);
      Object? caught;
      try {
        await service.restore(service.prepare(utf8.encode(text)));
      } on BackupException catch (error) {
        caught = error;
      }
      expect((caught as BackupException?)?.problem, problem);
      expect(await db.select(db.trainingSessions).get(), hasLength(2));
      expect(await db.select(db.runRoutePoints).get(), hasLength(1));
    }

    String file(Map<String, Object?> tables, {int version = 1}) => jsonEncode({
      'app': 'eisn.backup',
      'formatVersion': version,
      'exportedAt': '2026-12-21T09:00:00.000Z',
      'includesRoutes': false,
      'tables': tables,
    });

    test('not JSON', () => expectRefused('nope', BackupProblem.notABackup));

    test(
      'a newer format version',
      () => expectRefused(file({}, version: 99), BackupProblem.newerVersion),
    );

    test(
      'a row with a wrong type',
      () => expectRefused(
        file({
          'training_sessions': [
            {'id': 'x', 'scheduledAt': 'tomorrow', 'kind': 1, 'title': 'a'},
          ],
        }),
        BackupProblem.damaged,
      ),
    );

    test(
      'a log of a session that is not in the file',
      () => expectRefused(
        file({
          'training_logs': [
            {'sessionId': 5, 'outcome': 'done'},
          ],
        }),
        BackupProblem.damaged,
      ),
    );

    test(
      'the same session twice',
      () => expectRefused(
        file({
          'training_sessions': [
            for (var i = 0; i < 2; i++)
              {
                'id': 1,
                'scheduledAt': '2026-12-22T07:00:00.000',
                'kind': 'run',
                'title': 'a',
              },
          ],
        }),
        BackupProblem.damaged,
      ),
    );

    test(
      'a session kind this build does not know',
      () => expectRefused(
        file({
          'training_sessions': [
            {
              'id': 1,
              'scheduledAt': '2026-12-22T07:00:00.000',
              'kind': 'unknownkind',
              'title': 'a',
            },
          ],
        }),
        BackupProblem.damaged,
      ),
    );

    test('not text at all', () async {
      await _seed(db);
      expect(
        () => service.prepare([0xff, 0xfe, 0x00]),
        throwsA(isA<BackupException>()),
      );
    });
  });

  test('a restore that fails half way rolls back', () async {
    await _seed(db);
    final prepared = service.prepare(
      await service.export(now: _now, includeRoutes: true),
    );
    // Make the insert fail after the delete: a table that no longer exists.
    await db.customStatement('DROP TABLE run_route_points');

    await expectLater(service.restore(prepared), throwsA(anything));

    expect(await db.select(db.trainingSessions).get(), hasLength(2));
    expect(await db.select(db.trainingLogs).get(), hasLength(1));
  });
}
