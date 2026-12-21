import 'package:material_ui/material_ui.dart';

import '../../design/components/eisn_card.dart';
import '../../design/tokens.dart';
import 'live_number.dart';

/// One figure of a [LiveSummaryCard].
class LiveStat {
  const LiveStat({
    required this.label,
    required this.value,
    this.unit,
    this.semanticLabel,
  });

  final String label;
  final String value;
  final String? unit;
  final String? semanticLabel;
}

/// The summary after a live training: a title, the figures as big numbers
/// in two columns and an optional [footer] with actions.
///
/// Used by the live run screen and the guided training screen.
class LiveSummaryCard extends StatelessWidget {
  const LiveSummaryCard({
    required this.title,
    required this.stats,
    this.subtitle,
    this.footer,
    super.key,
  });

  final String title;
  final String? subtitle;
  final List<LiveStat> stats;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final subtitle = this.subtitle;
    final footer = this.footer;
    return EisnCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            header: true,
            child: Text(title, style: text.headlineMedium),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: Space.xs),
            Text(subtitle, style: text.bodyMedium),
          ],
          const SizedBox(height: Space.l),
          for (var i = 0; i < stats.length; i += 2) ...[
            if (i > 0) const SizedBox(height: Space.l),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: _stat(stats[i])),
                const SizedBox(width: Space.m),
                Expanded(
                  child: i + 1 < stats.length
                      ? _stat(stats[i + 1])
                      : const SizedBox.shrink(),
                ),
              ],
            ),
          ],
          if (footer != null) ...[const SizedBox(height: Space.l), footer],
        ],
      ),
    );
  }

  Widget _stat(LiveStat s) => LiveNumber(
    value: s.value,
    label: s.label,
    unit: s.unit,
    semanticLabel: s.semanticLabel,
  );
}
