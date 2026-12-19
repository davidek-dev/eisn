import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/design/tokens.dart';
import '../../../core/design/wordmark.dart';
import '../../../l10n/app_localizations.dart';
import '../domain/training_session.dart';
import 'today_view_model.dart';

/// First screen of the app: the date and the sessions planned for today.
class TodayScreen extends ConsumerStatefulWidget {
  const TodayScreen({super.key});

  @override
  ConsumerState<TodayScreen> createState() => _TodayScreenState();
}

class _TodayScreenState extends ConsumerState<TodayScreen> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    // The app may come back on a later day than it was left.
    _lifecycle = AppLifecycleListener(
      onResume: () =>
          ref.read(todayViewModelProvider.notifier).checkForNewDay(),
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final today = ref.watch(todayViewModelProvider);

    return Padding(
      padding: const EdgeInsets.all(Space.l),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Wordmark(),
          const SizedBox(height: Space.xxl),
          Text(l10n.todayTitle, style: text.headlineMedium),
          ...switch (today) {
            // A failed reload shows the error rather than stale sessions.
            AsyncError() => [
              const SizedBox(height: Space.xl),
              Text(l10n.planLoadError, style: text.bodyMedium),
            ],
            // A reload keeps the previous sessions on screen, so the list
            // does not blank out and flicker.
            AsyncValue(:final value?, :final isLoading) => _content(
              value,
              l10n,
              text,
              reloading: isLoading,
            ),
            _ => [
              const SizedBox(height: Space.xl),
              Semantics(
                label: l10n.planLoading,
                child: const CircularProgressIndicator(),
              ),
            ],
          },
        ],
      ),
    );
  }

  List<Widget> _content(
    TodayState state,
    AppLocalizations l10n,
    TextTheme text, {
    required bool reloading,
  }) {
    return [
      // The reload hint sits in the gap above the date, so showing it
      // never moves the content.
      SizedBox(
        height: Space.xs,
        child: reloading
            ? Center(
                child: LinearProgressIndicator(
                  minHeight: Space.xxs,
                  semanticsLabel: l10n.planLoading,
                ),
              )
            : null,
      ),
      Text(
        DateFormat.MMMMEEEEd().format(state.date).toLowerCase(),
        style: text.bodyMedium,
      ),
      if (state.isRestDay) ...[
        const SizedBox(height: Space.xl),
        Text(l10n.restDay, style: text.titleLarge),
      ],
      for (final session in state.sessions) ...[
        const SizedBox(height: Space.l),
        _SessionTile(session: session),
      ],
    ];
  }
}

class _SessionTile extends StatelessWidget {
  const _SessionTile({required this.session});

  final TrainingSession session;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final minutes = session.plannedMinutes;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(session.title, style: text.titleLarge),
        if (minutes != null) ...[
          const SizedBox(height: Space.xxs),
          Text(l10n.planSessionMinutes(minutes), style: text.bodyMedium),
        ],
      ],
    );
  }
}
