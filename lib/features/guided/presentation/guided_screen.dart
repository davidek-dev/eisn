import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/design/components/components.dart';
import '../../../core/design/glyphs.dart';
import '../../../core/design/tokens.dart';
import '../../../l10n/app_localizations.dart';
import '../domain/guided_session.dart';
import '../domain/guided_target.dart';
import 'guided_labels.dart';
import 'guided_ready_view.dart';
import 'guided_step_view.dart';
import 'guided_summary_view.dart';
import 'guided_view_model.dart';

/// The guided training screen (EIS-21): one big step at a time, timed by
/// the app. It shows the start view, the running step and the summary that
/// feeds the training log, depending on the state of the session.
class GuidedScreen extends ConsumerWidget {
  const GuidedScreen({required this.target, required this.onClose, super.key});

  final GuidedTarget target;

  /// Leaves the screen.
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final provider = guidedViewModelProvider(target);
    final guided = ref.watch(provider);
    final model = ref.read(provider.notifier);

    return Scaffold(
      body: SafeArea(
        child: switch (guided) {
          AsyncValue(:final value?) => switch (value.session.state) {
            GuidedSessionState.ready => GuidedReadyView(
              title: l10n.guidedTargetTitle(target, followUp: value.followUp),
              session: value.session,
              onBegin: model.start,
              onClose: onClose,
            ),
            GuidedSessionState.running ||
            GuidedSessionState.paused => GuidedStepView(
              state: value,
              model: model,
              onEnd: model.finishEarly,
            ),
            GuidedSessionState.finished => GuidedSummaryView(
              title: l10n.guidedTargetTitle(target, followUp: value.followUp),
              session: value.session,
              now: value.now,
              onSave: model.saveLog,
              onClose: onClose,
            ),
          },
          AsyncError(:final error) => _Message(
            text: error is NothingToGuide
                ? l10n.guidedNothing
                : l10n.guidedLoadError,
            onClose: onClose,
          ),
          _ => const Center(child: EisnDotLoader()),
        },
      ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({required this.text, required this.onClose});

  final String text;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.all(Space.l),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          EisnIconButton(
            icon: EisnGlyphs.close,
            label: l10n.guidedSummaryClose,
            onPressed: onClose,
          ),
          const SizedBox(height: Space.l),
          Text(text, style: Theme.of(context).textTheme.bodyMedium),
        ],
      ),
    );
  }
}
