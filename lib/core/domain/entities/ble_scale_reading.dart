import 'enums.dart';

/// Parsed BLE packet reading from a Xiaomi scale (0x181D, 0x181B, or 0xFE95).
class BleScaleReading {
  const BleScaleReading({
    required this.weightKg,
    required this.unit,
    required this.timestamp,
    required this.isStabilized,
    required this.isImpedanceCompleted,
    required this.weightRemoved,
    this.impedanceOhm,
    required this.rawHex,
    this.deviceId,
    this.deviceName,
    this.expectsImpedance,
  });

  final double weightKg;
  final WeightUnit unit;
  final DateTime timestamp;
  final bool isStabilized;
  final bool isImpedanceCompleted;
  final bool weightRemoved;
  final int? impedanceOhm;
  final String rawHex;
  final String? deviceId;
  final String? deviceName;

  /// Optional override indicating whether this scale packet expects an impedance
  /// follow-up when [isStabilized] is true and [isImpedanceCompleted] is false.
  /// When `null`, [ScaleSessionManager] falls back to packet byte length.
  final bool? expectsImpedance;

  bool get isCompleteMeasurement => isStabilized && !weightRemoved;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is BleScaleReading &&
        other.weightKg == weightKg &&
        other.unit == unit &&
        other.timestamp == timestamp &&
        other.isStabilized == isStabilized &&
        other.isImpedanceCompleted == isImpedanceCompleted &&
        other.weightRemoved == weightRemoved &&
        other.impedanceOhm == impedanceOhm &&
        other.rawHex == rawHex &&
        other.deviceId == deviceId &&
        other.deviceName == deviceName &&
        other.expectsImpedance == expectsImpedance;
  }

  @override
  int get hashCode => Object.hash(
    weightKg,
    unit,
    timestamp,
    isStabilized,
    isImpedanceCompleted,
    weightRemoved,
    impedanceOhm,
    rawHex,
    deviceId,
    deviceName,
    expectsImpedance,
  );
}
