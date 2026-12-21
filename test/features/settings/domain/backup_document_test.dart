import 'dart:convert';

import 'package:eisn/features/settings/domain/backup_document.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  BackupProblem? problemOf(String source) {
    try {
      BackupDocument.decode(source);
    } on BackupException catch (error) {
      return error.problem;
    }
    return null;
  }

  String file({Object? version = 1, Object? tables = const {}}) => jsonEncode({
    'app': BackupDocument.appMarker,
    'formatVersion': version,
    'exportedAt': '2026-12-21T10:00:00.000Z',
    'includesRoutes': false,
    'tables': tables,
  });

  test('encodes and decodes the envelope and the rows', () {
    final document = BackupDocument(
      formatVersion: BackupDocument.currentFormatVersion,
      exportedAt: DateTime.utc(2026, 12, 21, 10),
      includesRoutes: true,
      tables: {
        'a': [
          {'x': 1},
        ],
      },
    );

    final decoded = BackupDocument.decode(document.encode());

    expect(decoded.formatVersion, 1);
    expect(decoded.exportedAt, DateTime.utc(2026, 12, 21, 10));
    expect(decoded.includesRoutes, isTrue);
    expect(decoded.rows('a'), [
      {'x': 1},
    ]);
    expect(decoded.rows('missing'), isEmpty);
  });

  test('text that is not JSON is not a backup', () {
    expect(problemOf('hello'), BackupProblem.notABackup);
  });

  test('JSON without the eisn. marker is not a backup', () {
    expect(problemOf('{"formatVersion":1}'), BackupProblem.notABackup);
    expect(problemOf('[1,2]'), BackupProblem.notABackup);
  });

  test('a newer format version is refused as such', () {
    expect(problemOf(file(version: 2)), BackupProblem.newerVersion);
  });

  test('a bad version, envelope or row is damaged', () {
    expect(problemOf(file(version: 'one')), BackupProblem.damaged);
    expect(problemOf(file(version: 0)), BackupProblem.damaged);
    expect(problemOf(file(tables: 5)), BackupProblem.damaged);
    expect(problemOf(file(tables: {'a': 5})), BackupProblem.damaged);
    expect(
      problemOf(
        file(
          tables: {
            'a': [5],
          },
        ),
      ),
      BackupProblem.damaged,
    );
  });

  test('unknown fields in the envelope are ignored', () {
    final json = jsonDecode(file()) as Map<String, Object?>;
    json['future'] = true;

    expect(problemOf(jsonEncode(json)), isNull);
  });
}
