import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pointycastle/export.dart';
import 'package:xiaomi_scale_analytics/core/domain/entities/ble_scale_reading.dart';
import 'package:xiaomi_scale_analytics/core/domain/entities/scale_config.dart';
import 'package:xiaomi_scale_analytics/features/ble_scale/data/datasources/flutter_blue_plus_data_source.dart';
import 'package:xiaomi_scale_analytics/features/ble_scale/data/parsers/mibeacon_decryptor.dart';
import 'package:xiaomi_scale_analytics/features/ble_scale/data/parsers/mibeacon_scale_parser.dart';
import 'package:xiaomi_scale_analytics/features/ble_scale/data/parsers/xiaomi_scale_packet_parser.dart';
import 'package:xiaomi_scale_analytics/features/ble_scale/domain/scale_session_manager.dart';

void main() {
  // Public xiaomi-ble test vectors (see Bluetooth-Devices/xiaomi-ble tests/test_parser.py).
  const macV1V2 = '8C:D0:B2:F6:BE:EF';
  const keyV1V2 = '0728974d657a4b60964c1b1677f35f7c';
  const hexVector1Packet1 = '4859d53b0abc078ff2348c844138e930220000009e538599';
  const hexVector2Packet2 = '4859d53b0bd6ef0b25db72785e7e2f46d6000000d8642df6';

  const macV3Pro = 'D0:7B:6F:F6:BE:EF';
  const keyV3Pro = '5b3c8a1e9d2f47c6b0a4e8d1c7f29a63';
  const hexVector3ProPacket2 = '4859054b12a3bc6db82994e10dd162d0340000005e55f7e5';

  const macV4V5 = '04:AE:47:67:C6:7C';
  const keyV4V5 = '02d2900363ef629c736a4549677acbee';
  const hexVector4Socks = '4859d53b71530438b5894b242c209908da000000479ecda3';
  const hexVector5Reset = '4859d53b72036c6794355a19dbc864bfb3000000e4151dc8';

  const hexVector6Idle4fc2 = '1059c24f0456341238c1a4';

  group('MiBeaconDecryptor (AES-128-CCM RFC 3610)', () {
    const decryptor = MiBeaconDecryptor();

    test('decrypts Vector 1, 2, 3, 4, 5 to exact xiaomi-ble plaintexts', () {
      final pt1 = decryptor.decryptV4V5(
        serviceData: XiaomiScalePacketParser.hexToBytes(hexVector1Packet1),
        payloadOffset: 5,
        macBytes: MiBeaconDecryptor.parseMacBytes(macV1V2)!,
        bindkeyBytes: MiBeaconDecryptor.parseBindkeyBytes(keyV1V2)!,
      );
      expect(
        XiaomiScalePacketParser.bytesToHex(pt1!),
        '166E0901BB52E154ED26F767',
      );

      final pt2 = decryptor.decryptV4V5(
        serviceData: XiaomiScalePacketParser.hexToBytes(hexVector2Packet2),
        payloadOffset: 5,
        macBytes: MiBeaconDecryptor.parseMacBytes(macV1V2)!,
        bindkeyBytes: MiBeaconDecryptor.parseBindkeyBytes(keyV1V2)!,
      );
      expect(
        XiaomiScalePacketParser.bytesToHex(pt2!),
        '166E09010000C04DED26F767',
      );

      final pt3 = decryptor.decryptV4V5(
        serviceData: XiaomiScalePacketParser.hexToBytes(hexVector3ProPacket2),
        payloadOffset: 5,
        macBytes: MiBeaconDecryptor.parseMacBytes(macV3Pro)!,
        bindkeyBytes: MiBeaconDecryptor.parseBindkeyBytes(keyV3Pro)!,
      );
      expect(
        XiaomiScalePacketParser.bytesToHex(pt3!),
        '166E0901FF07D04D0078E768',
      );

      final pt4 = decryptor.decryptV4V5(
        serviceData: XiaomiScalePacketParser.hexToBytes(hexVector4Socks),
        payloadOffset: 5,
        macBytes: MiBeaconDecryptor.parseMacBytes(macV4V5)!,
        bindkeyBytes: MiBeaconDecryptor.parseBindkeyBytes(keyV4V5)!,
      );
      expect(
        XiaomiScalePacketParser.bytesToHex(pt4!),
        '166E0901EBFA0300D50F186A',
      );

      final pt5 = decryptor.decryptV4V5(
        serviceData: XiaomiScalePacketParser.hexToBytes(hexVector5Reset),
        payloadOffset: 5,
        macBytes: MiBeaconDecryptor.parseMacBytes(macV4V5)!,
        bindkeyBytes: MiBeaconDecryptor.parseBindkeyBytes(keyV4V5)!,
      );
      expect(
        XiaomiScalePacketParser.bytesToHex(pt5!),
        '166E090100000000D50F186A',
      );
    });

    test('returns null on wrong bindkey, corrupted MIC, or short lengths', () {
      final bytes = XiaomiScalePacketParser.hexToBytes(hexVector1Packet1);
      final macBytes = MiBeaconDecryptor.parseMacBytes(macV1V2)!;
      final wrongKey = List<int>.filled(16, 0xAA);

      expect(
        decryptor.decryptV4V5(
          serviceData: bytes,
          payloadOffset: 5,
          macBytes: macBytes,
          bindkeyBytes: wrongKey,
        ),
        isNull,
      );

      final corruptedMic = List<int>.from(bytes);
      corruptedMic[corruptedMic.length - 1] ^= 0x01;
      expect(
        decryptor.decryptV4V5(
          serviceData: corruptedMic,
          payloadOffset: 5,
          macBytes: macBytes,
          bindkeyBytes: MiBeaconDecryptor.parseBindkeyBytes(keyV1V2)!,
        ),
        isNull,
      );

      expect(
        decryptor.decryptV4V5(
          serviceData: bytes.sublist(0, 12),
          payloadOffset: 5,
          macBytes: macBytes,
          bindkeyBytes: MiBeaconDecryptor.parseBindkeyBytes(keyV1V2)!,
        ),
        isNull,
      );
    });
  });

  group('MiBeaconScaleParser - S400 / S400 Pro / Idle vectors', () {
    test('assembles Barefoot Packet 1 + Packet 2 (Vectors 1 & 2)', () {
      var now = DateTime.utc(2025, 4, 10, 2, 3, 25);
      final parser = MiBeaconScaleParser(clock: () => now);
      final keyBytes = MiBeaconDecryptor.parseBindkeyBytes(keyV1V2)!;

      // Packet 1: 69.9 kg, 92 bpm, 543.2 Ohm (low), unstabilized
      final r1 = parser.parsePacket(
        XiaomiScalePacketParser.hexToBytes(hexVector1Packet1),
        bindkey: keyBytes,
        deviceId: macV1V2,
      );
      expect(r1, isNotNull);
      expect(r1!.needsBindkey, isFalse);
      expect(r1.heartRateBpm, 92);
      expect(r1.impedanceLowOhm, closeTo(543.2, 0.01));
      expect(r1.profileId, 1);
      expect(r1.reading, isNotNull);
      expect(r1.reading!.weightKg, closeTo(69.9, 0.01));
      expect(r1.reading!.impedanceOhm, 543);
      expect(r1.reading!.isStabilized, isFalse);
      expect(r1.reading!.isImpedanceCompleted, isFalse);

      // Duplicate Packet 1 with same frameCounter (0x0A) is suppressed
      final r1Dup = parser.parsePacket(
        XiaomiScalePacketParser.hexToBytes(hexVector1Packet1),
        bindkey: keyBytes,
        deviceId: macV1V2,
      );
      expect(r1Dup!.isDuplicate, isTrue);
      expect(r1Dup.reading, isNull);

      // Packet 2 within 30s: 497.6 Ohm (high), combined stabilized 69.9 kg + 543 Ohm
      now = now.add(const Duration(seconds: 4));
      final r2 = parser.parsePacket(
        XiaomiScalePacketParser.hexToBytes(hexVector2Packet2),
        bindkey: keyBytes,
        deviceId: macV1V2,
      );
      expect(r2, isNotNull);
      expect(r2!.impedanceHighOhm, closeTo(497.6, 0.01));
      expect(r2.reading, isNotNull);
      expect(r2.reading!.weightKg, closeTo(69.9, 0.01));
      expect(r2.reading!.impedanceOhm, 543);
      expect(r2.reading!.isStabilized, isTrue);
      expect(r2.reading!.isImpedanceCompleted, isTrue);
      expect(r2.reading!.weightRemoved, isFalse);
    });

    test('ignores standalone Packet 2 without fresh Packet 1 (never emits 0.0 kg)', () {
      final parser = MiBeaconScaleParser();
      final keyBytes = MiBeaconDecryptor.parseBindkeyBytes(keyV1V2)!;

      final r2 = parser.parsePacket(
        XiaomiScalePacketParser.hexToBytes(hexVector2Packet2),
        bindkey: keyBytes,
        deviceId: macV1V2,
      );
      expect(r2, isNotNull);
      expect(r2!.impedanceHighOhm, closeTo(497.6, 0.01));
      expect(r2.reading, isNull);
    });

    test('handles S400 Pro Packet 2 mass=0x7FF sentinel (Vector 3)', () {
      final now = DateTime.utc(2025, 10, 9, 12, 0, 0);
      final parser = MiBeaconScaleParser(clock: () => now);
      final keyBytes = MiBeaconDecryptor.parseBindkeyBytes(keyV3Pro)!;

      // Without Packet 1: mass=0x7FF is treated as 0 -> ignored (not 204.7 kg!)
      final res = parser.parsePacket(
        XiaomiScalePacketParser.hexToBytes(hexVector3ProPacket2),
        bindkey: keyBytes,
        deviceId: macV3Pro,
      );
      expect(res, isNotNull);
      expect(res!.impedanceHighOhm, closeTo(498.0, 0.01));
      expect(res.reading, isNull);
    });

    test('decodes Socks packet (Vector 4, hr=0x7F ignored) and saves immediately in ScaleSessionManager', () async {
      final parser = MiBeaconScaleParser();
      final keyBytes = MiBeaconDecryptor.parseBindkeyBytes(keyV4V5)!;

      final res = parser.parsePacket(
        XiaomiScalePacketParser.hexToBytes(hexVector4Socks),
        bindkey: keyBytes,
        deviceId: macV4V5,
      );
      expect(res, isNotNull);
      expect(res!.heartRateBpm, isNull);
      expect(res.reading, isNotNull);
      expect(res.reading!.weightKg, closeTo(74.7, 0.01));
      expect(res.reading!.impedanceOhm, isNull);
      expect(res.reading!.isStabilized, isTrue);
      expect(res.reading!.isImpedanceCompleted, isFalse);
      expect(res.reading!.expectsImpedance, isFalse);

      // Verify ScaleSessionManager completes immediately without 5s impedance timeout
      final manager = ScaleSessionManager(
        impedanceTimeout: const Duration(seconds: 30),
      );
      final completed = <BleScaleReading>[];
      final sub = manager.completedReadings.listen(completed.add);

      manager.processReading(res.reading!);
      await pumpEventQueue();

      expect(manager.currentState, ScaleSessionState.completed);
      expect(completed, hasLength(1));
      expect(completed.single.weightKg, closeTo(74.7, 0.01));

      await sub.cancel();
      await manager.dispose();
    });

    test('decodes Reset packet (Vector 5) and clears pending Packet 1', () {
      final parser = MiBeaconScaleParser();
      final keyBytes = MiBeaconDecryptor.parseBindkeyBytes(keyV4V5)!;

      final res = parser.parsePacket(
        XiaomiScalePacketParser.hexToBytes(hexVector5Reset),
        bindkey: keyBytes,
        deviceId: macV4V5,
      );
      expect(res, isNotNull);
      expect(res!.isIdleReset, isTrue);
      expect(res.reading, isNotNull);
      expect(res.reading!.weightRemoved, isTrue);
    });

    test('decodes 0x4FC2 unencrypted idle frame with embedded MAC (Vector 6)', () {
      final parser = MiBeaconScaleParser();
      final res = parser.parsePacket(
        XiaomiScalePacketParser.hexToBytes(hexVector6Idle4fc2),
      );
      expect(res, isNotNull);
      expect(res!.productId, 0x4FC2);
      expect(res.frameCounter, 0x04);
      expect(res.macAddress, 'A4:C1:38:12:34:56');
      expect(res.isIdleReset, isTrue);
      expect(res.needsBindkey, isFalse);
      expect(res.reading, isNull); // No active session yet
    });

    test('failed decryption does NOT advance frameCounter deduplication', () {
      final parser = MiBeaconScaleParser();
      final wrongConfig = ScaleConfig(
        label: 'Wrong',
        macAddress: macV1V2,
        bindkeyHex: 'ffffffffffffffffffffffffffffffff',
        updatedAt: DateTime.utc(2026, 1, 1),
      );
      final rightConfig = ScaleConfig(
        label: 'Right',
        macAddress: macV1V2,
        bindkeyHex: keyV1V2,
        updatedAt: DateTime.utc(2026, 1, 1),
      );
      final packet1Bytes = XiaomiScalePacketParser.hexToBytes(hexVector1Packet1);

      final failRes = parser.parsePacket(
        packet1Bytes,
        configs: <ScaleConfig>[wrongConfig],
        deviceId: macV1V2,
      );
      expect(failRes, isNotNull);
      expect(failRes!.needsBindkey, isTrue);
      expect(failRes.reading, isNull);

      // Same frameCounter (0x0A) with correct bindkey MUST still succeed!
      final okRes = parser.parsePacket(
        packet1Bytes,
        configs: <ScaleConfig>[rightConfig],
        deviceId: macV1V2,
      );
      expect(okRes, isNotNull);
      expect(okRes!.needsBindkey, isFalse);
      expect(okRes.isDuplicate, isFalse);
      expect(okRes.reading, isNotNull);
      expect(okRes.reading!.weightKg, closeTo(69.9, 0.01));
    });

    test('XiaomiScalePacketParser.tryParseServiceData supports 0xFE95', () {
      const packetParser = XiaomiScalePacketParser();
      final miParser = MiBeaconScaleParser();
      final config = ScaleConfig(
        label: 'S400',
        bindkeyHex: keyV4V5,
        updatedAt: DateTime.utc(2026, 1, 1),
      );

      final reading = packetParser.tryParseServiceData(
        <String, List<int>>{
          'fe95': XiaomiScalePacketParser.hexToBytes(hexVector4Socks),
        },
        deviceId: macV4V5,
        scaleConfigs: <ScaleConfig>[config],
        miBeaconParser: miParser,
      );
      expect(reading, isNotNull);
      expect(reading!.weightKg, closeTo(74.7, 0.01));
    });

    test('FlutterBluePlusDataSource surfaces unconfigured S400 MAC and decrypts once configured', () async {
      final scanController = StreamController<List<ScanResult>>.broadcast();
      final ds = FlutterBluePlusDataSource(
        checkPermissions: false,
        adapterStateStreamProvider: () async* {
          yield BluetoothAdapterState.on;
        },
        scanResultsStreamProvider: () => scanController.stream,
        onStartScan: () async {},
        onStopScan: () async {},
      );

      final readings = <BleScaleReading>[];
      final unconfiguredMacs = <String?>[];
      final sub1 = ds.readings.listen(readings.add);
      final sub2 = ds.unconfiguredScaleMacs.listen(unconfiguredMacs.add);

      await ds.startScan();

      // 1. Emit Packet 1 without any ScaleConfig -> detected MAC reported
      final pkt1Scan = ScanResult(
        device: BluetoothDevice.fromId(macV1V2),
        advertisementData: AdvertisementData(
          advName: '',
          txPowerLevel: null,
          appearance: null,
          connectable: false,
          manufacturerData: const <int, List<int>>{},
          serviceData: <Guid, List<int>>{
            Guid('fe95'): XiaomiScalePacketParser.hexToBytes(hexVector1Packet1),
          },
          serviceUuids: const <Guid>[],
        ),
        rssi: -50,
        timeStamp: DateTime.utc(2026, 1, 1),
      );
      scanController.add(<ScanResult>[pkt1Scan]);
      await pumpEventQueue();

      expect(readings, isEmpty);
      expect(unconfiguredMacs, <String?>[macV1V2]);

      // 2. User configures bindkey -> re-broadcasted Packet 1 & Packet 2 decrypt cleanly
      ds.updateScaleConfigs(<ScaleConfig>[
        ScaleConfig(
          label: 'S400',
          macAddress: macV1V2,
          bindkeyHex: keyV1V2,
          updatedAt: DateTime.utc(2026, 1, 1),
        ),
      ]);
      scanController.add(<ScanResult>[pkt1Scan]);
      scanController.add(<ScanResult>[
        ScanResult(
          device: BluetoothDevice.fromId(macV1V2),
          advertisementData: AdvertisementData(
            advName: '',
            txPowerLevel: null,
            appearance: null,
            connectable: false,
            manufacturerData: const <int, List<int>>{},
            serviceData: <Guid, List<int>>{
              Guid('fe95'):
                  XiaomiScalePacketParser.hexToBytes(hexVector2Packet2),
            },
            serviceUuids: const <Guid>[],
          ),
          rssi: -50,
          timeStamp: DateTime.utc(2026, 1, 1),
        ),
      ]);
      await pumpEventQueue();

      expect(readings, hasLength(2));
      expect(readings.first.isStabilized, isFalse);
      expect(readings.first.weightKg, closeTo(69.9, 0.01));
      expect(readings.last.isStabilized, isTrue);
      expect(readings.last.isImpedanceCompleted, isTrue);
      expect(readings.last.weightKg, closeTo(69.9, 0.01));
      expect(readings.last.impedanceOhm, 543);
      expect(unconfiguredMacs.last, isNull);

      await sub1.cancel();
      await sub2.cancel();
      await ds.dispose();
      await scanController.close();
    });

    test(
      'accepts hrRaw == 0x7F sentinel in S400 Packet 2 (massRaw=0 and massRaw=0x7FF) and Reset frame',
      () {
        List<int> buildEncryptedS400Frame({
          required int frameCounter,
          required int massRaw,
          required int hrRaw,
          required int impRaw,
          required int tsSec,
          required List<int> macBytes,
          required List<int> bindkeyBytes,
        }) {
          final packed = (massRaw & 0x7FF) |
              ((hrRaw & 0x7F) << 11) |
              ((impRaw & 0x3FFF) << 18);
          final plaintext = Uint8List(12);
          // objId 0x6E16 LE, objLen 0x09, profileId 0x01
          plaintext[0] = 0x16;
          plaintext[1] = 0x6E;
          plaintext[2] = 0x09;
          plaintext[3] = 0x01;
          final bd = ByteData.sublistView(plaintext);
          bd.setUint32(4, packed, Endian.little);
          bd.setUint32(8, tsSec, Endian.little);

          // MiBeacon v5 header: frctrl=0x5948 (version=5, objectInclude=1, macInclude=0, isEncrypted=1)
          const pid = 0x3BD5; // 0x3BD5 LE -> D5 3B (S400)
          final extCounter = <int>[0x00, 0x00, 0x00];
          final nonce = Uint8List(12);
          for (var i = 0; i < 6; i++) {
            nonce[i] = macBytes[5 - i] & 0xFF;
          }
          nonce[6] = pid & 0xFF;
          nonce[7] = (pid >> 8) & 0xFF;
          nonce[8] = frameCounter & 0xFF;
          nonce[9] = extCounter[0];
          nonce[10] = extCounter[1];
          nonce[11] = extCounter[2];

          final cipher = CCMBlockCipher(AESEngine());
          cipher.init(
            true,
            AEADParameters<KeyParameter>(
              KeyParameter(Uint8List.fromList(bindkeyBytes)),
              32,
              nonce,
              Uint8List.fromList(<int>[0x11]),
            ),
          );
          final encryptedWithMic = cipher.process(plaintext);
          final ciphertext = encryptedWithMic.sublist(0, plaintext.length);
          final mic = encryptedWithMic.sublist(plaintext.length);

          return <int>[
            0x48,
            0x59,
            pid & 0xFF,
            (pid >> 8) & 0xFF,
            frameCounter & 0xFF,
            ...ciphertext,
            ...extCounter,
            ...mic,
          ];
        }

        final now = DateTime.utc(2026, 11, 24, 12, 0, 0);
        final parser = MiBeaconScaleParser(clock: () => now);
        final macBytes = MiBeaconDecryptor.parseMacBytes(macV1V2)!;
        final keyBytes = MiBeaconDecryptor.parseBindkeyBytes(keyV1V2)!;

        // 1. Packet 1 (69.9 kg, HR 92 bpm, 543.2 Ohm) + Packet 2 with massRaw=0x7FF, hrRaw=0x7F, impRaw=4980
        final r1 = parser.parsePacket(
          XiaomiScalePacketParser.hexToBytes(hexVector1Packet1),
          bindkey: keyBytes,
          deviceId: macV1V2,
        );
        expect(r1?.reading?.weightKg, closeTo(69.9, 0.01));

        final pkt2Sentinel7ff = buildEncryptedS400Frame(
          frameCounter: 0x0C,
          massRaw: 0x7FF,
          hrRaw: 0x7F,
          impRaw: 4980,
          tsSec: 1732449605,
          macBytes: macBytes,
          bindkeyBytes: keyBytes,
        );
        final r2a = parser.parsePacket(
          pkt2Sentinel7ff,
          bindkey: keyBytes,
          deviceId: macV1V2,
        );
        expect(r2a, isNotNull);
        expect(r2a!.impedanceHighOhm, closeTo(498.0, 0.01));
        expect(r2a.heartRateBpm, 92);
        expect(r2a.reading, isNotNull);
        expect(r2a.reading!.weightKg, closeTo(69.9, 0.01));
        expect(r2a.reading!.impedanceOhm, 543);
        expect(r2a.reading!.isStabilized, isTrue);
        expect(r2a.reading!.isImpedanceCompleted, isTrue);

        // 2. Packet 1 + Packet 2 with massRaw=0, hrRaw=0x7F, impRaw=4976
        final pkt1Second = buildEncryptedS400Frame(
          frameCounter: 0x0D,
          massRaw: 712,
          hrRaw: 0x7F,
          impRaw: 5120,
          tsSec: 1732449610,
          macBytes: macBytes,
          bindkeyBytes: keyBytes,
        );
        final r1b = parser.parsePacket(
          pkt1Second,
          bindkey: keyBytes,
          deviceId: macV1V2,
        );
        expect(r1b?.reading?.weightKg, closeTo(71.2, 0.01));
        expect(r1b?.heartRateBpm, isNull);

        final pkt2ZeroMass = buildEncryptedS400Frame(
          frameCounter: 0x0E,
          massRaw: 0,
          hrRaw: 0x7F,
          impRaw: 4976,
          tsSec: 1732449612,
          macBytes: macBytes,
          bindkeyBytes: keyBytes,
        );
        final r2b = parser.parsePacket(
          pkt2ZeroMass,
          bindkey: keyBytes,
          deviceId: macV1V2,
        );
        expect(r2b, isNotNull);
        expect(r2b!.impedanceHighOhm, closeTo(497.6, 0.01));
        expect(r2b.reading, isNotNull);
        expect(r2b.reading!.weightKg, closeTo(71.2, 0.01));
        expect(r2b.reading!.impedanceOhm, 512);
        expect(r2b.reading!.isStabilized, isTrue);
        expect(r2b.reading!.isImpedanceCompleted, isTrue);

        // 3. Reset frame with massRaw=0, hrRaw=0x7F, impRaw=0 emits weightRemoved
        final reset7f = buildEncryptedS400Frame(
          frameCounter: 0x0F,
          massRaw: 0,
          hrRaw: 0x7F,
          impRaw: 0,
          tsSec: 1732449615,
          macBytes: macBytes,
          bindkeyBytes: keyBytes,
        );
        final rReset = parser.parsePacket(
          reset7f,
          bindkey: keyBytes,
          deviceId: macV1V2,
        );
        expect(rReset, isNotNull);
        expect(rReset!.isIdleReset, isTrue);
        expect(rReset.reading, isNotNull);
        expect(rReset.reading!.weightRemoved, isTrue);
      },
    );
  });
}
