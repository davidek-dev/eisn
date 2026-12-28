import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/app_localizations.dart';
import '../icons.dart';
import '../tokens.dart';
import 'eisn_checkbox.dart';

/// State of a session in the plan.
enum EisnSessionState {
  /// Still to do.
  planned,

  /// Done.
  done,

  /// Skipped on purpose: a dash in the box and a struck-through title.
  skipped,

  /// A rest day: a moon instead of a box, nothing to tick.
  rest,
}

/// One training session in a list: a checkbox, a title, an optional
/// subtitle such as the duration and an optional [trailing] widget. The
/// row toggles, at least [Sizes.tapTarget] high. [trailing] sits beside it
/// and is its own control for screen readers, so a tap on it does not
/// toggle the row.
///
/// Give [checked] for the usual two states, or [state] for all four.
/// Screen readers get one checkable item labelled "title, subtitle".
class EisnSessionRow extends StatelessWidget {
  const EisnSessionRow({
    required this.title,
    required this.onChanged,
    this.checked = false,
    this.state,
    this.subtitle,
    this.trailing,
    this.onOpen,
    super.key,
  });

  final String title;
  final String? subtitle;
  final bool checked;

  /// Overrides [checked] when set.
  final EisnSessionState? state;
  final Widget? trailing;

  /// Called with the new checked value. Null disables the row. Ignored on
  /// a rest day.
  final ValueChanged<bool>? onChanged;

  /// Makes the whole row open something instead of toggling, for lists that
  /// are read only. Works in every state. [onChanged] is then ignored.
  final VoidCallback? onOpen;

  EisnSessionState get _state =>
      state ?? (checked ? EisnSessionState.done : EisnSessionState.planned);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final subtitle = this.subtitle;
    final state = _state;
    final rest = state == EisnSessionState.rest;
    final onOpen = this.onOpen;
    final enabled = onOpen == null && onChanged != null && !rest;
    final quiet = state != EisnSessionState.planned;
    final l10n = AppLocalizations.of(context);
    final spoken = [
      title,
      ?subtitle,
      switch (state) {
        EisnSessionState.skipped => l10n.commonSessionSkipped,
        EisnSessionState.rest => l10n.commonSessionRest,
        _ => null,
      },
    ].nonNulls.join(', ');

    final Widget marker = rest
        ? SizedBox.square(
            dimension: Sizes.checkbox,
            child: EisnIcon(
              EisnIcons.sleep,
              color: scheme.onSurfaceVariant,
              size: Sizes.checkbox,
            ),
          )
        : EisnCheckMark(
            value: switch (state) {
              EisnSessionState.done => true,
              EisnSessionState.skipped => null,
              _ => false,
            },
            enabled: enabled,
          );

    final row = Semantics(
      container: true,
      checked: state == EisnSessionState.done,
      mixed: state == EisnSessionState.skipped,
      button: onOpen != null,
      enabled: enabled || onOpen != null,
      label: spoken,
      excludeSemantics: true,
      onTap:
          onOpen ??
          (enabled ? () => onChanged!(state != EisnSessionState.done) : null),
      child: InkWell(
        onTap: onOpen != null
            ? () {
                HapticFeedback.lightImpact();
                onOpen();
              }
            : enabled
            ? () {
                HapticFeedback.lightImpact();
                onChanged!(state != EisnSessionState.done);
              }
            : null,
        borderRadius: BorderRadius.circular(Radii.m),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: Sizes.tapTarget),
          child: Padding(
            padding: const EdgeInsets.all(Space.s),
            child: Row(
              children: [
                marker,
                const SizedBox(width: Space.m),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: theme.textTheme.bodyLarge!.copyWith(
                          color: quiet
                              ? scheme.onSurfaceVariant
                              : scheme.onSurface,
                          decoration: state == EisnSessionState.skipped
                              ? TextDecoration.lineThrough
                              : null,
                          decorationColor: scheme.onSurfaceVariant,
                        ),
                      ),
                      if (subtitle != null)
                        Text(subtitle, style: theme.textTheme.labelSmall),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    final trailing = this.trailing;
    if (trailing == null) return row;
    // The trailing widget sits beside the row, not inside its excluded
    // semantics, so screen readers still reach it as its own control.
    return Row(
      children: [
        Expanded(child: row),
        trailing,
        const SizedBox(width: Space.s),
      ],
    );
  }
}
