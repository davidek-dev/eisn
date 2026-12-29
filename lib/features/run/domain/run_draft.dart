import 'dart:convert';

import 'position_fix.dart';
import 'run_interval_plan.dart';
import 'run_session.dart';

/// Writes [plan] as text, for example `w300,r60,w120`: a letter for running
/// or walking and the seconds. Null for a run without a plan.
String? encodeIntervals(IntervalPlan plan) => plan.isEmpty
    ? null
    : [
        for (final s in plan.segments)
          '${s.phase == RunPhase.run ? 'r' : 'w'}${s.duration.inSeconds}',
      ].join(',');

/// Reads what [encodeIntervals] wrote. Unreadable text gives an empty plan.
IntervalPlan decodeIntervals(String? source) {
  if (source == null || source.isEmpty) return IntervalPlan.none;
  final segments = <IntervalSegment>[];
  for (final part in source.split(',')) {
    final seconds = int.tryParse(part.substring(part.isEmpty ? 0 : 1));
    if (seconds == null || seconds <= 0) return IntervalPlan.none;
    segments.add(
      IntervalSegment(
        part.startsWith('r') ? RunPhase.run : RunPhase.walk,
        Duration(seconds: seconds),
      ),
    );
  }
  return IntervalPlan(segments);
}

/// A run in progress as it is written to the device every few seconds, so
/// it survives when the app is closed in the middle (EIS-109). Contains
/// location data: never log it.
final class RunDraft {
  const RunDraft({
    required this.startedAt,
    required this.at,
    required this.moving,
    required this.distanceMeters,
    required this.route,
    this.intervals,
  });

  final DateTime startedAt;

  /// When the last part was written, taken as the end of the run.
  final DateTime at;
  final Duration moving;
  final double distanceMeters;
  final List<PositionFix> route;
  final String? intervals;

  /// The next part to store: the state of [session] at [now] and the route
  /// points from index [from] on.
  static String part(RunSession session, DateTime now, {required int from}) =>
      jsonEncode({
        'start': session.startedAt!.toUtc().millisecondsSinceEpoch,
        'at': now.toUtc().millisecondsSinceEpoch,
        'moving': session.movingTimeAt(now).inSeconds,
        'meters': session.distanceMeters,
        'plan': encodeIntervals(session.plan),
        'points': [
          for (final p in session.route.skip(from))
            [
              p.latitude,
              p.longitude,
              p.time.millisecondsSinceEpoch,
              p.accuracyMeters,
              p.altitudeMeters,
            ],
        ],
      });

  /// Puts the stored [parts] together. Null when there is nothing readable.
  static RunDraft? join(List<String> parts) {
    Map<String, Object?>? last;
    final route = <PositionFix>[];
    for (final source in parts) {
      try {
        final json = jsonDecode(source) as Map<String, Object?>;
        final points = [
          for (final p in (json['points']! as List).cast<List<Object?>>())
            PositionFix(
              latitude: (p[0]! as num).toDouble(),
              longitude: (p[1]! as num).toDouble(),
              time: DateTime.fromMillisecondsSinceEpoch(
                p[2]! as int,
                isUtc: true,
              ),
              accuracyMeters: (p[3] as num?)?.toDouble(),
              altitudeMeters: (p[4] as num?)?.toDouble(),
            ),
        ];
        route.addAll(points);
        last = json;
      } on Object {
        // One damaged part must not cost the whole run.
        continue;
      }
    }
    if (last == null) return null;
    DateTime time(String key) =>
        DateTime.fromMillisecondsSinceEpoch(last![key]! as int);
    return RunDraft(
      startedAt: time('start'),
      at: time('at'),
      moving: Duration(seconds: last['moving']! as int),
      distanceMeters: (last['meters']! as num).toDouble(),
      intervals: last['plan'] as String?,
      route: route,
    );
  }
}
