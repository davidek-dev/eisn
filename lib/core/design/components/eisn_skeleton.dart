import 'package:material_ui/material_ui.dart';

import '../motion.dart';
import '../tokens.dart';

/// A placeholder block for content that is still loading. It breathes
/// slowly between two neutral tones, and stands still under reduced
/// motion. Decorative: label the loading area where it is used.
class EisnSkeleton extends StatefulWidget {
  const EisnSkeleton({
    this.width,
    this.height = Space.l,
    this.radius = Radii.s,
    super.key,
  });

  final double? width;
  final double height;
  final double radius;

  @override
  State<EisnSkeleton> createState() => _EisnSkeletonState();
}

class _EisnSkeletonState extends State<EisnSkeleton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: Motion.startupLoaderPeriod,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat(reverse: true);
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
    return ExcludeSemantics(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) => DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(widget.radius),
            color: Color.lerp(
              scheme.outlineVariant,
              scheme.surface,
              Motion.move.transform(_controller.value) * Motion.skeletonDepth,
            ),
          ),
          child: SizedBox(width: widget.width, height: widget.height),
        ),
      ),
    );
  }
}
