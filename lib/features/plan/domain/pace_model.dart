/// Running pace model after Daniels and Gilbert (VDOT).
///
/// Ported from `vdot_from`, `pace_for_frac`, `race_time` and `run_paces` in
/// `tool/reference/plan_generator/gen_lib.py`. The formulas go back to
/// Daniels and Gilbert, *Oxygen Power* (1979), and the system to Daniels,
/// *Daniels' Running Formula*, 4th ed., Human Kinetics, 2021. What has been
/// checked against which source (oxygen cost, M, T and I paces match;
/// slow easy end and race pace factor open) is in
/// `docs/sources/daniels-vdot.md` and
/// `docs/sources/open-decisions.md` (OD-5, OD-6). The Python reference
/// wins when the two disagree.
library;

import 'dart:math' as math;

/// Fraction of VDOT for the fast end of the easy range.
const double easyFastFraction = 0.70;

/// Fraction of VDOT for the slow end of the easy range.
const double easySlowFraction = 0.62;

/// Fraction of VDOT for threshold pace.
const double thresholdFraction = 0.88;

/// Fraction of VDOT for interval pace.
const double intervalFraction = 0.975;

/// Race pace for brick and race runs is this much slower than an all-out
/// half marathon (reference: "ca. 5 % langsamer als offener HM").
///
/// A heuristic of the reference author with no published source, see
/// `docs/sources/daniels-vdot.md`.
const double racePaceSlowdown = 1.05;

const double _fiveKmMeters = 5000;
const double _halfMarathonMeters = 21097.5;
const double _marathonMeters = 42195;

// Kilometre literals as in the reference, so results match bit for bit.
const double _halfMarathonKm = 21.0975;
const double _marathonKm = 42.195;

/// Oxygen cost in ml/kg/min of running at [metersPerMinute].
double _oxygenCost(double metersPerMinute) =>
    -4.60 +
    0.182258 * metersPerMinute +
    0.000104 * metersPerMinute * metersPerMinute;

/// Fraction of VO2max that can be sustained for [minutes].
double _sustainableFraction(double minutes) =>
    0.8 +
    0.1894393 * math.exp(-0.012778 * minutes) +
    0.2989558 * math.exp(-0.1932605 * minutes);

/// Speed in m/min whose oxygen cost is [vo2] (inverse of [_oxygenCost]).
double _speedForVo2(double vo2) {
  const a = 0.000104;
  const b = 0.182258;
  final c = -(4.60 + vo2);
  return (-b + math.sqrt(b * b - 4 * a * c)) / (2 * a);
}

/// VDOT from a race over [distanceMeters] finished in [timeMinutes].
///
/// Throws [ArgumentError] if either value is not positive.
double vdotFrom(double distanceMeters, double timeMinutes) {
  _checkPositive(distanceMeters, 'distanceMeters');
  _checkPositive(timeMinutes, 'timeMinutes');
  return _oxygenCost(distanceMeters / timeMinutes) /
      _sustainableFraction(timeMinutes);
}

/// Pace in seconds per km when running at [fraction] of [vdot].
///
/// Throws [ArgumentError] if either value is not positive.
double paceForFraction(double vdot, double fraction) {
  _checkPositive(vdot, 'vdot');
  _checkPositive(fraction, 'fraction');
  return 1000 / _speedForVo2(vdot * fraction) * 60;
}

/// Equivalent race time in minutes over [distanceMeters] for [vdot].
///
/// Bisection between 5 and 600 minutes with 80 steps, as in the reference.
/// Throws [ArgumentError] if either value is not positive.
double raceTimeMinutes(double vdot, double distanceMeters) {
  _checkPositive(vdot, 'vdot');
  _checkPositive(distanceMeters, 'distanceMeters');
  var lo = 5.0;
  var hi = 600.0;
  for (var step = 0; step < 80; step++) {
    final mid = (lo + hi) / 2;
    if (vdotFrom(distanceMeters, mid) > vdot) {
      lo = mid;
    } else {
      hi = mid;
    }
  }
  return (lo + hi) / 2;
}

void _checkPositive(double value, String name) {
  if (!(value > 0)) {
    throw ArgumentError.value(value, name, 'must be positive');
  }
}

