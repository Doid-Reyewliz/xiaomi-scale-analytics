import 'package:flutter_test/flutter_test.dart';
import 'package:xiaomi_scale_analytics/core/constants/bia_constants.dart';
import 'package:xiaomi_scale_analytics/core/domain/entities/enums.dart';
import 'package:xiaomi_scale_analytics/core/domain/entities/measurement.dart';
import 'package:xiaomi_scale_analytics/core/domain/entities/user_profile.dart';
import 'package:xiaomi_scale_analytics/core/errors/app_exception.dart';
import 'package:xiaomi_scale_analytics/features/biometrics/data/xiaomi_bia_calculator.dart';

void main() {
  const calculator = XiaomiBiaCalculator();

  final maleUser = UserProfile(
    id: 1,
    name: 'Alex',
    gender: Gender.male,
    birthdate: DateTime(1990, 5, 15),
    heightCm: 178.0,
    targetWeightKg: 75.0,
  );

  final femaleUser = UserProfile(
    id: 2,
    name: 'Elena',
    gender: Gender.female,
    birthdate: DateTime(1994, 8, 20),
    heightCm: 165.0,
    targetWeightKg: 58.0,
  );

  final olderFemaleUser = UserProfile(
    id: 3,
    name: 'Marta',
    gender: Gender.female,
    birthdate: DateTime(1965, 3, 10),
    heightCm: 162.0,
    targetWeightKg: 60.0,
  );

  final ts = DateTime.utc(2026, 11, 10, 8, 0);

  RawMeasurementData makeRaw({
    required int userId,
    required double weightKg,
    int? impedanceOhm,
  }) {
    return RawMeasurementData(
      userId: userId,
      timestamp: ts,
      weightKg: weightKg,
      impedanceOhm: impedanceOhm,
      rawHex: '0226EA070B0A080000D301003A',
    );
  }

  group('XiaomiBiaCalculator - Validation Guards', () {
    test('throws ValidationException on non-positive or non-finite weight', () {
      for (final badWeight in <double>[0.0, -5.0, double.nan, double.infinity]) {
        expect(
          () => calculator.calculate(
            raw: makeRaw(userId: 1, weightKg: badWeight, impedanceOhm: 480),
            user: maleUser,
          ),
          throwsA(isA<ValidationException>()),
        );
      }
    });

    test('throws ValidationException on non-positive or non-finite height', () {
      for (final badHeight in <double>[
        0.0,
        -170.0,
        double.nan,
        double.infinity,
      ]) {
        expect(
          () => calculator.calculate(
            raw: makeRaw(userId: 1, weightKg: 75.0, impedanceOhm: 480),
            user: maleUser.copyWith(heightCm: badHeight),
          ),
          throwsA(isA<ValidationException>()),
        );
      }
    });
  });

  group('XiaomiBiaCalculator - All 7 Metrics (With Impedance)', () {
    test('computes all 7 metrics accurately for adult male with impedance', () {
      final metrics = calculator.calculate(
        raw: makeRaw(userId: 1, weightKg: 78.0, impedanceOhm: 480),
        user: maleUser,
      );

      // BMI = 78 / (1.78^2) = 24.618...
      expect(metrics.bmi, closeTo(24.62, 0.02));
      expect(metrics.bodyFatPct, inInclusiveRange(12.0, 28.0));
      expect(metrics.waterPct, inInclusiveRange(45.0, 70.0));
      expect(metrics.boneMassKg, inInclusiveRange(2.0, 5.0));
      expect(
        metrics.muscleMassKg,
        closeTo(
          78.0 - 78.0 * (metrics.bodyFatPct / 100.0) - metrics.boneMassKg,
          0.001,
        ),
      );
      expect(
        metrics.visceralFat,
        inInclusiveRange(
          BiaConstants.minVisceralFat,
          BiaConstants.maxVisceralFat,
        ),
      );
      // Mifflin-St Jeor: 10*78 + 6.25*178 - 5*36 + 5 = 780 + 1112.5 - 180 + 5 = 1717.5
      expect(metrics.bmrKcal, closeTo(1717.5, 0.01));
    });

    test('computes all 7 metrics for female < 50 and female >= 50', () {
      final youngMetrics = calculator.calculate(
        raw: makeRaw(userId: 2, weightKg: 60.0, impedanceOhm: 520),
        user: femaleUser,
      );
      final olderMetrics = calculator.calculate(
        raw: makeRaw(userId: 3, weightKg: 62.0, impedanceOhm: 540),
        user: olderFemaleUser,
      );

      expect(youngMetrics.bmi, closeTo(60.0 / (1.65 * 1.65), 0.01));
      expect(youngMetrics.bodyFatPct, inInclusiveRange(15.0, 40.0));
      expect(youngMetrics.waterPct, inInclusiveRange(40.0, 70.0));
      expect(youngMetrics.boneMassKg, inInclusiveRange(1.5, 4.0));
      expect(youngMetrics.muscleMassKg, lessThan(60.0));
      expect(
        youngMetrics.visceralFat,
        inInclusiveRange(
          BiaConstants.minVisceralFat,
          BiaConstants.maxVisceralFat,
        ),
      );
      // 10*60 + 6.25*165 - 5*32 - 161 = 600 + 1031.25 - 160 - 161 = 1310.25
      expect(youngMetrics.bmrKcal, closeTo(1310.25, 0.01));

      expect(olderMetrics.bodyFatPct, inInclusiveRange(15.0, 45.0));
      expect(
        olderMetrics.bmrKcal,
        inInclusiveRange(BiaConstants.minBmrKcal, BiaConstants.maxBmrKcal),
      );
    });
  });

  group('XiaomiBiaCalculator - Missing & Invalid Impedance Fallback', () {
    test('treats null, 0, 99, 1501, and 0xFFFD identically via Deurenberg', () {
      final baselineNull = calculator.calculate(
        raw: makeRaw(userId: 1, weightKg: 80.0, impedanceOhm: null),
        user: maleUser,
      );

      for (final invalidImp in <int>[0, 99, 1501, 0xFFFD]) {
        final result = calculator.calculate(
          raw: makeRaw(userId: 1, weightKg: 80.0, impedanceOhm: invalidImp),
          user: maleUser,
        );
        expect(result.bmi, closeTo(baselineNull.bmi, 1e-9));
        expect(result.bodyFatPct, closeTo(baselineNull.bodyFatPct, 1e-9));
        expect(result.waterPct, closeTo(baselineNull.waterPct, 1e-9));
        expect(result.boneMassKg, closeTo(baselineNull.boneMassKg, 1e-9));
        expect(result.muscleMassKg, closeTo(baselineNull.muscleMassKg, 1e-9));
        expect(result.visceralFat, closeTo(baselineNull.visceralFat, 1e-9));
        expect(result.bmrKcal, closeTo(baselineNull.bmrKcal, 1e-9));
      }

      // Verify Deurenberg 1991 value directly:
      // BMI = 80 / 1.78^2 = 25.249337...
      // 1.20 * BMI + 0.23 * 36 - 10.8 * 1 - 5.4 = 30.2992 + 8.28 - 10.8 - 5.4 = 22.3792
      expect(baselineNull.bodyFatPct, closeTo(22.38, 0.02));
    });
  });

  group('XiaomiBiaCalculator - Extreme Bounds Clamping', () {
    test('clamps extreme low inputs to physiological minimums', () {
      final metrics = calculator.calculate(
        raw: makeRaw(userId: 1, weightKg: 0.5, impedanceOhm: 1400),
        user: maleUser.copyWith(
          heightCm: 20.0,
          birthdate: DateTime(2026, 1, 1),
        ),
      );

      expect(metrics.bmi, inInclusiveRange(BiaConstants.minBmi, BiaConstants.maxBmi));
      expect(
        metrics.bodyFatPct,
        inInclusiveRange(BiaConstants.minBodyFatPct, BiaConstants.maxBodyFatPct),
      );
      expect(
        metrics.waterPct,
        inInclusiveRange(BiaConstants.minWaterPct, BiaConstants.maxWaterPct),
      );
      expect(
        metrics.boneMassKg,
        inInclusiveRange(0.0, BiaConstants.minWeightKg),
      );
      expect(metrics.muscleMassKg, inInclusiveRange(0.0, BiaConstants.minWeightKg));
      expect(
        metrics.visceralFat,
        inInclusiveRange(BiaConstants.minVisceralFat, BiaConstants.maxVisceralFat),
      );
      expect(
        metrics.bmrKcal,
        inInclusiveRange(BiaConstants.minBmrKcal, BiaConstants.maxBmrKcal),
      );
    });

    test(
      'preserves fatMass + boneMass + muscleMass <= weightKg at extreme low weight (2.0 kg, 250 cm, age 5, imp 100)',
      () {
        final metrics = calculator.calculate(
          raw: makeRaw(userId: 1, weightKg: 2.0, impedanceOhm: 100),
          user: maleUser.copyWith(
            heightCm: 250.0,
            birthdate: DateTime(2021, 1, 1),
          ),
        );

        final fatMassKg = 2.0 * (metrics.bodyFatPct / 100.0);
        expect(
          fatMassKg + metrics.boneMassKg + metrics.muscleMassKg,
          lessThanOrEqualTo(2.0 + 1e-9),
        );
        expect(metrics.boneMassKg, greaterThan(0.0));
        expect(metrics.muscleMassKg, greaterThanOrEqualTo(0.0));
        expect(
          calculator.evaluateNorm(MetricType.bmi, double.nan, maleUser),
          NormStatus.normal,
        );
        expect(
          calculator.evaluateNorm(MetricType.bodyFatPct, double.infinity, maleUser),
          NormStatus.normal,
        );
      },
    );

    test('clamps extreme high inputs to physiological maximums', () {
      final metrics = calculator.calculate(
        raw: makeRaw(userId: 1, weightKg: 500.0, impedanceOhm: 100),
        user: maleUser.copyWith(
          heightCm: 300.0,
          birthdate: DateTime(1880, 1, 1),
        ),
      );

      expect(metrics.bmi, inInclusiveRange(BiaConstants.minBmi, BiaConstants.maxBmi));
      expect(
        metrics.bodyFatPct,
        inInclusiveRange(BiaConstants.minBodyFatPct, BiaConstants.maxBodyFatPct),
      );
      expect(
        metrics.waterPct,
        inInclusiveRange(BiaConstants.minWaterPct, BiaConstants.maxWaterPct),
      );
      expect(
        metrics.boneMassKg,
        inInclusiveRange(BiaConstants.minBoneMassKg, BiaConstants.maxBoneMassKg),
      );
      expect(
        metrics.muscleMassKg,
        inInclusiveRange(1.0, BiaConstants.maxWeightKg),
      );
      expect(
        metrics.visceralFat,
        inInclusiveRange(BiaConstants.minVisceralFat, BiaConstants.maxVisceralFat),
      );
      expect(
        metrics.bmrKcal,
        inInclusiveRange(BiaConstants.minBmrKcal, BiaConstants.maxBmrKcal),
      );
    });
  });

  group('XiaomiBiaCalculator - evaluateNorm', () {
    test('evaluates BMI thresholds', () {
      expect(calculator.evaluateNorm(MetricType.bmi, 17.5, maleUser), NormStatus.low);
      expect(calculator.evaluateNorm(MetricType.bmi, 22.0, maleUser), NormStatus.normal);
      expect(calculator.evaluateNorm(MetricType.bmi, 27.0, maleUser), NormStatus.high);
      expect(calculator.evaluateNorm(MetricType.bmi, 32.0, maleUser), NormStatus.veryHigh);
    });

    test('evaluates Body Fat % thresholds for male and female', () {
      expect(calculator.evaluateNorm(MetricType.bodyFatPct, 8.0, maleUser), NormStatus.low);
      expect(calculator.evaluateNorm(MetricType.bodyFatPct, 15.0, maleUser), NormStatus.normal);
      expect(calculator.evaluateNorm(MetricType.bodyFatPct, 23.0, maleUser), NormStatus.high);
      expect(calculator.evaluateNorm(MetricType.bodyFatPct, 30.0, maleUser), NormStatus.veryHigh);

      expect(calculator.evaluateNorm(MetricType.bodyFatPct, 16.0, femaleUser), NormStatus.low);
      expect(calculator.evaluateNorm(MetricType.bodyFatPct, 24.0, femaleUser), NormStatus.normal);
      expect(calculator.evaluateNorm(MetricType.bodyFatPct, 31.0, femaleUser), NormStatus.high);
      expect(calculator.evaluateNorm(MetricType.bodyFatPct, 36.0, femaleUser), NormStatus.veryHigh);
    });

    test('evaluates Water % thresholds for male and female', () {
      expect(calculator.evaluateNorm(MetricType.waterPct, 50.0, maleUser), NormStatus.low);
      expect(calculator.evaluateNorm(MetricType.waterPct, 60.0, maleUser), NormStatus.normal);
      expect(calculator.evaluateNorm(MetricType.waterPct, 68.0, maleUser), NormStatus.high);

      expect(calculator.evaluateNorm(MetricType.waterPct, 42.0, femaleUser), NormStatus.low);
      expect(calculator.evaluateNorm(MetricType.waterPct, 52.0, femaleUser), NormStatus.normal);
      expect(calculator.evaluateNorm(MetricType.waterPct, 64.0, femaleUser), NormStatus.high);
    });

    test('evaluates Visceral Fat, Muscle Mass, Bone Mass, and BMR', () {
      expect(calculator.evaluateNorm(MetricType.visceralFat, 7.0, maleUser), NormStatus.normal);
      expect(calculator.evaluateNorm(MetricType.visceralFat, 12.0, maleUser), NormStatus.high);
      expect(calculator.evaluateNorm(MetricType.visceralFat, 18.0, maleUser), NormStatus.veryHigh);

      expect(calculator.evaluateNorm(MetricType.muscleMassKg, 25.0, maleUser), NormStatus.low);
      expect(calculator.evaluateNorm(MetricType.muscleMassKg, 55.0, maleUser), NormStatus.normal);

      expect(calculator.evaluateNorm(MetricType.boneMassKg, 1.8, maleUser), NormStatus.low);
      expect(calculator.evaluateNorm(MetricType.boneMassKg, 3.0, maleUser), NormStatus.normal);

      expect(calculator.evaluateNorm(MetricType.bmrKcal, 950.0, femaleUser), NormStatus.low);
      expect(calculator.evaluateNorm(MetricType.bmrKcal, 1450.0, femaleUser), NormStatus.normal);
    });
  });
}
