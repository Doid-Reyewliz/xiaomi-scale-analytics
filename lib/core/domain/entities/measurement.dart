/// Persisted raw scale measurement.
class RawMeasurementData {
  const RawMeasurementData({
    this.id,
    required this.userId,
    required this.timestamp,
    required this.weightKg,
    this.impedanceOhm,
    required this.rawHex,
  });

  final int? id;
  final int userId;
  final DateTime timestamp;
  final double weightKg;
  final int? impedanceOhm;
  final String rawHex;

  RawMeasurementData copyWith({
    int? id,
    int? userId,
    DateTime? timestamp,
    double? weightKg,
    int? impedanceOhm,
    bool clearImpedance = false,
    String? rawHex,
  }) {
    return RawMeasurementData(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      timestamp: timestamp ?? this.timestamp,
      weightKg: weightKg ?? this.weightKg,
      impedanceOhm: clearImpedance ? null : (impedanceOhm ?? this.impedanceOhm),
      rawHex: rawHex ?? this.rawHex,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is RawMeasurementData &&
        other.id == id &&
        other.userId == userId &&
        other.timestamp == timestamp &&
        other.weightKg == weightKg &&
        other.impedanceOhm == impedanceOhm &&
        other.rawHex == rawHex;
  }

  @override
  int get hashCode =>
      Object.hash(id, userId, timestamp, weightKg, impedanceOhm, rawHex);
}

/// Calculated BIA body composition metrics linked 1:1 to a raw measurement.
class CalculatedMetricsData {
  const CalculatedMetricsData({
    this.id,
    this.measurementId,
    required this.bmi,
    required this.bodyFatPct,
    required this.muscleMassKg,
    required this.waterPct,
    required this.visceralFat,
    required this.boneMassKg,
    required this.bmrKcal,
  });

  final int? id;
  final int? measurementId;
  final double bmi;
  final double bodyFatPct;
  final double muscleMassKg;
  final double waterPct;
  final double visceralFat;
  final double boneMassKg;
  final double bmrKcal;

  CalculatedMetricsData copyWith({
    int? id,
    int? measurementId,
    double? bmi,
    double? bodyFatPct,
    double? muscleMassKg,
    double? waterPct,
    double? visceralFat,
    double? boneMassKg,
    double? bmrKcal,
  }) {
    return CalculatedMetricsData(
      id: id ?? this.id,
      measurementId: measurementId ?? this.measurementId,
      bmi: bmi ?? this.bmi,
      bodyFatPct: bodyFatPct ?? this.bodyFatPct,
      muscleMassKg: muscleMassKg ?? this.muscleMassKg,
      waterPct: waterPct ?? this.waterPct,
      visceralFat: visceralFat ?? this.visceralFat,
      boneMassKg: boneMassKg ?? this.boneMassKg,
      bmrKcal: bmrKcal ?? this.bmrKcal,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is CalculatedMetricsData &&
        other.id == id &&
        other.measurementId == measurementId &&
        other.bmi == bmi &&
        other.bodyFatPct == bodyFatPct &&
        other.muscleMassKg == muscleMassKg &&
        other.waterPct == waterPct &&
        other.visceralFat == visceralFat &&
        other.boneMassKg == boneMassKg &&
        other.bmrKcal == bmrKcal;
  }

  @override
  int get hashCode => Object.hash(
    id,
    measurementId,
    bmi,
    bodyFatPct,
    muscleMassKg,
    waterPct,
    visceralFat,
    boneMassKg,
    bmrKcal,
  );
}

/// Joined raw measurement and its calculated body composition metrics.
class MeasurementWithMetrics {
  const MeasurementWithMetrics({
    required this.raw,
    this.metrics,
  });

  final RawMeasurementData raw;
  final CalculatedMetricsData? metrics;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is MeasurementWithMetrics &&
        other.raw == raw &&
        other.metrics == metrics;
  }

  @override
  int get hashCode => Object.hash(raw, metrics);
}
