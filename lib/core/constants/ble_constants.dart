/// Bluetooth Low Energy constants for Xiaomi Mi Smart Scale 1/2,
/// Mi Body Composition Scale 1/2, and Xiaomi Body Composition Scale S400 / S200.
abstract final class BleConstants {
  /// Standard Bluetooth SIG 128-bit base UUID suffix.
  static const String baseUuidSuffix = '-0000-1000-8000-00805f9b34fb';

  /// Weight Scale Service UUID (0x181D).
  static const String weightScaleServiceUuid16 = '181d';
  static const String weightScaleServiceUuid = '0000181d$baseUuidSuffix';

  /// Body Composition Service UUID (0x181B).
  static const String bodyCompositionServiceUuid16 = '181b';
  static const String bodyCompositionServiceUuid = '0000181b$baseUuidSuffix';

  /// Xiaomi MiBeacon Service UUID (0xFE95).
  static const String miBeaconServiceUuid16 = 'fe95';
  static const String miBeaconServiceUuid = '0000fe95$baseUuidSuffix';

  /// Weight Measurement Characteristic UUID (0x2A9D).
  static const String weightMeasurementCharUuid16 = '2a9d';
  static const String weightMeasurementCharUuid = '00002a9d$baseUuidSuffix';

  /// Body Composition Measurement Characteristic UUID (0x2A9C).
  static const String bodyCompositionCharUuid16 = '2a9c';
  static const String bodyCompositionCharUuid = '00002a9c$baseUuidSuffix';

  /// Raw weight scaling factors.
  static const double kgScaleFactor = 200.0;
  static const double lbsScaleFactor = 100.0;
  static const double jinScaleFactor = 100.0;

  /// Invalid or unfinished impedance marker in 0x181B packets.
  static const int invalidImpedanceMarker = 0xFFFD;

  /// Expected packet lengths in bytes.
  static const int weightScalePacketLength = 10;
  static const int bodyCompositionPacketLength = 13;

  /// MiBeacon Product IDs (uint16 LE) for Xiaomi Body Composition Scale S400 (MJTZC01YM).
  static const Set<int> s400ProductIds = <int>{
    0x30D9,
    0x3BD5,
    0x48CF,
    0x4FC2,
  };

  /// MiBeacon Product IDs (uint16 LE) for Xiaomi Body Composition Scale S400 Pro (MJTZC03YM).
  static const Set<int> s400ProProductIds = <int>{
    0x4B05,
    0x78BD,
  };

  /// MiBeacon Product IDs (uint16 LE) for Xiaomi Smart Scale S200 (MJTZC02YM).
  static const Set<int> s200ProductIds = <int>{
    0x45C9,
    0x4C04,
    0x4DCB,
  };

  /// Combined set of all supported MiBeacon Xiaomi scale Product IDs.
  static const Set<int> allMiBeaconScaleProductIds = <int>{
    ...s400ProductIds,
    ...s400ProProductIds,
    ...s200ProductIds,
  };

  /// MiBeacon TLV object ID for S400 / S400 Pro body composition measurements.
  static const int s400MeasurementObjectId = 0x6E16;

  /// MiBeacon TLV object ID for S200 weight-only measurements.
  static const int s200MeasurementObjectId = 0x4E16;

  /// Known Xiaomi scale advertised BLE device name prefixes.
  static const List<String> deviceNamePrefixes = <String>[
    'MIBCS',
    'MIBFS',
    'MI_SCALE',
    'MI SCALE',
    'XMTZC',
    'MJTZC',
  ];
}
