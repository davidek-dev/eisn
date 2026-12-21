import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/design/components/components.dart';
import '../../../core/design/palette.dart';
import '../../../core/design/tokens.dart';
import '../../../l10n/app_localizations.dart';
import '../../calendar/presentation/calendar_sync_section.dart';
import '../../cues/presentation/cue_settings_section.dart';
import '../../health/presentation/health_connect_section.dart';
import 'backup_section.dart';
import 'palette_labels.dart';
import 'palette_swatches.dart';
import 'theme_preview.dart';
import 'theme_view_model.dart';

/// Location of the settings screen in the app router. Registered in every
/// build, release included.
const settingsPath = '/settings';

/// Settings of the app: the way into the plan setup and the colour theme, a
/// list of themes with a live preview. Choosing a theme applies at once and
/// is stored on the device.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({this.onOpenPlan, super.key});

  /// Opens the plan setup. The row is hidden without it.
  final VoidCallback? onOpenPlan;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final chosen = ref.watch(themeViewModelProvider);

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: EisnGlassAppBar(title: l10n.settingsTitle),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.all(Space.l).copyWith(
            top:
                MediaQuery.paddingOf(context).top +
                const EisnGlassAppBar(title: '').preferredSize.height +
                Space.l,
          ),
          children: [
            if (onOpenPlan != null) ...[
              EisnListTile(
                title: l10n.planSetupOpen,
                subtitle: l10n.planSetupOpenHint,
                showChevron: true,
                onTap: onOpenPlan,
              ),
              const SizedBox(height: Space.xl),
            ],
            const ThemePreview(),
            const SizedBox(height: Space.xl),
            EisnSectionHeader(title: l10n.settingsThemeTitle),
            Text(l10n.settingsThemeHint, style: theme.textTheme.bodyMedium),
            const SizedBox(height: Space.m),
            // A failed or running load keeps the last palette on screen:
            // `value` is null only before the first load.
            switch (chosen) {
              AsyncValue(:final value?) => _PaletteList(selected: value),
              AsyncError() => Text(
                l10n.settingsLoadError,
                style: theme.textTheme.bodyMedium,
              ),
              _ => const _ListSkeleton(),
            },
            const HealthConnectSection(),
            const CueSettingsSection(),
            const CalendarSyncSection(),
            const BackupSection(),
          ],
        ),
      ),
    );
  }
}

class _PaletteList extends ConsumerWidget {
  const _PaletteList({required this.selected});

  final AccentPalette selected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    void choose(AccentPalette palette) =>
        ref.read(themeViewModelProvider.notifier).select(palette);

    return Semantics(
      container: true,
      label: l10n.settingsThemeListLabel,
      child: Column(
        children: [
          for (final palette in Palettes.all)
            Row(
              children: [
                Expanded(
                  child: EisnRadio<AccentPalette>(
                    value: palette,
                    groupValue: selected,
                    onChanged: choose,
                    label: paletteName(l10n, palette),
                  ),
                ),
                // The dots are part of the row: tapping them chooses too.
                GestureDetector(
                  excludeFromSemantics: true,
                  key: ValueKey('swatches-${palette.id}'),
                  behavior: HitTestBehavior.opaque,
                  onTap: () {
                    HapticFeedback.selectionClick();
                    choose(palette);
                  },
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      minHeight: Sizes.tapTarget,
                      minWidth: Sizes.tapTarget,
                    ),
                    child: Center(child: PaletteSwatches(palette: palette)),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class _ListSkeleton extends StatelessWidget {
  const _ListSkeleton();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var i = 0; i < Palettes.all.length; i++) ...[
          const EisnSkeleton(height: Sizes.tapTarget),
          const SizedBox(height: Space.s),
        ],
      ],
    );
  }
}
