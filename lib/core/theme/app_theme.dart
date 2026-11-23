// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../domain/entities/enums.dart';

/// Material 3 theme configuration and norm status color helpers.
abstract final class AppTheme {
  static const Color xiaomiOrange = Color(0xFFFF6900);
  static const Color tealAccent = Color(0xFF00897B);

  static final ThemeData light = _buildTheme(Brightness.light);
  static final ThemeData dark = _buildTheme(Brightness.dark);

  static ThemeData _buildTheme(Brightness brightness) {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: xiaomiOrange,
      secondary: tealAccent,
      brightness: brightness,
    );

    final isDark = brightness == Brightness.dark;
    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: isDark
          ? const Color(0xFF101214)
          : const Color(0xFFF6F7F9),
      appBarTheme: AppBarTheme(
        centerTitle: false,
        elevation: 0,
        scrolledUnderElevation: 1,
        backgroundColor: colorScheme.surface,
        foregroundColor: colorScheme.onSurface,
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(
            color: colorScheme.outlineVariant.withValues(alpha: 0.6),
          ),
        ),
        color: colorScheme.surface,
      ),
      navigationBarTheme: NavigationBarThemeData(
        elevation: 2,
        indicatorColor: colorScheme.primaryContainer,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
      ),
      inputDecorationTheme: InputDecorationTheme(
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        filled: true,
      ),
    );
  }

  /// Semantic foreground color for a physiological [NormStatus].
  static Color colorForNorm(NormStatus status, Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    return switch (status) {
      NormStatus.low =>
        isDark ? const Color(0xFF4FC3F7) : const Color(0xFF0277BD),
      NormStatus.normal =>
        isDark ? const Color(0xFF66BB6A) : const Color(0xFF2E7D32),
      NormStatus.high =>
        isDark ? const Color(0xFFFFB74D) : const Color(0xFFEF6C00),
      NormStatus.veryHigh =>
        isDark ? const Color(0xFFEF5350) : const Color(0xFFC62828),
    };
  }

  /// Human-readable label for a [NormStatus].
  static String labelForNorm(NormStatus status) {
    return switch (status) {
      NormStatus.low => 'Low',
      NormStatus.normal => 'Normal',
      NormStatus.high => 'High',
      NormStatus.veryHigh => 'Very High',
    };
  }
}
