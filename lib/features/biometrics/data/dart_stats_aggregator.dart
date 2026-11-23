import 'dart:math' as math;

import '../../../core/domain/entities/measurement.dart';
import '../../../core/domain/entities/stats.dart';
import '../../../core/domain/entities/user_profile.dart';
import '../../../core/domain/repositories/stats_aggregator.dart';
import '../../../core/errors/app_exception.dart';

/// Pure-Dart statistical aggregator for calendar-windowed moving averages,
/// medians, weekly/monthly summaries, time-aware EWMA trends, and insights.
class DartStatsAggregator implements StatsAggregator {
  const DartStatsAggregator();

  @override
  List<MovingAveragePoint> computeMovingAverage(
    List<RawMeasurementData> measurements, {
    required int windowDays,
  }) {
    if (windowDays < 0) {
      throw const ValidationException('windowDays must be non-negative.');
    }
    if (measurements.isEmpty) {
      return const <MovingAveragePoint>[];
    }
    for (final m in measurements) {
      _requireFinite(m.weightKg, 'weightKg');
    }

    final sorted = List<RawMeasurementData>.of(measurements)
      ..sort((a, b) => a.timestamp.compareTo(b.timestamp));

    final result = <MovingAveragePoint>[];
    var left = 0;
    var windowSum = 0.0;

    for (var right = 0; right < sorted.length; right++) {
      final current = sorted[right];
      windowSum += current.weightKg;
      final windowStart = current.timestamp.subtract(Duration(days: windowDays));

      while (left <= right &&
          sorted[left].timestamp.isBefore(windowStart)) {
        windowSum -= sorted[left].weightKg;
        left++;
      }

      final count = right - left + 1;
      result.add(
        MovingAveragePoint(
          timestamp: current.timestamp,
          rawWeightKg: current.weightKg,
          movingAvgKg: windowSum / count,
        ),
      );
    }

    return result;
  }

  @override
  double? computeMedian(List<double> values) {
    if (values.isEmpty) {
      return null;
    }
    final sorted = List<double>.of(values)..sort();
    final mid = sorted.length ~/ 2;
    if (sorted.length.isOdd) {
      return sorted[mid];
    }
    return (sorted[mid - 1] + sorted[mid]) / 2.0;
  }

  @override
  WeeklyStatData computeWeeklyStat(
    List<MeasurementWithMetrics> items, {
    required DateTime periodStart,
    WeeklyStatData? previousWeek,
  }) {
    if (items.isEmpty) {
      throw const ValidationException(
        'Cannot compute weekly stats from an empty measurement list.',
      );
    }

    final weights = <double>[];
    var weightSum = 0.0;
    var minWeight = double.infinity;
    var maxWeight = double.negativeInfinity;

    var bodyFatSum = 0.0;
    var bodyFatCount = 0;
    var muscleSum = 0.0;
    var muscleCount = 0;

    for (final item in items) {
      final w = _requireFinite(item.raw.weightKg, 'weightKg');
      weights.add(w);
      weightSum += w;
      if (w < minWeight) minWeight = w;
      if (w > maxWeight) maxWeight = w;

      final m = item.metrics;
      if (m != null) {
        bodyFatSum += m.bodyFatPct;
        bodyFatCount++;
        muscleSum += m.muscleMassKg;
        muscleCount++;
      }
    }

    final avgWeight = weightSum / items.length;
    final medianWeight = computeMedian(weights)!;
    final deltaFromPrevWeekKg = previousWeek == null
        ? null
        : avgWeight - previousWeek.avgWeightKg;

    return WeeklyStatData(
      userId: items.first.raw.userId,
      periodStart: periodStart,
      avgWeightKg: avgWeight,
      minWeightKg: minWeight,
      maxWeightKg: maxWeight,
      medianWeightKg: medianWeight,
      deltaFromPrevWeekKg: deltaFromPrevWeekKg,
      avgBodyFatPct: bodyFatCount == 0 ? null : bodyFatSum / bodyFatCount,
      avgMuscleMassKg: muscleCount == 0 ? null : muscleSum / muscleCount,
      measurementCount: items.length,
    );
  }

