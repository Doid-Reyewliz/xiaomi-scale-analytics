import '../../../../core/constants/bia_constants.dart';
import '../../../../core/constants/ble_constants.dart';
import '../../../../core/domain/entities/ble_scale_reading.dart';
import '../../../../core/domain/entities/enums.dart';
import '../../../../core/domain/entities/scale_config.dart';
import '../../../../core/errors/app_exception.dart';
import 'mibeacon_scale_parser.dart';

/// Parses raw BLE advertisement and GATT packets from Xiaomi Mi Smart Scale 1/2
/// (`0x181D` / `0x2A9D`) and Mi Body Composition Scale 1/2 (`0x181B` / `0x2A9C`).
class XiaomiScalePacketParser {
  const XiaomiScalePacketParser();

  static const double _lbsToKgFactor = 0.45359237;
  static const double _jinToKgFactor = 0.5;

  /// Parses a Weight Scale Service (`0x181D` / `0x2A9D`) 10-byte packet.
  ///
  /// Throws [BleException] if [bytes] has fewer than 10 bytes.
  BleScaleReading parseWeightScalePacket(
    List<int> bytes, {
    String? deviceId,
    String? deviceName,
    DateTime? fallbackNow,
  }) {
    if (bytes.length < BleConstants.weightScalePacketLength) {
      throw BleException(
        'Weight Scale (0x181D) packet too short: expected at least '
        '${BleConstants.weightScalePacketLength} bytes, got ${bytes.length}.',
      );
    }

    final flags = bytes[0] & 0xFF;
    final isLbs = (flags & 0x01) != 0;
    final isJin = (flags & 0x10) != 0;
    final isStabilized = (flags & 0x20) != 0;
    final weightRemoved = (flags & 0x80) != 0;

    final unit = _resolveUnit(isLbs: isLbs, isJin: isJin);
    final weightRaw = _readUint16Le(bytes, 1);
    final weightKg = _normalizeWeightKg(weightRaw, unit);

    final timestamp = _parseTimestamp(
      year: _readUint16Le(bytes, 3),
      month: bytes[5] & 0xFF,
      day: bytes[6] & 0xFF,
      hour: bytes[7] & 0xFF,
      minute: bytes[8] & 0xFF,
      second: bytes[9] & 0xFF,
      fallbackNow: fallbackNow,
    );

    return BleScaleReading(
      weightKg: weightKg,
      unit: unit,
      timestamp: timestamp,
      isStabilized: isStabilized,
      isImpedanceCompleted: false,
      weightRemoved: weightRemoved,
      impedanceOhm: null,
      rawHex: bytesToHex(bytes),
      deviceId: deviceId,
      deviceName: deviceName,
    );
  }

  /// Parses a Body Composition Service (`0x181B` / `0x2A9C`) 13-byte packet.
  ///
  /// Throws [BleException] if [bytes] has fewer than 13 bytes.
  BleScaleReading parseBodyCompositionPacket(
    List<int> bytes, {
    String? deviceId,
    String? deviceName,
    DateTime? fallbackNow,
  }) {
    if (bytes.length < BleConstants.bodyCompositionPacketLength) {
      throw BleException(
        'Body Composition (0x181B) packet too short: expected at least '
        '${BleConstants.bodyCompositionPacketLength} bytes, got ${bytes.length}.',
      );
    }

    final ctrlByte0 = bytes[0] & 0xFF;
    final ctrlByte1 = bytes[1] & 0xFF;

    final isLbs = (ctrlByte0 & 0x01) != 0;
    final isJin = (ctrlByte0 & 0x10) != 0;
    final unit = _resolveUnit(isLbs: isLbs, isJin: isJin);

    final hasImpedanceFlag = (ctrlByte1 & 0x02) != 0;
    final isStabilized = (ctrlByte1 & 0x20) != 0;
    final weightRemoved = (ctrlByte1 & 0x80) != 0;

    final timestamp = _parseTimestamp(
      year: _readUint16Le(bytes, 2),
      month: bytes[4] & 0xFF,
      day: bytes[5] & 0xFF,
      hour: bytes[6] & 0xFF,
      minute: bytes[7] & 0xFF,
      second: bytes[8] & 0xFF,
      fallbackNow: fallbackNow,
    );

    final impedanceRaw = _readUint16Le(bytes, 9);
    final isValidImpedance =
        hasImpedanceFlag &&
        impedanceRaw != BleConstants.invalidImpedanceMarker &&
        impedanceRaw != 0 &&
        impedanceRaw >= BiaConstants.minImpedanceOhm &&
        impedanceRaw <= BiaConstants.maxImpedanceOhm;

    final int? impedanceOhm = isValidImpedance ? impedanceRaw : null;
    final isImpedanceCompleted = isValidImpedance;

    final weightRaw = _readUint16Le(bytes, 11);
    final weightKg = _normalizeWeightKg(weightRaw, unit);

    return BleScaleReading(
      weightKg: weightKg,
      unit: unit,
      timestamp: timestamp,
      isStabilized: isStabilized,
      isImpedanceCompleted: isImpedanceCompleted,
      weightRemoved: weightRemoved,
      impedanceOhm: impedanceOhm,
      rawHex: bytesToHex(bytes),
      deviceId: deviceId,
      deviceName: deviceName,
    );
  }

