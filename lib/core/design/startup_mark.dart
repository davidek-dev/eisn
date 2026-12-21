import 'dart:math' as math;

import 'dart:ui' show PointMode;

import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import 'motion.dart';
import 'splash_icon.dart';
import 'startup_dots.dart';

/// Where everything sits at the end of the startup animation, measured
/// from the wordmark text. Offsets are logical pixels from the screen
/// centre, with the x-height of the lowercase letters centred on it (the
/// same height as the bowl of the splash e).
@immutable
final class StartupLayout {
  const StartupLayout._({
    required this.text,
    required this.style,
    required this.textTopLeft,
    required this.dotEnd,
    required this.dotEndRadius,
    required this.eEnd,
    required this.eEndScale,
  });

  /// Lays out "eisn" in [style] (the wordmark style, without the dot,
  /// which the animation draws itself).
  factory StartupLayout.of(TextStyle style) {
    final fontSize = style.fontSize!;
    final text = TextPainter(
      text: TextSpan(text: 'eisn', style: style),
      textDirection: TextDirection.ltr,
      textScaler: TextScaler.noScaling,
    )..layout();
    final dotRadius = fontSize * dotRadiusRatio;
    final gap = fontSize * dotGapRatio;
    final block = text.width + gap + 2 * dotRadius;
    final halfXHeight = fontSize * xHeightRatio / 2;
    final baseline = text.computeDistanceToActualBaseline(
      TextBaseline.alphabetic,
    );
    final topLeft = Offset(-block / 2, halfXHeight - baseline);

    final eBox = text
        .getBoxesForSelection(
          const TextSelection(baseOffset: 0, extentOffset: 1),
        )
        .first;
    final eCentre = Offset(topLeft.dx + (eBox.left + eBox.right) / 2, 0);
    final splashE = SplashIcon.toScreen(SplashIcon.bowlCentre);
    final splashHeight = SplashIcon.bowlOval.height + SplashIcon.screenStroke;

    return StartupLayout._(
      text: text,
      style: style,
      textTopLeft: topLeft,
      dotEnd: Offset(
        topLeft.dx + text.width + gap + dotRadius,
        halfXHeight - dotRadius,
      ),
      dotEndRadius: dotRadius,
      eEnd: eCentre - splashE,
      eEndScale: fontSize * xHeightRatio / splashHeight,
    );
  }

  /// The wordmark's dot, as a share of the font size. Small next to the
  /// letters: about 1.7 stem widths across.
  static const double dotRadiusRatio = 0.045;

  /// Space between the n and the dot, as a share of the font size.
  static const double dotGapRatio = 0.12;

  /// Height of a lowercase letter without ascender, as a share of the
  /// font size. Approximate; it centres the word on the e.
  static const double xHeightRatio = 0.5;

  final TextPainter text;

  /// The style [text] was laid out in.
  final TextStyle style;
  final Offset textTopLeft;

  /// Paints the wordmark at [alpha] (0 to 1) without a layer. Only the
  /// colour changes, so the painter keeps its layout and only repaints.
  void paintText(Canvas canvas, double alpha) {
    if (alpha < 1) {
      final color = style.color!;
      text.text = TextSpan(
        text: 'eisn',
        style: style.copyWith(color: color.withValues(alpha: alpha * color.a)),
      );
    } else {
      text.text = TextSpan(text: 'eisn', style: style);
    }
    text.paint(canvas, textTopLeft);
  }

  /// Frees the native paragraph of [text].
  void dispose() => text.dispose();

  /// Centre and radius of the dot after the n.
  final Offset dotEnd;
  final double dotEndRadius;

  /// How far the dot-matrix e moves, from the splash e to the first
  /// letter, and how much it shrinks on the way.
  final Offset eEnd;
  final double eEndScale;
}

/// Draws the startup animation from continuous time: the solid e. of the
/// system splash resolves into dots, the coral dot opens into a flat
/// dot-matrix halo, eisn. grows out of it and the dot shrinks to its small
/// size. While data loads, the dot becomes a small dot-matrix disc that
/// pulses calmly (draft 13).
///
/// At `intro.value == 0` it draws exactly the vector of
/// `android/app/src/main/res/drawable/splash_icon.xml` at 288 dp, centred,
/// so the first Flutter frame matches the Android 12+ splash. Nothing else
/// is visible then: the dots fade in only as the solid fades out, because
/// round dots would stick out past the butt ends of the strokes.
///
/// Cheap by design: all points are precomputed in [StartupDots]; a frame
/// is about 25 `drawRawPoints` calls. The wordmark fade changes the text
/// colour instead of allocating a layer.
class StartupMarkPainter extends CustomPainter {
  StartupMarkPainter({
    required this.intro,
    required this.loader,
    required this.loaderMix,
    required this.layout,
    required this.dots,
    required this.foreground,
    required this.accent,
  }) : super(repaint: Listenable.merge([intro, loader, loaderMix])) {
    _stroke.style = PaintingStyle.stroke;
    _points
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
  }

