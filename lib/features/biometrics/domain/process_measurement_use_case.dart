import '../../../core/domain/entities/measurement.dart';
import '../../../core/domain/entities/stats.dart';
import '../../../core/domain/repositories/biometrics_calculator.dart';
import '../../../core/domain/repositories/measurement_repository.dart';
import '../../../core/domain/repositories/stats_aggregator.dart';
import '../../../core/domain/repositories/user_repository.dart';
import '../../../core/errors/app_exception.dart';

/// Orchestrates user lookup, BIA metric calculation, local-time weekly/monthly
/// stats aggregation, history recalculation, and atomic persistence.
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

  /// Computes the Monday 00:00 calendar boundary for [timestamp] in local time,
  /// represented as a UTC date key (`DateTime.utc(y, m, d)`).
  static DateTime localWeekStart(DateTime timestamp) {
    final local = timestamp.toLocal();
    final monday = DateTime(local.year, local.month, local.day - (local.weekday - 1));
    return DateTime.utc(monday.year, monday.month, monday.day);
  }

  /// Computes the 1st-of-month 00:00 calendar boundary for [timestamp] in local
  /// time, represented as a UTC date key (`DateTime.utc(y, m, 1)`).
  static DateTime localMonthStart(DateTime timestamp) {
    final local = timestamp.toLocal();
    return DateTime.utc(local.year, local.month, 1);
  }

  Future<MeasurementWithMetrics> execute(RawMeasurementData raw) async {
    final user = await userRepository.getUser(raw.userId);
    if (user == null) {
      throw ValidationException('User ${raw.userId} not found.');
    }

    final metrics = calculator.calculate(raw: raw, user: user);
    final newItem = MeasurementWithMetrics(raw: raw, metrics: metrics);

    final local = raw.timestamp.toLocal();
    final weekStart = localWeekStart(raw.timestamp);
    final weekStartLocal = DateTime(
      local.year,
      local.month,
      local.day - (local.weekday - 1),
    );
    final weekEndLocal = DateTime(
      weekStartLocal.year,
      weekStartLocal.month,
      weekStartLocal.day + 7,
    ).subtract(const Duration(milliseconds: 1));
    final existingWeekItems = await measurementRepository.getInRange(
      raw.userId,
      weekStartLocal.toUtc(),
      weekEndLocal.toUtc(),
    );
    final weekItems = <MeasurementWithMetrics>[...existingWeekItems, newItem];

    final weeklyHistory = await measurementRepository.getWeeklyStats(
      raw.userId,
      limit: 24,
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

    final monthStart = localMonthStart(raw.timestamp);
    final monthStartLocal = DateTime(local.year, local.month, 1);
    final monthEndLocal = DateTime(
      local.year,
      local.month + 1,
      1,
    ).subtract(const Duration(milliseconds: 1));
    final existingMonthItems = await measurementRepository.getInRange(
      raw.userId,
      monthStartLocal.toUtc(),
      monthEndLocal.toUtc(),
    );
    final monthItems = <MeasurementWithMetrics>[...existingMonthItems, newItem];

    final monthlyHistory = await measurementRepository.getMonthlyStats(
      raw.userId,
      limit: 24,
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

    // If this measurement was inserted backdated (before an existing newer week/month),
    // recalculate all cached WoW/MoM deltas so downstream periods remain consistent.
    final hasNewerWeek = weeklyHistory.any((s) => s.periodStart.isAfter(weekStart));
    final hasNewerMonth =
        monthlyHistory.any((s) => s.periodStart.isAfter(monthStart));
    if (hasNewerWeek || hasNewerMonth) {
      await recalculateUserHistory(raw.userId);
    }

    return MeasurementWithMetrics(
      raw: raw.copyWith(id: measurementId),
      metrics: metrics.copyWith(measurementId: measurementId),
    );
  }

  /// Recalculates all BIA metrics and every Weekly/Monthly stat (including all
  /// WoW/MoM deltas) for [userId] from scratch.
  Future<int> recalculateUserHistory(int userId) async {
    final user = await userRepository.getUser(userId);
    if (user == null) {
      throw ValidationException('User $userId not found.');
    }

    final allNewestFirst = await measurementRepository.getAllForUser(userId);
    final chronological = allNewestFirst.reversed.toList(growable: false);

    final metricsById = <int, CalculatedMetricsData>{};
    final recalculatedItems = <MeasurementWithMetrics>[];

    for (final item in chronological) {
      final id = item.raw.id;
      final metrics = calculator.calculate(raw: item.raw, user: user);
      if (id != null) {
        metricsById[id] = metrics.copyWith(measurementId: id);
      }
      recalculatedItems.add(
        MeasurementWithMetrics(
          raw: item.raw,
          metrics: id != null ? metrics.copyWith(measurementId: id) : metrics,
        ),
      );
    }

    final byWeek = <DateTime, List<MeasurementWithMetrics>>{};
    final byMonth = <DateTime, List<MeasurementWithMetrics>>{};
    for (final item in recalculatedItems) {
      final ws = localWeekStart(item.raw.timestamp);
      byWeek.putIfAbsent(ws, () => <MeasurementWithMetrics>[]).add(item);
      final ms = localMonthStart(item.raw.timestamp);
      byMonth.putIfAbsent(ms, () => <MeasurementWithMetrics>[]).add(item);
    }

    final sortedWeeks = byWeek.keys.toList()..sort();
    final weeklyStats = <WeeklyStatData>[];
    WeeklyStatData? prevWeek;
    for (final ws in sortedWeeks) {
      final stat = statsAggregator.computeWeeklyStat(
        byWeek[ws]!,
        periodStart: ws,
        previousWeek: prevWeek,
      );
      weeklyStats.add(stat);
      prevWeek = stat;
    }

    final sortedMonths = byMonth.keys.toList()..sort();
    final monthlyStats = <MonthlyStatData>[];
    MonthlyStatData? prevMonth;
    for (final ms in sortedMonths) {
      final stat = statsAggregator.computeMonthlyStat(
        byMonth[ms]!,
        periodStart: ms,
        user: user,
        previousMonth: prevMonth,
      );
      monthlyStats.add(stat);
      prevMonth = stat;
    }

    await measurementRepository.replaceUserCalculatedData(
      userId: userId,
      metricsByMeasurementId: metricsById,
      weeklyStats: weeklyStats,
      monthlyStats: monthlyStats,
    );
    return recalculatedItems.length;
  }

  /// Deletes [measurementId] and recalculates [userId]'s weekly & monthly stats.
  Future<void> deleteMeasurementAndRecalculate({
    required int measurementId,
    required int userId,
  }) async {
    await measurementRepository.deleteMeasurement(measurementId);
    await recalculateUserHistory(userId);
  }

  /// Reassigns [measurementId] from [fromUserId] to [toUserId] and recalculates
  /// BIA metrics and period stats for both users.
  Future<void> reassignMeasurementAndRecalculate({
    required int measurementId,
    required int fromUserId,
    required int toUserId,
  }) async {
    await measurementRepository.reassignMeasurement(measurementId, toUserId);
    await recalculateUserHistory(fromUserId);
    if (toUserId != fromUserId) {
      await recalculateUserHistory(toUserId);
    }
  }
}
