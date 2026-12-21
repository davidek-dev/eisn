/// The text eisn. puts at the start of the description of every event it
/// creates, followed by the plan key. Lets a person and the conflict check
/// tell the events apart. The authority on which events eisn. may change
/// is the `calendar_events` table, never this text.
const String eventMarkerPrefix = 'eisn.:';

/// The description of the event for the plan key [key].
String eventDescription(String key) =>
    '$eventMarkerPrefix$key\nPlanned by eisn.';

/// Whether [description] belongs to an event eisn. created.
bool hasEventMarker(String? description) =>
    description != null && description.startsWith(eventMarkerPrefix);

/// One session as it should appear in the calendar. Immutable.
final class PlannedEvent {
  const PlannedEvent({
    required this.key,
    required this.title,
    required this.start,
    required this.end,
  });

  /// Stable name of the planned session, for example `2026-12-22:run` or
  /// `session:12`. Identifies the event across syncs.
  final String key;

  final String title;
  final DateTime start;
  final DateTime end;

  /// Short text that changes whenever title or times change (FNV-1a over
  /// the three). Stored with the event to see what needs a rewrite.
  String get contentHash {
    var hash = 0x811c9dc5;
    for (final unit in [
      title,
      start.toIso8601String(),
      end.toIso8601String(),
    ].join('|').codeUnits) {
      hash = ((hash ^ unit) * 0x01000193) & 0xffffffff;
    }
    return hash.toRadixString(16).padLeft(8, '0');
  }

  @override
  bool operator ==(Object other) =>
      other is PlannedEvent &&
      other.key == key &&
      other.title == title &&
      other.start == start &&
      other.end == end;

  @override
  int get hashCode => Object.hash(key, title, start, end);

  @override
  String toString() => 'PlannedEvent($key, $title, $start - $end)';
}
