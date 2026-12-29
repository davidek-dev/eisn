import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/design/components/components.dart';
import '../../../core/design/tokens.dart';
import '../../../l10n/app_localizations.dart';
import '../domain/cue.dart';
import 'cue_settings_view_model.dart';

/// The cue part of the settings screen: sound and vibration switches and
/// buttons to try each cue.
class CueSettingsSection extends ConsumerWidget {
  const CueSettingsSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final body = Theme.of(context).textTheme.bodyMedium;
    final state = ref.watch(cueSettingsViewModelProvider);
    final viewModel = ref.read(cueSettingsViewModelProvider.notifier);

    return Padding(
      padding: const EdgeInsets.only(top: Space.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          EisnSectionHeader(title: l10n.cuesTitle),
          Text(l10n.cuesHint, style: body),
          const SizedBox(height: Space.s),
          switch (state) {
            AsyncValue(:final value?) => Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                EisnSwitch(
                  label: l10n.cuesSound,
                  value: value.sound,
                  onChanged: viewModel.setSound,
                ),
                EisnSwitch(
                  label: l10n.cuesHaptics,
                  value: value.haptics,
                  onChanged: viewModel.setHaptics,
                ),
                const SizedBox(height: Space.m),
                Text(l10n.cuesTestTitle, style: body),
                const SizedBox(height: Space.s),
                Wrap(
                  spacing: Space.s,
                  runSpacing: Space.s,
                  children: [
                    EisnSecondaryButton(
                      label: l10n.cuesTestRun,
                      onPressed: () => viewModel.playTest(Cue.run),
                    ),
                    EisnSecondaryButton(
                      label: l10n.cuesTestWalk,
                      onPressed: () => viewModel.playTest(Cue.walk),
                    ),
                    EisnSecondaryButton(
                      label: l10n.cuesTestFinish,
                      onPressed: () => viewModel.playTest(Cue.finish),
                    ),
                    EisnSecondaryButton(
                      label: l10n.cuesTestKilometre,
                      onPressed: () => viewModel.playTest(Cue.kilometre),
                    ),
                    EisnSecondaryButton(
                      label: l10n.cuesTestGoal,
                      onPressed: () => viewModel.playTest(Cue.goal),
                    ),
                  ],
                ),
              ],
            ),
            AsyncError() => Text(l10n.settingsLoadError, style: body),
            _ => const EisnSkeleton(height: Sizes.tapTarget),
          },
        ],
      ),
    );
  }
}
