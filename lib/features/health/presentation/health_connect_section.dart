import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/design/components/components.dart';
import '../../../core/design/tokens.dart';
import '../../../l10n/app_localizations.dart';
import '../data/health_data_source.dart';
import 'health_connect_view_model.dart';

/// The Health Connect part of the settings screen: what is read and why,
/// the connect button, and once connected the recent data.
///
/// Hidden where Health Connect does not exist.
class HealthConnectSection extends ConsumerWidget {
  const HealthConnectSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final state = ref.watch(healthConnectViewModelProvider);

    return switch (state) {
      AsyncValue(:final value?)
          when value.availability == HealthAvailability.unavailable =>
        const SizedBox.shrink(),
      AsyncValue(:final value?) => _Content(state: value),
      AsyncError() => _Block(
        children: [
          Text(
            l10n.healthLoadError,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          EisnSecondaryButton(
            label: l10n.healthRefresh,
            onPressed: () =>
                ref.read(healthConnectViewModelProvider.notifier).refresh(),
          ),
        ],
      ),
      _ => const _Block(children: [EisnSkeleton(height: Sizes.tapTarget)]),
    };
  }
}

/// Section frame: heading and spaced children.
class _Block extends StatelessWidget {
  const _Block({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: Space.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          EisnSectionHeader(title: l10n.healthTitle),
          for (final child in children) ...[
            child,
            const SizedBox(height: Space.m),
          ],
        ],
      ),
    );
  }
}

class _Content extends ConsumerWidget {
  const _Content({required this.state});

  final HealthConnectState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final body = Theme.of(context).textTheme.bodyMedium;
    final viewModel = ref.read(healthConnectViewModelProvider.notifier);
    final summary = state.summary;

    if (state.availability == HealthAvailability.updateRequired) {
      return _Block(
        children: [
          Text(l10n.healthUpdateRequired, style: body),
          EisnSecondaryButton(
            label: l10n.healthInstall,
            onPressed: viewModel.install,
          ),
        ],
      );
    }

    if (!state.hasAccess || summary == null) {
      return _Block(
        children: [
          Text(l10n.healthRationale, style: body),
          if (state.accessDenied) Text(l10n.healthDenied, style: body),
          EisnPrimaryButton(
            label: l10n.healthConnect,
            onPressed: viewModel.connect,
          ),
        ],
      );
    }

    return _Block(
      children: [
        Text(l10n.healthRationale, style: body),
        _SummaryRows(summary: summary),
        EisnSecondaryButton(
          label: l10n.healthRefresh,
          onPressed: viewModel.refresh,
        ),
      ],
    );
  }
}

class _SummaryRows extends StatelessWidget {
  const _SummaryRows({required this.summary});

  final HealthSummary summary;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final weight = summary.latestWeight;
    final bodyFat = summary.latestBodyFat;
    final sleep = summary.lastSleep;

    final runs = summary.plannedRuns == 0 && summary.otherWorkouts == 0
        ? l10n.healthNoData
        : [
            l10n.healthRunsFound(summary.foundRuns, summary.plannedRuns),
            if (summary.otherWorkouts > 0)
              l10n.healthRunsExtra(summary.otherWorkouts),
          ].join(', ');

    final weightText = weight == null
        ? l10n.healthNoData
        : [
            l10n.healthWeightValue(weight.kilograms.toStringAsFixed(1)),
            if (bodyFat != null)
              l10n.healthBodyFatValue(bodyFat.percent.toStringAsFixed(1)),
          ].join(', ');

    final sleepText = sleep == null
        ? l10n.healthNoData
        : l10n.healthSleepValue(
            sleep.duration.inHours,
            sleep.duration.inMinutes.remainder(60),
          );

    return Column(
      children: [
        EisnListTile(title: l10n.healthRunsTitle, subtitle: runs),
        EisnListTile(title: l10n.healthWeightTitle, subtitle: weightText),
        EisnListTile(title: l10n.healthSleepTitle, subtitle: sleepText),
      ],
    );
  }
}
