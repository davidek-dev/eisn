import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../motion.dart';
import '../tokens.dart';

/// One training session in a list: a checkbox, a title and an optional
/// subtitle such as the duration. The whole row toggles, at least
/// [Sizes.tapTarget] high.
///
/// Screen readers get one checkable item labelled "title, subtitle".
class EisnSessionRow extends StatelessWidget {
  const EisnSessionRow({
    required this.title,
    required this.checked,
    required this.onChanged,
    this.subtitle,
    super.key,
  });

  final String title;
  final String? subtitle;
  final bool checked;

  /// Called with the new value. Null disables the row.
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final subtitle = this.subtitle;
    final enabled = onChanged != null;
    final spoken = subtitle == null ? title : '$title, $subtitle';

    return Semantics(
      container: true,
      checked: checked,
      enabled: enabled,
      label: spoken,
      excludeSemantics: true,
      onTap: enabled ? () => onChanged!(!checked) : null,
      child: InkWell(
        onTap: enabled
            ? () {
                HapticFeedback.lightImpact();
                onChanged!(!checked);
              }
            : null,
        borderRadius: BorderRadius.circular(Radii.m),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: Sizes.tapTarget),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: Space.s,
              vertical: Space.s,
            ),
            child: Row(
              children: [
                _CheckBox(checked: checked, enabled: enabled),
                const SizedBox(width: Space.m),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: theme.textTheme.bodyLarge!.copyWith(
                          color: checked
                              ? scheme.onSurfaceVariant
                              : scheme.onSurface,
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
  }
}

class _CheckBox extends StatelessWidget {
  const _CheckBox({required this.checked, required this.enabled});

  final bool checked;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return AnimatedContainer(
      duration: Motion.of(context, Motion.fast),
      curve: Motion.enter,
      width: Sizes.checkbox,
      height: Sizes.checkbox,
      decoration: BoxDecoration(
        color: checked ? scheme.primary : Colors.transparent,
        borderRadius: BorderRadius.circular(Radii.xs),
        border: Border.all(
          color: checked
              ? scheme.primary
              : (enabled ? scheme.onSurfaceVariant : scheme.outlineVariant),
          width: Sizes.controlStroke,
        ),
      ),
      child: CustomPaint(
        painter: _CheckPainter(color: scheme.onPrimary, visible: checked),
      ),
    );
  }
}

class _CheckPainter extends CustomPainter {
  const _CheckPainter({required this.color, required this.visible});

  final Color color;
  final bool visible;

  @override
  void paint(Canvas canvas, Size size) {
    if (!visible) return;
    final w = size.width;
    final h = size.height;
    final path = Path()
      ..moveTo(w * 0.22, h * 0.52)
      ..lineTo(w * 0.42, h * 0.72)
      ..lineTo(w * 0.78, h * 0.30);
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = Sizes.controlStroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_CheckPainter old) =>
      old.color != color || old.visible != visible;
}
