import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_provider.dart';
import '../../plan/domain/training_log.dart';
import '../../plan/domain/training_session.dart';
import '../domain/backup_document.dart';

part 'backup_service.g.dart';

/// What a backup file holds, shown before a restore replaces anything.
class BackupPreview {
  const BackupPreview({
    required this.exportedAt,
    required this.sessions,
    required this.logs,
    required this.runs,
    required this.includesRoutes,
  });

  final DateTime exportedAt;
  final int sessions;
  final int logs;
  final int runs;
  final bool includesRoutes;
}

/// A backup file that was read and checked completely, ready to restore.
/// Holding one means the restore cannot fail on the file content.
class PreparedBackup {
  PreparedBackup._({
    required this.preview,
    required List<TrainingSessionRow> sessions,
    required List<TrainingLogRow> logs,
    required List<MorningRoutineCheckRow> checks,
    required List<AppSettingRow> settings,
    required List<RunRecordRow> runs,
    required List<RunRoutePointRow> points,
    required List<HealthSampleRow> health,
  }) : _sessions = sessions,
       _logs = logs,
       _checks = checks,
       _settings = settings,
       _runs = runs,
       _points = points,
       _health = health;

  final BackupPreview preview;
  final List<TrainingSessionRow> _sessions;
  final List<TrainingLogRow> _logs;
  final List<MorningRoutineCheckRow> _checks;
  final List<AppSettingRow> _settings;
  final List<RunRecordRow> _runs;
  final List<RunRoutePointRow> _points;
  final List<HealthSampleRow> _health;
}

/// Writes all user data of the app database to one JSON file and restores
/// it (EIS-104). The restore replaces the data in one transaction: a file
/// that is bad, damaged or from a newer version changes nothing.
///
/// Not part of a backup, because it belongs to this phone and would point
/// at things that are not there on another one: the calendar events and the
/// `calendar.*` settings (EIS-19). They stay as they are on a restore.
class BackupService {
  BackupService(this._db);

  final AppDatabase _db;

  static const String sessionsTable = 'training_sessions';
  static const String logsTable = 'training_logs';
  static const String checksTable = 'morning_routine_checks';
  static const String settingsTable = 'app_settings';
  static const String runsTable = 'run_records';
  static const String pointsTable = 'run_route_points';

  /// Missing in backups made before the app kept body and sleep values.
  static const String healthTable = 'health_samples';

  /// Settings with this prefix belong to the phone and are never exported
  /// or replaced.
  static const String deviceSettingPrefix = 'calendar.';

  static const ValueSerializer _serializer = ValueSerializer.defaults(
    serializeDateTimeValuesAsString: true,
  );

  /// The backup file content as bytes. With [includeRoutes] false the GPS
  /// fixes stay out and the runs are marked as having no route, so the
  /// restored app does not promise a route it does not have.
  Future<List<int>> export({
    required DateTime now,
    required bool includeRoutes,
  }) async {
    List<Map<String, Object?>> json<T extends DataClass>(List<T> rows) => [
      for (final row in rows) row.toJson(serializer: _serializer),
    ];
    final sessions = await _db.select(_db.trainingSessions).get();
    final logs = await _db.select(_db.trainingLogs).get();
    final checks = await _db.select(_db.morningRoutineChecks).get();
    final settings = (await _db.select(_db.appSettings).get())
        .where((s) => !s.key.startsWith(deviceSettingPrefix))
        .toList();
    final health = await _db.select(_db.healthSamples).get();
    var runs = await _db.select(_db.runRecords).get();
    final points = includeRoutes
        ? await _db.select(_db.runRoutePoints).get()
        : const <RunRoutePointRow>[];
    if (!includeRoutes) {
      runs = [
        for (final run in runs)
          run.routeDeletedAt == null
              ? run.copyWith(routeDeletedAt: Value(now))
              : run,
      ];
    }
    final document = BackupDocument(
      formatVersion: BackupDocument.currentFormatVersion,
      exportedAt: now,
      includesRoutes: includeRoutes,
      tables: {
        sessionsTable: json(sessions),
        logsTable: json(logs),
        checksTable: json(checks),
        settingsTable: json(settings),
        runsTable: json(runs),
        healthTable: json(health),
        if (includeRoutes) pointsTable: json(points),
      },
    );
    return utf8.encode(document.encode());
  }

