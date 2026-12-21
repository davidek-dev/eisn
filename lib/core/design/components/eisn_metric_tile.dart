import 'package:material_ui/material_ui.dart';

import '../../../l10n/app_localizations.dart';
import '../glyphs.dart';
import '../icons.dart';
import '../tokens.dart';
import '../typography.dart';
import 'eisn_card.dart';
import 'eisn_dotted_progress.dart';

/// Number size of a metric tile.
enum EisnMetricSize {
  /// Small dot-matrix number, for dense grids.
  compact,

  /// Large dot-matrix number.
  regular,

  /// The thin hero number.
  large,
}

/// Direction of a change.
enum EisnTrend { up, down, flat }

/// A big number with its unit and a label, for example `4:15`, `/km`,
/// `pace`.
///
/// Optional extras: a [delta] with a [trend] arrow (the arrow and the text
/// carry the meaning, never a colour) and a dotted [progress] bar below.
/// Reads as one phrase for screen readers: "pace, 4:15 /km, up 0:05".
class EisnMetricTile extends StatelessWidget {
  const EisnMetricTile({
    required this.value,
    required this.label,
    this.unit,
    this.size = EisnMetricSize.regular,
    this.trend,
    this.delta,
    this.progress,
    super.key,
  });

  final String value;
  final String label;
  final String? unit;
  final EisnMetricSize size;
  final EisnTrend? trend;

  /// Text of the change, for example `0:05`. Needs [trend].
  final String? delta;

  /// 0 to 1: shows a dotted progress bar under the number.
  final double? progress;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    final numbers = NumberTheme.of(context);
    final unit = this.unit;
    final trend = this.trend;
    final delta = this.delta;
    final progress = this.progress;

    final valueStyle = switch (size) {
      EisnMetricSize.compact => numbers.small,
      EisnMetricSize.regular => numbers.large,
      EisnMetricSize.large => numbers.display,
    };
    final trendWord = switch (trend) {
      EisnTrend.up => l10n.commonTrendUp,
      EisnTrend.down => l10n.commonTrendDown,
      EisnTrend.flat => l10n.commonTrendFlat,
      null => null,
    };
    final spoken = [
      label,
      unit == null ? value : '$value $unit',
      ?(trendWord == null ? null : '$trendWord ${delta ?? ''}'.trim()),
    ].join(', ');

    return EisnCard(
      padding: EdgeInsets.all(
        size == EisnMetricSize.compact ? Space.m : Space.l,
      ),
      child: Semantics(
        container: true,
        label: spoken,
        excludeSemantics: true,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.end,
              spacing: Space.s,
              children: [
                Text(value, style: valueStyle),
                if (unit != null) Text(unit, style: numbers.small),
              ],
            ),
            const SizedBox(height: Space.xs),
            Text(label, style: theme.textTheme.labelSmall),
            if (trend != null) ...[
              const SizedBox(height: Space.xs),
              _Delta(trend: trend, delta: delta),
            ],
            if (progress != null) ...[
              const SizedBox(height: Space.s),
              EisnDottedProgress(value: progress),
            ],
          ],
        ),
      ),
    );
  }
}

class _Delta extends StatelessWidget {
  const _Delta({required this.trend, required this.delta});

  final EisnTrend trend;
  final String? delta;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = theme.colorScheme.onSurfaceVariant;
    final icon = switch (trend) {
      EisnTrend.up => EisnGlyphs.arrowUp,
      EisnTrend.down => EisnGlyphs.arrowDown,
      EisnTrend.flat => EisnGlyphs.minus,
    };
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        EisnIcon(icon, color: color, size: Sizes.glyph),
        if (delta != null) ...[
          const SizedBox(width: Space.xs),
          Flexible(child: Text(delta!, style: theme.textTheme.labelSmall)),
        ],
      ],
    );
  }
}
