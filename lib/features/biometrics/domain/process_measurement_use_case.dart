import '../../../core/domain/entities/measurement.dart';
import '../../../core/domain/entities/stats.dart';
import '../../../core/domain/repositories/biometrics_calculator.dart';
import '../../../core/domain/repositories/measurement_repository.dart';
import '../../../core/domain/repositories/stats_aggregator.dart';
import '../../../core/domain/repositories/user_repository.dart';
import '../../../core/errors/app_exception.dart';

/// Orchestrates user lookup, BIA metric calculation, weekly/monthly stats
/// aggregation, and atomic persistence for a new scale measurement.
class ProcessMeasurementUseCase {
  const ProcessMeasurementUseCase({
    required this.userRepository,
    required this.measurementRepository,
    required this.calculator,
    required this.statsAggregator,
  });

  final UserRepository userRepository;
  final MeasurementRepository measurementRepository;
  final BiometricsCalculator calculator;
  final StatsAggregator statsAggregator;

  Future<MeasurementWithMetrics> execute(RawMeasurementData raw) async {
    final user = await userRepository.getUser(raw.userId);
    if (user == null) {
      throw ValidationException('User ${raw.userId} not found.');
    }

    final metrics = calculator.calculate(raw: raw, user: user);
    final newItem = MeasurementWithMetrics(raw: raw, metrics: metrics);

    final ts = raw.timestamp.toUtc();
    final weekStart = DateTime.utc(ts.year, ts.month, ts.day - (ts.weekday - 1));
    final weekEnd = DateTime.utc(
      weekStart.year,
      weekStart.month,
      weekStart.day + 7,
    ).subtract(const Duration(milliseconds: 1));
    final existingWeekItems = await measurementRepository.getInRange(
      raw.userId,
      weekStart,
      weekEnd,
    );
    final weekItems = <MeasurementWithMetrics>[...existingWeekItems, newItem];

    final weeklyHistory = await measurementRepository.getWeeklyStats(
      raw.userId,
      limit: 12,
    );
    WeeklyStatData? previousWeek;
    for (final stat in weeklyHistory) {
      if (stat.periodStart.isBefore(weekStart)) {
        previousWeek = stat;
        break;
      }
    }

    final weeklyStat = statsAggregator.computeWeeklyStat(
      weekItems,
      periodStart: weekStart,
      previousWeek: previousWeek,
    );

    final monthStart = DateTime.utc(ts.year, ts.month, 1);
    final monthEnd = DateTime.utc(
      ts.year,
      ts.month + 1,
      1,
    ).subtract(const Duration(milliseconds: 1));
    final existingMonthItems = await measurementRepository.getInRange(
      raw.userId,
      monthStart,
      monthEnd,
    );
    final monthItems = <MeasurementWithMetrics>[...existingMonthItems, newItem];

    final monthlyHistory = await measurementRepository.getMonthlyStats(
      raw.userId,
      limit: 12,
    );
    MonthlyStatData? previousMonth;
    for (final stat in monthlyHistory) {
      if (stat.periodStart.isBefore(monthStart)) {
        previousMonth = stat;
        break;
      }
    }

    final monthlyStat = statsAggregator.computeMonthlyStat(
      monthItems,
      periodStart: monthStart,
      user: user,
      previousMonth: previousMonth,
    );

    final measurementId = await measurementRepository.saveMeasurement(
      raw,
      metrics,
      weeklyStat: weeklyStat,
      monthlyStat: monthlyStat,
    );

    return MeasurementWithMetrics(
      raw: raw.copyWith(id: measurementId),
      metrics: metrics.copyWith(measurementId: measurementId),
    );
  }
}
