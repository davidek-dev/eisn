import 'dart:typed_data';

import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/time/clock.dart';
import '../../calendar/presentation/calendar_sync_provider.dart';
import '../../cues/presentation/cue_settings_view_model.dart';
import '../../plan/data/plan_setup_store.dart';
import '../../plan/data/training_log_repository.dart';
import '../../plan/presentation/plan_setup_view_model.dart';
import '../../plan/presentation/today_view_model.dart';
import '../../plan/presentation/week_view_model.dart';
import '../data/backup_file_gateway.dart';
import '../data/backup_service.dart';
import '../domain/backup_document.dart';
import 'theme_view_model.dart';

part 'backup_view_model.g.dart';

/// How an export ended.
enum ExportResult { saved, cancelled, failed }

/// Export and import of the app data (EIS-104). The state is true while a
/// command runs, so the buttons can be disabled.
@riverpod
class BackupViewModel extends _$BackupViewModel {
  @override
  bool build() => false;

  /// Writes all data to a file the user chooses.
  Future<ExportResult> export({required bool includeRoutes}) async {
    if (state) return ExportResult.cancelled;
    state = true;
    try {
      ref.invalidate(nowProvider);
      final now = ref.read(nowProvider);
      final bytes = await ref
          .read(backupServiceProvider)
          .export(now: now, includeRoutes: includeRoutes);
      final stamp = _stamp(now);
      final saved = await ref
          .read(backupFileGatewayProvider)
          .save(
            fileName: 'eisn-backup-$stamp.json',
            bytes: Uint8List.fromList(bytes),
          );
      return saved ? ExportResult.saved : ExportResult.cancelled;
    } on Object {
      return ExportResult.failed;
    } finally {
      state = false;
    }
  }

  /// Asks for a file and checks it. Null when the user cancelled. Throws
  /// [BackupException] for a file that cannot be restored; nothing has
  /// changed then.
  Future<PreparedBackup?> pick() async {
    if (state) return null;
    state = true;
    try {
      final bytes = await ref.read(backupFileGatewayProvider).pick();
      if (bytes == null) return null;
      return ref.read(backupServiceProvider).prepare(bytes);
    } on BackupException {
      rethrow;
    } on Object {
      // Too large, or the file could not be read (offline cloud file, I/O).
      throw const BackupException(BackupProblem.unreadable);
    } finally {
      state = false;
    }
  }

  /// Replaces the data with [backup], then lets every screen read it
  /// again. Returns false when the restore failed; the transaction has
  /// then left the old data as it was.
  Future<bool> restore(PreparedBackup backup) async {
    if (state) return false;
    state = true;
    try {
      await ref.read(backupServiceProvider).restore(backup);
      _reload();
      return true;
    } on Object {
      return false;
    } finally {
      state = false;
    }
  }

  /// Screens cache what they read. Drop everything that came from the
  /// restored tables.
  void _reload() {
    ref
      ..invalidate(nowProvider)
      ..invalidate(themeViewModelProvider)
      ..invalidate(cueSettingsViewModelProvider)
      ..invalidate(planSetupStoreProvider)
      ..invalidate(planSetupViewModelProvider)
      ..invalidate(todayViewModelProvider)
      ..invalidate(weekViewModelProvider)
      ..invalidate(skippedRunDatesProvider)
      ..invalidate(calendarSyncProvider);
  }

  static String _stamp(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';
}
