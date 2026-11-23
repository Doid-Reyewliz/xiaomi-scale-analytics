import 'package:xiaomi_scale_analytics/core/constants/ble_constants.dart';
import 'package:xiaomi_scale_analytics/core/domain/entities/entities.dart';

/// Deterministic seed builders for opaque-box E2E tests.
abstract final class SeedFixtures {
  static final DateTime baseDate = DateTime.utc(2026, 11, 1, 8, 0, 0);

  // ---------------------------------------------------------------------------
  // UserProfile fixtures
  // ---------------------------------------------------------------------------

  static UserProfile adultMale({
    int? id,
    String name = 'Alex',
    double heightCm = 178.0,
    double targetWeightKg = 74.0,
  }) {
    return UserProfile(
      id: id,
      name: name,
      gender: Gender.male,
      birthdate: DateTime.utc(1992, 5, 14),
      heightCm: heightCm,
      targetWeightKg: targetWeightKg,
    );
  }

  static UserProfile adultFemale({
    int? id,
    String name = 'Elena',
    double heightCm = 165.0,
    double targetWeightKg = 58.0,
  }) {
    return UserProfile(
      id: id,
      name: name,
      gender: Gender.female,
      birthdate: DateTime.utc(1994, 9, 22),
      heightCm: heightCm,
      targetWeightKg: targetWeightKg,
    );
  }

  static UserProfile youth({int? id, String name = 'Leo'}) {
    return UserProfile(
      id: id,
      name: name,
      gender: Gender.male,
      birthdate: DateTime.utc(2016, 3, 10),
      heightCm: 138.0,
      targetWeightKg: 32.0,
    );
  }

  static UserProfile senior({int? id, String name = 'Martha'}) {
    return UserProfile(
      id: id,
      name: name,
      gender: Gender.female,
      birthdate: DateTime.utc(1946, 1, 5),
      heightCm: 160.0,
      targetWeightKg: 60.0,
    );
  }

  static UserProfile extremeBoundsMin({int? id}) {
    return UserProfile(
      id: id,
      name: 'MinBound',
      gender: Gender.female,
      birthdate: DateTime.utc(2020, 1, 1), // ~6 years old
      heightCm: 90.0,
      targetWeightKg: 15.0,
    );
  }

  static UserProfile extremeBoundsMax({int? id}) {
    return UserProfile(
      id: id,
      name: 'MaxBound',
      gender: Gender.male,
      birthdate: DateTime.utc(1927, 1, 1), // ~99 years old
      heightCm: 220.0,
      targetWeightKg: 110.0,
    );
  }

  // ---------------------------------------------------------------------------
  // BleScaleReading fixtures (0x181D & 0x181B)
  // ---------------------------------------------------------------------------

  /// Mi Body Composition Scale 2 (0x181B) stabilized + BIA complete reading.
  static BleScaleReading biaReading({
    double weightKg = 76.4,
    int impedanceOhm = 502,
    WeightUnit unit = WeightUnit.kg,
    DateTime? timestamp,
    bool isStabilized = true,
    bool isImpedanceCompleted = true,
    bool weightRemoved = false,
  }) {
    return BleScaleReading(
      weightKg: weightKg,
      unit: unit,
      timestamp: timestamp ?? baseDate,
      isStabilized: isStabilized,
      isImpedanceCompleted: isImpedanceCompleted,
      weightRemoved: weightRemoved,
      impedanceOhm: impedanceOhm,
      rawHex: '0222EA070B01080000F601B83B',
      deviceId: 'MI_BCS_01',
      deviceName: 'MIBFS',
    );
  }

  /// Mi Smart Scale 1/2 (0x181D) weight-only stabilized reading.
  static BleScaleReading weightOnlyReading({
    double weightKg = 76.4,
    WeightUnit unit = WeightUnit.kg,
    DateTime? timestamp,
    bool isStabilized = true,
    bool weightRemoved = false,
  }) {
    return BleScaleReading(
      weightKg: weightKg,
      unit: unit,
      timestamp: timestamp ?? baseDate,
      isStabilized: isStabilized,
      isImpedanceCompleted: false,
      weightRemoved: weightRemoved,
      impedanceOhm: null,
      rawHex: '22EA070B01080000B83B',
      deviceId: 'MI_SCALE_01',
      deviceName: 'MI_SCALE',
    );
  }

  /// 0x181B reading with `0xFFFD` missing/invalid impedance marker.
  static BleScaleReading missingImpedance0xFFFD({
    double weightKg = 75.8,
    DateTime? timestamp,
  }) {
    return BleScaleReading(
      weightKg: weightKg,
      unit: WeightUnit.kg,
      timestamp: timestamp ?? baseDate,
      isStabilized: true,
      isImpedanceCompleted: false,
      weightRemoved: false,
      impedanceOhm: BleConstants.invalidImpedanceMarker,
      rawHex: '0220EA070B01080000FDFF903B',
      deviceId: 'MI_BCS_01',
      deviceName: 'MIBFS',
    );
  }

