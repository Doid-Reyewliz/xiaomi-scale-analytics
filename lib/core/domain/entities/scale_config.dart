/// Configuration for an encrypted Xiaomi MiBeacon BLE scale (e.g. S400 / S200).
class ScaleConfig {
  const ScaleConfig({
    this.id,
    this.label = 'Xiaomi Scale S400',
    this.macAddress,
    required this.bindkeyHex,
    required this.updatedAt,
  });

  final int? id;
  final String label;
  final String? macAddress;
  final String bindkeyHex;
  final DateTime updatedAt;

  ScaleConfig copyWith({
    int? id,
    String? label,
    String? macAddress,
    bool clearMacAddress = false,
    String? bindkeyHex,
    DateTime? updatedAt,
  }) {
    return ScaleConfig(
      id: id ?? this.id,
      label: label ?? this.label,
      macAddress: clearMacAddress ? null : (macAddress ?? this.macAddress),
      bindkeyHex: bindkeyHex ?? this.bindkeyHex,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  /// Normalizes a 32-hex bindkey by stripping whitespace/colons/hyphens/`0x`
  /// and lowercasing. Returns empty string if input is blank.
  static String normalizeBindkeyHex(String input) {
    return input
        .replaceAll(RegExp(r'0x', caseSensitive: false), '')
        .replaceAll(RegExp(r'[\s:\-]+'), '')
        .toLowerCase();
  }

  /// Returns `true` if [input] normalizes to exactly 32 hexadecimal characters.
  static bool isValidBindkeyHex(String input) {
    final normalized = normalizeBindkeyHex(input);
    return RegExp(r'^[0-9a-f]{32}$').hasMatch(normalized);
  }

  /// Normalizes a MAC address into `XX:XX:XX:XX:XX:XX` uppercase format, or
  /// returns `null` if [input] is null/blank.
  static String? normalizeMacAddress(String? input) {
    if (input == null) return null;
    final cleaned = input.replaceAll(RegExp(r'[\s:\-]+'), '').toUpperCase();
    if (cleaned.isEmpty) return null;
    if (!RegExp(r'^[0-9A-F]{12}$').hasMatch(cleaned)) {
      return input.trim().toUpperCase();
    }
    return List<String>.generate(
      6,
      (i) => cleaned.substring(i * 2, i * 2 + 2),
      growable: false,
    ).join(':');
  }

  /// Returns `true` if [input] is null/blank or a valid 6-byte MAC address.
  static bool isValidOptionalMacAddress(String? input) {
    if (input == null || input.trim().isEmpty) return true;
    final cleaned = input.replaceAll(RegExp(r'[\s:\-]+'), '').toUpperCase();
    return RegExp(r'^[0-9A-F]{12}$').hasMatch(cleaned);
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is ScaleConfig &&
        other.id == id &&
        other.label == label &&
        other.macAddress == macAddress &&
        other.bindkeyHex == bindkeyHex &&
        other.updatedAt == updatedAt;
  }

  @override
  int get hashCode => Object.hash(id, label, macAddress, bindkeyHex, updatedAt);
}
