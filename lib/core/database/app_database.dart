import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

part 'app_database.g.dart';

/// Planned and completed training sessions.
///
/// `kind` holds the name of a session kind from the plan domain
/// (`run`, `strength`, ...). The mapping lives in the repository so this
/// table stays independent of feature code.
@DataClassName('TrainingSessionRow')
class TrainingSessions extends Table {
  IntColumn get id => integer().autoIncrement()();

  /// Day and optional start time of the session.
  DateTimeColumn get scheduledAt => dateTime()();

  TextColumn get kind => text()();

  TextColumn get title => text()();

  IntColumn get plannedMinutes => integer().nullable()();

  /// Set when the session was done. Null means still open.
  DateTimeColumn get completedAt => dateTime().nullable()();
}

/// The single on-device database of eisn. (ADR 0001).
///
/// Bump [schemaVersion] for every schema change, then run
/// `dart run drift_dev make-migrations` and write the step in [migration].
@DriftDatabase(tables: [TrainingSessions])
class AppDatabase extends _$AppDatabase {
  /// Opens the database on [executor]. Tests pass an in-memory executor.
  AppDatabase(super.executor);

  /// Opens the app database in the platform's private storage.
  AppDatabase.defaults() : super(driftDatabase(name: 'eisn'));

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration =>
      MigrationStrategy(onCreate: (m) => m.createAll());
}
