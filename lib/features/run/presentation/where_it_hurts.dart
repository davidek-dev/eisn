import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/design/components/components.dart';
import '../../../core/design/dots.dart';
import '../../../core/design/glyphs.dart';
import '../../../core/design/ink.dart';
import '../../../core/design/night.dart';
import '../../../core/design/tokens.dart';
import '../../../l10n/app_localizations.dart';
import '../../plan/domain/training_log.dart';

/// Body parts that can hurt after a run, with their place on the figure.
enum HurtPart {
  hip(178, 214, 194),
  thigh(178, 214, 244),
  knee(176, 216, 288),
  shin(175, 217, 334),
  foot(168, 224, 386);

  const HurtPart(this.rightX, this.leftX, this.y);

  /// The figure looks at the owner, so its right side is on the left.
  final double rightX;
  final double leftX;
  final double y;
}

/// What the owner said about the pain.
final class Hurt {
  const Hurt({
    required this.part,
    required this.left,
    required this.strength,
    required this.sharp,
  });

  final HurtPart part;
  final bool left;

  /// 0 to 10.
  final int strength;

  /// One sharp point on the bone.
  final bool sharp;

  /// The pain traffic light, see `docs/sources/pain-traffic-light.md`:
  /// up to 2 go on, 3 and 4 stop, from 5 or on one point of the bone pause
  /// and see a doctor.
  PainLevel get level => strength >= 5 || sharp
      ? PainLevel.red
      : strength >= 3
      ? PainLevel.amber
      : PainLevel.green;
}

/// A figure made of dots: tap where it hurts, drag how much.
class WhereItHurts extends StatefulWidget {
  const WhereItHurts({
    super.key,
    required this.initialStrength,
    required this.onSave,
    required this.onBack,
  });

  final int initialStrength;
  final Future<void> Function(Hurt hurt) onSave;
  final VoidCallback onBack;

  @override
  State<WhereItHurts> createState() => _WhereItHurtsState();
}

class _WhereItHurtsState extends State<WhereItHurts> {
  HurtPart _part = HurtPart.knee;
  bool _left = false;
  late int _strength = widget.initialStrength;
  bool _sharp = false;
  bool _saving = false;

  Hurt get _hurt =>
      Hurt(part: _part, left: _left, strength: _strength, sharp: _sharp);

  /// Limbs and body as thick lines: from, to and half the thickness.
  static const List<(double, double, double, double, double)> _limbs = [
    (196, 28, 196, 38, 17),
    (196, 54, 196, 72, 8),
    (196, 104, 196, 176, 27),
    (174, 92, 218, 92, 15),
    (164, 94, 144, 152, 9.5),
    (144, 152, 130, 210, 7.5),
    (228, 94, 248, 152, 9.5),
    (248, 152, 262, 210, 7.5),
    (182, 192, 210, 192, 20),
    (180, 200, 176, 284, 18),
    (212, 200, 216, 284, 18),
    (176, 290, 174, 372, 12),
    (216, 290, 218, 372, 12),
    (174, 378, 164, 392, 10),
    (218, 378, 228, 392, 10),
  ];

  static List<(double, double, double)>? _body;

  /// The dots of the figure with their depth below the skin.
  static List<(double, double, double)> get _figure => _body ??= [
    for (var y = 8.0; y < 412; y += 7.2)
      for (var x = 116.0; x < 280; x += 7.2)
        if (_depth(x, y) case final d when d <= 0) (x, y, -d),
  ];

  static double _depth(double x, double y) {
    var nearest = 99.0;
    for (final (a, b, c, e, r) in _limbs) {
      final length = math.pow(c - a, 2) + math.pow(e - b, 2);
      final t = length == 0
          ? 0.0
          : (((x - a) * (c - a) + (y - b) * (e - b)) / length).clamp(0.0, 1.0);
      final dx = x - a - t * (c - a);
      final dy = y - b - t * (e - b);
      nearest = math.min(nearest, math.sqrt(dx * dx + dy * dy) - r);
    }
    return nearest;
  }