  /// Progress of the intro, 0 to 1 over [Motion.startup].
  final Animation<double> intro;

  /// Phase of the loader pulse, 0 to 1 over [Motion.startupLoaderPeriod].
  final Animation<double> loader;

  /// 0 for the solid dot, 1 for the loader disc.
  final Animation<double> loaderMix;

  final StartupLayout layout;
  final StartupDots dots;
  final Color foreground;
  final Color accent;

  /// Share of a grid step a loader dot fills at full size.
  static const double loaderDotFill = 0.36;

  /// Strongest alpha of the halo dots; the bands fade it out with distance.
  static const double haloAlpha = 1;

  final Paint _fill = Paint();
  final Paint _stroke = Paint();
  final Paint _points = Paint();
  late final Path _bowl = SplashIcon.viewportBowlPath();

  @override
  void paint(Canvas canvas, Size size) {
    final t = intro.value;
    canvas.save();
    canvas.translate(size.width / 2, size.height / 2);

    _paintHalo(
      canvas,
      StartupPhases.haloGrow.transform(t),
      StartupPhases.haloFade.transform(t),
    );
    _paintE(canvas, t);
    _paintWordmark(canvas, StartupPhases.wordmark.transform(t));
    _paintDot(canvas, StartupPhases.dotMove.transform(t));

    canvas.restore();
  }

  void _paintHalo(Canvas canvas, double grow, double fade) {
    if (grow <= 0 || fade >= 1) return;
    canvas.save();
    canvas.translate(
      SplashIcon.screenDotCentre.dx,
      SplashIcon.screenDotCentre.dy,
    );
    final bands = dots.haloBands;
    for (var b = 0; b < bands.length; b++) {
      final rho = (b + 0.5) / bands.length;
      // The front passes outwards, the middle opens up into a ring.
      final reveal = ((grow - rho * 0.8) / 0.2).clamp(0.0, 1.0);
      final open = ((rho - 0.45 * grow) / 0.12).clamp(0.0, 1.0);
      final alpha = haloAlpha * reveal * open * (1 - fade) * (1 - 0.35 * rho);
      if (alpha < 0.01) continue;
      final radius = (2.0 - 1.0 * rho) * (0.6 + 0.4 * reveal);
      _points
        ..color = accent.withValues(alpha: alpha)
        ..strokeWidth = radius * 2;
      canvas.drawRawPoints(PointMode.points, bands[b], _points);
    }
    canvas.restore();
  }

  void _paintE(Canvas canvas, double t) {
    final solid = 1 - StartupPhases.solidFade.transform(t);
    final dotsAlpha = (1 - solid) * (1 - StartupPhases.eFade.transform(t));
    if (solid <= 0 && dotsAlpha <= 0) return;

    final move = StartupPhases.eMove.transform(t);
    final pivot = SplashIcon.toScreen(SplashIcon.bowlCentre);
    canvas.save();
    if (move > 0) {
      canvas.translate(pivot.dx + layout.eEnd.dx * move, layout.eEnd.dy * move);
      final s = 1 + (layout.eEndScale - 1) * move;
      canvas.scale(s);
      canvas.translate(-pivot.dx, -pivot.dy);
    }
    if (solid > 0) {
      final color = foreground.withValues(alpha: solid);
      // Drawn in viewport units under the splash scale, as Android does.
      canvas.save();
      canvas.scale(SplashIcon.scale);
      canvas.translate(-SplashIcon.centre.dx, -SplashIcon.centre.dy);
      _stroke
        ..color = color
        ..strokeWidth = SplashIcon.stroke
        ..strokeCap = StrokeCap.butt;
      canvas.drawPath(_bowl, _stroke);
      canvas.drawRect(SplashIcon.bar, _fill..color = color);
      canvas.restore();
    }
    if (dotsAlpha > 0) {
      _points
        ..color = foreground.withValues(alpha: dotsAlpha)
        ..strokeWidth = dots.eDotRadius * 2;
      canvas.drawRawPoints(PointMode.points, dots.eDots, _points);
    }
    canvas.restore();
  }

  void _paintWordmark(Canvas canvas, double alpha) {
    if (alpha <= 0) return;
    canvas.save();
    final scale =
        StartupPhases.wordmarkFromScale +
        (1 - StartupPhases.wordmarkFromScale) * alpha;
    canvas.scale(scale);
    layout.paintText(canvas, alpha);
    canvas.restore();
  }

