import 'package:material_ui/material_ui.dart';

import '../tokens.dart';

SliderThemeData _theme(BuildContext context) {
  final scheme = Theme.of(context).colorScheme;
  return SliderTheme.of(context).copyWith(
    trackHeight: Sizes.progressTrack,
    activeTrackColor: scheme.primary,
    inactiveTrackColor: scheme.outlineVariant,
    disabledActiveTrackColor: scheme.onSurfaceVariant,
    disabledInactiveTrackColor: scheme.outlineVariant,
    thumbColor: scheme.primary,
    disabledThumbColor: scheme.onSurfaceVariant,
    overlayColor: scheme.primary.withValues(alpha: Sizes.overlayOpacity),
    activeTickMarkColor: scheme.onPrimary,
    inactiveTickMarkColor: scheme.onSurfaceVariant,
    valueIndicatorColor: scheme.onSurface,
    valueIndicatorTextStyle: Theme.of(
      context,
    ).textTheme.labelSmall!.copyWith(color: scheme.surface),
    showValueIndicator: ShowValueIndicator.onDrag,
  );
}

/// A single-value slider. Give [divisions] for steps and [label] to show
/// the value while dragging. Screen readers can increase and decrease it.
class EisnSlider extends StatelessWidget {
  const EisnSlider({
    required this.value,
    required this.onChanged,
    this.min = 0,
    this.max = 1,
    this.divisions,
    this.label,
    this.semanticLabel,
    super.key,
  });

  final double value;

  /// Null disables the slider.
  final ValueChanged<double>? onChanged;
  final double min;
  final double max;
  final int? divisions;

  /// Shown above the thumb while dragging.
  final String? label;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    return SliderTheme(
      data: _theme(context),
      child: Slider(
        value: value,
        min: min,
        max: max,
        divisions: divisions,
        label: label,
        semanticFormatterCallback: null,
        onChanged: onChanged,
      ),
    );
  }
}

/// A slider with two thumbs for a range.
class EisnRangeSlider extends StatelessWidget {
  const EisnRangeSlider({
    required this.values,
    required this.onChanged,
    this.min = 0,
    this.max = 1,
    this.divisions,
    this.labels,
    super.key,
  });

  final RangeValues values;

  /// Null disables the slider.
  final ValueChanged<RangeValues>? onChanged;
  final double min;
  final double max;
  final int? divisions;
  final RangeLabels? labels;

  @override
  Widget build(BuildContext context) {
    return SliderTheme(
      data: _theme(context),
      child: RangeSlider(
        values: values,
        min: min,
        max: max,
        divisions: divisions,
        labels: labels,
        onChanged: onChanged,
      ),
    );
  }
}