  void _tap(Offset p, double scale) {
    final at = p / scale;
    var best = double.infinity;
    var part = _part;
    var left = _left;
    for (final candidate in HurtPart.values) {
      for (final side in [false, true]) {
        final x = side ? candidate.leftX : candidate.rightX;
        final d = (Offset(x, candidate.y) - at).distance;
        if (d < best) {
          best = d;
          part = candidate;
          left = side;
        }
      }
    }
    if (best > 60) return;
    HapticFeedback.selectionClick();
    setState(() {
      _part = part;
      _left = left;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final ink = Shades.of(context);
    final level = _hurt.level;
    final tone = switch (level) {
      PainLevel.red => ink.accent,
      PainLevel.amber => EisnMetals.goldLight,
      PainLevel.green => ink.calm,
    };
    final rule = switch (level) {
      PainLevel.red => l10n.painRulePause,
      PainLevel.amber => l10n.painRuleStop,
      PainLevel.green => _strength == 0 ? l10n.painRuleGood : l10n.painRuleGo,
    };
    final here = Offset(_left ? _part.leftX : _part.rightX, _part.y);
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(nightGutter, Space.s, nightGutter, Space.l),
          children: [
            NightHead(
              title: l10n.painWhere,
              actions: [
                EisnIconButton(
                  icon: EisnGlyphs.close,
                  label: l10n.commonBack,
                  color: EisnNight.quiet,
                  onPressed: widget.onBack,
                ),
              ],
            ),
            const SizedBox(height: Space.s),
            LayoutBuilder(
              builder: (context, box) {
                final scale = box.maxWidth / 348;
                return Stack(
                  children: [
                    GestureDetector(
                      onTapDown: (d) => _tap(d.localPosition, scale),
                      child: SizedBox(
                        width: box.maxWidth,
                        height: 420 * scale,
                        child: DotPicture(
                          size: const Size(348, 420),
                          dots: [
                            for (final (x, y, depth) in _figure)
                              if ((Offset(x, y) - here).distance case final q)
                                Dot(
                                  x,
                                  y,
                                  q < 24
                                      ? 4 - q * 0.06
                                      : math.min(2.3, 1.2 + depth * 0.09),
                                  q < 24 ? tone : EisnNight.missed,
                                ),
                          ],
                        ),
                      ),
                    ),
                    IgnorePointer(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l10n.hurtPart(_part.name),
                            style: EisnType.thin(EisnType.title),
                          ),
                          Text(
                            _left ? l10n.sideLeft : l10n.sideRight,
                            style: EisnType.plain(
                              EisnType.body,
                              color: EisnNight.quiet,
                            ),
                          ),
                        ],
                      ),
                    ),
                    // The same choice as buttons, for screen readers.
                    for (final part in HurtPart.values)
                      for (final left in [false, true])
                        Positioned(
                          left:
                              ((left ? part.leftX - 14 : part.rightX - 34)) *
                              scale,
                          top: (part.y - 24) * scale,
                          width: 48,
                          height: 48,
                          child: Semantics(
                            button: true,
                            selected: part == _part && left == _left,
                            label:
                                '${left ? l10n.sideLeft : l10n.sideRight}, '
                                '${l10n.hurtPart(part.name)}',
                            onTap: () => setState(() {
                              _part = part;
                              _left = left;
                            }),
                          ),
                        ),
                  ],
                );
              },
            ),
            const SizedBox(height: Space.m),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: Text(
                    rule,
                    style: EisnType.plain(EisnType.lead, color: tone),
                  ),
                ),
                Text(
                  '$_strength',
                  textScaler: TextScaler.noScaling,
                  style: EisnType.dots(EisnType.hero),
                ),
              ],
            ),
            DragAcross(
              label: l10n.painHowMuch,
              value: '$_strength, $rule',
              steps: 11,
              position: (_strength + 0.5) / 11,
              onMoved: (x) {
                final v = (x * 11).floor().clamp(0, 10);
                if (v == _strength) return;
                HapticFeedback.selectionClick();
                setState(() => _strength = v);
              },
              child: DotPicture(
                size: const Size(348, 56),
                dots: [
                  for (var i = 0; i <= 10; i++)
                    Dot(
                      14 + i * 32,
                      28,
                      i == _strength ? 13 : 3 + i * 0.6,
                      i == _strength
                          ? tone
                          : i < _strength
                          ? EisnNight.outline
                          : EisnNight.dust,
                    ),
                ],
              ),
            ),
            EisnSwitch(
              label: l10n.painSharp,
              value: _sharp,
              onChanged: (v) => setState(() => _sharp = v),
            ),
            const SizedBox(height: Space.m),
            NightButton(
              label: l10n.commonSave,
              onPressed: _saving
                  ? null
                  : () async {
                      setState(() => _saving = true);
                      await widget.onSave(_hurt);
                      if (mounted) setState(() => _saving = false);
                    },
            ),
          ],
        ),
      ),
    );
  }
}
