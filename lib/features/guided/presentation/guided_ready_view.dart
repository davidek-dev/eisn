import 'package:material_ui/material_ui.dart';

import '../../../core/design/components/components.dart';
import '../../../core/design/glyphs.dart';
import '../../../core/design/tokens.dart';
import '../../../l10n/app_localizations.dart';
import '../domain/guided_session.dart';

/// The view before the session starts: what it is and one button.
class GuidedReadyView extends StatelessWidget {
  const GuidedReadyView({
    required this.title,
    required this.session,
    required this.onBegin,
    required this.onClose,
    super.key,
  });

  final String title;
  final GuidedSession session;
  final VoidCallback onBegin;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.all(Space.l),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: EisnIconButton(
              icon: EisnGlyphs.close,
              label: l10n.guidedSummaryClose,
              onPressed: onClose,
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const SizedBox(height: Space.xl),
                  Semantics(
                    header: true,
                    child: Text(
                      title,
                      style: text.headlineMedium,
                      textAlign: TextAlign.center,
                    ),
                  ),
                  const SizedBox(height: Space.l),
                  Text(
                    l10n.guidedReadySets(session.workStepCount),
                    style: text.titleMedium,
                  ),
                  const SizedBox(height: Space.l),
                  Text(
                    l10n.guidedReadyHint,
                    style: text.bodyMedium,
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),
          EisnButton(
            label: l10n.guidedBegin,
            size: EisnButtonSize.large,
            onPressed: onBegin,
          ),
        ],
      ),
    );
  }
}
