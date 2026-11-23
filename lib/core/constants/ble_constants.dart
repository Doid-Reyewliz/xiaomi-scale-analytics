/// Bluetooth Low Energy constants for Xiaomi Mi Smart Scale 1/2
/// and Mi Body Composition Scale 1/2.
abstract final class BleConstants {
  /// Standard Bluetooth SIG 128-bit base UUID suffix.
  static const String baseUuidSuffix = '-0000-1000-8000-00805f9b34fb';

  /// Weight Scale Service UUID (0x181D).
  static const String weightScaleServiceUuid16 = '181d';
  static const String weightScaleServiceUuid = '0000181d$baseUuidSuffix';

  /// Body Composition Service UUID (0x181B).
  static const String bodyCompositionServiceUuid16 = '181b';
  static const String bodyCompositionServiceUuid = '0000181b$baseUuidSuffix';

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

  /// Known Xiaomi scale advertised BLE device name prefixes.
  static const List<String> deviceNamePrefixes = <String>[
    'MIBCS',
    'MIBFS',
    'MI_SCALE',
    'MI SCALE',
    'XMTZC',
  ];
}
