import 'dart:convert';

import 'package:drift/drift.dart' hide isNull;
import 'package:drift/native.dart';
import 'package:eisn/core/database/app_database.dart';
import 'package:eisn/core/database/database_provider.dart';
import 'package:eisn/core/design/palette.dart';
import 'package:eisn/core/design/theme.dart';
import 'package:eisn/features/settings/data/backup_file_gateway.dart';
import 'package:eisn/features/settings/data/backup_service.dart';
import 'package:eisn/features/settings/presentation/backup_section.dart';
import 'package:eisn/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

class _FakeGateway implements BackupFileGateway {
  Uint8List? toPick;
  bool tooLarge = false;
  bool broken = false;
  String? savedName;
  Uint8List? saved;

  @override
  Future<bool> save({
    required String fileName,
    required Uint8List bytes,
  }) async {
    savedName = fileName;
    saved = bytes;
    return true;
  }

  @override
  Future<Uint8List?> pick() async {
    if (tooLarge) throw const BackupFileTooLarge();
    if (broken) throw StateError('offline');
    return toPick;
  }
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late AppDatabase db;
  late _FakeGateway gateway;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    gateway = _FakeGateway();
  });

  tearDown(() => db.close());

  Future<void> addSession(int id) => db
      .into(db.trainingSessions)
      .insert(
        TrainingSessionsCompanion.insert(
          id: Value(id),
          scheduledAt: DateTime(2026, 12, 22),
          kind: 'run',
          title: 'easy run',
        ),
      );

  Future<void> pump(WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          backupFileGatewayProvider.overrideWithValue(gateway),
        ],
        child: MaterialApp(
          theme: EisnTheme.light(Palettes.coral),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const Scaffold(
            body: SingleChildScrollView(child: BackupSection()),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('export warns about health data, then saves the file', (
    tester,
  ) async {
    await addSession(1);
    await pump(tester);

    await tester.tap(find.text('export data'));
    await tester.pumpAndSettle();
    expect(find.text('this file holds health data'), findsOneWidget);
    expect(gateway.saved, isNull);

    await tester.tap(find.text('choose where to save'));
    await tester.pumpAndSettle();

    expect(gateway.savedName, startsWith('eisn-backup-'));
    expect(utf8.decode(gateway.saved!), contains('eisn.backup'));
    expect(find.text('Backup saved.'), findsOneWidget);
  });

  testWidgets('cancelling the warning writes nothing', (tester) async {
    await pump(tester);

    await tester.tap(find.text('export data'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('cancel'));
    await tester.pumpAndSettle();

    expect(gateway.saved, isNull);
  });

  testWidgets('routes can be left out of the export', (tester) async {
    await pump(tester);

    await tester.tap(find.text('include GPS routes'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('export data'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('choose where to save'));
    await tester.pumpAndSettle();

    expect(utf8.decode(gateway.saved!), contains('"includesRoutes":false'));
  });

  testWidgets('import asks first, then replaces the data', (tester) async {
    await addSession(1);
    gateway.toPick = Uint8List.fromList(
      await BackupService(
        db,
      ).export(now: DateTime.utc(2026, 12, 21), includeRoutes: true),
    );
    await db.delete(db.trainingSessions).go();
    await addSession(7);
    await pump(tester);

    await tester.tap(find.text('import data'));
    await tester.pumpAndSettle();
    expect(find.text('replace your data?'), findsOneWidget);
    expect((await db.select(db.trainingSessions).get()).single.id, 7);

    await tester.tap(find.text('replace my data'));
    await tester.pumpAndSettle();

    expect((await db.select(db.trainingSessions).get()).single.id, 1);
    expect(find.text('Backup restored.'), findsOneWidget);
  });

  testWidgets('declining the import changes nothing', (tester) async {
    await addSession(1);
    gateway.toPick = Uint8List.fromList(
      await BackupService(
        db,
      ).export(now: DateTime.utc(2026, 12, 21), includeRoutes: true),
    );
    await db.delete(db.trainingSessions).go();
    await addSession(7);
    await pump(tester);

    await tester.tap(find.text('import data'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('cancel'));
    await tester.pumpAndSettle();

    expect((await db.select(db.trainingSessions).get()).single.id, 7);
  });

  testWidgets('a file that is not a backup is refused without a dialog', (
    tester,
  ) async {
    await addSession(7);
    gateway.toPick = Uint8List.fromList(utf8.encode('hello'));
    await pump(tester);

    await tester.tap(find.text('import data'));
    await tester.pumpAndSettle();

    expect(find.text('replace your data?'), findsNothing);
    expect(
      find.text('This is not an eisn. backup. Your data is unchanged.'),
      findsOneWidget,
    );
    expect(await db.select(db.trainingSessions).get(), hasLength(1));
  });

  testWidgets('a backup from a newer version is refused', (tester) async {
    gateway.toPick = Uint8List.fromList(
      utf8.encode(
        jsonEncode({
          'app': 'eisn.backup',
          'formatVersion': 99,
          'exportedAt': '2026-12-21T09:00:00.000Z',
          'includesRoutes': false,
          'tables': <String, Object?>{},
        }),
      ),
    );
    await pump(tester);

    await tester.tap(find.text('import data'));
    await tester.pumpAndSettle();

    expect(find.textContaining('newer version'), findsOneWidget);
  });

  testWidgets('a file that is too large is refused', (tester) async {
    gateway.tooLarge = true;
    await pump(tester);

    await tester.tap(find.text('import data'));
    await tester.pumpAndSettle();

    expect(find.textContaining('could not be read'), findsOneWidget);
  });

  testWidgets('a file that fails to load shows a message', (tester) async {
    gateway.broken = true;
    await pump(tester);

    await tester.tap(find.text('import data'));
    await tester.pumpAndSettle();

    expect(find.textContaining('could not be read'), findsOneWidget);
  });
}
