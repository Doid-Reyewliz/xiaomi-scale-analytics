/// Biological sex used in BIA body composition equations.
enum Gender {
  male,
  female;

  static Gender fromStorage(String value) {
    return switch (value) {
      'male' => Gender.male,
      'female' => Gender.female,
      _ => throw ArgumentError.value(value, 'value', 'Unknown Gender'),
    };
  }
}

/// Weight unit reported by Xiaomi scale flags.
enum WeightUnit {
  kg,
  lbs,
  jin,
}

/// High-level BLE scanner and scale connection lifecycle states.
enum BleConnectionState {
  disconnected,
  scanning,
  connecting,
  connected,
  error,
}

/// Supported body composition metrics.
enum MetricType {
  bmi,
  bodyFatPct,
  muscleMassKg,
  waterPct,
  visceralFat,
  boneMassKg,
  bmrKcal,
}

/// Physiological norm evaluation status for a biometric value.
enum NormStatus {
  low,
  normal,
  high,
  veryHigh,
}

/// Reporting period granularity for dashboards and PDF reports.
enum ReportPeriod {
  weekly,
  monthly,
}
