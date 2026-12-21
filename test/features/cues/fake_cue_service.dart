import 'package:eisn/features/cues/data/cue_service.dart';
import 'package:eisn/features/cues/domain/cue.dart';

/// Records the cues instead of playing them.
class FakeCueService implements CueService {
  final List<(Cue, CueSettings)> played = [];
  bool disposed = false;

  @override
  Future<void> play(Cue cue, CueSettings settings) async =>
      played.add((cue, settings));

  @override
  Future<void> dispose() async => disposed = true;
}
