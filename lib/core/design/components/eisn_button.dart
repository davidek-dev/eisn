import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/app_localizations.dart';
import '../icons.dart';
import '../tokens.dart';
import 'eisn_dot_loader.dart';

/// How a button looks. Use [filled] once per screen for the main action.
enum EisnButtonVariant {
  /// Accent fill, label in the background colour of the mode.
  filled,

  /// Dim neutral fill.
  tonal,

  /// Outline only.
  outlined,

  /// No fill and no outline, for quiet actions.
  text,

  /// Accent outline and label, for actions that remove something.
  destructive,
}

/// Padding and type size. Every size keeps the 48 dp tap target.
enum EisnButtonSize { small, regular, large }

/// A button in every [EisnButtonVariant] and [EisnButtonSize], with an
/// optional leading [icon] and a [loading] state that swaps the label for
/// the pulsing dot, keeps the width and ignores taps.
class EisnButton extends StatelessWidget {
  const EisnButton({
    required this.label,
    required this.onPressed,
    this.variant = EisnButtonVariant.filled,
    this.size = EisnButtonSize.regular,
    this.icon,
    this.loading = false,
    super.key,
  });

  final String label;

  /// Null disables the button.
  final VoidCallback? onPressed;
  final EisnButtonVariant variant;
  final EisnButtonSize size;
  final EisnIconData? icon;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final enabled = onPressed != null && !loading;
    final off = onPressed == null;

    final (Color fill, Color foreground, BorderSide side) = switch (variant) {
      EisnButtonVariant.filled => (
        off ? scheme.outlineVariant : scheme.primary,
        off ? scheme.onSurfaceVariant : scheme.onPrimary,
        BorderSide.none,
      ),
      EisnButtonVariant.tonal => (
        scheme.outlineVariant,
        off ? scheme.onSurfaceVariant : scheme.onSurface,
        BorderSide.none,
      ),
      EisnButtonVariant.outlined => (
        Colors.transparent,
        off ? scheme.onSurfaceVariant : scheme.onSurface,
        BorderSide(color: scheme.outlineVariant, width: Sizes.controlStroke),
      ),
      EisnButtonVariant.text => (
        Colors.transparent,
        off ? scheme.onSurfaceVariant : scheme.onSurface,
        BorderSide.none,
      ),
      EisnButtonVariant.destructive => (
        Colors.transparent,
        off ? scheme.onSurfaceVariant : scheme.primary,
        BorderSide(
          color: off ? scheme.outlineVariant : scheme.primary,
          width: Sizes.controlStroke,
        ),
      ),
    };

    final (
      double fontSize,
      double horizontal,
      double minHeight,
    ) = switch (size) {
      EisnButtonSize.small => (TypeScale.caption, Space.m, Sizes.tapTarget),
      EisnButtonSize.regular => (TypeScale.step(0), Space.l, Sizes.tapTarget),
      EisnButtonSize.large => (TypeScale.step(0.5), Space.xl, Space.xxl),
    };

    final shape = StadiumBorder(side: side);
    final style = theme.textTheme.bodyLarge!.copyWith(
      color: foreground,
      fontSize: fontSize,
    );
    final l10n = AppLocalizations.of(context);

    return Semantics(
      button: true,
      enabled: enabled,
      excludeSemantics: true,
      label: loading ? '$label, ${l10n.commonLoading}' : label,
      onTap: enabled ? onPressed : null,
      child: Material(
        color: fill,
        shape: shape,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: enabled
              ? () {
                  HapticFeedback.lightImpact();
                  onPressed!();
                }
              : null,
          customBorder: shape,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: minHeight,
              minWidth: Sizes.tapTarget,
            ),
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: horizontal,
                vertical: Space.s,
              ),
              child: Center(
                widthFactor: 1,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Opacity(
                      opacity: loading ? 0 : 1,
                      child: _Content(
                        label: label,
                        style: style,
                        icon: icon,
                        color: foreground,
                      ),
                    ),
                    if (loading) EisnDotLoader(color: foreground),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Content extends StatelessWidget {
  const _Content({
    required this.label,
    required this.style,
    required this.icon,
    required this.color,
  });

  final String label;
  final TextStyle style;
  final EisnIconData? icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final text = Text(label, textAlign: TextAlign.center, style: style);
    final icon = this.icon;
    if (icon == null) return text;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        EisnIcon(icon, color: color, size: Sizes.glyph + Space.xs),
        const SizedBox(width: Space.s),
        Flexible(child: text),
      ],
    );
  }
}

/// The one main action of a screen: [EisnButton] in the filled variant.
class EisnPrimaryButton extends StatelessWidget {
  const EisnPrimaryButton({
    required this.label,
    required this.onPressed,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) =>
      EisnButton(label: label, onPressed: onPressed);
}

/// Any other action: [EisnButton] in the outlined variant.
class EisnSecondaryButton extends StatelessWidget {
  const EisnSecondaryButton({
    required this.label,
    required this.onPressed,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => EisnButton(
    label: label,
    onPressed: onPressed,
    variant: EisnButtonVariant.outlined,
  );
}
