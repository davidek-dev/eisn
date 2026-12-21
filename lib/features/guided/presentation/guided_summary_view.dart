import 'package:material_ui/material_ui.dart';

import '../../../core/design/components/components.dart';
import '../../../core/design/glyphs.dart';
import '../../../core/design/tokens.dart';
import '../../../core/design/typography.dart';
import '../../../l10n/app_localizations.dart';
import '../../plan/domain/training_log.dart';
import '../../plan/presentation/training_log_sheet.dart';
import '../domain/guided_session.dart';

/// The end of a guided session: what was done, then the same log form as
/// after any other session (pain light, feel, note), so the log code
/// exists once. Saving stores the session and closes the screen.
class GuidedSummaryView extends StatefulWidget {
  const GuidedSummaryView({
    required this.title,
    required this.session,
    required this.now,
    required this.onSave,
    required this.onClose,
    super.key,
  });

  final String title;
  final GuidedSession session;
  final DateTime now;

  /// Stores the log; resolves to false when that failed.
  final Future<bool> Function(TrainingLog log) onSave;
  final VoidCallback onClose;

  @override
  State<GuidedSummaryView> createState() => _GuidedSummaryViewState();
}

class _GuidedSummaryViewState extends State<GuidedSummaryView> {
  bool _saving = false;

  Future<void> _save(TrainingLog log) async {
    if (_saving) return;
    setState(() => _saving = true);
    final failed = AppLocalizations.of(context).planLogSaveFailed;
    final saved = await widget.onSave(log);
    if (!mounted) return;
    if (saved) {
      widget.onClose();
    } else {
      setState(() => _saving = false);
      showEisnToast(context, message: failed);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final numbers = NumberTheme.of(context);
    final session = widget.session;
    final minutes = (session.activeTime(widget.now).inSeconds / 60)
        .round()
        .clamp(1, TrainingLog.durationMinutesMax);
    final doneSets = session.completed
        .where((i) => session.steps[i].isWork)
        .length;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(Space.l),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: EisnIconButton(
              icon: EisnGlyphs.close,
              label: l10n.guidedSummaryClose,
              onPressed: widget.onClose,
            ),
          ),
          Semantics(
            header: true,
            child: Text(l10n.guidedSummaryTitle, style: text.headlineMedium),
          ),
          Text(widget.title, style: text.bodyMedium),
          const SizedBox(height: Space.l),
          EisnCard(
            child: Row(
              children: [
                Expanded(
                  child: _Figure(
                    label: l10n.guidedSummaryDuration(minutes),
                    style: numbers.large,
                  ),
                ),
                Expanded(
                  child: _Figure(
                    label: l10n.guidedSummarySets(
                      doneSets,
                      session.workStepCount,
                    ),
                    style: numbers.large,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: Space.l),
          TrainingLogForm(
            initial: TrainingLog(
              outcome: doneSets > 0 ? LogOutcome.done : LogOutcome.skipped,
              durationMinutes: doneSets > 0 ? minutes : null,
            ),
            onSave: _save,
          ),
        ],
      ),
    );
  }
}

class _Figure extends StatelessWidget {
  const _Figure({required this.label, required this.style});

  final String label;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Text(label, style: style, textAlign: TextAlign.center),
    );
  }
}