  /// Reads and checks [bytes] without touching the database. Throws
  /// [BackupException] when the file cannot be restored.
  PreparedBackup prepare(List<int> bytes) {
    final String text;
    try {
      text = utf8.decode(bytes);
    } on FormatException {
      throw const BackupException(BackupProblem.notABackup, 'not utf-8');
    }
    final document = BackupDocument.decode(text);
    try {
      List<T> read<T>(
        String table,
        T Function(Map<String, Object?>) fromJson,
      ) => [for (final row in document.rows(table)) fromJson(row)];
      final sessions = read(
        sessionsTable,
        (j) => TrainingSessionRow.fromJson(j, serializer: _serializer),
      );
      final logs = read(
        logsTable,
        (j) => TrainingLogRow.fromJson(j, serializer: _serializer),
      );
      final checks = read(
        checksTable,
        (j) => MorningRoutineCheckRow.fromJson(j, serializer: _serializer),
      );
      final settings = read(
        settingsTable,
        (j) => AppSettingRow.fromJson(j, serializer: _serializer),
      ).where((s) => !s.key.startsWith(deviceSettingPrefix)).toList();
      final runs = read(
        runsTable,
        (j) => RunRecordRow.fromJson(j, serializer: _serializer),
      );
      final points = read(
        pointsTable,
        (j) => RunRoutePointRow.fromJson(j, serializer: _serializer),
      );
      final health = read(
        healthTable,
        (j) => HealthSampleRow.fromJson(j, serializer: _serializer),
      );
      _checkNames(sessions, logs);
      _checkReferences(sessions, logs, checks, settings, runs, points);
      return PreparedBackup._(
        preview: BackupPreview(
          exportedAt: document.exportedAt,
          sessions: sessions.length,
          logs: logs.length,
          runs: runs.length,
          includesRoutes: document.includesRoutes,
        ),
        sessions: sessions,
        logs: logs,
        checks: checks,
        settings: settings,
        runs: runs,
        points: points,
        health: health,
      );
    } on BackupException {
      rethrow;
    } on Object catch (error) {
      throw BackupException(BackupProblem.damaged, '${error.runtimeType}');
    }
  }

  /// The repositories parse these stored names and throw on one they do not
  /// know, for example a session kind of a newer app. Refuse such a file
  /// now instead of after it replaced the data.
  void _checkNames(
    List<TrainingSessionRow> sessions,
    List<TrainingLogRow> logs,
  ) {
    try {
      for (final s in sessions) {
        SessionKind.parse(s.kind);
      }
      for (final l in logs) {
        LogOutcome.parse(l.outcome);
        if (l.pain != null) PainLevel.parse(l.pain!);
      }
    } on Object {
      throw const BackupException(BackupProblem.damaged, 'unknown name');
    }
  }

  void _checkReferences(
    List<TrainingSessionRow> sessions,
    List<TrainingLogRow> logs,
    List<MorningRoutineCheckRow> checks,
    List<AppSettingRow> settings,
    List<RunRecordRow> runs,
    List<RunRoutePointRow> points,
  ) {
    void unique(Iterable<Object> keys, String what) {
      final list = keys.toList();
      if (list.toSet().length != list.length) {
        throw BackupException(BackupProblem.damaged, 'duplicate $what');
      }
    }

    unique(sessions.map((s) => s.id), 'session');
    unique(logs.map((l) => l.sessionId), 'log');
    unique(
      checks.map((c) => '${c.day.toIso8601String()}|${c.exercise}'),
      'check',
    );
    unique(settings.map((s) => s.key), 'setting');
    unique(runs.map((r) => r.id), 'run');
    unique(points.map((p) => '${p.runId}|${p.seq}'), 'point');
    final sessionIds = sessions.map((s) => s.id).toSet();
    final runIds = runs.map((r) => r.id).toSet();
    if (logs.any((l) => !sessionIds.contains(l.sessionId)) ||
        runs.any(
          (r) =>
              r.trainingSessionId != null &&
              !sessionIds.contains(r.trainingSessionId),
        ) ||
        points.any((p) => !runIds.contains(p.runId))) {
      throw const BackupException(BackupProblem.damaged, 'dangling reference');
    }
  }

  /// Replaces the user data on the device with [backup], all or nothing.
  Future<void> restore(PreparedBackup backup) {
    return _db.transaction(() async {
      await _db.delete(_db.runRoutePoints).go();
      await _db.delete(_db.runRecords).go();
      await _db.delete(_db.healthSamples).go();
      await _db.delete(_db.trainingLogs).go();
      await _db.delete(_db.morningRoutineChecks).go();
      await _db.delete(_db.trainingSessions).go();
      await (_db.delete(
        _db.appSettings,
      )..where((s) => s.key.like('$deviceSettingPrefix%').not())).go();
      await _db.batch((batch) {
        batch.insertAll(_db.trainingSessions, backup._sessions);
        batch.insertAll(_db.trainingLogs, backup._logs);
        batch.insertAll(_db.morningRoutineChecks, backup._checks);
        batch.insertAll(_db.appSettings, backup._settings);
        batch.insertAll(_db.runRecords, backup._runs);
        batch.insertAll(_db.runRoutePoints, backup._points);
        batch.insertAll(
          _db.healthSamples,
          backup._health,
          mode: InsertMode.insertOrReplace,
        );
      });
    });
  }
}

@riverpod
BackupService backupService(Ref ref) =>
    BackupService(ref.watch(appDatabaseProvider));
