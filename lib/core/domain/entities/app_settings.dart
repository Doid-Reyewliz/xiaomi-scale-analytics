// ignore: deprecated_member_use
import 'package:flutter/material.dart';

/// Persisted user preferences stored in SQLite (`AppSettings` table).
class AppSettingsData {
  const AppSettingsData({
    this.selectedUserId,
    this.soundEnabled = true,
    this.weightUnit = 'kg',
    this.themeMode = ThemeMode.system,
    this.localeCode = 'system',
  });

  static const AppSettingsData defaults = AppSettingsData();

  final int? selectedUserId;
  final bool soundEnabled;

  /// `'kg'` or `'lb'`.
  final String weightUnit;

  final ThemeMode themeMode;

  /// `'system'`, `'en'`, or `'ru'`.
  final String localeCode;

  bool get usePounds => weightUnit == 'lb';

  /// Converts a weight stored in kilograms to the user's preferred display unit.
  double displayWeight(double weightKg) =>
      usePounds ? weightKg * 2.2046226218 : weightKg;

  String get weightUnitLabel => usePounds ? 'lb' : 'kg';

  String formatWeight(double weightKg, {int decimals = 1}) =>
      '${displayWeight(weightKg).toStringAsFixed(decimals)} $weightUnitLabel';

  Locale? get resolvedLocale => switch (localeCode) {
    'ru' => const Locale('ru'),
    'en' => const Locale('en'),
    _ => null,
  };

  AppSettingsData copyWith({
    int? selectedUserId,
    bool clearSelectedUserId = false,
    bool? soundEnabled,
    String? weightUnit,
    ThemeMode? themeMode,
    String? localeCode,
  }) {
    return AppSettingsData(
      selectedUserId: clearSelectedUserId
          ? null
          : (selectedUserId ?? this.selectedUserId),
      soundEnabled: soundEnabled ?? this.soundEnabled,
      weightUnit: weightUnit ?? this.weightUnit,
      themeMode: themeMode ?? this.themeMode,
      localeCode: localeCode ?? this.localeCode,
    );
  }

  static ThemeMode parseThemeMode(String raw) => switch (raw) {
    'light' => ThemeMode.light,
    'dark' => ThemeMode.dark,
    _ => ThemeMode.system,
  };

  static String serializeThemeMode(ThemeMode mode) => switch (mode) {
    ThemeMode.light => 'light',
    ThemeMode.dark => 'dark',
    ThemeMode.system => 'system',
  };
}
