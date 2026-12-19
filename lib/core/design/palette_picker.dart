import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'palette.dart';
import 'palette_choice.dart';
import 'palette_sample.dart';
import 'tokens.dart';

/// Debug-only picker that redraws the whole app in one of [Palettes.all],
/// so the accent candidates of EIS-37 can be compared on the phone.
///
/// On top: one pill per palette to switch quickly, and a [PaletteSample]
/// of a realistic day drawn in the chosen palette. Below: one row per
/// palette with its Wada combination number, the hex values of its
/// colours, the WCAG contrast ratios of its accent and of its secondary
/// and tertiary colours, in both modes. Switch the system dark mode to
/// compare the other mode.
///
/// Shown on the plan tab in debug builds only, next to the number preview.
/// Delete it once the owner has picked a palette. The labels are developer
/// notes, not user-facing strings, so they are not localized.
class PalettePicker extends ConsumerWidget {
  const PalettePicker({super.key});

  /// Finds the row of [palette] in tests.
  static Key rowKey(AccentPalette palette) =>
      ValueKey('palette-picker-${palette.name}');

  /// Finds the quick-switch pill of [palette] in tests.
  static Key pillKey(AccentPalette palette) =>
      ValueKey('palette-pill-${palette.name}');

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final chosen = ref.watch(paletteChoiceProvider);
    final text = Theme.of(context).textTheme;
    void select(AccentPalette palette) =>
        ref.read(paletteChoiceProvider.notifier).select(palette);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: Space.l),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('palette', style: text.titleLarge),
          Text(
            'debug only. tap a name to redraw the app; the sample below '
            'follows. shortlist first.',
            style: text.labelSmall,
          ),
          const SizedBox(height: Space.s),
          Wrap(
            spacing: Space.xs,
            runSpacing: Space.xs,
            children: [
              for (final palette in Palettes.all)
                _Pill(
                  key: pillKey(palette),
                  label: palette.name,
                  selected: palette == chosen,
                  onTap: () => select(palette),
                ),
            ],
          ),
          const SizedBox(height: Space.l),
          PaletteSample(palette: chosen),
          const SizedBox(height: Space.xl),
          Text('details', style: text.titleLarge),
          Text(
            'ratios: accent on background, surface, glass, lens; label on '
            'accent. roles: secondary and tertiary on background and '
            'surface, at least 3:1.',
            style: text.labelSmall,
          ),
          for (final palette in Palettes.all)
            _PaletteRow(
              key: rowKey(palette),
              palette: palette,
              selected: palette == chosen,
              onTap: () => select(palette),
            ),
        ],
      ),
    );
  }
}

/// Quick-switch pill: selected ones are filled with the accent.
class _Pill extends StatelessWidget {
  const _Pill({
    required this.label,
    required this.selected,
    required this.onTap,
    super.key,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Semantics(
      container: true,
      button: true,
      selected: selected,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(Radii.pill),
        child: Container(
          constraints: const BoxConstraints(minHeight: Sizes.tapTarget),
          padding: const EdgeInsets.symmetric(horizontal: Space.m),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? scheme.primary : null,
            borderRadius: BorderRadius.circular(Radii.pill),
            border: Border.all(
              color: selected ? scheme.primary : scheme.outlineVariant,
              width: Sizes.hairline,
            ),
          ),
          child: Text(
            label,
            style: theme.textTheme.bodyLarge?.copyWith(
              color: selected ? scheme.onPrimary : scheme.onSurface,
            ),
          ),
        ),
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
              for (final (role, colors) in [
                ('secondary', palette.secondary),
                ('tertiary', palette.tertiary),
              ])
                if (colors != null)
                  for (final brightness in Brightness.values)
                    Text(
                      _role(role, colors.of(brightness), brightness),
                      style: text.labelSmall,
                    ),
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

  /// For example "secondary dark: dusky green #2c6e64 from #004f46 3.09".
  String _role(String role, ToneColor tone, Brightness brightness) {
    final ratio = RoleContrast.of(tone.color, brightness);
    final from = tone.adjusted ? ' from ${_hex(tone.source)}' : '';
    return '$role ${brightness.name}: ${tone.name.toLowerCase()} '
        '${_hex(tone.color)}$from  ${ratio.toStringAsFixed(2)}';
  }
}

String _hex(Color color) =>
    '#${color.toARGB32().toRadixString(16).padLeft(8, '0').substring(2)}';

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
          '$label: ${color.name.toLowerCase()} ${_hex(color.color)}',
          style: theme.textTheme.labelSmall,
        ),
      ],
    );
  }
}
