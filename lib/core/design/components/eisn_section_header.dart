import 'package:material_ui/material_ui.dart';

import '../tokens.dart';
import 'eisn_button.dart';

/// The title of a group of content, with an optional text action on the
/// far side, for example "see all". The title is a header for screen
/// readers.
class EisnSectionHeader extends StatelessWidget {
  const EisnSectionHeader({
    required this.title,
    this.actionLabel,
    this.onAction,
    super.key,
  });

  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final actionLabel = this.actionLabel;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: Space.s),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              header: true,
              child: Text(title, style: theme.textTheme.titleLarge),
            ),
          ),
          if (actionLabel != null)
            EisnButton(
              label: actionLabel,
              variant: EisnButtonVariant.text,
              size: EisnButtonSize.small,
              onPressed: onAction,
            ),
        ],
      ),
    );
  }
}
