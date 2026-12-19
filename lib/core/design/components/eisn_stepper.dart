import 'package:material_ui/material_ui.dart';

import '../../../l10n/app_localizations.dart';
import '../glyphs.dart';
import '../tokens.dart';
import '../typography.dart';
import 'eisn_icon_button.dart';

/// A number with minus and plus buttons, for counts such as sets or
/// minutes. The number is dot-matrix. Buttons disable at [min] and [max].
class EisnStepper extends StatelessWidget {
  const EisnStepper({
    required this.value,
    required this.onChanged,
    this.min = 0,
    this.max = 99,
    this.step = 1,
    this.label,
    super.key,
  });

  final int value;

  /// Called with the new value. Null disables the stepper.
  final ValueChanged<int>? onChanged;
  final int min;
  final int max;
  final int step;

  /// Spoken name of the number, for example "sets".
  final String? label;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final numbers = NumberTheme.of(context);
    final change = onChanged;
    return Semantics(
      container: true,
      label: label,
      value: '$value',
      excludeSemantics: false,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          EisnIconButton(
            icon: EisnGlyphs.minus,
            label: l10n.commonDecrease,
            onPressed: change == null || value <= min
                ? null
                : () => change((value - step).clamp(min, max)),
          ),
          ConstrainedBox(
            constraints: const BoxConstraints(minWidth: Space.xxl),
            child: ExcludeSemantics(
              child: Text(
                '$value',
                textAlign: TextAlign.center,
                style: numbers.small,
              ),
            ),
          ),
          EisnIconButton(
            icon: EisnGlyphs.plus,
            label: l10n.commonIncrease,
            onPressed: change == null || value >= max
                ? null
                : () => change((value + step).clamp(min, max)),
          ),
        ],
      ),
    );
  }
}
