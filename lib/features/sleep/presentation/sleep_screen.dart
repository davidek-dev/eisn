import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/design/dots.dart';
import '../../../core/design/ink.dart';
import '../../../core/design/night.dart';
import '../../../core/design/tokens.dart';
import '../../../core/time/clock.dart';
import '../../../l10n/app_localizations.dart';
import '../../health/data/health_history_repository.dart';
import '../../health/domain/health_history.dart';
import '../../home/presentation/home_screen.dart';
import '../../plan/domain/plan_date.dart';

/// Recovery: the last night, and every night as a dot, hours to the right
/// and how rested it felt upwards.
class SleepScreen extends ConsumerWidget {
  const SleepScreen({super.key, required this.onConnect});

  /// Opens the settings, where Health Connect is connected.
  final VoidCallback onConnect;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final ink = Shades.of(context);
    final health =
        ref.watch(healthHistoryStoreProvider).value ?? HealthHistory.empty;
    final today = PlanDate.fromLocal(
      ref.watch(nowProvider.select(startOfDay)),
    );
    final last = health.sleep.lastOrNull;
    final felt = health.restedOn(today);
    final nights = health.nights.reversed.take(60).toList();
    final from = health.restedFromHours;

    double px(double hours) => 26 + (hours.clamp(4.8, 8.8) - 5) * 81;
    double py(int rested) => 240 - (rested - 1) * 53;
    final shades = [
      for (final t in [0.62, 0.42, 0.0]) Color.lerp(ink.calm, ink.ground, t)!,
      Color.lerp(ink.calm, Colors.white, 0.25)!,
      Color.lerp(ink.calm, Colors.white, 0.55)!,
    ];

    return ListView(
      padding: EdgeInsets.fromLTRB(
        nightGutter,
        Space.m,
        nightGutter,
        MediaQuery.paddingOf(context).bottom + Space.l,
      ),
      children: [
        NightHead(title: l10n.sleepTitle),
        const SizedBox(height: Space.m),
        if (last == null)
          Text(l10n.sleepNothing, style: EisnType.plain(EisnType.body))
        else
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: NightValue(
                  l10n.hoursText(last.value),
                  l10n.sleepHours,
                  size: EisnType.hero,
                  unitSize: 18,
                ),
              ),
              if (felt != null)
                Text(
                  l10n.restedWord('$felt'),
                  style: EisnType.plain(19, color: ink.calm),
                ),
            ],
          ),
        const SizedBox(height: Space.xl),
        DotPicture(
          size: const Size(348, 262),
          label: l10n.sleepPicture(nights.length),
          before: from == null
              ? null
              : (canvas) => canvas.drawRRect(
                  RRect.fromLTRBR(
                    px(from),
                    0,
                    348,
                    262,
                    const Radius.circular(26),
                  ),
                  Paint()..color = ink.calmGround,
                ),
          dots: [
            if (nights.isEmpty)
              for (var r = 1; r <= 5; r++)
                for (var h = 5; h <= 8; h++)
                  Dot(px(h.toDouble()), py(r), 1.8, EisnNight.faint),
            for (final (i, n) in nights.indexed.toList().reversed)
              Dot(
                px(n.hours),
                py(n.rested) + (i == 0 ? 0 : ((i * 7) % 5 - 2) * 4),
                i == 0 ? 9 : 5.5,
                i == 0 ? ink.accent : shades[n.rested - 1],
              ),
          ],
        ),
        const SizedBox(height: Space.s),
        ExcludeSemantics(
          child: LayoutBuilder(
            builder: (context, box) => SizedBox(
              height: 24,
              child: Stack(
                children: [
                  for (var h = 5; h <= 8; h++)
                    Positioned(
                      left: math.max(
                        0,
                        px(h.toDouble()) / 348 * box.maxWidth - 20,
                      ),
                      width: 40,
                      child: Text(
                        h == 5 ? '5 h' : '$h',
                        textAlign: TextAlign.center,
                        textScaler: TextScaler.noScaling,
                        style: EisnType.plain(
                          EisnType.small,
                          color: EisnNight.quiet,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: Space.m),
        Row(
          children: [
            Expanded(
              child: Text(
                from == null
                    ? l10n.sleepLearning(nights.length)
                    : l10n.sleepBestFrom,
                style: EisnType.plain(EisnType.body),
              ),
            ),
            if (from != null)
              Text(
                l10n.hoursText(from),
                style: EisnType.dots(EisnType.value),
              ),
          ],
        ),
        const SizedBox(height: Space.m),
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(l10n.homeRested, style: EisnType.plain(EisnType.body)),
            RestedDots(
              value: felt,
              labelOf: l10n.homeRestedValue,
              onChanged: ref
                  .read(healthHistoryStoreProvider.notifier)
                  .setRested,
            ),
          ],
        ),
        if (last == null) ...[
          const SizedBox(height: Space.l),
          NightButton(
            label: l10n.sleepConnect,
            color: EisnNight.selected,
            ink: EisnNight.text,
            onPressed: onConnect,
          ),
        ],
      ],
    );
  }
}