  @override
  MonthlyStatData computeMonthlyStat(
    List<MeasurementWithMetrics> items, {
    required DateTime periodStart,
    required UserProfile user,
    MonthlyStatData? previousMonth,
  }) {
    if (items.isEmpty) {
      throw const ValidationException(
        'Cannot compute monthly stats from an empty measurement list.',
      );
    }

    _requireFinite(user.targetWeightKg, 'user.targetWeightKg');

    final sorted = List<MeasurementWithMetrics>.of(items)
      ..sort((a, b) => a.raw.timestamp.compareTo(b.raw.timestamp));

    final weights = <double>[];
    var weightSum = 0.0;
    var minWeight = double.infinity;
    var maxWeight = double.negativeInfinity;

    for (final item in sorted) {
      final w = _requireFinite(item.raw.weightKg, 'weightKg');
      weights.add(w);
      weightSum += w;
      if (w < minWeight) minWeight = w;
      if (w > maxWeight) maxWeight = w;
    }

    final avgWeight = weightSum / sorted.length;
    final medianWeight = computeMedian(weights)!;
    final deltaFromPrevMonthKg = previousMonth == null
        ? null
        : avgWeight - previousMonth.avgWeightKg;

    final withMetrics = sorted
        .where((MeasurementWithMetrics e) => e.metrics != null)
        .toList();
    double? fatChangeKg;
    double? muscleChangeKg;
    if (withMetrics.length >= 2) {
      final fatSeries = withMetrics
          .map(
            (MeasurementWithMetrics e) => (
              timestamp: e.raw.timestamp,
              value: e.raw.weightKg * (e.metrics!.bodyFatPct / 100.0),
            ),
          )
          .toList();
      final muscleSeries = withMetrics
          .map(
            (MeasurementWithMetrics e) => (
              timestamp: e.raw.timestamp,
              value: e.metrics!.muscleMassKg,
            ),
          )
          .toList();

      final smoothedFat = _computeEwmaValues(fatSeries, tauDays: 5.0);
      final smoothedMuscle = _computeEwmaValues(muscleSeries, tauDays: 5.0);
      fatChangeKg = smoothedFat.last - smoothedFat.first;
      muscleChangeKg = smoothedMuscle.last - smoothedMuscle.first;
    }

    final weightTrend = computeEwmaTrend(sorted, tauDays: 5.0);
    final currentSmoothedWeight = weightTrend.last.ewmaWeightKg;
    final startWeight =
        previousMonth?.avgWeightKg ?? sorted.first.raw.weightKg;
    final totalDeltaToTarget = startWeight - user.targetWeightKg;

    final double goalAchievementPct;
    if (totalDeltaToTarget.abs() < 1e-6) {
      goalAchievementPct =
          (currentSmoothedWeight - user.targetWeightKg).abs() < 1e-6
          ? 100.0
          : 0.0;
    } else {
      final progress =
          ((startWeight - currentSmoothedWeight) / totalDeltaToTarget) * 100.0;
      goalAchievementPct = progress.clamp(0.0, 100.0).toDouble();
    }

    return MonthlyStatData(
      userId: sorted.first.raw.userId,
      periodStart: periodStart,
      avgWeightKg: avgWeight,
      minWeightKg: minWeight,
      maxWeightKg: maxWeight,
      medianWeightKg: medianWeight,
      deltaFromPrevMonthKg: deltaFromPrevMonthKg,
      fatChangeKg: fatChangeKg,
      muscleChangeKg: muscleChangeKg,
      goalAchievementPct: goalAchievementPct,
      measurementCount: sorted.length,
    );
  }

  @override
  List<TrendPoint> computeEwmaTrend(
    List<MeasurementWithMetrics> items, {
    double tauDays = 5.0,
  }) {
    if (tauDays <= 0 || !tauDays.isFinite) {
      throw const ValidationException('tauDays must be a finite positive value.');
    }
    if (items.isEmpty) {
      return const <TrendPoint>[];
    }
    for (final item in items) {
      _requireFinite(item.raw.weightKg, 'weightKg');
    }

    final sorted = List<MeasurementWithMetrics>.of(items)
      ..sort((a, b) => a.raw.timestamp.compareTo(b.raw.timestamp));

    final result = <TrendPoint>[];
    var ewma = sorted.first.raw.weightKg;
    result.add(
      TrendPoint(
        timestamp: sorted.first.raw.timestamp,
        rawWeightKg: sorted.first.raw.weightKg,
        ewmaWeightKg: ewma,
      ),
    );

    for (var i = 1; i < sorted.length; i++) {
      final dtDays =
          sorted[i].raw.timestamp
              .difference(sorted[i - 1].raw.timestamp)
              .inMilliseconds /
          Duration.millisecondsPerDay;
      final alpha = dtDays <= 0 ? 0.2 : 1.0 - math.exp(-dtDays / tauDays);
      final rawWeight = sorted[i].raw.weightKg;
      ewma = alpha * rawWeight + (1.0 - alpha) * ewma;
      result.add(
        TrendPoint(
          timestamp: sorted[i].raw.timestamp,
          rawWeightKg: rawWeight,
          ewmaWeightKg: ewma,
        ),
      );
    }

    return result;
  }

