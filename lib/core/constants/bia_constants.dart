/// Physiological bounds and norm thresholds for BIA body composition calculations.
abstract final class BiaConstants {
  // Input bounds
  static const double minWeightKg = 2.0;
  static const double maxWeightKg = 300.0;
  static const double minHeightCm = 50.0;
  static const double maxHeightCm = 250.0;
  static const int minAgeYears = 5;
  static const int maxAgeYears = 120;
  static const int minImpedanceOhm = 100;
  static const int maxImpedanceOhm = 1500;

  // Output clamping bounds
  static const double minBmi = 10.0;
  static const double maxBmi = 70.0;
  static const double minBodyFatPct = 3.0;
  static const double maxBodyFatPct = 65.0;
  static const double minWaterPct = 20.0;
  static const double maxWaterPct = 80.0;
  static const double minBoneMassKg = 0.5;
  static const double maxBoneMassKg = 8.0;
  static const double minVisceralFat = 1.0;
  static const double maxVisceralFat = 50.0;
  static const double minBmrKcal = 500.0;
  static const double maxBmrKcal = 5000.0;

  // Norm thresholds — BMI (WHO)
  static const double bmiUnderweightMax = 18.5;
  static const double bmiNormalMax = 24.9;
  static const double bmiOverweightMax = 29.9;

  // Norm thresholds — Body Fat %
  static const double maleBodyFatLowMax = 10.0;
  static const double maleBodyFatNormalMax = 20.0;
  static const double maleBodyFatHighMax = 25.0;

  static const double femaleBodyFatLowMax = 18.0;
  static const double femaleBodyFatNormalMax = 28.0;
  static const double femaleBodyFatHighMax = 33.0;

  // Norm thresholds — Body Water %
  static const double maleWaterLowMax = 55.0;
  static const double maleWaterNormalMax = 65.0;

  static const double femaleWaterLowMax = 45.0;
  static const double femaleWaterNormalMax = 60.0;

  // Norm thresholds — Visceral Fat
  static const double visceralFatNormalMax = 9.0;
  static const double visceralFatHighMax = 14.0;
}
