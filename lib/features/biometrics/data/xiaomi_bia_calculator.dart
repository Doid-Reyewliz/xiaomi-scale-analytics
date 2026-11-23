import 'dart:math' as math;

import '../../../core/constants/bia_constants.dart';
import '../../../core/domain/entities/enums.dart';
import '../../../core/domain/entities/measurement.dart';
import '../../../core/domain/entities/user_profile.dart';
import '../../../core/domain/repositories/biometrics_calculator.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/utils/date_locale_utils.dart';

/// openScale / Xiaomi `MiScaleLib` BIA calculator with Deurenberg fallback
/// when impedance is absent or out of physiological range.
class XiaomiBiaCalculator implements BiometricsCalculator {
  const XiaomiBiaCalculator();

  @override
  CalculatedMetricsData calculate({
    required RawMeasurementData raw,
    required UserProfile user,
  }) {
    if (!raw.weightKg.isFinite ||
        raw.weightKg <= 0 ||
        !user.heightCm.isFinite ||
        user.heightCm <= 0) {
      throw const ValidationException(
        'Weight and height must be finite positive numbers.',
      );
    }

    final weightKg = raw.weightKg
        .clamp(BiaConstants.minWeightKg, BiaConstants.maxWeightKg)
        .toDouble();
    final heightCm = user.heightCm
        .clamp(BiaConstants.minHeightCm, BiaConstants.maxHeightCm)
        .toDouble();
    final age = DateLocaleUtils.calculateAgeYears(
      user.birthdate,
      now: raw.timestamp,
    ).clamp(BiaConstants.minAgeYears, BiaConstants.maxAgeYears);

    final heightM = heightCm / 100.0;
    final bmi = (weightKg / (heightM * heightM))
        .clamp(BiaConstants.minBmi, BiaConstants.maxBmi)
        .toDouble();

    final imp = raw.impedanceOhm;
    final hasValidImpedance =
        imp != null &&
        imp >= BiaConstants.minImpedanceOhm &&
        imp <= BiaConstants.maxImpedanceOhm;

    double? lbm;
    final double rawBodyFatPct;
    if (hasValidImpedance) {
      lbm =
          ((heightCm * 9.058) / 100.0) * heightM +
          (weightKg * 0.32) +
          12.226 -
          (imp * 0.0068) -
          (age * 0.0542);

      final double constVal;
      final double coeff;
      if (user.gender == Gender.male) {
        constVal = 0.8;
        coeff = 1.0;
      } else {
        constVal = age <= 49 ? 9.25 : 7.25;
        coeff = weightKg < 50.0 ? 1.02 : 0.98;
      }

      rawBodyFatPct = (1.0 - (((lbm - constVal) * coeff) / weightKg)) * 100.0;
    } else {
      final sex = user.gender == Gender.male ? 1.0 : 0.0;
      rawBodyFatPct = 1.20 * bmi + 0.23 * age - 10.8 * sex - 5.4;
    }

    final bodyFatPct = rawBodyFatPct
        .clamp(BiaConstants.minBodyFatPct, BiaConstants.maxBodyFatPct)
        .toDouble();

    var rawWaterPct = (100.0 - bodyFatPct) * 0.7;
    rawWaterPct *= rawWaterPct < 50.0 ? 1.02 : 0.98;
    final waterPct = rawWaterPct
        .clamp(BiaConstants.minWaterPct, BiaConstants.maxWaterPct)
        .toDouble();

    final lbmEst = weightKg * (1.0 - bodyFatPct / 100.0);
    final base = user.gender == Gender.female ? 0.245691014 : 0.18016894;
    double rawBoneMass;
    if (hasValidImpedance && lbm != null) {
      rawBoneMass = lbm * 0.05158 - base;
      if (!rawBoneMass.isFinite || rawBoneMass <= 0) {
        rawBoneMass = (lbm > 0 ? lbm : lbmEst) * 0.042;
      }
    } else {
      rawBoneMass = lbmEst * 0.042;
    }

    final fatMassKg = weightKg * (bodyFatPct / 100.0);
    final remainingAfterFat = math.max(0.0, weightKg - fatMassKg);
    final minBone = math.min(
      BiaConstants.minBoneMassKg,
      remainingAfterFat * 0.25,
    );
    final maxBone = math.max(
      minBone,
      math.min(BiaConstants.maxBoneMassKg, remainingAfterFat * 0.5),
    );
    final boneMassKg = rawBoneMass.clamp(minBone, maxBone).toDouble();

    final rawMuscleMass = remainingAfterFat - boneMassKg;
    final minMuscle = math.min(1.0, math.max(0.0, rawMuscleMass));
    final muscleMassKg = rawMuscleMass.isFinite
        ? rawMuscleMass.clamp(minMuscle, remainingAfterFat).toDouble()
        : 0.0;

    final double rawVisceralFat;
    if (user.gender == Gender.male) {
      final subcalc = (heightCm * 0.0826 * heightCm) - (heightCm * 0.4);
      final divisor = subcalc + 48.0;
      if (divisor.abs() < 1e-6 || divisor <= 0) {
        rawVisceralFat = weightKg * 0.15;
      } else {
        rawVisceralFat =
            (weightKg * 305.0) / divisor - 2.9 + (age * 0.15);
      }
    } else {
      rawVisceralFat = bodyFatPct * 0.55 - 4.0 + age * 0.08;
    }
    final visceralFat = rawVisceralFat
        .clamp(BiaConstants.minVisceralFat, BiaConstants.maxVisceralFat)
        .toDouble();

    final s = user.gender == Gender.male ? 5.0 : -161.0;
    final rawBmr = 10.0 * weightKg + 6.25 * heightCm - 5.0 * age + s;
    final bmrKcal = rawBmr
        .clamp(BiaConstants.minBmrKcal, BiaConstants.maxBmrKcal)
        .toDouble();

    return CalculatedMetricsData(
      bmi: bmi,
      bodyFatPct: bodyFatPct,
      muscleMassKg: muscleMassKg,
      waterPct: waterPct,
      visceralFat: visceralFat,
      boneMassKg: boneMassKg,
      bmrKcal: bmrKcal,
    );
  }

