import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import 'app_database.steps.dart';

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

/// Ticks of the morning routine checklist, one row per exercise done on a
/// day. A missing row means not done.
///
/// `exercise` holds the name of an exercise from the plan domain. The
/// mapping lives in the repository, as for [TrainingSessions.kind].
@DataClassName('MorningRoutineCheckRow')
class MorningRoutineChecks extends Table {
  /// Midnight at the start of the calendar day.
  DateTimeColumn get day => dateTime()();

  TextColumn get exercise => text()();

  @override
  Set<Column> get primaryKey => {day, exercise};
}

/// Small user settings as key and value, such as the colour theme.
///
/// One row per setting, values as text. The meaning of a key and the
/// parsing of its value live in the repository of the feature that owns
/// it, so this table stays independent of feature code.
@DataClassName('AppSettingRow')
class AppSettings extends Table {
  TextColumn get key => text()();

  TextColumn get value => text()();

  @override
  Set<Column> get primaryKey => {key};
}

/// What the user wrote down after a session (EIS-13), at most one row per
/// session. Health data: it stays on the device (ADR 0001).
///
/// `outcome` and `pain` hold names from the plan domain (`done`,
/// `skipped`; `green`, `amber`, `red`). The mapping lives in the
/// repository, as for [TrainingSessions.kind].
@DataClassName('TrainingLogRow')
class TrainingLogs extends Table {
  IntColumn get sessionId => integer().references(TrainingSessions, #id)();

  TextColumn get outcome => text()();

  IntColumn get feel => integer().nullable()();

  RealColumn get sleepHours => real().nullable()();

  TextColumn get pain => text().nullable()();

  TextColumn get note => text().nullable()();

  IntColumn get distanceMeters => integer().nullable()();

  IntColumn get durationMinutes => integer().nullable()();

  @override
  Set<Column> get primaryKey => {sessionId};
}

/// The events eisn. created in the user's calendar (EIS-19), one row per
/// planned session on the calendar. Only events listed here are ever
/// changed or deleted in the calendar.
///
/// `key` names the planned session, for example `2026-12-22:run` or
/// `session:12`. The mapping lives in the calendar feature, as for
/// [TrainingSessions.kind].
@DataClassName('CalendarEventRow')
class CalendarEvents extends Table {
  TextColumn get key => text()();

  /// Id of the event in the calendar provider.
  TextColumn get eventId => text()();

  /// Id of the calendar the event was created in.
  TextColumn get calendarId => text()();

  /// Hash of title and times at the last write, to see what changed.
  TextColumn get contentHash => text()();

  @override
  Set<Column> get primaryKey => {key};
}

/// One finished GPS run (EIS-85). Health data: it stays on the device
/// (ADR 0001). The summary stays when the route is deleted.
@DataClassName('RunRecordRow')
class RunRecords extends Table {
  IntColumn get id => integer().autoIncrement()();

  /// The planned session this run belongs to, if it was started from one.
  IntColumn get trainingSessionId =>
      integer().nullable().references(TrainingSessions, #id)();

  DateTimeColumn get startedAt => dateTime()();

  DateTimeColumn get finishedAt => dateTime()();

  /// Time spent moving, pauses excluded.
  IntColumn get movingSeconds => integer()();

  RealColumn get distanceMeters => real()();

  /// Set when the user deleted the route. Null while the route is kept.
  DateTimeColumn get routeDeletedAt => dateTime().nullable()();
}

/// The GPS fixes of one run, in order (EIS-85). Health data, local only.
/// Deleting a run's route deletes its rows here.
///
/// `timeMs` is the fix time in milliseconds since the Unix epoch (UTC), as
/// the platform reports it. `seq` counts from 0 in recording order.
@DataClassName('RunRoutePointRow')
class RunRoutePoints extends Table {
  IntColumn get runId => integer().references(RunRecords, #id)();

  IntColumn get seq => integer()();

  RealColumn get latitude => real()();

  RealColumn get longitude => real()();

  IntColumn get timeMs => integer()();

  RealColumn get accuracyMeters => real().nullable()();

  RealColumn get altitudeMeters => real().nullable()();

  @override
  Set<Column> get primaryKey => {runId, seq};
}

/// The single on-device database of eisn. (ADR 0001).
///
/// Bump [schemaVersion] for every schema change, then run
/// `dart run drift_dev make-migrations` and write the step in [migration].
@DriftDatabase(
  tables: [
    TrainingSessions,
    MorningRoutineChecks,
    AppSettings,
    TrainingLogs,
    CalendarEvents,
    RunRecords,
    RunRoutePoints,
  ],
)
class AppDatabase extends _$AppDatabase {
  /// Opens the database on [executor]. Tests pass an in-memory executor.
  AppDatabase(super.executor);

  /// Opens the app database in the platform's private storage.
  AppDatabase.defaults() : super(driftDatabase(name: 'eisn'));

  @override
  int get schemaVersion => 6;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) => m.createAll(),
    onUpgrade: stepByStep(
      from1To2: (m, schema) async {
        await m.createTable(schema.morningRoutineChecks);
      },
      from2To3: (m, schema) async {
        await m.createTable(schema.appSettings);
      },
      from3To4: (m, schema) async {
        await m.createTable(schema.trainingLogs);
      },
      from4To5: (m, schema) async {
        await m.createTable(schema.calendarEvents);
      },
      from5To6: (m, schema) async {
        await m.createTable(schema.runRecords);
        await m.createTable(schema.runRoutePoints);
      },
    ),
  );
}
