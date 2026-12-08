import 'dart:typed_data';

import 'package:pointycastle/export.dart';

/// AES-128-CCM decryptor for Xiaomi MiBeacon v4/v5 (`0xFE95`) advertisements.
class MiBeaconDecryptor {
  const MiBeaconDecryptor();

  static final Uint8List _aad = Uint8List.fromList(<int>[0x11]);

  /// Decrypts an encrypted MiBeacon v4/v5 `0xFE95` service data payload.
  ///
  /// Layout of [serviceData]:
  /// - `[0..2)`: frame control (LE)
  /// - `[2..4)`: product ID (LE)
  /// - `[4]`: frame counter
  /// - `[5..payloadOffset)`: optional MAC / capability / IO bytes
  /// - `[payloadOffset .. len - 7)`: encrypted TLV payload
  /// - `[len - 7 .. len - 4)`: 3-byte extended counter
  /// - `[len - 4 .. len)`: 4-byte AES-128-CCM MIC tag
  ///
  /// Returns the decrypted TLV plaintext on success, or `null` if lengths are
  /// invalid or MIC authentication fails.
  Uint8List? decryptV4V5({
    required List<int> serviceData,
    required int payloadOffset,
    required List<int> macBytes,
    required List<int> bindkeyBytes,
  }) {
    if (macBytes.length != 6 || bindkeyBytes.length != 16) {
      return null;
    }
    final len = serviceData.length;
    if (payloadOffset < 5 || len < payloadOffset + 9) {
      return null;
    }

    final nonce = Uint8List(12);
    // Reversed 6-byte MAC
    for (var i = 0; i < 6; i++) {
      nonce[i] = macBytes[5 - i] & 0xFF;
    }
    // serviceData[2..5): 2B product ID + 1B frame counter
    nonce[6] = serviceData[2] & 0xFF;
    nonce[7] = serviceData[3] & 0xFF;
    nonce[8] = serviceData[4] & 0xFF;
    // serviceData[len-7..len-4): 3B extended frame counter
    nonce[9] = serviceData[len - 7] & 0xFF;
    nonce[10] = serviceData[len - 6] & 0xFF;
    nonce[11] = serviceData[len - 5] & 0xFF;

    final ciphertextLen = (len - 7) - payloadOffset;
    if (ciphertextLen < 1) {
      return null;
    }

    final input = Uint8List(ciphertextLen + 4);
    for (var i = 0; i < ciphertextLen; i++) {
      input[i] = serviceData[payloadOffset + i] & 0xFF;
    }
    for (var i = 0; i < 4; i++) {
      input[ciphertextLen + i] = serviceData[len - 4 + i] & 0xFF;
    }

    final key = Uint8List.fromList(
      bindkeyBytes.map((b) => b & 0xFF).toList(growable: false),
    );

    try {
      final cipher = CCMBlockCipher(AESEngine());
      cipher.init(
        false,
        AEADParameters<KeyParameter>(
          KeyParameter(key),
          32,
          nonce,
          _aad,
        ),
      );
      return cipher.process(input);
    } on InvalidCipherTextException {
      return null;
    } on StateError {
      return null;
    } on ArgumentError {
      return null;
    }
  }

  /// Parses a MAC address string (`XX:XX:XX:XX:XX:XX` or contiguous 12 hex)
  /// into 6 bytes in big-endian display order, or returns `null` if invalid.
  static List<int>? parseMacBytes(String? mac) {
    if (mac == null) return null;
    final cleaned = mac.replaceAll(RegExp(r'[\s:\-]+'), '').toUpperCase();
    if (cleaned.length != 12 || !RegExp(r'^[0-9A-F]{12}$').hasMatch(cleaned)) {
      return null;
    }
    return List<int>.generate(
      6,
      (i) => int.parse(cleaned.substring(i * 2, i * 2 + 2), radix: 16),
      growable: false,
    );
  }

  /// Formats 6 big-endian MAC bytes into `XX:XX:XX:XX:XX:XX`.
  static String formatMacBytes(List<int> macBytes) {
    return macBytes
        .take(6)
        .map((b) => (b & 0xFF).toRadixString(16).padLeft(2, '0').toUpperCase())
        .join(':');
  }

  /// Parses a 32-hex bindkey string (allowing spaces/colons/hyphens/`0x`)
  /// into 16 bytes, or returns `null` if invalid.
  static List<int>? parseBindkeyBytes(String? bindkeyHex) {
    if (bindkeyHex == null) return null;
    final cleaned = bindkeyHex
        .replaceAll(RegExp(r'0x', caseSensitive: false), '')
        .replaceAll(RegExp(r'[\s:\-]+'), '');
    if (cleaned.length != 32 || !RegExp(r'^[0-9a-fA-F]{32}$').hasMatch(cleaned)) {
      return null;
    }
    return List<int>.generate(
      16,
      (i) => int.parse(cleaned.substring(i * 2, i * 2 + 2), radix: 16),
      growable: false,
    );
  }
}