  @override
  NormStatus evaluateNorm(MetricType type, double value, UserProfile user) {
    if (!value.isFinite) {
      return NormStatus.normal;
    }
    return switch (type) {
      MetricType.bmi => _evaluateBmi(value),
      MetricType.bodyFatPct => _evaluateBodyFat(value, user.gender),
      MetricType.waterPct => _evaluateWater(value, user.gender),
      MetricType.visceralFat => _evaluateVisceralFat(value),
      MetricType.muscleMassKg =>
        value < (user.gender == Gender.male ? 30.0 : 20.0)
            ? NormStatus.low
            : NormStatus.normal,
      MetricType.boneMassKg =>
        value < (user.gender == Gender.male ? 2.0 : 1.5)
            ? NormStatus.low
            : NormStatus.normal,
      MetricType.bmrKcal =>
        value < (user.gender == Gender.male ? 1200.0 : 1000.0)
            ? NormStatus.low
            : NormStatus.normal,
    };
  }

  NormStatus _evaluateBmi(double bmi) {
    if (bmi < BiaConstants.bmiUnderweightMax) {
      return NormStatus.low;
    }
    if (bmi <= BiaConstants.bmiNormalMax) {
      return NormStatus.normal;
    }
    if (bmi <= BiaConstants.bmiOverweightMax) {
      return NormStatus.high;
    }
    return NormStatus.veryHigh;
  }

  NormStatus _evaluateBodyFat(double bodyFatPct, Gender gender) {
    final double lowMax;
    final double normalMax;
    final double highMax;
    if (gender == Gender.male) {
      lowMax = BiaConstants.maleBodyFatLowMax;
      normalMax = BiaConstants.maleBodyFatNormalMax;
      highMax = BiaConstants.maleBodyFatHighMax;
    } else {
      lowMax = BiaConstants.femaleBodyFatLowMax;
      normalMax = BiaConstants.femaleBodyFatNormalMax;
      highMax = BiaConstants.femaleBodyFatHighMax;
    }

    if (bodyFatPct < lowMax) {
      return NormStatus.low;
    }
    if (bodyFatPct <= normalMax) {
      return NormStatus.normal;
    }
    if (bodyFatPct <= highMax) {
      return NormStatus.high;
    }
    return NormStatus.veryHigh;
  }

  NormStatus _evaluateWater(double waterPct, Gender gender) {
    final double lowMax;
    final double normalMax;
    if (gender == Gender.male) {
      lowMax = BiaConstants.maleWaterLowMax;
      normalMax = BiaConstants.maleWaterNormalMax;
    } else {
      lowMax = BiaConstants.femaleWaterLowMax;
      normalMax = BiaConstants.femaleWaterNormalMax;
    }

    if (waterPct < lowMax) {
      return NormStatus.low;
    }
    if (waterPct <= normalMax) {
      return NormStatus.normal;
    }
    return NormStatus.high;
  }

  NormStatus _evaluateVisceralFat(double visceralFat) {
    if (visceralFat <= BiaConstants.visceralFatNormalMax) {
      return NormStatus.normal;
    }
    if (visceralFat <= BiaConstants.visceralFatHighMax) {
      return NormStatus.high;
    }
    return NormStatus.veryHigh;
  }
}
