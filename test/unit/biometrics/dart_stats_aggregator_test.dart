import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:xiaomi_scale_analytics/core/domain/entities/enums.dart';
import 'package:xiaomi_scale_analytics/core/domain/entities/measurement.dart';
import 'package:xiaomi_scale_analytics/core/domain/entities/stats.dart';
import 'package:xiaomi_scale_analytics/core/domain/entities/user_profile.dart';
import 'package:xiaomi_scale_analytics/core/errors/app_exception.dart';
import 'package:xiaomi_scale_analytics/features/biometrics/data/dart_stats_aggregator.dart';

void main() {
  const aggregator = DartStatsAggregator();

  final user = UserProfile(
    id: 1,
    name: 'Alex',
    gender: Gender.male,
    birthdate: DateTime(1990, 5, 15),
    heightCm: 178.0,
    targetWeightKg: 75.0,
  );

  RawMeasurementData rawAt(int dayOffset, double weightKg, {int? imp = 480}) {
    return RawMeasurementData(
      userId: 1,
      timestamp: DateTime.utc(2026, 10, 1).add(Duration(days: dayOffset)),
      weightKg: weightKg,
      impedanceOhm: imp,
      rawHex: '00',
    );
  }

  MeasurementWithMetrics itemAt(
    int dayOffset,
    double weightKg, {
    double? bodyFatPct = 20.0,
    double? muscleMassKg = 58.0,
    double? waterPct = 56.0,
  }) {
    final raw = rawAt(dayOffset, weightKg);
    return MeasurementWithMetrics(
      raw: raw,
      metrics: bodyFatPct == null
          ? null
          : CalculatedMetricsData(
              bmi: weightKg / (1.78 * 1.78),
              bodyFatPct: bodyFatPct,
              muscleMassKg: muscleMassKg ?? 58.0,
              waterPct: waterPct ?? 56.0,
              visceralFat: 8.0,
              boneMassKg: 3.1,
              bmrKcal: 1700.0,
            ),
    );
  }

  group('DartStatsAggregator - computeMedian', () {
    test('returns null for empty list', () {
      expect(aggregator.computeMedian(const <double>[]), isNull);
    });

    test('computes median for odd unsorted list without mutating input', () {
      final input = <double>[80.4, 78.1, 79.5];
      expect(aggregator.computeMedian(input), closeTo(79.5, 1e-9));
      expect(input, equals(<double>[80.4, 78.1, 79.5]));
    });

    test('computes median for even unsorted list', () {
      final input = <double>[82.0, 78.0, 80.0, 79.0];
      expect(aggregator.computeMedian(input), closeTo(79.5, 1e-9));
    });
  });

  group('DartStatsAggregator - computeMovingAverage (7d & 30d)', () {
    test('returns empty list for empty input and throws on negative window', () {
      expect(
        aggregator.computeMovingAverage(const <RawMeasurementData>[], windowDays: 7),
        isEmpty,
      );
      expect(
        () => aggregator.computeMovingAverage(
          <RawMeasurementData>[rawAt(0, 80.0)],
          windowDays: -1,
        ),
        throwsA(isA<ValidationException>()),
      );
    });

    test('computes calendar-windowed 7d and 30d moving averages sorted ascending', () {
      // Provide unsorted measurements on days 0, 3, 7, 10, 35
      final measurements = <RawMeasurementData>[
        rawAt(10, 76.0),
        rawAt(0, 80.0),
        rawAt(35, 74.0),
        rawAt(3, 79.0),
        rawAt(7, 78.0),
      ];

      final sma7 = aggregator.computeMovingAverage(measurements, windowDays: 7);
      expect(sma7.length, 5);
      // Day 0: [0] -> 80.0
      expect(sma7[0].movingAvgKg, closeTo(80.0, 1e-9));
      // Day 3: [0, 3] -> 79.5
      expect(sma7[1].movingAvgKg, closeTo(79.5, 1e-9));
      // Day 7: [0, 3, 7] -> (80+79+78)/3 = 79.0
      expect(sma7[2].movingAvgKg, closeTo(79.0, 1e-9));
      // Day 10: [3, 7, 10] -> (79+78+76)/3 = 77.6667
      expect(sma7[3].movingAvgKg, closeTo((79.0 + 78.0 + 76.0) / 3.0, 1e-9));
      // Day 35: [35] -> 74.0
      expect(sma7[4].movingAvgKg, closeTo(74.0, 1e-9));

      final sma30 = aggregator.computeMovingAverage(measurements, windowDays: 30);
      // Day 35 window is [5, 35], so includes days 7, 10, 35 -> (78+76+74)/3 = 76.0
      expect(sma30[4].movingAvgKg, closeTo(76.0, 1e-9));
    });
  });

  group('DartStatsAggregator - computeWeeklyStat', () {
    test('computes avg, min, max, median, WoW delta, and BIA averages', () {
      final prevWeek = WeeklyStatData(
        userId: 1,
        periodStart: DateTime.utc(2026, 9, 28),
        avgWeightKg: 81.0,
        minWeightKg: 80.5,
        maxWeightKg: 81.5,
        medianWeightKg: 81.0,
        measurementCount: 3,
      );

      final items = <MeasurementWithMetrics>[
        itemAt(0, 80.0, bodyFatPct: 22.0, muscleMassKg: 59.0),
        itemAt(2, 79.0, bodyFatPct: 21.0, muscleMassKg: 59.5),
        itemAt(4, 79.5, bodyFatPct: null), // missing BIA
      ];

      final stat = aggregator.computeWeeklyStat(
        items,
        periodStart: DateTime.utc(2026, 10, 5),
        previousWeek: prevWeek,
      );

      expect(stat.avgWeightKg, closeTo(79.5, 1e-9));
      expect(stat.minWeightKg, closeTo(79.0, 1e-9));
      expect(stat.maxWeightKg, closeTo(80.0, 1e-9));
      expect(stat.medianWeightKg, closeTo(79.5, 1e-9));
      expect(stat.deltaFromPrevWeekKg, closeTo(-1.5, 1e-9));
      expect(stat.avgBodyFatPct, closeTo(21.5, 1e-9));
      expect(stat.avgMuscleMassKg, closeTo(59.25, 1e-9));
      expect(stat.measurementCount, 3);
    });
  });

  group('DartStatsAggregator - computeMonthlyStat', () {
    test('computes MoM delta, EWMA fat/muscle change, and goal % clamped [0, 100]', () {
      final prevMonth = MonthlyStatData(
        userId: 1,
        periodStart: DateTime.utc(2026, 9, 1),
        avgWeightKg: 80.0,
        minWeightKg: 79.0,
        maxWeightKg: 81.0,
        medianWeightKg: 80.0,
        measurementCount: 10,
      );

      final items = <MeasurementWithMetrics>[
        itemAt(0, 79.0, bodyFatPct: 22.0, muscleMassKg: 58.0),
        itemAt(10, 78.0, bodyFatPct: 21.0, muscleMassKg: 58.2),
        itemAt(20, 77.0, bodyFatPct: 20.0, muscleMassKg: 58.5),
      ];

      final stat = aggregator.computeMonthlyStat(
        items,
        periodStart: DateTime.utc(2026, 10, 1),
        user: user, // targetWeightKg = 75.0
        previousMonth: prevMonth,
      );

      expect(stat.avgWeightKg, closeTo(78.0, 1e-9));
      expect(stat.deltaFromPrevMonthKg, closeTo(-2.0, 1e-9));
      expect(stat.fatChangeKg, isNotNull);
      expect(stat.fatChangeKg!, lessThan(0.0));
      expect(stat.muscleChangeKg, isNotNull);
      expect(stat.muscleChangeKg!, greaterThan(0.0));
      expect(stat.goalAchievementPct, inInclusiveRange(0.0, 100.0));
      expect(stat.goalAchievementPct!, greaterThan(0.0));
    });
  });

  group('DartStatsAggregator - computeEwmaTrend', () {
    test('applies time-aware alpha with tauDays = 5.0', () {
      final items = <MeasurementWithMetrics>[
        itemAt(5, 78.0),
        itemAt(0, 80.0),
        itemAt(5, 77.0), // same-day dtDays == 0 -> alpha = 0.2
      ];

      final trend = aggregator.computeEwmaTrend(items, tauDays: 5.0);
      expect(trend.length, 3);
      expect(trend[0].ewmaWeightKg, closeTo(80.0, 1e-9));

      final alpha5 = 1.0 - math.exp(-5.0 / 5.0);
      final expected1 = alpha5 * 78.0 + (1.0 - alpha5) * 80.0;
      expect(trend[1].ewmaWeightKg, closeTo(expected1, 1e-9));

      final expected2 = 0.2 * 77.0 + 0.8 * expected1;
      expect(trend[2].ewmaWeightKg, closeTo(expected2, 1e-9));
    });
  });

  group('DartStatsAggregator - generateInsights', () {
    test('generates concise insights for weight, fat/muscle, water noise, and goal', () {
      final items = <MeasurementWithMetrics>[
        itemAt(0, 80.0, bodyFatPct: 22.0, muscleMassKg: 58.0, waterPct: 54.0),
        itemAt(7, 78.5, bodyFatPct: 21.0, muscleMassKg: 58.3, waterPct: 56.5),
      ];

      final insights = aggregator.generateInsights(items, user);
      expect(insights, isNotEmpty);
      expect(insights.any((s) => s.contains('Smoothed weight trend')), isTrue);
      expect(insights.any((s) => s.contains('composition change')), isTrue);
      expect(insights.any((s) => s.contains('Hydration varied')), isTrue);
      expect(insights.any((s) => s.contains('target weight')), isTrue);
    });
  });
}
