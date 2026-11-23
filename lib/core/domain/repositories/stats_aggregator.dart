import '../entities/measurement.dart';
import '../entities/stats.dart';
import '../entities/user_profile.dart';

/// Computes moving averages, medians, weekly/monthly stats, EWMA trends, and insights.
abstract interface class StatsAggregator {
  List<MovingAveragePoint> computeMovingAverage(
    List<RawMeasurementData> measurements, {
    required int windowDays,
  });

  double? computeMedian(List<double> values);

  WeeklyStatData computeWeeklyStat(
    List<MeasurementWithMetrics> items, {
    required DateTime periodStart,
    WeeklyStatData? previousWeek,
  });

  MonthlyStatData computeMonthlyStat(
    List<MeasurementWithMetrics> items, {
    required DateTime periodStart,
    required UserProfile user,
    MonthlyStatData? previousMonth,
  });

  List<TrendPoint> computeEwmaTrend(
    List<MeasurementWithMetrics> items, {
    double tauDays = 5.0,
  });

  List<String> generateInsights(
    List<MeasurementWithMetrics> items,
    UserProfile user,
  );
}
