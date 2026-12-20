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
    this.semanticFormatter,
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

  /// Spoken name of the slider, for example "pace".
  final String? semanticLabel;

  /// Spoken form of a value, for example `(v) => '${v.round()}'` so a 1
  /// to 10 slider reads "7" and not "67 %".
  final String Function(double value)? semanticFormatter;

  @override
  Widget build(BuildContext context) {
    return SliderTheme(
      data: _theme(context),
      child: MergeSemantics(
        child: Semantics(
          label: semanticLabel,
          child: Slider(
            value: value,
            min: min,
            max: max,
            divisions: divisions,
            label: label,
            semanticFormatterCallback: semanticFormatter,
            onChanged: onChanged,
          ),
        ),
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
    this.semanticLabel,
    this.semanticFormatter,
    super.key,
  });

  final RangeValues values;

  /// Null disables the slider.
  final ValueChanged<RangeValues>? onChanged;
  final double min;
  final double max;
  final int? divisions;
  final RangeLabels? labels;

  /// Spoken name of the range, for example "pace range".
  final String? semanticLabel;

  /// Spoken form of a value, see [EisnSlider.semanticFormatter].
  final String Function(double value)? semanticFormatter;

  @override
  Widget build(BuildContext context) {
    return SliderTheme(
      data: _theme(context),
      child: Semantics(
        container: true,
        explicitChildNodes: true,
        label: semanticLabel,
        child: RangeSlider(
          values: values,
          min: min,
          max: max,
          divisions: divisions,
          labels: labels,
          semanticFormatterCallback: semanticFormatter,
          onChanged: onChanged,
        ),
      ),
    );
  }
}
