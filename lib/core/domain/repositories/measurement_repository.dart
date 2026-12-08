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

  /// Returns all measurements for [userId] ordered newest-first.
  Future<List<MeasurementWithMetrics>> getAllForUser(int userId);

  /// Deletes a single measurement (and its cascaded calculated metrics).
  Future<void> deleteMeasurement(int measurementId);

  /// Moves a measurement from its current user to [targetUserId].
  Future<void> reassignMeasurement(int measurementId, int targetUserId);

  /// Atomically replaces all calculated metrics and cached weekly/monthly stats
  /// for [userId] after history edits, deletes, or profile recalculations.
  Future<void> replaceUserCalculatedData({
    required int userId,
    required Map<int, CalculatedMetricsData> metricsByMeasurementId,
    required List<WeeklyStatData> weeklyStats,
    required List<MonthlyStatData> monthlyStats,
  });
}
