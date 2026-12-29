import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'glyphs.dart';
import 'icons.dart';
import 'ink.dart';
import 'tokens.dart';

/// Shared pieces of the dark redesign: page heads, buttons and tiles.

/// Space left and right of every page.
const double nightGutter = Space.l;

/// The head of a page: a thin lowercase title and small actions at the end.
class NightHead extends StatelessWidget {
  const NightHead({super.key, required this.title, this.actions = const []});

  final String title;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: const BoxConstraints(minHeight: Sizes.tapTarget),
    child: Row(
      children: [
        Expanded(
          child: Semantics(
            header: true,
            child: Text(title, style: EisnType.thin(EisnType.head)),
          ),
        ),
        ...actions,
      ],
    ),
  );
}

/// The one big button of a page.
class NightButton extends StatelessWidget {
  const NightButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.color = EisnNight.text,
    this.ink = EisnColors.darkBackground,
    this.icon,
    this.height = 64,
    this.outlined = false,
  });

  final String label;

  /// Null disables the button.
  final VoidCallback? onPressed;
  final Color color;
  final Color ink;
  final EisnIconData? icon;
  final double height;

  /// Draws only the outline in [ink], for the second choice.
  final bool outlined;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    enabled: onPressed != null,
    child: Material(
      color: outlined ? Colors.transparent : color,
      shape: StadiumBorder(
        side: outlined ? BorderSide(color: ink, width: 2) : BorderSide.none,
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onPressed == null
            ? null
            : () {
                HapticFeedback.lightImpact();
                onPressed!();
              },
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minHeight: height,
            minWidth: double.infinity,
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: Space.m),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (icon case final icon?) ...[
                  EisnIcon(icon, color: ink),
                  const SizedBox(width: Space.s),
                ],
                Flexible(
                  child: Text(
                    label,
                    textAlign: TextAlign.center,
                    style: EisnType.plain(
                      EisnType.lead,
                      color: ink,
                      weight: FontWeight.w400,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

/// A quiet card. Tapping it opens the page behind the number.
class NightTile extends StatelessWidget {
  const NightTile({
    super.key,
    required this.child,
    this.onTap,
    this.color = EisnColors.darkSurface,
    this.minHeight = 0,
    this.label,
  });

  final Widget child;
  final VoidCallback? onTap;
  final Color color;
  final double minHeight;

  /// Replaces the texts inside for screen readers.
  final String? label;

  @override
  Widget build(BuildContext context) {
    final tile = Material(
      color: color,
      borderRadius: BorderRadius.circular(28),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minHeight: minHeight,
            minWidth: double.infinity,
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
            child: child,
          ),
        ),
      ),
    );
    return label == null
        ? tile
        : Semantics(
            label: label,
            button: onTap != null,
            onTap: onTap,
            excludeSemantics: true,
            child: tile,
          );
  }
}

/// A result in dots with its unit in plain type.
class NightValue extends StatelessWidget {
  const NightValue(
    this.value,
    this.unit, {
    super.key,
    this.size = EisnType.tile,
    this.unitSize = EisnType.small,
    this.color = EisnNight.text,
    this.unitColor,
    this.alignment = Alignment.centerLeft,
  });

  final String value;
  final String unit;
  final double size;
  final double unitSize;
  final Color color;
  final Color? unitColor;
  final Alignment alignment;

  @override
  Widget build(BuildContext context) => FittedBox(
    fit: BoxFit.scaleDown,
    alignment: alignment,
    child: Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        Text(value, style: EisnType.dots(size, color: color)),
        const SizedBox(width: Space.xs + 1),
        Text(
          unit,
          style: EisnType.plain(unitSize, color: unitColor ?? color),
        ),
      ],
    ),
  );
}

/// A thin value above its label, three of them in a row.
class NightStat extends StatelessWidget {
  const NightStat(
    this.value,
    this.label, {
    super.key,
    this.color = EisnNight.text,
  });

  final String value;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            value,
            style: EisnType.thin(EisnType.value, color: color),
          ),
        ),
        const SizedBox(height: Space.xxs),
        Text(
          label,
          style: EisnType.plain(EisnType.small, color: EisnNight.quiet),
        ),
      ],
    ),
  );
}

/// Five dots that grow: how rested the owner feels.
class RestedDots extends StatelessWidget {
  const RestedDots({
    super.key,
    required this.value,
    required this.onChanged,
    required this.labelOf,
  });

  /// 1 to 5, or null when not answered yet.
  final int? value;
  final ValueChanged<int> onChanged;
  final String Function(int value) labelOf;

  static const _radii = [5.0, 7.5, 10.0, 12.5, 15.5];

  @override
  Widget build(BuildContext context) {
    final ink = Shades.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 1; i <= 5; i++)
          Semantics(
            button: true,
            selected: i == value,
            label: labelOf(i),
            excludeSemantics: true,
            onTap: () => onChanged(i),
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () {
                HapticFeedback.selectionClick();
                onChanged(i);
              },
              child: SizedBox.square(
                dimension: Sizes.tapTarget,
                child: Center(
                  child: CircleAvatar(
                    radius: _radii[i - 1],
                    backgroundColor: i == value
                        ? EisnNight.text
                        : i < (value ?? 0)
                        ? ink.rest
                        : EisnNight.faint,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// A quiet line that leads to another page.
class NightLink extends StatelessWidget {
  const NightLink({super.key, required this.text, required this.onTap});

  final String text;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    child: InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: Sizes.tapTarget),
        child: Row(
          children: [
            Expanded(
              child: Text(text, style: EisnType.plain(EisnType.body)),
            ),
            EisnIcon(
              EisnGlyphs.chevronRight,
              color: Theme.of(context).colorScheme.primary,
            ),
          ],
        ),
      ),
    ),
  );
}