  void _paintDot(Canvas canvas, double move) {
    final centre = Offset.lerp(
      SplashIcon.screenDotCentre,
      layout.dotEnd,
      move,
    )!;
    final radius =
        SplashIcon.screenDotRadius +
        (layout.dotEndRadius - SplashIcon.screenDotRadius) * move;
    final mix = loaderMix.value;

    if (mix < 1) {
      canvas.drawCircle(
        centre,
        radius,
        _fill..color = accent.withValues(alpha: 1 - mix),
      );
    }
    if (mix > 0) {
      const half = (StartupDots.loaderColumns - 1) / 2;
      final pitch = radius * StartupPhases.loaderDiscRatio / half;
      _fill.color = accent.withValues(alpha: mix);
      for (var i = 0; i < dots.loaderDots.length; i++) {
        // A slow swell from the centre outwards: calm, not a radar sweep.
        final swell =
            0.5 +
            0.5 *
                math.sin(
                  2 * math.pi * (loader.value - dots.loaderDistances[i] * 0.3),
                );
        canvas.drawCircle(
          centre + dots.loaderDots[i] * pitch,
          pitch * loaderDotFill * (0.55 + 0.45 * swell),
          _fill,
        );
      }
    }
  }

  @override
  bool shouldRepaint(StartupMarkPainter old) =>
      old.layout != layout ||
      old.dots != dots ||
      old.foreground != foreground ||
      old.accent != accent;
}

/// The startup animation as a widget: fills its parent, draws at the
/// centre and runs at the display refresh rate.
///
/// [loading] keeps a calm pulse going after the intro for as long as it is
/// true. [onFinished] fires once the intro is over, or at once when the
/// platform asks for reduced motion; then the widget stays on the static
/// e. of the splash. Tapping skips to the end of the intro.
class StartupMark extends StatefulWidget {
  const StartupMark({
    super.key,
    required this.loading,
    this.onFinished,
    this.onSkipped,
  });

  final bool loading;
  final VoidCallback? onFinished;

  /// Fires when a tap skips the running intro, just before [onFinished].
  final VoidCallback? onSkipped;

  @override
  State<StartupMark> createState() => _StartupMarkState();
}

class _StartupMarkState extends State<StartupMark>
    with TickerProviderStateMixin {
  late final AnimationController _intro = AnimationController(
    vsync: this,
    duration: Motion.startup,
  )..addStatusListener(_onIntroStatus);
  late final AnimationController _loader = AnimationController(
    vsync: this,
    duration: Motion.startupLoaderPeriod,
  );
  late final AnimationController _loaderMix = AnimationController(
    vsync: this,
    duration: Motion.base,
  )..addStatusListener(_onMixStatus);

  /// Built once: the dot positions do not depend on the theme.
  late final StartupDots _dots = StartupDots.build(
    haloRadius: StartupPhases.haloRadius,
  );

  StartupLayout? _layout;
  TextStyle? _layoutStyle;
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final style = Theme.of(context).textTheme.displayMedium!;
    if (style != _layoutStyle) {
      _layoutStyle = style;
      _layout?.dispose();
      _layout = StartupLayout.of(style);
    }
    final reduced = MediaQuery.disableAnimationsOf(context);
    if (!_started) {
      _started = true;
      if (reduced) {
        // Stay on the static e. of the splash.
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) widget.onFinished?.call();
        });
      } else {
        _intro.forward();
      }
    }
  }

  @override
  void didUpdateWidget(StartupMark old) {
    super.didUpdateWidget(old);
    _syncLoader();
  }

  void _onIntroStatus(AnimationStatus status) {
    if (status != AnimationStatus.completed) return;
    widget.onFinished?.call();
    _syncLoader();
  }

  void _syncLoader() {
    final run = _intro.isCompleted && widget.loading;
    if (run) {
      if (!_loader.isAnimating) _loader.repeat();
      _loaderMix.forward();
    } else if (_loaderMix.isForwardOrCompleted) {
      // Settle back to the solid dot instead of freezing mid-pulse.
      _loaderMix.reverse();
    }
  }

  void _onMixStatus(AnimationStatus status) {
    if (status == AnimationStatus.dismissed) _loader.stop();
  }

  @override
  void dispose() {
    _intro.dispose();
    _loader.dispose();
    _loaderMix.dispose();
    _layout?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      label: AppLocalizations.of(context).appTitle,
      image: true,
      child: ExcludeSemantics(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {
            if (!_intro.isAnimating) return;
            widget.onSkipped?.call();
            _intro.value = 1;
          },
          child: RepaintBoundary(
            child: CustomPaint(
              size: Size.infinite,
              painter: StartupMarkPainter(
                intro: _intro,
                loader: _loader,
                loaderMix: _loaderMix,
                layout: _layout!,
                dots: _dots,
                foreground: theme.textTheme.displayMedium!.color!,
                accent: theme.colorScheme.primary,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
