import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'clock.g.dart';

/// The current time. Read it through this provider so tests can pin a date.
@riverpod
DateTime now(Ref ref) => DateTime.now();
