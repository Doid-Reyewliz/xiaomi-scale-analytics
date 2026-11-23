import 'package:flutter_test/flutter_test.dart';
import 'package:xiaomi_scale_analytics/core/domain/entities/enums.dart';
import 'package:xiaomi_scale_analytics/core/errors/app_exception.dart';
import 'package:xiaomi_scale_analytics/features/ble_scale/data/parsers/xiaomi_scale_packet_parser.dart';

void main() {
  const parser = XiaomiScalePacketParser();

  group('XiaomiScalePacketParser - 0x181B (Body Composition)', () {
    test('parses openScale #477 real hex fixture accurately', () {
      final bytes = XiaomiScalePacketParser.hexToBytes(
        '03 26 E3 07 04 1E 0B 32 21 D3 01 0E 51',
      );
      final reading = parser.parseBodyCompositionPacket(
        bytes,
        deviceId: 'AA:BB:CC:DD:EE:FF',
        deviceName: 'MIBCS',
      );

      expect(reading.unit, WeightUnit.lbs);
      expect(reading.weightKg, closeTo(207.50 * 0.45359237, 0.0001));
      expect(reading.timestamp, DateTime.utc(2019, 4, 30, 11, 50, 33));
      expect(reading.impedanceOhm, 467); // 0x01D3
      expect(reading.isImpedanceCompleted, isTrue);
      expect(reading.isStabilized, isTrue);
      expect(reading.weightRemoved, isFalse);
      expect(reading.isCompleteMeasurement, isTrue);
      expect(reading.rawHex, '0326E307041E0B3221D3010E51');
      expect(reading.deviceId, 'AA:BB:CC:DD:EE:FF');
      expect(reading.deviceName, 'MIBCS');
    });

    test('treats 0xFFFD impedance marker as null and incomplete', () {
      // kg (0x02), stabilized + hasImpedance flag (0x22), 2026-05-10 08:15:00,
      // impedance 0xFFFD (FD FF), weight 14000 (0x36B0 -> B0 36) = 70.0 kg.
      final bytes = XiaomiScalePacketParser.hexToBytes(
        '02 22 EA 07 05 0A 08 0F 00 FD FF B0 36',
      );
      final reading = parser.parseBodyCompositionPacket(bytes);

      expect(reading.unit, WeightUnit.kg);
      expect(reading.weightKg, closeTo(70.0, 0.0001));
      expect(reading.isStabilized, isTrue);
      expect(reading.impedanceOhm, isNull);
      expect(reading.isImpedanceCompleted, isFalse);
    });

    test('treats 0x0000 impedance as null and incomplete', () {
      final bytes = XiaomiScalePacketParser.hexToBytes(
        '02 22 EA 07 05 0A 08 0F 00 00 00 B0 36',
      );
      final reading = parser.parseBodyCompositionPacket(bytes);

      expect(reading.impedanceOhm, isNull);
      expect(reading.isImpedanceCompleted, isFalse);
    });

    test('treats impedance < 100 or > 1500 Ohm as null and incomplete', () {
      // 99 Ohm (0x0063 -> 63 00)
      final lowImpedance = XiaomiScalePacketParser.hexToBytes(
        '02 22 EA 07 05 0A 08 0F 00 63 00 B0 36',
      );
      final lowReading = parser.parseBodyCompositionPacket(lowImpedance);
      expect(lowReading.impedanceOhm, isNull);
      expect(lowReading.isImpedanceCompleted, isFalse);

      // 1501 Ohm (0x05DD -> DD 05)
      final highImpedance = XiaomiScalePacketParser.hexToBytes(
        '02 22 EA 07 05 0A 08 0F 00 DD 05 B0 36',
      );
      final highReading = parser.parseBodyCompositionPacket(highImpedance);
      expect(highReading.impedanceOhm, isNull);
      expect(highReading.isImpedanceCompleted, isFalse);
    });

    test('parses jin unit, unstabilized, and weightRemoved flags', () {
      // ctrlByte0 = 0x10 (jin), ctrlByte1 = 0x00 (unstabilized),
      // weightRaw = 14000 (0x36B0 -> B0 36) => 140.00 jin = 70.0 kg.
      final unstabilized = XiaomiScalePacketParser.hexToBytes(
        '10 00 EA 07 05 0A 08 0F 00 F4 01 B0 36',
      );
      final r1 = parser.parseBodyCompositionPacket(unstabilized);
      expect(r1.unit, WeightUnit.jin);
      expect(r1.weightKg, closeTo(70.0, 0.0001));
      expect(r1.isStabilized, isFalse);
      expect(r1.weightRemoved, isFalse);
      expect(r1.isCompleteMeasurement, isFalse);

      // ctrlByte1 = 0xA0 (stabilized + weightRemoved)
      final removed = XiaomiScalePacketParser.hexToBytes(
        '10 A0 EA 07 05 0A 08 0F 00 F4 01 B0 36',
      );
      final r2 = parser.parseBodyCompositionPacket(removed);
      expect(r2.isStabilized, isTrue);
      expect(r2.weightRemoved, isTrue);
      expect(r2.isCompleteMeasurement, isFalse);
    });

    test('throws BleException when 0x181B packet has fewer than 13 bytes', () {
      final truncated = List<int>.filled(12, 0);
      expect(
        () => parser.parseBodyCompositionPacket(truncated),
        throwsA(isA<BleException>()),
      );
    });
  });

  group('XiaomiScalePacketParser - 0x181D (Weight Scale)', () {
    test('parses kg, lbs, and jin 10-byte frames', () {
      // 0x181D: flags(1), weight(2), year(2), month(1), day(1), h(1), m(1), s(1)
      // kg stabilized: flags=0x20, weight=14000 (B0 36) => 70.0 kg
      final kgBytes = XiaomiScalePacketParser.hexToBytes(
        '20 B0 36 EA 07 06 0F 09 1E 2D',
      );
      final kgReading = parser.parseWeightScalePacket(kgBytes);
      expect(kgReading.unit, WeightUnit.kg);
      expect(kgReading.weightKg, closeTo(70.0, 0.0001));
      expect(kgReading.isStabilized, isTrue);
      expect(kgReading.isImpedanceCompleted, isFalse);
      expect(kgReading.impedanceOhm, isNull);
      expect(kgReading.timestamp, DateTime.utc(2026, 6, 15, 9, 30, 45));

      // lbs stabilized: flags=0x21, weight=15000 (98 3A) => 150.0 lbs
      final lbsBytes = XiaomiScalePacketParser.hexToBytes(
        '21 98 3A EA 07 06 0F 09 1E 2D',
      );
      final lbsReading = parser.parseWeightScalePacket(lbsBytes);
      expect(lbsReading.unit, WeightUnit.lbs);
      expect(lbsReading.weightKg, closeTo(150.0 * 0.45359237, 0.0001));

      // jin stabilized: flags=0x30, weight=14000 (B0 36) => 140.0 jin = 70.0 kg
      final jinBytes = XiaomiScalePacketParser.hexToBytes(
        '30 B0 36 EA 07 06 0F 09 1E 2D',
      );
      final jinReading = parser.parseWeightScalePacket(jinBytes);
      expect(jinReading.unit, WeightUnit.jin);
      expect(jinReading.weightKg, closeTo(70.0, 0.0001));
    });

    test('falls back to fallbackNow.toUtc() on year < 2000 or Feb 30 rollover', () {
      final fallback = DateTime.utc(2026, 11, 17, 12, 0, 0);

      // Year 1970 (0x07B2 -> B2 07)
      final year1970 = XiaomiScalePacketParser.hexToBytes(
        '20 B0 36 B2 07 01 01 00 00 00',
      );
      final r1 = parser.parseWeightScalePacket(year1970, fallbackNow: fallback);
      expect(r1.timestamp, fallback);

      // Feb 30 2026 (year=0x07EA -> EA 07, month=02, day=30 -> 1E)
      final feb30 = XiaomiScalePacketParser.hexToBytes(
        '20 B0 36 EA 07 02 1E 10 00 00',
      );
      final r2 = parser.parseWeightScalePacket(feb30, fallbackNow: fallback);
      expect(r2.timestamp, fallback);
    });

    test('throws BleException when 0x181D packet has fewer than 10 bytes', () {
      final truncated = List<int>.filled(9, 0);
      expect(
        () => parser.parseWeightScalePacket(truncated),
        throwsA(isA<BleException>()),
      );
    });
  });

  group('XiaomiScalePacketParser - tryParseServiceData', () {
    test('supports 16-bit and 128-bit UUIDs case-insensitively', () {
      final bytes181b = XiaomiScalePacketParser.hexToBytes(
        '03 26 E3 07 04 1E 0B 32 21 D3 01 0E 51',
      );
      final bytes181d = XiaomiScalePacketParser.hexToBytes(
        '20 B0 36 EA 07 06 0F 09 1E 2D',
      );

      final r16b = parser.tryParseServiceData(<String, List<int>>{
        '181B': bytes181b,
      });
      expect(r16b, isNotNull);
      expect(r16b!.impedanceOhm, 467);

      final r128b = parser.tryParseServiceData(<String, List<int>>{
        '0000181b-0000-1000-8000-00805f9b34fb': bytes181b,
      });
      expect(r128b, isNotNull);
      expect(r128b!.impedanceOhm, 467);

      final r16d = parser.tryParseServiceData(<String, List<int>>{
        '181d': bytes181d,
      });
      expect(r16d, isNotNull);
      expect(r16d!.weightKg, closeTo(70.0, 0.0001));

      final r128d = parser.tryParseServiceData(<String, List<int>>{
        '0000181D-0000-1000-8000-00805F9B34FB': bytes181d,
      });
      expect(r128d, isNotNull);
      expect(r128d!.weightKg, closeTo(70.0, 0.0001));

      final unknown = parser.tryParseServiceData(<String, List<int>>{
        '180f': <int>[100],
      });
      expect(unknown, isNull);
    });
  });
}