  /// Attempts to parse BLE advertisement [serviceData] keyed by 16-bit
  /// (`181b` / `181d` / `fe95`) or 128-bit (`0000181b-...` / `0000181d-...` /
  /// `0000fe95-...`) UUIDs.
  ///
  /// For `0xFE95` (MiBeacon S400 / S200), pass [scaleConfigs] or [bindkey] (and
  /// optional [overrideMac] and stateful [miBeaconParser]).
  ///
  /// Returns `null` if no supported service UUID is present or if the payload
  /// is malformed.
  BleScaleReading? tryParseServiceData(
    Map<String, List<int>> serviceData, {
    String? deviceId,
    String? deviceName,
    DateTime? fallbackNow,
    List<ScaleConfig> scaleConfigs = const <ScaleConfig>[],
    List<int>? bindkey,
    String? overrideMac,
    MiBeaconScaleParser? miBeaconParser,
  }) {
    for (final entry in serviceData.entries) {
      final normalizedUuid = entry.key.trim().toLowerCase();
      if (_isBodyCompositionServiceUuid(normalizedUuid)) {
        try {
          return parseBodyCompositionPacket(
            entry.value,
            deviceId: deviceId,
            deviceName: deviceName,
            fallbackNow: fallbackNow,
          );
        } on BleException {
          continue;
        }
      }
      if (_isWeightScaleServiceUuid(normalizedUuid)) {
        try {
          return parseWeightScalePacket(
            entry.value,
            deviceId: deviceId,
            deviceName: deviceName,
            fallbackNow: fallbackNow,
          );
        } on BleException {
          continue;
        }
      }
      if (_isMiBeaconServiceUuid(normalizedUuid)) {
        final parser = miBeaconParser ?? MiBeaconScaleParser();
        final result = parser.parsePacket(
          entry.value,
          configs: scaleConfigs,
          bindkey: bindkey,
          deviceId: deviceId,
          overrideMac: overrideMac,
          deviceName: deviceName,
          fallbackNow: fallbackNow,
        );
        if (result?.reading != null) {
          return result!.reading;
        }
      }
    }
    return null;
  }

  /// Decodes a hex string (with optional spaces, colons, hyphens, or `0x`
  /// prefixes) into raw bytes.
  static List<int> hexToBytes(String hex) {
    final cleaned = hex
        .replaceAll(RegExp(r'0x', caseSensitive: false), '')
        .replaceAll(RegExp(r'[\s:\-]+'), '');
    if (cleaned.isEmpty || cleaned.length.isOdd) {
      throw BleException('Invalid hex string length: "${hex.trim()}".');
    }
    final bytes = <int>[];
    for (var i = 0; i < cleaned.length; i += 2) {
      final byteStr = cleaned.substring(i, i + 2);
      final parsed = int.tryParse(byteStr, radix: 16);
      if (parsed == null) {
        throw BleException('Invalid hex byte "$byteStr" in "$hex".');
      }
      bytes.add(parsed);
    }
    return bytes;
  }

  /// Encodes raw [bytes] as a contiguous uppercase hexadecimal string.
  static String bytesToHex(List<int> bytes) {
    final buffer = StringBuffer();
    for (final byte in bytes) {
      buffer.write((byte & 0xFF).toRadixString(16).padLeft(2, '0').toUpperCase());
    }
    return buffer.toString();
  }

  static bool _isBodyCompositionServiceUuid(String lowerUuid) {
    return lowerUuid == BleConstants.bodyCompositionServiceUuid16 ||
        lowerUuid == BleConstants.bodyCompositionServiceUuid;
  }

  static bool _isWeightScaleServiceUuid(String lowerUuid) {
    return lowerUuid == BleConstants.weightScaleServiceUuid16 ||
        lowerUuid == BleConstants.weightScaleServiceUuid;
  }

  static bool _isMiBeaconServiceUuid(String lowerUuid) {
    return lowerUuid == BleConstants.miBeaconServiceUuid16 ||
        lowerUuid == BleConstants.miBeaconServiceUuid;
  }

  static WeightUnit _resolveUnit({required bool isLbs, required bool isJin}) {
    if (isLbs) return WeightUnit.lbs;
    if (isJin) return WeightUnit.jin;
    return WeightUnit.kg;
  }

  static int _readUint16Le(List<int> bytes, int offset) {
    return (bytes[offset] & 0xFF) | ((bytes[offset + 1] & 0xFF) << 8);
  }

  static double _normalizeWeightKg(int weightRaw, WeightUnit unit) {
    return switch (unit) {
      WeightUnit.kg => weightRaw / BleConstants.kgScaleFactor,
      WeightUnit.lbs =>
        (weightRaw / BleConstants.lbsScaleFactor) * _lbsToKgFactor,
      WeightUnit.jin =>
        (weightRaw / BleConstants.jinScaleFactor) * _jinToKgFactor,
    };
  }

  static DateTime _parseTimestamp({
    required int year,
    required int month,
    required int day,
    required int hour,
    required int minute,
    required int second,
    DateTime? fallbackNow,
  }) {
    if (year < 2000 ||
        month < 1 ||
        month > 12 ||
        day < 1 ||
        day > 31 ||
        hour < 0 ||
        hour > 23 ||
        minute < 0 ||
        minute > 59 ||
        second < 0 ||
        second > 59) {
      return (fallbackNow ?? DateTime.now()).toUtc();
    }

    final candidate = DateTime.utc(year, month, day, hour, minute, second);
    // Reject calendar rollovers such as Feb 30 -> Mar 2.
    if (candidate.year != year ||
        candidate.month != month ||
        candidate.day != day ||
        candidate.hour != hour ||
        candidate.minute != minute ||
        candidate.second != second) {
      return (fallbackNow ?? DateTime.now()).toUtc();
    }

    return candidate;
  }
}
