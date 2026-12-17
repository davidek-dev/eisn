import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:drift_dev/api/migrations_native.dart';
import 'package:eisn/core/database/app_database.dart';
import 'package:flutter_test/flutter_test.dart';

import 'app_database/generated/schema.dart';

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

  test('a fresh install creates the latest schema', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);

    await verifier.migrateAndValidate(db, db.schemaVersion);
  });
}
