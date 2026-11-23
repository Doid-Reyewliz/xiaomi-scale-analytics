import '../entities/measurement.dart';
import '../entities/stats.dart';

/// Persistence contract for measurements, calculated metrics, and cached stats.
abstract interface class MeasurementRepository {
  Future<int> saveMeasurement(
    RawMeasurementData raw,
    CalculatedMetricsData metrics, {
    WeeklyStatData? weeklyStat,
    MonthlyStatData? monthlyStat,
  });

  Stream<MeasurementWithMetrics?> watchLatest(int userId);

  Future<List<MeasurementWithMetrics>> getInRange(
    int userId,
    DateTime start,
    DateTime end,
  );

  Future<List<WeeklyStatData>> getWeeklyStats(int userId, {int limit = 12});

  Future<List<MonthlyStatData>> getMonthlyStats(int userId, {int limit = 12});
}
