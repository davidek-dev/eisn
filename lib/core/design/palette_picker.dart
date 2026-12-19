import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'palette.dart';
import 'palette_choice.dart';
import 'palette_sample.dart';
import 'tokens.dart';

/// Debug-only picker that redraws the whole app in one of [Palettes.all],
/// so the accent candidates of EIS-37 can be compared on the phone.
///
/// Each row shows the palette's name, its Wada combination number, the hex
/// values of its colours and the WCAG contrast ratios of its accent in
/// both modes. The chosen row also shows a [PaletteSample] of the accent
/// on common components. Switch the system dark mode to compare the other
/// mode.
///
/// Shown on the plan tab in debug builds only, next to the number preview.
/// Delete it once the owner has picked a palette. The labels are developer
/// notes, not user-facing strings, so they are not localized.
class PalettePicker extends ConsumerWidget {
  const PalettePicker({super.key});

  /// Finds the row of [palette] in tests.
  static Key rowKey(AccentPalette palette) =>
      ValueKey('palette-picker-${palette.name}');

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final chosen = ref.watch(paletteChoiceProvider);
    final text = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: Space.l),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('palette', style: text.titleLarge),
          Text(
            'debug only. tap to redraw the app. ratios: accent on '
            'background, surface, glass, lens; label on accent.',
            style: text.labelSmall,
          ),
          for (final palette in Palettes.all)
            _PaletteRow(
              key: rowKey(palette),
              palette: palette,
              selected: palette == chosen,
              onTap: () =>
                  ref.read(paletteChoiceProvider.notifier).select(palette),
            ),
        ],
      ),
    );
  }
}

class _PaletteRow extends StatelessWidget {
  const _PaletteRow({
    required this.palette,
    required this.selected,
    required this.onTap,
    super.key,
  });

  final AccentPalette palette;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final text = theme.textTheme;
    final combination = palette.combination;
    final title = combination == null
        ? palette.name
        : '${palette.name}  wada $combination';

    return Semantics(
      container: true,
      button: true,
      selected: selected,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(Radii.m),
        child: Container(
          width: double.infinity,
          constraints: const BoxConstraints(minHeight: Sizes.tapTarget),
          margin: const EdgeInsets.only(top: Space.s),
          padding: const EdgeInsets.all(Space.s),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(Radii.m),
            border: Border.all(
              color: selected
                  ? theme.colorScheme.primary
                  : theme.colorScheme.outlineVariant,
              width: selected ? Sizes.focusOutline : Sizes.hairline,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: text.bodyLarge),
              const SizedBox(height: Space.xxs),
              Wrap(
                spacing: Space.m,
                runSpacing: Space.xs,
                children: [
                  _Swatch(label: 'dark', color: palette.dark),
                  _Swatch(label: 'light', color: palette.light),
                  for (final color in palette.companions)
                    _Swatch(label: 'with', color: color),
                ],
              ),
              const SizedBox(height: Space.xs),
              for (final brightness in Brightness.values)
                Text(_ratios(brightness), style: text.labelSmall),
              if (selected) ...[
                const SizedBox(height: Space.m),
                const PaletteSample(),
              ],
            ],
          ),
        ),
      ),
    );
  }

  String _ratios(Brightness brightness) {
    final c = PaletteContrast.of(palette, brightness);
    String f(double r) => r.toStringAsFixed(2);
    final verdict = c.passes ? 'pass' : 'fail';
    return '${brightness.name}  ${f(c.background)} ${f(c.surface)} '
        '${f(c.glass)} ${f(c.lens)} | ${f(c.onPrimary)}  $verdict';
  }
}

class _Swatch extends StatelessWidget {
  const _Swatch({required this.label, required this.color});

  /// Which mode uses the colour, or `with` for the rest of the
  /// combination. Ends in a colon, so it is not read as part of a colour
  /// name such as "Light Brown Drab".
  final String label;
  final NamedColor color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final hex = color.color
        .toARGB32()
        .toRadixString(16)
        .padLeft(8, '0')
        .substring(2);

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: Sizes.icon,
          height: Sizes.icon,
          decoration: BoxDecoration(
            color: color.color,
            shape: BoxShape.circle,
            border: Border.all(
              color: theme.colorScheme.outlineVariant,
              width: Sizes.hairline,
            ),
          ),
        ),
        const SizedBox(width: Space.xs),
        Text(
          '$label: ${color.name.toLowerCase()} #$hex',
          style: theme.textTheme.labelSmall,
        ),
      ],
    );
  }
}
