import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:drift_dev/api/migrations_native.dart';
import 'package:eisn/core/database/app_database.dart';
import 'package:flutter_test/flutter_test.dart';

import 'app_database/generated/schema.dart';
import 'app_database/generated/schema_v2.dart' as v2;
import 'app_database/generated/schema_v3.dart' as v3;
import 'app_database/generated/schema_v4.dart' as v4;
import 'app_database/generated/schema_v5.dart' as v5;

/// Checks the database against the schema snapshots in `drift_schemas/`.
///
/// After a schema change: bump `schemaVersion`, run
/// `dart run drift_dev make-migrations` and write the migration step.
/// From version 2 on, `make-migrations` also generates step-by-step
/// migration tests in `app_database/` and refreshes the helpers in
/// `app_database/generated/`.
void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  late SchemaVerifier verifier;

  setUpAll(() {
    verifier = SchemaVerifier(GeneratedHelper());
  });

  test('the latest snapshot is the current schema version', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);

    expect(GeneratedHelper.versions.last, db.schemaVersion);
  });

  test('a database at the v1 snapshot validates against the code', () async {
    final schema = await verifier.schemaAt(1);
    final db = AppDatabase(schema.newConnection());
    addTearDown(db.close);

    await verifier.migrateAndValidate(db, 1);
  });

  test('a database at the v2 snapshot validates against the code', () async {
    final schema = await verifier.schemaAt(2);
    final db = AppDatabase(schema.newConnection());
    addTearDown(db.close);

    await verifier.migrateAndValidate(db, 2);
  });

  test('v2 to v3 adds the settings table and keeps existing rows', () async {
    final schema = await verifier.schemaAt(2);
    final oldDb = v2.DatabaseAtV2(schema.newConnection());
    await oldDb.customStatement(
      'INSERT INTO morning_routine_checks (day, exercise) '
      "VALUES ('2026-12-20', 'plank')",
    );
    await oldDb.close();

    final db = AppDatabase(schema.newConnection());
    addTearDown(db.close);
    await verifier.migrateAndValidate(db, 3);

    expect(await db.select(db.morningRoutineChecks).get(), hasLength(1));
    expect(await db.select(db.appSettings).get(), isEmpty);
  });

  test('v3 to v4 adds the training log table and keeps sessions', () async {
    final schema = await verifier.schemaAt(3);
    final oldDb = v3.DatabaseAtV3(schema.newConnection());
    await oldDb.customStatement(
      'INSERT INTO training_sessions (scheduled_at, kind, title) '
      "VALUES ('2026-12-20', 'run', 'main run')",
    );
    await oldDb.close();

    final db = AppDatabase(schema.newConnection());
    addTearDown(db.close);
    await verifier.migrateAndValidate(db, 4);

    expect(await db.select(db.trainingSessions).get(), hasLength(1));
    expect(await db.select(db.trainingLogs).get(), isEmpty);
  });

  test('v4 to v5 adds the calendar events table and keeps sessions', () async {
    final schema = await verifier.schemaAt(4);
    final oldDb = v4.DatabaseAtV4(schema.newConnection());
    await oldDb.customStatement(
      'INSERT INTO training_sessions (scheduled_at, kind, title) '
      "VALUES ('2026-12-20', 'run', 'main run')",
    );
    await oldDb.close();

    final db = AppDatabase(schema.newConnection());
    addTearDown(db.close);
    await verifier.migrateAndValidate(db, 5);

    expect(await db.select(db.trainingSessions).get(), hasLength(1));
    expect(await db.select(db.calendarEvents).get(), isEmpty);
  });

  test('v5 to v6 adds the run tables and keeps calendar events', () async {
    final schema = await verifier.schemaAt(5);
    final oldDb = v5.DatabaseAtV5(schema.newConnection());
    await oldDb.customStatement(
      'INSERT INTO calendar_events (key, event_id, calendar_id, content_hash) '
      "VALUES ('2026-12-20:run', 'e1', 'c1', 'h')",
    );
    await oldDb.close();

    final db = AppDatabase(schema.newConnection());
    addTearDown(db.close);
    await verifier.migrateAndValidate(db, 6);

    expect(await db.select(db.calendarEvents).get(), hasLength(1));
    expect(await db.select(db.runRecords).get(), isEmpty);
    expect(await db.select(db.runRoutePoints).get(), isEmpty);
  });

  test('a fresh install creates the latest schema', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);

    await verifier.migrateAndValidate(db, db.schemaVersion);
  });
}