  /// Weight-removed event closing an active weighing session.
  static BleScaleReading weightRemovedEvent({DateTime? timestamp}) {
    return BleScaleReading(
      weightKg: 0.0,
      unit: WeightUnit.kg,
      timestamp: timestamp ?? baseDate.add(const Duration(seconds: 5)),
      isStabilized: false,
      isImpedanceCompleted: false,
      weightRemoved: true,
      impedanceOhm: null,
      rawHex: '0280EA070B0108000500000000',
      deviceId: 'MI_BCS_01',
      deviceName: 'MIBFS',
    );
  }

  /// Reading normalized from `lbs` (e.g., 165.0 lbs -> ~74.84 kg).
  static BleScaleReading lbsNormalizedReading({
    double lbs = 165.0,
    int? impedanceOhm = 495,
    DateTime? timestamp,
  }) {
    final kg = double.parse((lbs * 0.45359237).toStringAsFixed(2));
    return BleScaleReading(
      weightKg: kg,
      unit: WeightUnit.lbs,
      timestamp: timestamp ?? baseDate,
      isStabilized: true,
      isImpedanceCompleted: impedanceOhm != null,
      weightRemoved: false,
      impedanceOhm: impedanceOhm,
      rawHex: '0322EA070B01080000EF017440',
      deviceId: 'MI_BCS_01',
      deviceName: 'MIBFS',
    );
  }

  /// Reading normalized from `jin` (1 jin = 0.5 kg; e.g., 150.0 jin -> 75.0 kg).
  static BleScaleReading jinNormalizedReading({
    double jin = 150.0,
    int? impedanceOhm = 500,
    DateTime? timestamp,
  }) {
    final kg = double.parse((jin * 0.5).toStringAsFixed(2));
    return BleScaleReading(
      weightKg: kg,
      unit: WeightUnit.jin,
      timestamp: timestamp ?? baseDate,
      isStabilized: true,
      isImpedanceCompleted: impedanceOhm != null,
      weightRemoved: false,
      impedanceOhm: impedanceOhm,
      rawHex: '1222EA070B01080000F401983A',
      deviceId: 'MI_BCS_01',
      deviceName: 'MIBFS',
    );
  }

  /// Reading carrying an invalid/unset scale clock timestamp (epoch 1970).
  static BleScaleReading invalidTimestampReading({double weightKg = 74.2}) {
    return BleScaleReading(
      weightKg: weightKg,
      unit: WeightUnit.kg,
      timestamp: DateTime.utc(1970, 1, 1, 0, 0, 0),
      isStabilized: true,
      isImpedanceCompleted: true,
      weightRemoved: false,
      impedanceOhm: 510,
      rawHex: '0222B2070101000000FE01F839',
      deviceId: 'MI_BCS_01',
      deviceName: 'MIBFS',
    );
  }

  // ---------------------------------------------------------------------------
  // 7-day & 30-day deterministic history series with water fluctuations
  // ---------------------------------------------------------------------------

  /// Deterministic 7-day series trending gently downward with hydration noise.
  static List<RawMeasurementData> sevenDaySeries({
    required int userId,
    DateTime? startDate,
    double startWeightKg = 78.0,
  }) {
    final start = startDate ?? baseDate;
    const noise = <double>[0.0, 0.4, -0.3, 0.2, -0.5, 0.3, -0.4];
    return List<RawMeasurementData>.generate(7, (i) {
      final weight = double.parse(
        (startWeightKg - (i * 0.15) + noise[i]).toStringAsFixed(2),
      );
      return RawMeasurementData(
        userId: userId,
        timestamp: start.add(Duration(days: i)),
        weightKg: weight,
        impedanceOhm: 500 + (i % 3) * 4,
        rawHex: '0222EA070B0${i + 1}080000F4010000',
      );
    });
  }

  /// Deterministic 30-day weight-loss series with realistic +/- 1.2 kg daily
  /// water fluctuations (periodic + single-day hydration spike on day 14).
  static List<RawMeasurementData> thirtyDaySeriesWithWaterNoise({
    required int userId,
    DateTime? startDate,
    double startWeightKg = 80.0,
    double dailyFatLossKg = 0.1,
  }) {
    final start = startDate ?? baseDate;
    const cyclicWaterNoise = <double>[
      0.0,
      0.5,
      -0.4,
      0.8,
      -0.6,
      0.3,
      -0.9,
      0.2,
      1.1,
      -0.5,
      0.4,
      -0.8,
      0.6,
      -0.3,
      1.2, // day 14 hydration spike
      0.4,
      -0.7,
      0.3,
      -0.5,
      0.6,
      -0.4,
      0.2,
      -0.8,
      0.5,
      -0.3,
      0.4,
      -0.6,
      0.2,
      -0.4,
      0.0,
    ];

    return List<RawMeasurementData>.generate(30, (i) {
      final weight = double.parse(
        (startWeightKg - (i * dailyFatLossKg) + cyclicWaterNoise[i])
            .toStringAsFixed(2),
      );
      return RawMeasurementData(
        userId: userId,
        timestamp: start.add(Duration(days: i)),
        weightKg: weight,
        impedanceOhm: 520 - (i ~/ 2),
        rawHex: '0222EA070B0108000008020000',
      );
    });
  }
}
