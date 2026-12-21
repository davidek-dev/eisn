import '../domain/body_and_sleep.dart';
import '../domain/health_workout.dart';

/// Whether Health Connect can be used on this phone.
enum HealthAvailability {
  /// Not on this platform or phone, for example iOS, an Android older than
  /// 9, or a work profile. The integration is hidden.
  unavailable,

  /// The Health Connect app is missing or too old. Android 13 and lower.
  updateRequired,

  /// Ready to use.
  available,
}

/// Read access to the health data other apps share through Health
/// Connect. Read only: eisn. never writes health data.
///
/// An interface so the app and tests do not depend on the plugin.
abstract interface class HealthDataSource {
  Future<HealthAvailability> availability();

  /// Whether the user has allowed reading workouts, the one permission
  /// everything else builds on.
  Future<bool> hasWorkoutAccess();

  /// Shows the system permission dialog. True when at least the workout
  /// permission was granted.
  Future<bool> requestAccess();

  /// Opens the store page of Health Connect. Does nothing where
  /// [HealthAvailability.updateRequired] cannot occur.
  Future<void> openInstall();

  /// Workouts that started in [from] (inclusive) to [to] (exclusive),
  /// earliest first, with distance and average heart rate where shared.
  Future<List<HealthWorkout>> workouts({
    required DateTime from,
    required DateTime to,
  });

  /// Weight measurements in the range, earliest first.
  Future<List<WeightSample>> weights({
    required DateTime from,
    required DateTime to,
  });

  /// Body fat measurements in the range, earliest first.
  Future<List<BodyFatSample>> bodyFat({
    required DateTime from,
    required DateTime to,
  });

  /// Sleep sessions that ended in the range, earliest first.
  Future<List<SleepSession>> sleep({
    required DateTime from,
    required DateTime to,
  });
}
