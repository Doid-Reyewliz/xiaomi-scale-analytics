import 'dart:typed_data';

import '../../../../core/constants/ble_constants.dart';
import '../../../../core/domain/entities/ble_scale_reading.dart';
import '../../../../core/domain/entities/enums.dart';
import '../../../../core/domain/entities/scale_config.dart';
import 'mibeacon_decryptor.dart';

/// Structured result of parsing a Xiaomi MiBeacon (`0xFE95`) service data frame.
class MiBeaconParseResult {
  const MiBeaconParseResult({
    this.reading,
    required this.productId,
    required this.frameCounter,
    this.macAddress,
    required this.isScaleProduct,
    this.needsBindkey = false,
    this.isIdleReset = false,
    this.isDuplicate = false,
    this.heartRateBpm,
    this.impedanceLowOhm,
    this.impedanceHighOhm,
    this.profileId,
  });

  final BleScaleReading? reading;
  final int productId;
  final int frameCounter;
  final String? macAddress;
  final bool isScaleProduct;
  final bool needsBindkey;
  final bool isIdleReset;
  final bool isDuplicate;
  final int? heartRateBpm;
  final double? impedanceLowOhm;
  final double? impedanceHighOhm;
  final int? profileId;
}

class _S400Packet1Cache {
  const _S400Packet1Cache({
    required this.weightKg,
    required this.impedanceLowOhm,
    required this.heartRateBpm,
    required this.timestamp,
    required this.cachedAt,
  });

  final double weightKg;
  final double impedanceLowOhm;
  final int? heartRateBpm;
  final DateTime timestamp;
  final DateTime cachedAt;
}

class _MacKeyCandidate {
  const _MacKeyCandidate({
    required this.macStr,
    required this.macBytes,
    required this.keyBytes,
  });

  final String macStr;
  final List<int> macBytes;
  final List<int> keyBytes;
}

