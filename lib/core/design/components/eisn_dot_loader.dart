import 'package:material_ui/material_ui.dart';

import '../../../l10n/app_localizations.dart';
import '../motion.dart';
import '../tokens.dart';

/// The pulsing dot of the startup animation, as a loading indicator. One
/// calm pulse per [Motion.startupLoaderPeriod]; a still dot when the
/// platform asks for reduced motion.
class EisnDotLoader extends StatefulWidget {
  const EisnDotLoader({this.color, this.size = Sizes.loaderDot, super.key});

  /// The accent when null.
  final Color? color;
  final double size;

  @override
  State<EisnDotLoader> createState() => _EisnDotLoaderState();
}

class _EisnDotLoaderState extends State<EisnDotLoader>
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
    final color = widget.color ?? Theme.of(context).colorScheme.primary;
    return Semantics(
      label: AppLocalizations.of(context).commonLoading,
      liveRegion: true,
      child: ExcludeSemantics(
        child: SizedBox.square(
          dimension: widget.size,
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, _) {
              final t = Motion.move.transform(_controller.value);
              return Transform.scale(
                scale: 1 - Motion.dotPulse * t,
                child: Opacity(
                  opacity: 1 - Motion.dotFade * t,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: color,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
