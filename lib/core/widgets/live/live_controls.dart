import 'package:material_ui/material_ui.dart';

import '../../design/components/eisn_button.dart';
import '../../design/icons.dart';
import '../../design/tokens.dart';

/// The control buttons of a live training screen: one main action (start,
/// pause, resume) and an optional second one (finish).
///
/// Both are large, at least [Sizes.tapTarget] high and share the row, so
/// they are easy to hit with a thumb. The main action is the filled
/// button, the second is outlined. The labels carry the meaning, the
/// icons only help.
class LiveControls extends StatelessWidget {
  const LiveControls({
    required this.primaryLabel,
    required this.onPrimary,
    this.primaryIcon,
    this.secondaryLabel,
    this.onSecondary,
    this.secondaryIcon,
    super.key,
  });

  final String primaryLabel;
  final VoidCallback? onPrimary;
  final EisnIconData? primaryIcon;

  /// Hidden when null.
  final String? secondaryLabel;
  final VoidCallback? onSecondary;
  final EisnIconData? secondaryIcon;

  @override
  Widget build(BuildContext context) {
    final secondary = secondaryLabel;
    return Row(
      children: [
        if (secondary != null) ...[
          Expanded(
            child: EisnButton(
              label: secondary,
              icon: secondaryIcon,
              onPressed: onSecondary,
              variant: EisnButtonVariant.outlined,
              size: EisnButtonSize.large,
            ),
          ),
          const SizedBox(width: Space.m),
        ],
        Expanded(
          flex: secondary == null ? 1 : 2,
          child: EisnButton(
            label: primaryLabel,
            icon: primaryIcon,
            onPressed: onPrimary,
            size: EisnButtonSize.large,
          ),
        ),
      ],
    );
  }
}
