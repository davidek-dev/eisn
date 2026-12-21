import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'backup_file_gateway.g.dart';

/// Where a backup file goes to and comes from: the system's file dialogs.
/// Tests replace it with a fake.
abstract class BackupFileGateway {
  /// Asks the user where to save [bytes]. False when the user cancelled.
  Future<bool> save({required String fileName, required Uint8List bytes});

  /// Asks the user for a backup file. Null when the user cancelled. Throws
  /// [BackupFileTooLarge] for a file beyond [maxBytes].
  Future<Uint8List?> pick();

  /// Larger files are not backups of this app and are not read into memory.
  static const int maxBytes = 200 * 1024 * 1024;
}

/// The picked file is larger than [BackupFileGateway.maxBytes].
class BackupFileTooLarge implements Exception {
  const BackupFileTooLarge();
}

/// [BackupFileGateway] on the Android storage dialogs (save and open), no
/// storage permission needed.
class FilePickerBackupFileGateway implements BackupFileGateway {
  const FilePickerBackupFileGateway();

  @override
  Future<bool> save({
    required String fileName,
    required Uint8List bytes,
  }) async {
    final target = await FilePicker.saveFile(
      fileName: fileName,
      bytes: bytes,
      mimeType: 'application/json',
    );
    return target != null;
  }

  @override
  Future<Uint8List?> pick() async {
    final file = await FilePicker.pickFile();
    if (file == null) return null;
    final length = await file.length();
    if (length != null && length > BackupFileGateway.maxBytes) {
      throw const BackupFileTooLarge();
    }
    return file.readAsBytes();
  }
}

@riverpod
BackupFileGateway backupFileGateway(Ref ref) =>
    const FilePickerBackupFileGateway();
