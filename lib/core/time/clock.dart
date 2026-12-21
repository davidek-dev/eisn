import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'clock.g.dart';

/// The current time. Read it through this provider so tests can pin a date.
///
/// The value is cached while someone listens. Invalidate the provider to
/// read the clock again, for example after midnight or on app resume.
@riverpod
DateTime now(Ref ref) => DateTime.now();

/// Midnight at the start of the local calendar day of [time].
DateTime startOfDay(DateTime time) => DateTime(time.year, time.month, time.day);

/// Midnight at the start of the local calendar day after [time].
///
/// Built from the calendar fields rather than by adding 24 hours, so it
/// stays correct on days with a daylight saving change.
DateTime nextMidnight(DateTime time) =>
    DateTime(time.year, time.month, time.day + 1);
