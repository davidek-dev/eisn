import 'package:material_ui/material_ui.dart';

import '../../design/tokens.dart';
import '../../design/typography.dart';
import 'live_timing_ring.dart';

/// The header of a timed block on a live training screen: a timing ring
/// with the name of the block and the time left in it, and below it what
/// comes next.
///
/// Used by the live run screen (run or walk block) and by the guided
/// training screen (an exercise step), so both look the same. The widget
/// only shows text it is given; it knows nothing about runs or exercises.
class LiveBlockHeader extends StatelessWidget {
  const LiveBlockHeader({
    required this.title,
    required this.remaining,
    required this.progress,
    this.next,
    this.semanticLabel,
    super.key,
  });

  /// Name of the current block, for example `run` or `walk`.
  final String title;

  /// Time left in the block, for example `1:30`.
  final String remaining;

  /// 0 to 1, how much of the block has passed.
  final double progress;

  /// What comes after this block, for example `next: walk 2:00`. Hidden
  /// when null.
  final String? next;

  /// Spoken instead of "[title], [remaining]".
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final next = this.next;
    final color = theme.colorScheme.onSurface;
    return Semantics(
      container: true,
      label: semanticLabel ?? '$title, $remaining',
      child: ExcludeSemantics(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            LiveTimingRing(
              progress: progress,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    style: theme.textTheme.titleMedium,
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      remaining,
                      maxLines: 1,
                      softWrap: false,
                      style: DotMatrix.style(
                        fontSize: TypeScale.displayNumber,
                        weight: DotMatrix.largeWeight,
                        color: color,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (next != null) ...[
              const SizedBox(height: Space.m),
              Text(
                next,
                style: theme.textTheme.bodyMedium,
                textAlign: TextAlign.center,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
