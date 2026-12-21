import 'package:flutter/semantics.dart' show CustomSemanticsAction;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/app_localizations.dart';
import '../glyphs.dart';
import '../icons.dart';
import '../motion.dart';
import '../tokens.dart';

enum _ChipKind { choice, filter, input, assist }

/// A pill for short choices.
///
/// - [EisnChip.new]: a choice, one of several. The selected chip is
///   outlined in the accent.
/// - [EisnChip.filter]: a toggle that adds a check mark when selected.
/// - [EisnChip.input]: a value the user entered, removable through
///   [onDeleted].
/// - [EisnChip.assist]: a quick action with an optional [icon], not
///   selectable.
///
/// The hit area is at least [Sizes.tapTarget] high. The label stays in
/// the foreground colour; the accent is only the outline.
class EisnChip extends StatelessWidget {
  const EisnChip({
    required this.label,
    this.selected = false,
    this.onSelected,
    super.key,
  }) : _kind = _ChipKind.choice,
       icon = null,
       onPressed = null,
       onDeleted = null;

  const EisnChip.filter({
    required this.label,
    this.selected = false,
    this.onSelected,
    super.key,
  }) : _kind = _ChipKind.filter,
       icon = null,
       onPressed = null,
       onDeleted = null;

  const EisnChip.input({
    required this.label,
    required this.onDeleted,
    this.onPressed,
    super.key,
  }) : _kind = _ChipKind.input,
       selected = false,
       onSelected = null,
       icon = null;

  const EisnChip.assist({
    required this.label,
    required this.onPressed,
    this.icon,
    super.key,
  }) : _kind = _ChipKind.assist,
       selected = false,
       onSelected = null,
       onDeleted = null;

  final _ChipKind _kind;
  final String label;
  final bool selected;

  /// Called with the new value. Null disables a choice or filter chip.
  final ValueChanged<bool>? onSelected;

  /// Tap action of an input or assist chip. Null disables an assist chip.
  final VoidCallback? onPressed;

  /// Removes an input chip.
  final VoidCallback? onDeleted;
  final EisnIconData? icon;

  bool get _enabled => switch (_kind) {
    _ChipKind.choice || _ChipKind.filter => onSelected != null,
    _ChipKind.input => true,
    _ChipKind.assist => onPressed != null,
  };

  void _activate() {
    HapticFeedback.selectionClick();
    switch (_kind) {
      case _ChipKind.choice || _ChipKind.filter:
        onSelected!(!selected);
      case _ChipKind.input || _ChipKind.assist:
        onPressed?.call();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final l10n = AppLocalizations.of(context);
    final showCheck = _kind == _ChipKind.filter && selected;
    final leading = showCheck ? EisnGlyphs.check : icon;
    final tappable =
        _enabled && (_kind != _ChipKind.input || onPressed != null);

    final pill = AnimatedContainer(
      duration: Motion.of(context, Motion.fast),
      curve: Motion.enter,
      padding: EdgeInsets.only(
        left: Space.m,
        right: _kind == _ChipKind.input ? 0 : Space.m,
        top: Space.s,
        bottom: Space.s,
      ),
      decoration: ShapeDecoration(
        color: selected ? scheme.outlineVariant : Colors.transparent,
        shape: StadiumBorder(
          side: BorderSide(
            color: selected ? scheme.primary : scheme.outlineVariant,
            width: selected ? Sizes.controlStroke : Sizes.hairline,
          ),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (leading != null) ...[
            EisnIcon(
              leading,
              color: showCheck ? scheme.primary : scheme.onSurface,
              size: Sizes.glyph + Space.xs,
            ),
            const SizedBox(width: Space.s),
          ],
          Flexible(
            child: Text(
              label,
              style: theme.textTheme.bodyLarge!.copyWith(
                color: _enabled ? scheme.onSurface : scheme.onSurfaceVariant,
              ),
            ),
          ),
          if (_kind == _ChipKind.input)
            EisnRemoveButton(label: l10n.commonRemove, onPressed: onDeleted),
        ],
      ),
    );

    return Semantics(
      button: true,
      selected: selected,
      enabled: _enabled,
      excludeSemantics: true,
      label: label,
      onTap: tappable ? _activate : null,
      customSemanticsActions: {
        if (_kind == _ChipKind.input && onDeleted != null)
          CustomSemanticsAction(label: l10n.commonRemove): onDeleted!,
      },
      child: InkWell(
        onTap: tappable ? _activate : null,
        customBorder: const StadiumBorder(),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: Sizes.tapTarget),
          child: Center(widthFactor: 1, child: pill),
        ),
      ),
    );
  }
}

/// The remove cross at the end of an input chip. A 48 dp target, so the
/// chip grows to 48 dp.
class EisnRemoveButton extends StatelessWidget {
  const EisnRemoveButton({
    required this.label,
    required this.onPressed,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return InkWell(
      onTap: onPressed,
      customBorder: const CircleBorder(),
      child: SizedBox.square(
        dimension: Sizes.tapTarget,
        child: Center(
          child: EisnIcon(
            EisnGlyphs.close,
            color: scheme.onSurfaceVariant,
            size: Sizes.glyph + Space.xs,
          ),
        ),
      ),
    );
  }
}