/// Training paces derived from a VDOT, for example from a 5 km test. All paces are seconds per km.
/// Immutable.
final class RunPaces {
  const RunPaces({
    required this.vdot,
    required this.easyFastSecondsPerKm,
    required this.easySlowSecondsPerKm,
    required this.marathonSecondsPerKm,
    required this.thresholdSecondsPerKm,
    required this.intervalSecondsPerKm,
    required this.racePaceSecondsPerKm,
    required this.halfMarathonSeconds,
    required this.triathlonHalfMarathonSeconds,
  });

  /// Port of `run_paces` from a 5 km test time.
  ///
  /// Throws [ArgumentError] if [fiveKmTime] is not positive.
  factory RunPaces.fromFiveKm(Duration fiveKmTime) {
    final seconds = fiveKmTime.inMicroseconds / Duration.microsecondsPerSecond;
    return RunPaces.fromVdot(vdotFrom(_fiveKmMeters, seconds / 60));
  }

  /// Paces for any [vdot], for example from a race, a test or a goal.
  ///
  /// Throws [ArgumentError] if [vdot] is not positive.
  factory RunPaces.fromVdot(double vdot) {
    _checkPositive(vdot, 'vdot');
    final halfMarathon = raceTimeMinutes(vdot, _halfMarathonMeters) * 60;
    final racePace = halfMarathon / _halfMarathonKm * racePaceSlowdown;
    return RunPaces(
      vdot: vdot,
      easyFastSecondsPerKm: paceForFraction(vdot, easyFastFraction),
      easySlowSecondsPerKm: paceForFraction(vdot, easySlowFraction),
      marathonSecondsPerKm:
          raceTimeMinutes(vdot, _marathonMeters) * 60 / _marathonKm,
      thresholdSecondsPerKm: paceForFraction(vdot, thresholdFraction),
      intervalSecondsPerKm: paceForFraction(vdot, intervalFraction),
      racePaceSecondsPerKm: racePace,
      halfMarathonSeconds: halfMarathon,
      triathlonHalfMarathonSeconds: racePace * _halfMarathonKm,
    );
  }

  final double vdot;

  /// Fast end of the easy range, 70 % of VDOT.
  final double easyFastSecondsPerKm;

  /// Slow end of the easy range, 62 % of VDOT.
  final double easySlowSecondsPerKm;

  /// Marathon pace: equivalent marathon race time per km.
  ///
  /// Not in `run_paces`; derived with the ported [raceTimeMinutes], which is
  /// how Daniels defines M pace.
  final double marathonSecondsPerKm;

  /// Threshold pace, 88 % of VDOT.
  final double thresholdSecondsPerKm;

  /// Interval pace, 97.5 % of VDOT.
  final double intervalSecondsPerKm;

  /// Brick and race run pace: half marathon pace plus 5 % (`r` in the
  /// reference). This is not Daniels' repetition pace.
  final double racePaceSecondsPerKm;

  /// Equivalent all-out half marathon time in seconds.
  final double halfMarathonSeconds;

  /// Half marathon time at [racePaceSecondsPerKm], in seconds.
  final double triathlonHalfMarathonSeconds;

  @override
  bool operator ==(Object other) =>
      other is RunPaces &&
      other.vdot == vdot &&
      other.easyFastSecondsPerKm == easyFastSecondsPerKm &&
      other.easySlowSecondsPerKm == easySlowSecondsPerKm &&
      other.marathonSecondsPerKm == marathonSecondsPerKm &&
      other.thresholdSecondsPerKm == thresholdSecondsPerKm &&
      other.intervalSecondsPerKm == intervalSecondsPerKm &&
      other.racePaceSecondsPerKm == racePaceSecondsPerKm &&
      other.halfMarathonSeconds == halfMarathonSeconds &&
      other.triathlonHalfMarathonSeconds == triathlonHalfMarathonSeconds;

  @override
  int get hashCode => Object.hash(
    vdot,
    easyFastSecondsPerKm,
    easySlowSecondsPerKm,
    marathonSecondsPerKm,
    thresholdSecondsPerKm,
    intervalSecondsPerKm,
    racePaceSecondsPerKm,
    halfMarathonSeconds,
    triathlonHalfMarathonSeconds,
  );
}
