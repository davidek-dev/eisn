/// Skip reason for tests that only catch the UTC-vs-local day bug when
/// the machine runs east of UTC at [local], or null when they bite.
///
/// At or west of UTC, 00:30 local is the same calendar day in UTC, so the
/// test would pass without testing anything. CI sets `TZ=Europe/Berlin`
/// (see `.github/workflows/ci.yml`) so these tests run there.
String? skipUnlessEastOfUtc(DateTime local) {
  final offset = local.timeZoneOffset;
  if (offset > Duration.zero) return null;
  return 'Local UTC offset is $offset at $local; this regression test '
      'only bites east of UTC. Run with TZ=Europe/Berlin.';
}
