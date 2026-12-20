import 'package:eisn/features/plan/domain/pace_model.dart';
import 'package:flutter_test/flutter_test.dart';

// Expected values were produced by running the Python reference
// (`tool/reference/plan_generator/gen_lib.py`) with CPython 3.14:
// `vdot_from`, `pace_for_frac`, `race_time` and `run_paces`.

const _tolerance = 1e-9;

void main() {
  group('vdotFrom', () {
    test('matches the reference for 5 km in 20:00', () {
      expect(vdotFrom(5000, 20), closeTo(49.806233428066335, _tolerance));
    });

    test('matches the reference for 10 km in 45:00', () {
      expect(vdotFrom(10000, 45), closeTo(45.26300308121324, _tolerance));
    });

    test('matches the reference for a marathon in 3:30:00', () {
      expect(vdotFrom(42195, 210), closeTo(44.55353056213261, _tolerance));
    });

    test('rejects non-positive distance or time', () {
      expect(() => vdotFrom(0, 20), throwsArgumentError);
      expect(() => vdotFrom(5000, 0), throwsArgumentError);
      expect(() => vdotFrom(-1, 20), throwsArgumentError);
    });
  });

  group('paceForFraction', () {
    test('VDOT 50 gives threshold about 4:15/km', () {
      final pace = paceForFraction(50, thresholdFraction);
      expect(pace, closeTo(255.19714141950425, _tolerance));
      expect(pace.round(), 255); // 4:15
    });

    test('VDOT 50 gives interval about 3:55/km', () {
      final pace = paceForFraction(50, intervalFraction);
      expect(pace, closeTo(234.85734260699257, _tolerance));
      expect(pace.round(), 235); // 3:55
    });

    test('rejects non-positive VDOT or fraction', () {
      expect(() => paceForFraction(0, 0.88), throwsArgumentError);
      expect(() => paceForFraction(50, 0), throwsArgumentError);
    });
  });

  group('raceTimeMinutes', () {
    test('matches the reference for VDOT 50', () {
      expect(raceTimeMinutes(50, 5000), closeTo(19.93368040546421, 1e-9));
      expect(raceTimeMinutes(50, 10000), closeTo(41.32672748895298, 1e-9));
      expect(raceTimeMinutes(50, 21097.5), closeTo(91.51995115519165, 1e-9));
      expect(raceTimeMinutes(50, 42195), closeTo(190.66236258585786, 1e-9));
    });

    test('is the inverse of vdotFrom', () {
      final minutes = raceTimeMinutes(50, 10000);
      expect(vdotFrom(10000, minutes), closeTo(50, 1e-9));
    });

    test('rejects non-positive VDOT or distance', () {
      expect(() => raceTimeMinutes(0, 5000), throwsArgumentError);
      expect(() => raceTimeMinutes(50, 0), throwsArgumentError);
    });
  });

  group('RunPaces.fromFiveKm', () {
    // (5 km seconds, vdot, easy fast, easy slow, threshold, interval,
    //  race pace, half marathon seconds, triathlon half marathon seconds)
    const cases =
        <(int, double, double, double, double, double, double, double, double)>[
          (
            18 * 60,
            56.319480966731284,
            278.89394654923836,
            307.5283350254052,
            231.73640711918614,
            213.25501490976964,
            246.51407912952277,
            4953.172175652482,
            5200.830784435107,
          ),
          (
            20 * 60,
            49.806233428066335,
            307.9087927286939,
            339.31575382032736,
            256.00058610898157,
            235.5977338716497,
            274.21066362847284,
            5509.675691334958,
            5785.159475901706,
          ),
          (
            22 * 60 + 30,
            43.38150323525253,
            343.8737576012137,
            378.59412113353955,
            286.226279261035,
            263.4809219529317,
            308.9055413093812,
            6206.794912166352,
            6517.13465777467,
          ),
          (
            25 * 60,
            38.30936290766015,
            379.48409610572094,
            417.3481298015919,
            316.323899239754,
            291.3052505441301,
            343.58346770708164,
            6903.573533285861,
            7248.752209950155,
          ),
          (
            30 * 60,
            30.82197992450007,
            449.59167576560424,
            493.24023094416384,
            376.09449738626546,
            346.74568246253307,
            412.56188570435717,
            8289.547032045404,
            8704.024383647675,
          ),
          (
            36 * 60,
            24.698814550749244,
            531.7501732556614,
            581.4889867878883,
            447.0474395549065,
            412.8906102791247,
            494.2092170651257,
            9930.075197172848,
            10426.57895703149,
          ),
        ];

    for (final (seconds, vdot, eFast, eSlow, t, i, race, hm, triHm) in cases) {
      test('matches run_paces for a 5 km in ${seconds}s', () {
        final paces = RunPaces.fromFiveKm(Duration(seconds: seconds));
        expect(paces.vdot, closeTo(vdot, _tolerance));
        expect(paces.easyFastSecondsPerKm, closeTo(eFast, _tolerance));
        expect(paces.easySlowSecondsPerKm, closeTo(eSlow, _tolerance));
        expect(paces.thresholdSecondsPerKm, closeTo(t, _tolerance));
        expect(paces.intervalSecondsPerKm, closeTo(i, _tolerance));
        // Bisection results: compare with a slightly looser tolerance.
        expect(paces.racePaceSecondsPerKm, closeTo(race, 1e-7));
        expect(paces.halfMarathonSeconds, closeTo(hm, 1e-7));
        expect(paces.triathlonHalfMarathonSeconds, closeTo(triHm, 1e-7));
      });
    }

    test('marathon pace is the marathon race time per km', () {
      final paces = RunPaces.fromFiveKm(const Duration(minutes: 20));
      // gen_lib.race_time(vdot, 42195) for a 20:00 5 km, run in Python.
      const marathonMinutes = 191.28645901475744;
      expect(
        paces.marathonSecondsPerKm,
        closeTo(marathonMinutes * 60 / 42.195, 1e-7),
      );
    });

    test('paces are ordered from fast to slow', () {
      final p = RunPaces.fromFiveKm(const Duration(minutes: 25));
      expect(p.intervalSecondsPerKm, lessThan(p.thresholdSecondsPerKm));
      expect(p.thresholdSecondsPerKm, lessThan(p.marathonSecondsPerKm));
      expect(p.marathonSecondsPerKm, lessThan(p.easyFastSecondsPerKm));
      expect(p.easyFastSecondsPerKm, lessThan(p.easySlowSecondsPerKm));
    });

    test('has value equality', () {
      final a = RunPaces.fromFiveKm(const Duration(minutes: 22));
      final b = RunPaces.fromFiveKm(const Duration(minutes: 22));
      final c = RunPaces.fromFiveKm(const Duration(minutes: 23));
      expect(a, b);
      expect(a.hashCode, b.hashCode);
      expect(a, isNot(c));
    });

    test('rejects a non-positive 5 km time', () {
      expect(() => RunPaces.fromFiveKm(Duration.zero), throwsArgumentError);
    });
  });
}
