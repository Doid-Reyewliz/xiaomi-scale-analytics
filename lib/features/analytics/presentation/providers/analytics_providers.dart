import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/domain/entities/enums.dart';
import '../../../../core/domain/entities/measurement.dart';
import '../../../../core/domain/entities/stats.dart';
import '../../../../core/domain/entities/user_profile.dart';
import '../../../../core/domain/providers/core_providers.dart';
import '../../../dashboard/presentation/providers/dashboard_providers.dart';
import '../../../profile/presentation/providers/user_providers.dart';

/// Holds the active analytics granularity ([ReportPeriod.weekly] or [ReportPeriod.monthly]).
class AnalyticsPeriodNotifier extends Notifier<ReportPeriod> {
  @override
  ReportPeriod build() => ReportPeriod.weekly;

  void setPeriod(ReportPeriod period) {
    state = period;
  }
}

final analyticsPeriodProvider =
    NotifierProvider<AnalyticsPeriodNotifier, ReportPeriod>(
  AnalyticsPeriodNotifier.new,
);

/// Aggregated analytics view model for [AnalyticsScreen].
class AnalyticsViewData {
  const AnalyticsViewData({
    required this.user,
    required this.items,
    required this.movingAverage,
    this.weeklyStat,
    this.monthlyStat,
    required this.insights,
  });

  final UserProfile user;
  final List<MeasurementWithMetrics> items;
  final List<MovingAveragePoint> movingAverage;
  final WeeklyStatData? weeklyStat;
  final MonthlyStatData? monthlyStat;
  final List<String> insights;
}

/// Loads measurements, moving averages, weekly/monthly summaries, and insights
/// for the active user and selected [ReportPeriod].
final analyticsDataProvider = FutureProvider<AnalyticsViewData?>((ref) async {
  final activeUserAsync = ref.watch(activeUserProvider);
  if (activeUserAsync.hasError) {
    Error.throwWithStackTrace(
      activeUserAsync.error!,
      activeUserAsync.stackTrace ?? StackTrace.current,
    );
  }
  if (activeUserAsync.isLoading && !activeUserAsync.hasValue) {
    await ref.watch(usersStreamProvider.future);
    return null;
  }
  final user = activeUserAsync.asData?.value;
  if (user == null || user.id == null) return null;

  // Re-evaluate automatically when a new measurement arrives.
  ref.watch(latestMeasurementProvider);
  final period = ref.watch(analyticsPeriodProvider);

  final repo = ref.watch(measurementRepositoryProvider);
  final statsAggregator = ref.watch(statsAggregatorProvider);

  final allItems = await repo.getInRange(
    user.id!,
    DateTime.utc(1970, 1, 1),
    DateTime.now().toUtc().add(const Duration(days: 365)),
  );

  if (allItems.isEmpty) {
    return AnalyticsViewData(
      user: user,
      items: const <MeasurementWithMetrics>[],
      movingAverage: const <MovingAveragePoint>[],
      insights: const <String>[],
    );
  }

  final sorted = List<MeasurementWithMetrics>.from(allItems)
    ..sort((a, b) => a.raw.timestamp.compareTo(b.raw.timestamp));

  final latestTs = sorted.last.raw.timestamp.toUtc();
  final windowDays = period == ReportPeriod.weekly ? 7 : 30;
  final movingAverage = statsAggregator.computeMovingAverage(
    sorted.map((item) => item.raw).toList(growable: false),
    windowDays: windowDays,
  );

  final currentWeekStart = DateTime.utc(
    latestTs.year,
    latestTs.month,
    latestTs.day - (latestTs.weekday - 1),
  );
  final prevWeekStart = currentWeekStart.subtract(const Duration(days: 7));
  final currentWeekItems = sorted
      .where(
        (m) =>
            !m.raw.timestamp.toUtc().isBefore(currentWeekStart) &&
            m.raw.timestamp.toUtc().isBefore(
                  currentWeekStart.add(const Duration(days: 7)),
                ),
      )
      .toList(growable: false);
  final prevWeekItems = sorted
      .where(
        (m) =>
            !m.raw.timestamp.toUtc().isBefore(prevWeekStart) &&
            m.raw.timestamp.toUtc().isBefore(currentWeekStart),
      )
      .toList(growable: false);

  final prevWeekStat = prevWeekItems.isEmpty
      ? null
      : statsAggregator.computeWeeklyStat(
          prevWeekItems,
          periodStart: prevWeekStart,
        );
  final weeklyStat = currentWeekItems.isEmpty
      ? null
      : statsAggregator.computeWeeklyStat(
          currentWeekItems,
          periodStart: currentWeekStart,
          previousWeek: prevWeekStat,
        );

  final currentMonthStart = DateTime.utc(latestTs.year, latestTs.month, 1);
  final nextMonthStart = DateTime.utc(
    currentMonthStart.year,
    currentMonthStart.month + 1,
    1,
  );
  final prevMonthStart = DateTime.utc(
    currentMonthStart.year,
    currentMonthStart.month - 1,
    1,
  );

  final currentMonthItems = sorted
      .where(
        (m) =>
            !m.raw.timestamp.toUtc().isBefore(currentMonthStart) &&
            m.raw.timestamp.toUtc().isBefore(nextMonthStart),
      )
      .toList(growable: false);
  final prevMonthItems = sorted
      .where(
        (m) =>
            !m.raw.timestamp.toUtc().isBefore(prevMonthStart) &&
            m.raw.timestamp.toUtc().isBefore(currentMonthStart),
      )
      .toList(growable: false);

  final prevMonthStat = prevMonthItems.isEmpty
      ? null
      : statsAggregator.computeMonthlyStat(
          prevMonthItems,
          periodStart: prevMonthStart,
          user: user,
        );
  final monthlyStat = currentMonthItems.isEmpty
      ? null
      : statsAggregator.computeMonthlyStat(
          currentMonthItems,
          periodStart: currentMonthStart,
          user: user,
          previousMonth: prevMonthStat,
        );

  final insights = statsAggregator.generateInsights(sorted, user);

  return AnalyticsViewData(
    user: user,
    items: sorted,
    movingAverage: movingAverage,
    weeklyStat: weeklyStat,
    monthlyStat: monthlyStat,
    insights: insights,
  );
});
