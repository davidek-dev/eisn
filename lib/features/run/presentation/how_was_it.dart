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
import 'where_it_hurts.dart';

/// Two questions after a run: how it felt, and whether anything hurt.
class HowWasIt extends StatefulWidget {
  const HowWasIt({super.key, required this.onSave, required this.onSkip});

  /// Stores the answer. The page stays open until it is done.
  final Future<void> Function(int feel, PainLevel pain, Hurt? hurt) onSave;
  final VoidCallback onSkip;

  @override
  State<HowWasIt> createState() => _HowWasItState();
}

class _HowWasItState extends State<HowWasIt> {
  int _feel = 7;
  PainLevel _pain = PainLevel.green;
  bool _saving = false;

  void _set(int feel) {
    if (feel == _feel) return;
    HapticFeedback.selectionClick();
    setState(() => _feel = feel);
  }

  /// Shows the figure instead of the questions.
  bool _where = false;

  Future<void> _save() async {
    // Something hurts: ask where before storing it.
    if (_pain != PainLevel.green) {
      setState(() => _where = true);
      return;
    }
    setState(() => _saving = true);
    await widget.onSave(_feel, _pain, null);
    if (mounted) setState(() => _saving = false);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final ink = Shades.of(context);
    if (_where) {
      return WhereItHurts(
        initialStrength: _pain == PainLevel.red ? 6 : 3,
        onBack: () => setState(() => _where = false),
        onSave: (hurt) => widget.onSave(_feel, hurt.level, hurt),
      );
    }
    final word = switch (_feel) {
      < 3 => l10n.feelAwful,
      < 5 => l10n.feelHard,
      < 7 => l10n.feelOkay,
      < 9 => l10n.feelGood,
      _ => l10n.feelGreat,
    };
    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, box) => SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(nightGutter, Space.s, nightGutter, Space.l),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: box.maxHeight - Space.s - Space.l,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Align(
                        alignment: Alignment.centerRight,
                        child: EisnIconButton(
                          icon: EisnGlyphs.close,
                          label: l10n.runFeelSkip,
                          color: EisnNight.quiet,
                          onPressed: widget.onSkip,
                        ),
                      ),
                      Semantics(
                        header: true,
                        child: Text(
                          l10n.runHowWasIt,
                          style: EisnType.thin(42),
                        ),
                      ),
                    ],
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: Space.xl),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          crossAxisAlignment: CrossAxisAlignment.baseline,
                          textBaseline: TextBaseline.alphabetic,
                          children: [
                            Text(word, style: EisnType.plain(EisnType.lead)),
                            Text(
                              '$_feel',
                              textScaler: TextScaler.noScaling,
                              style: EisnType.dots(76),
                            ),
                          ],
                        ),
                        const SizedBox(height: 22),
                        DragAcross(
                          label: l10n.runHowWasIt,
                          value: l10n.runFeelValue(_feel, word),
                          position: (_feel - 0.5) / 10,
                          onMoved: (x) =>
                              _set((x * 10).floor().clamp(0, 9) + 1),
                          child: DotPicture(
                            size: const Size(348, 90),
                            dots: [
                              for (var i = 1; i <= 10; i++)
                                Dot(
                                  12 + (i - 1) * 34.6,
                                  45,
                                  i == _feel ? 15 : 3 + (i - 1) * 0.75,
                                  i == _feel
                                      ? ink.accent
                                      : i < _feel
                                      ? ink.accentMid
                                      : EisnNight.faint,
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(l10n.runPain, style: EisnType.plain(EisnType.lead)),
                      const SizedBox(height: Space.m),
                      Row(
                        children: [
                          for (final (i, level) in PainLevel.values.indexed) ...[
                            if (i > 0) const SizedBox(width: 10),
                            Expanded(
                              child: _Pain(
                                label: switch (level) {
                                  PainLevel.green => l10n.painNone,
                                  PainLevel.amber => l10n.painLittle,
                                  PainLevel.red => l10n.painLot,
                                },
                                radius: 4.0 + i * 3,
                                selected: level == _pain,
                                onTap: () => setState(() => _pain = level),
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 26),
                      NightButton(
                        label: _pain == PainLevel.green
                            ? l10n.commonSave
                            : l10n.painWhereNext,
                        onPressed: _saving ? null : _save,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Pain extends StatelessWidget {
  const _Pain({
    required this.label,
    required this.radius,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final double radius;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ink = selected ? EisnColors.darkBackground : EisnNight.text;
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? EisnNight.text : EisnColors.darkSurface,
        borderRadius: BorderRadius.circular(26),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 92),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                SizedBox(
                  height: 28,
                  child: Center(
                    child: CircleAvatar(
                      radius: radius,
                      backgroundColor: selected ? ink : EisnNight.quiet,
                    ),
                  ),
                ),
                const SizedBox(height: Space.xs),
                Text(
                  label,
                  textAlign: TextAlign.center,
                  style: EisnType.plain(EisnType.small, color: ink),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
