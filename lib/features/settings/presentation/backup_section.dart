import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/design/components/components.dart';
import '../../../core/design/tokens.dart';
import '../../../l10n/app_localizations.dart';
import '../data/backup_service.dart';
import '../domain/backup_document.dart';
import 'backup_view_model.dart';

/// The backup part of the settings screen (EIS-104): export all data to a
/// file the user chooses, and restore it from such a file after a
/// confirmation.
class BackupSection extends ConsumerStatefulWidget {
  const BackupSection({super.key});

  @override
  ConsumerState<BackupSection> createState() => _BackupSectionState();
}

class _BackupSectionState extends ConsumerState<BackupSection> {
  /// On by default: the export is the only backup of the routes.
  bool _includeRoutes = true;

  Future<void> _export() async {
    final l10n = AppLocalizations.of(context);
    final viewModel = ref.read(backupViewModelProvider.notifier);
    final agreed = await showEisnDialog(
      context: context,
      title: l10n.backupExportWarnTitle,
      body: l10n.backupExportWarnBody,
      confirmLabel: l10n.backupExportWarnConfirm,
      cancelLabel: l10n.backupCancel,
    );
    if (agreed != true || !mounted) return;
    final result = await viewModel.export(includeRoutes: _includeRoutes);
    if (!mounted) return;
    switch (result) {
      case ExportResult.saved:
        showEisnToast(context, message: l10n.backupExported);
      case ExportResult.failed:
        showEisnToast(context, message: l10n.backupExportFailed);
      case ExportResult.cancelled:
        break;
    }
  }

  Future<void> _import() async {
    final l10n = AppLocalizations.of(context);
    final viewModel = ref.read(backupViewModelProvider.notifier);
    final PreparedBackup? backup;
    try {
      backup = await viewModel.pick();
    } on BackupException catch (error) {
      if (!mounted) return;
      showEisnToast(
        context,
        message: switch (error.problem) {
          BackupProblem.notABackup => l10n.backupNotABackup,
          BackupProblem.newerVersion => l10n.backupNewerVersion,
          BackupProblem.damaged => l10n.backupDamaged,
          BackupProblem.unreadable => l10n.backupUnreadable,
        },
      );
      return;
    }
    if (backup == null || !mounted) return;
    final preview = backup.preview;
    final date = DateFormat.yMMMd(
      Localizations.localeOf(context).toString(),
    ).format(preview.exportedAt.toLocal());
    final body = l10n.backupImportBody(
      date,
      preview.sessions,
      preview.logs,
      preview.runs,
    );
    final agreed = await showEisnDialog(
      context: context,
      title: l10n.backupImportTitle,
      body: preview.includesRoutes
          ? body
          : '$body\n\n${l10n.backupImportNoRoutes}',
      confirmLabel: l10n.backupImportConfirm,
      cancelLabel: l10n.backupCancel,
      destructive: true,
    );
    if (agreed != true || !mounted) return;
    final restored = await viewModel.restore(backup);
    if (!mounted) return;
    showEisnToast(
      context,
      message: restored ? l10n.backupImported : l10n.backupImportFailed,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final body = Theme.of(context).textTheme.bodyMedium;
    final busy = ref.watch(backupViewModelProvider);

    return Padding(
      padding: const EdgeInsets.only(top: Space.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          EisnSectionHeader(title: l10n.backupTitle),
          Text(l10n.backupHint, style: body),
          const SizedBox(height: Space.s),
          EisnCheckbox(
            value: _includeRoutes,
            onChanged: busy
                ? null
                : (value) => setState(() => _includeRoutes = value),
            label: l10n.backupRoutesOption,
          ),
          Text(l10n.backupRoutesHint, style: body),
          const SizedBox(height: Space.m),
          Wrap(
            spacing: Space.s,
            runSpacing: Space.s,
            children: [
              EisnSecondaryButton(
                label: l10n.backupExport,
                onPressed: busy ? null : _export,
              ),
              EisnSecondaryButton(
                label: l10n.backupImport,
                onPressed: busy ? null : _import,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