  @override
  List<String> generateInsights(
    List<MeasurementWithMetrics> items,
    UserProfile user,
  ) {
    _requireFinite(user.targetWeightKg, 'user.targetWeightKg');
    if (items.isEmpty) {
      return const <String>[
        'No measurements recorded yet. Weigh in to start tracking body composition trends.',
      ];
    }

    final sorted = List<MeasurementWithMetrics>.of(items)
      ..sort((a, b) => a.raw.timestamp.compareTo(b.raw.timestamp));
    final insights = <String>[];

    final weightTrend = computeEwmaTrend(sorted, tauDays: 5.0);
    final latestSmoothed = weightTrend.last.ewmaWeightKg;

    if (sorted.length >= 2) {
      final smoothedDelta = latestSmoothed - weightTrend.first.ewmaWeightKg;
      final rawDelta = sorted.last.raw.weightKg - sorted.first.raw.weightKg;
      final direction = smoothedDelta < -0.1
          ? 'down'
          : (smoothedDelta > 0.1 ? 'up' : 'steady');
      insights.add(
        'Smoothed weight trend is $direction (${smoothedDelta >= 0 ? '+' : ''}${smoothedDelta.toStringAsFixed(1)} kg vs ${rawDelta >= 0 ? '+' : ''}${rawDelta.toStringAsFixed(1)} kg raw), filtering out daily water fluctuations.',
      );
    }

    final withMetrics = sorted
        .where((MeasurementWithMetrics e) => e.metrics != null)
        .toList();
    if (withMetrics.length >= 2) {
      final fatSeries = withMetrics
          .map(
            (MeasurementWithMetrics e) => (
              timestamp: e.raw.timestamp,
              value: e.raw.weightKg * (e.metrics!.bodyFatPct / 100.0),
            ),
          )
          .toList();
      final muscleSeries = withMetrics
          .map(
            (MeasurementWithMetrics e) => (
              timestamp: e.raw.timestamp,
              value: e.metrics!.muscleMassKg,
            ),
          )
          .toList();
      final smoothedFat = _computeEwmaValues(fatSeries, tauDays: 5.0);
      final smoothedMuscle = _computeEwmaValues(muscleSeries, tauDays: 5.0);
      final fatDelta = smoothedFat.last - smoothedFat.first;
      final muscleDelta = smoothedMuscle.last - smoothedMuscle.first;

      insights.add(
        'Smoothed composition change: fat ${fatDelta >= 0 ? '+' : ''}${fatDelta.toStringAsFixed(2)} kg, muscle ${muscleDelta >= 0 ? '+' : ''}${muscleDelta.toStringAsFixed(2)} kg.',
      );

      final waters = withMetrics
          .map((MeasurementWithMetrics e) => e.metrics!.waterPct)
          .toList();
      final waterSwing = waters.reduce(math.max) - waters.reduce(math.min);
      if (waterSwing >= 1.5) {
        insights.add(
          'Hydration varied by ${waterSwing.toStringAsFixed(1)}% across weigh-ins; rely on smoothed trends rather than single-day scale readings.',
        );
      }
    }

    final remaining = latestSmoothed - user.targetWeightKg;
    if (remaining.abs() <= 0.5) {
      insights.add(
        'Target weight of ${user.targetWeightKg.toStringAsFixed(1)} kg achieved (current trend: ${latestSmoothed.toStringAsFixed(1)} kg).',
      );
    } else if (remaining > 0) {
      insights.add(
        '${remaining.toStringAsFixed(1)} kg remaining to reach target weight (${user.targetWeightKg.toStringAsFixed(1)} kg).',
      );
    } else {
      insights.add(
        '${remaining.abs().toStringAsFixed(1)} kg below target weight (${user.targetWeightKg.toStringAsFixed(1)} kg).',
      );
    }

    return insights;
  }

  List<double> _computeEwmaValues(
    List<({DateTime timestamp, double value})> series, {
    required double tauDays,
  }) {
    final result = <double>[series.first.value];
    var ewma = series.first.value;
    for (var i = 1; i < series.length; i++) {
      final dtDays =
          series[i].timestamp
              .difference(series[i - 1].timestamp)
              .inMilliseconds /
          Duration.millisecondsPerDay;
      final alpha = dtDays <= 0 ? 0.2 : 1.0 - math.exp(-dtDays / tauDays);
      ewma = alpha * series[i].value + (1.0 - alpha) * ewma;
      result.add(ewma);
    }
    return result;
  }

  static double _requireFinite(double value, String fieldName) {
    if (!value.isFinite) {
      throw ValidationException('$fieldName must be a finite number.');
    }
    return value;
  }
}
