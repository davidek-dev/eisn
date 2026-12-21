import 'dart:convert';

/// Why a backup file could not be read.
enum BackupProblem {
  /// Not JSON, or not a file eisn. wrote.
  notABackup,

  /// Written by a newer version of eisn. than this one.
  newerVersion,

  /// The file could not be read from storage, or is too large to be a
  /// backup.
  unreadable,

  /// A backup, but its content is incomplete or inconsistent.
  damaged,
}

/// Thrown when a backup file cannot be read or restored. Nothing has been
/// changed on the device when this is thrown.
class BackupException implements Exception {
  const BackupException(this.problem, [this.detail]);

  final BackupProblem problem;

  /// Short technical hint for logs and tests. Never shown to the user and
  /// never contains the data of the file.
  final String? detail;

  @override
  String toString() => 'BackupException($problem, $detail)';
}

/// The envelope of an eisn. backup file (EIS-104): a format version of its
/// own, independent from the database schema version, and the rows of each
/// table as plain JSON.
///
/// Health data: a file in this format holds training logs and, optionally,
/// GPS routes. It leaves the app only when the user saves it (ADR 0001).
///
/// Adding a field to a table keeps `formatVersion`: readers ignore unknown
/// fields. Changing the meaning of an existing field, or removing one,
/// raises [currentFormatVersion] and needs a reader for the old version.
class BackupDocument {
  const BackupDocument({
    required this.formatVersion,
    required this.exportedAt,
    required this.includesRoutes,
    required this.tables,
  });

  /// Marker that tells an eisn. backup from any other JSON file.
  static const String appMarker = 'eisn.backup';

  /// The version this build writes and reads.
  static const int currentFormatVersion = 1;

  final int formatVersion;
  final DateTime exportedAt;

  /// Whether the GPS fixes of runs are part of the file.
  final bool includesRoutes;

  /// Table name to its rows. Rows are JSON objects.
  final Map<String, List<Map<String, Object?>>> tables;

  /// Rows of [name], empty when the table is missing.
  List<Map<String, Object?>> rows(String name) => tables[name] ?? const [];

  /// The file content: pretty enough to inspect, compact enough to stay
  /// small.
  String encode() => jsonEncode({
    'app': appMarker,
    'formatVersion': formatVersion,
    'exportedAt': exportedAt.toUtc().toIso8601String(),
    'includesRoutes': includesRoutes,
    'tables': tables,
  });

  /// Parses and checks the envelope of [source]. Throws [BackupException]
  /// when it is not a backup this build can read. Rows are not checked
  /// here, the restore does that before it changes anything.
  static BackupDocument decode(String source) {
    final Object? json;
    try {
      json = jsonDecode(source);
    } on FormatException {
      throw const BackupException(BackupProblem.notABackup, 'not json');
    }
    if (json is! Map<String, Object?> || json['app'] != appMarker) {
      throw const BackupException(BackupProblem.notABackup, 'no marker');
    }
    final version = json['formatVersion'];
    if (version is! int || version < 1) {
      throw const BackupException(BackupProblem.damaged, 'format version');
    }
    if (version > currentFormatVersion) {
      throw BackupException(BackupProblem.newerVersion, 'v$version');
    }
    final exportedAt = DateTime.tryParse('${json['exportedAt']}');
    final includesRoutes = json['includesRoutes'];
    final tables = json['tables'];
    if (exportedAt == null || includesRoutes is! bool || tables is! Map) {
      throw const BackupException(BackupProblem.damaged, 'envelope');
    }
    final parsed = <String, List<Map<String, Object?>>>{};
    for (final entry in tables.entries) {
      final rows = entry.value;
      if (entry.key is! String || rows is! List) {
        throw const BackupException(BackupProblem.damaged, 'table');
      }
      parsed[entry.key as String] = [
        for (final row in rows)
          if (row is Map<String, Object?>)
            row
          else
            throw const BackupException(BackupProblem.damaged, 'row'),
      ];
    }
    return BackupDocument(
      formatVersion: version,
      exportedAt: exportedAt,
      includesRoutes: includesRoutes,
      tables: parsed,
    );
  }
}
