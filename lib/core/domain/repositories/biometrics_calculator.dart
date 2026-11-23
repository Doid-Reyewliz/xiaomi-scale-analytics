import '../entities/enums.dart';
import '../entities/measurement.dart';
import '../entities/user_profile.dart';

/// Calculates BIA body composition metrics and evaluates physiological norms.
abstract interface class BiometricsCalculator {
  CalculatedMetricsData calculate({
    required RawMeasurementData raw,
    required UserProfile user,
  });

  NormStatus evaluateNorm(MetricType type, double value, UserProfile user);
}
