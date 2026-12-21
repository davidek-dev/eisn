import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../design/motion.dart';
import '../../design/tokens.dart';

/// A ring that fills while a timed block runs, with [child] in the middle,
/// for example the time left.
///
/// [progress] is 0 to 1 and is expected to be updated about once per
/// second ([Motion.tick]). The ring sweeps linearly over one tick, so it
/// moves smoothly instead of in steps, and it jumps back to empty when the
/// next block starts instead of unwinding. With reduced motion it only
/// jumps from value to value.
class LiveTimingRing extends StatefulWidget {
  const LiveTimingRing({
    required this.progress,
    this.child,
    this.size = Sizes.liveRing,
    this.semanticLabel,
    super.key,
  });

  final double progress;
  final Widget? child;
  final double size;

  /// Spoken description, for example "run block, 45 seconds left".
  final String? semanticLabel;

  @override
  State<LiveTimingRing> createState() => _LiveTimingRingState();
}

class _LiveTimingRingState extends State<LiveTimingRing>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: Motion.tick,
  );
  late double _from = _clamp(widget.progress);
  late double _to = _from;

  static double _clamp(double v) => v.clamp(0.0, 1.0);

  double get _shown => _from + (_to - _from) * _controller.value;

  @override
  void didUpdateWidget(LiveTimingRing old) {
    super.didUpdateWidget(old);
    final next = _clamp(widget.progress);
    if (next == _to) return;
    final shown = _shown;
    _from = next < shown ? next : shown;
    _to = next;
    if (next < shown || MediaQuery.disableAnimationsOf(context)) {
      // A new block starts, or motion is off: no sweep.
      _from = next;
      _controller.value = 1;
    } else {
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      container: true,
      label: widget.semanticLabel,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) => CustomPaint(
          size: Size.square(widget.size),
          painter: _TimingRingPainter(
            progress: _shown,
            track: scheme.outlineVariant,
            color: scheme.primary,
          ),
          child: child,
        ),
        child: SizedBox.square(
          dimension: widget.size,
          child: Padding(
            padding: const EdgeInsets.all(Sizes.liveRingStroke + Space.s),
            child: Center(child: widget.child),
          ),
        ),
      ),
    );
  }
}

class _TimingRingPainter extends CustomPainter {
  const _TimingRingPainter({
    required this.progress,
    required this.track,
    required this.color,
  });

  final double progress;
  final Color track;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(Sizes.liveRingStroke / 2);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = Sizes.liveRingStroke
      ..strokeCap = StrokeCap.round
      ..color = track;
    canvas.drawArc(rect, 0, math.pi * 2, false, paint);
    if (progress <= 0) return;
    paint.color = color;
    canvas.drawArc(rect, -math.pi / 2, math.pi * 2 * progress, false, paint);
  }

  @override
  bool shouldRepaint(_TimingRingPainter old) =>
      old.progress != progress || old.track != track || old.color != color;
}

/// One block of a [LiveBlockStrip].
class LiveBlock {
  const LiveBlock({required this.weight, this.state = LiveBlockState.upcoming});

  /// Relative length, for example the duration in seconds.
  final double weight;
  final LiveBlockState state;
}

enum LiveBlockState { done, current, upcoming }

/// A thin strip with one segment per block, as long as the block lasts: the
/// whole session at a glance. Done blocks are filled, the current one is
/// highlighted, the rest are outlined.
class LiveBlockStrip extends StatelessWidget {
  const LiveBlockStrip({required this.blocks, this.semanticLabel, super.key});

  final List<LiveBlock> blocks;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      container: true,
      label: semanticLabel,
      child: ExcludeSemantics(
        child: Row(
          children: [
            for (var i = 0; i < blocks.length; i++) ...[
              if (i > 0) const SizedBox(width: Space.xxs),
              Expanded(
                flex: math.max(1, blocks[i].weight.round()),
                child: AnimatedContainer(
                  duration: Motion.of(context, Motion.base),
                  curve: Motion.enter,
                  height: Sizes.liveStrip,
                  decoration: BoxDecoration(
                    color: switch (blocks[i].state) {
                      LiveBlockState.done => scheme.secondary,
                      LiveBlockState.current => scheme.primary,
                      LiveBlockState.upcoming => scheme.outlineVariant,
                    },
                    borderRadius: BorderRadius.circular(Radii.pill),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