/// Stateful MiBeacon v5 (`0xFE95`) parser and two-packet assembler for
/// Xiaomi Body Composition Scale S400 / S400 Pro (`0x6E16`) and S200 (`0x4E16`).
class MiBeaconScaleParser {
  MiBeaconScaleParser({
    this.decryptor = const MiBeaconDecryptor(),
    this.packet1FreshWindow = const Duration(seconds: 30),
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final MiBeaconDecryptor decryptor;
  final Duration packet1FreshWindow;
  final DateTime Function() _clock;

  final Map<String, int> _lastFrameCounters = <String, int>{};
  final Map<String, _S400Packet1Cache> _pendingPacket1 =
      <String, _S400Packet1Cache>{};
  final Set<String> _activeSessions = <String>{};

  /// Clears cached Packet 1 state and frame counter deduplication history.
  void reset() {
    _lastFrameCounters.clear();
    _pendingPacket1.clear();
    _activeSessions.clear();
  }

  /// Parses a raw `0xFE95` MiBeacon payload.
  ///
  /// Candidate bindkeys can be passed via [configs] and/or [bindkey] (with
  /// optional [overrideMac]). Deduplication by `(mac, frameCounter)` only
  /// advances after successful AES-128-CCM authentication.
  MiBeaconParseResult? parsePacket(
    List<int> bytes, {
    List<ScaleConfig> configs = const <ScaleConfig>[],
    List<int>? bindkey,
    String? deviceId,
    String? overrideMac,
    String? deviceName,
    DateTime? fallbackNow,
  }) {
    if (bytes.length < 5) {
      return null;
    }

    final frctrl = (bytes[0] & 0xFF) | ((bytes[1] & 0xFF) << 8);
    final version = (frctrl >> 12) & 0x0F;
    final mesh = (frctrl >> 7) & 0x01;
    if (version < 2 || mesh != 0) {
      return null;
    }

    final objectInclude = (frctrl & (1 << 6)) != 0;
    final capabilityInclude = (frctrl & (1 << 5)) != 0;
    final macInclude = (frctrl & (1 << 4)) != 0;
    final isEncrypted = (frctrl & (1 << 3)) != 0;

    final pid = (bytes[2] & 0xFF) | ((bytes[3] & 0xFF) << 8);
    final frameCounter = bytes[4] & 0xFF;

    var offset = 5;
    String? embeddedMac;
    if (macInclude) {
      if (bytes.length < offset + 6) {
        return null;
      }
      final macBytes = bytes.sublist(offset, offset + 6).reversed.toList(
        growable: false,
      );
      embeddedMac = MiBeaconDecryptor.formatMacBytes(macBytes);
      offset += 6;
    }

    if (capabilityInclude) {
      if (bytes.length < offset + 1) {
        return null;
      }
      final cap = bytes[offset++] & 0xFF;
      if ((cap & 0x20) != 0) {
        if (bytes.length < offset + 1) {
          return null;
        }
        offset++; // IO capability byte
      }
    }

    final normalizedOverrideMac = ScaleConfig.normalizeMacAddress(overrideMac);
    final normalizedDeviceIdMac =
        MiBeaconDecryptor.parseMacBytes(deviceId) != null
            ? ScaleConfig.normalizeMacAddress(deviceId)
            : null;
    final observedMac =
        embeddedMac ?? normalizedOverrideMac ?? normalizedDeviceIdMac;

    final isKnownScalePid =
        BleConstants.allMiBeaconScaleProductIds.contains(pid);
    final matchesConfigMac = observedMac != null &&
        configs.any(
          (c) => ScaleConfig.normalizeMacAddress(c.macAddress) == observedMac,
        );

    if (!isKnownScalePid && !matchesConfigMac) {
      return null;
    }

    final now = _clock().toUtc();
    final rawHex = _bytesToHex(bytes);
    final resolvedName = _resolveDeviceName(deviceName, pid);

    if (!objectInclude) {
      final sessionKey = observedMac;
      BleScaleReading? idleReading;
      if (sessionKey != null) {
        _pendingPacket1.remove(sessionKey);
        final hadActive = _activeSessions.remove(sessionKey);
        if (hadActive) {
          idleReading = BleScaleReading(
            weightKg: 0.0,
            unit: WeightUnit.kg,
            timestamp: (fallbackNow ?? now).toUtc(),
            isStabilized: true,
            isImpedanceCompleted: false,
            weightRemoved: true,
            impedanceOhm: null,
            expectsImpedance: false,
            rawHex: rawHex,
            deviceId: sessionKey,
            deviceName: resolvedName,
          );
        }
      }
      return MiBeaconParseResult(
        reading: idleReading,
        productId: pid,
        frameCounter: frameCounter,
        macAddress: observedMac,
        isScaleProduct: true,
        needsBindkey: false,
        isIdleReset: true,
      );
    }

    final Uint8List plaintext;
    final String authenticatedMac;

    if (isEncrypted) {
      final candidates = _buildCandidates(
        configs: configs,
        bindkey: bindkey,
        embeddedMac: embeddedMac,
        overrideMac: normalizedOverrideMac,
        deviceIdMac: normalizedDeviceIdMac,
      );

      if (candidates.isEmpty) {
        return MiBeaconParseResult(
          productId: pid,
          frameCounter: frameCounter,
          macAddress: observedMac,
          isScaleProduct: true,
          needsBindkey: true,
        );
      }

      Uint8List? decrypted;
      String? matchedMac;
      for (final candidate in candidates) {
        final result = decryptor.decryptV4V5(
          serviceData: bytes,
          payloadOffset: offset,
          macBytes: candidate.macBytes,
          bindkeyBytes: candidate.keyBytes,
        );
        if (result != null) {
          decrypted = result;
          matchedMac = candidate.macStr;
          break;
        }
      }

      if (decrypted == null || matchedMac == null) {
        // Never advance frameCounter deduplication on failed decryption.
        return MiBeaconParseResult(
          productId: pid,
          frameCounter: frameCounter,
          macAddress: observedMac,
          isScaleProduct: true,
          needsBindkey: true,
        );
      }

      plaintext = decrypted;
      authenticatedMac = matchedMac;
    } else {
      if (bytes.length <= offset) {
        return null;
      }
      plaintext = Uint8List.fromList(bytes.sublist(offset));
      authenticatedMac = observedMac ?? 'UNKNOWN';
    }

    // Deduplicate (mac, frameCounter) ONLY after successful decryption.
    if (_lastFrameCounters[authenticatedMac] == frameCounter) {
      return MiBeaconParseResult(
        productId: pid,
        frameCounter: frameCounter,
        macAddress: authenticatedMac,
        isScaleProduct: true,
        isDuplicate: true,
      );
    }
    _lastFrameCounters[authenticatedMac] = frameCounter;

    return _decodeTlvPayload(
      plaintext: plaintext,
      authenticatedMac: authenticatedMac,
      pid: pid,
      frameCounter: frameCounter,
      rawHex: rawHex,
      deviceName: resolvedName,
      now: now,
      fallbackNow: fallbackNow,
    );
  }

  MiBeaconParseResult _decodeTlvPayload({
    required Uint8List plaintext,
    required String authenticatedMac,
    required int pid,
    required int frameCounter,
    required String rawHex,
    required String deviceName,
    required DateTime now,
    DateTime? fallbackNow,
  }) {
    BleScaleReading? reading;
    int? heartRateBpm;
    double? impedanceLowOhm;
    double? impedanceHighOhm;
    int? profileId;
    var isIdleReset = false;

    var p = 0;
    while (p + 3 <= plaintext.length) {
      final objId = (plaintext[p] & 0xFF) | ((plaintext[p + 1] & 0xFF) << 8);
      final objLen = plaintext[p + 2] & 0xFF;
      p += 3;
      if (p + objLen > plaintext.length) {
        break;
      }
      final xobj = plaintext.sublist(p, p + objLen);
      p += objLen;

      if (objId == BleConstants.s400MeasurementObjectId && objLen == 9) {
        profileId = xobj[0] & 0xFF;
        final packed = _readUint32Le(xobj, 1);
        final tsSec = _readUint32Le(xobj, 5);
        final timestamp = tsSec > 0
            ? DateTime.fromMillisecondsSinceEpoch(tsSec * 1000, isUtc: true)
            : (fallbackNow ?? now).toUtc();

        var massRaw = packed & 0x7FF;
        if (massRaw == 0x7FF) {
          massRaw = 0;
        }
        final hrRaw = (packed >> 11) & 0x7F;
        final impRaw = packed >> 18;

        heartRateBpm = (hrRaw > 0 && hrRaw < 127) ? (hrRaw + 50) : null;

        if (massRaw > 0 && impRaw > 0) {
          // Barefoot Packet 1: weight + HR + 50 kHz impedanceLow, unstabilized.
          final weightKg = massRaw / 10.0;
          impedanceLowOhm = impRaw / 10.0;
          _pendingPacket1[authenticatedMac] = _S400Packet1Cache(
            weightKg: weightKg,
            impedanceLowOhm: impedanceLowOhm,
            heartRateBpm: heartRateBpm,
            timestamp: timestamp,
            cachedAt: now,
          );
          _activeSessions.add(authenticatedMac);

          reading = BleScaleReading(
            weightKg: weightKg,
            unit: WeightUnit.kg,
            timestamp: timestamp,
            isStabilized: false,
            isImpedanceCompleted: false,
            weightRemoved: false,
            impedanceOhm: impedanceLowOhm.round(),
            expectsImpedance: true,
            rawHex: rawHex,
            deviceId: authenticatedMac,
            deviceName: deviceName,
          );
        } else if (massRaw == 0 && (hrRaw == 0 || hrRaw == 0x7F) && impRaw > 0) {
          // Barefoot Packet 2: 250 kHz impedanceHigh, stabilized.
          impedanceHighOhm = impRaw / 10.0;
          final cached = _pendingPacket1.remove(authenticatedMac);
          if (cached != null &&
              now.difference(cached.cachedAt).abs() <= packet1FreshWindow) {
            impedanceLowOhm = cached.impedanceLowOhm;
            heartRateBpm = cached.heartRateBpm;
            _activeSessions.add(authenticatedMac);

            reading = BleScaleReading(
              weightKg: cached.weightKg,
              unit: WeightUnit.kg,
              timestamp: timestamp,
              isStabilized: true,
              isImpedanceCompleted: true,
              weightRemoved: false,
              impedanceOhm: cached.impedanceLowOhm.round(),
              expectsImpedance: true,
              rawHex: rawHex,
              deviceId: authenticatedMac,
              deviceName: deviceName,
            );
          }
        } else if (massRaw > 0 && impRaw == 0) {
          // Socks measurement: weight-only, stabilized, immediate save.
          _pendingPacket1.remove(authenticatedMac);
          _activeSessions.add(authenticatedMac);
          final weightKg = massRaw / 10.0;

          reading = BleScaleReading(
            weightKg: weightKg,
            unit: WeightUnit.kg,
            timestamp: timestamp,
            isStabilized: true,
            isImpedanceCompleted: false,
            weightRemoved: false,
            impedanceOhm: null,
            expectsImpedance: false,
            rawHex: rawHex,
            deviceId: authenticatedMac,
            deviceName: deviceName,
          );
        } else if (massRaw == 0 &&
            (hrRaw == 0 || hrRaw == 0x7F) &&
            impRaw == 0) {
          // Stepped off / reset frame.
          _pendingPacket1.remove(authenticatedMac);
          _activeSessions.remove(authenticatedMac);
          isIdleReset = true;

          reading = BleScaleReading(
            weightKg: 0.0,
            unit: WeightUnit.kg,
            timestamp: timestamp,
            isStabilized: true,
            isImpedanceCompleted: false,
            weightRemoved: true,
            impedanceOhm: null,
            expectsImpedance: false,
            rawHex: rawHex,
            deviceId: authenticatedMac,
            deviceName: deviceName,
          );
        }
      } else if (objId == BleConstants.s200MeasurementObjectId && objLen == 9) {
        profileId = xobj[0] & 0xFF;
        final packed = _readUint32Le(xobj, 1);
        final tsSec = _readUint32Le(xobj, 5);
        final timestamp = tsSec > 0
            ? DateTime.fromMillisecondsSinceEpoch(tsSec * 1000, isUtc: true)
            : (fallbackNow ?? now).toUtc();

        if (packed > 0) {
          _activeSessions.add(authenticatedMac);
          reading = BleScaleReading(
            weightKg: packed / 100.0,
            unit: WeightUnit.kg,
            timestamp: timestamp,
            isStabilized: true,
            isImpedanceCompleted: false,
            weightRemoved: false,
            impedanceOhm: null,
            expectsImpedance: false,
            rawHex: rawHex,
            deviceId: authenticatedMac,
            deviceName: deviceName,
          );
        }
      }
    }

    return MiBeaconParseResult(
      reading: reading,
      productId: pid,
      frameCounter: frameCounter,
      macAddress: authenticatedMac,
      isScaleProduct: true,
      isIdleReset: isIdleReset,
      heartRateBpm: heartRateBpm,
      impedanceLowOhm: impedanceLowOhm,
      impedanceHighOhm: impedanceHighOhm,
      profileId: profileId,
    );
  }

  List<_MacKeyCandidate> _buildCandidates({
    required List<ScaleConfig> configs,
    required List<int>? bindkey,
    required String? embeddedMac,
    required String? overrideMac,
    required String? deviceIdMac,
  }) {
    final candidates = <_MacKeyCandidate>[];
    final seen = <String>{};

    void addCandidate(String? macStr, List<int>? keyBytes) {
      if (macStr == null || keyBytes == null || keyBytes.length != 16) return;
      final macBytes = MiBeaconDecryptor.parseMacBytes(macStr);
      if (macBytes == null) return;
      final normalizedMac = MiBeaconDecryptor.formatMacBytes(macBytes);
      final dedupKey = '$normalizedMac|${_bytesToHex(keyBytes)}';
      if (seen.add(dedupKey)) {
        candidates.add(
          _MacKeyCandidate(
            macStr: normalizedMac,
            macBytes: macBytes,
            keyBytes: keyBytes,
          ),
        );
      }
    }

    final primaryMac = embeddedMac ?? overrideMac ?? deviceIdMac;

    if (bindkey != null) {
      addCandidate(primaryMac, bindkey);
      if (overrideMac != null && overrideMac != primaryMac) {
        addCandidate(overrideMac, bindkey);
      }
      if (deviceIdMac != null && deviceIdMac != primaryMac) {
        addCandidate(deviceIdMac, bindkey);
      }
    }

    // Prioritize configs whose configured MAC matches primaryMac first.
    for (final config in configs) {
      final keyBytes = MiBeaconDecryptor.parseBindkeyBytes(config.bindkeyHex);
      if (keyBytes == null) continue;
      final cfgMac = ScaleConfig.normalizeMacAddress(config.macAddress);
      if (cfgMac != null && cfgMac == primaryMac) {
        addCandidate(primaryMac, keyBytes);
      }
    }

    // Next try wildcard configs (no MAC pinned) and fallback MAC configs.
    for (final config in configs) {
      final keyBytes = MiBeaconDecryptor.parseBindkeyBytes(config.bindkeyHex);
      if (keyBytes == null) continue;
      final cfgMac = ScaleConfig.normalizeMacAddress(config.macAddress);
      if (cfgMac == null) {
        addCandidate(primaryMac, keyBytes);
      } else {
        addCandidate(primaryMac, keyBytes);
        addCandidate(cfgMac, keyBytes);
      }
    }

    return candidates;
  }

  static int _readUint32Le(List<int> bytes, int offset) {
    return (bytes[offset] & 0xFF) |
        ((bytes[offset + 1] & 0xFF) << 8) |
        ((bytes[offset + 2] & 0xFF) << 16) |
        ((bytes[offset + 3] & 0xFF) << 24);
  }

  static String _resolveDeviceName(String? deviceName, int pid) {
    if (deviceName != null && deviceName.trim().isNotEmpty) {
      return deviceName;
    }
    if (BleConstants.s400ProProductIds.contains(pid)) {
      return 'Xiaomi Scale S400 Pro';
    }
    if (BleConstants.s400ProductIds.contains(pid)) {
      return 'Xiaomi Scale S400';
    }
    if (BleConstants.s200ProductIds.contains(pid)) {
      return 'Xiaomi Scale S200';
    }
    return 'Xiaomi MiBeacon Scale';
  }

  static String _bytesToHex(List<int> bytes) {
    final buffer = StringBuffer();
    for (final b in bytes) {
      buffer.write((b & 0xFF).toRadixString(16).padLeft(2, '0').toUpperCase());
    }
    return buffer.toString();
  }
}
