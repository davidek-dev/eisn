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
    final canDecrease = change != null && value > min;
    final canIncrease = change != null && value < max;
    final name = label;
    int clamp(int v) => v.clamp(min, max);

    return Semantics(
      container: true,
      label: label,
      value: '$value',
      increasedValue: '${clamp(value + step)}',
      decreasedValue: '${clamp(value - step)}',
      onIncrease: canIncrease ? () => change(clamp(value + step)) : null,
      onDecrease: canDecrease ? () => change(clamp(value - step)) : null,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          EisnIconButton(
            icon: EisnGlyphs.minus,
            label: name == null
                ? l10n.commonDecrease
                : l10n.commonDecreaseNamed(name),
            onPressed: canDecrease ? () => change(clamp(value - step)) : null,
          ),
          ConstrainedBox(
            constraints: const BoxConstraints(minWidth: Space.xxl),
            // Read out again whenever the number changes.
            child: Semantics(
              container: true,
              liveRegion: true,
              label: '$value',
              excludeSemantics: true,
              child: Text(
                '$value',
                textAlign: TextAlign.center,
                style: numbers.small,
              ),
            ),
          ),
          EisnIconButton(
            icon: EisnGlyphs.plus,
            label: name == null
                ? l10n.commonIncrease
                : l10n.commonIncreaseNamed(name),
            onPressed: canIncrease ? () => change(clamp(value + step)) : null,
          ),
        ],
      ),
    );
  }
}
