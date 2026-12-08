// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../domain/entities/enums.dart';

/// Dynamic wallpaper accent palette read from Android 12+ Material You.
class DynamicPalette {
  const DynamicPalette({
    required this.primary,
    this.secondary,
    this.tertiary,
  });

  final Color primary;
  final Color? secondary;
  final Color? tertiary;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is DynamicPalette &&
        other.primary == primary &&
        other.secondary == secondary &&
        other.tertiary == tertiary;
  }

  @override
  int get hashCode => Object.hash(primary, secondary, tertiary);
}

/// Material 3 Expressive adaptive theme configuration and norm status helpers.
abstract final class AppTheme {
  static const Color xiaomiOrange = Color(0xFFFF6900);
  static const Color tealAccent = Color(0xFF00897B);

  static final ThemeData light = buildExpressive(Brightness.light);
  static final ThemeData dark = buildExpressive(Brightness.dark);

  /// Builds a Material 3 Expressive theme, adapting dynamically to Android 12+
  /// wallpaper [dynamicPalette] / [dynamicSeedColor] when available.
  static ThemeData buildExpressive(
    Brightness brightness, {
    Color? dynamicSeedColor,
    DynamicPalette? dynamicPalette,
  }) {
    final seed = dynamicPalette?.primary ?? dynamicSeedColor ?? xiaomiOrange;
    final colorScheme = ColorScheme.fromSeed(
      seedColor: seed,
      secondary: dynamicPalette?.secondary,
      tertiary: dynamicPalette?.tertiary,
      dynamicSchemeVariant: DynamicSchemeVariant.expressive,
      brightness: brightness,
    );

    final baseText = brightness == Brightness.dark
        ? Typography.material2021().white
        : Typography.material2021().black;

    final expressiveTextTheme = baseText.copyWith(
      displayLarge: baseText.displayLarge?.copyWith(
        fontWeight: FontWeight.w800,
        letterSpacing: -1.2,
        fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
      ),
      displayMedium: baseText.displayMedium?.copyWith(
        fontWeight: FontWeight.w800,
        letterSpacing: -0.8,
        fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
      ),
      headlineLarge: baseText.headlineLarge?.copyWith(
        fontWeight: FontWeight.w700,
        letterSpacing: -0.5,
      ),
      headlineMedium: baseText.headlineMedium?.copyWith(
        fontWeight: FontWeight.w700,
        letterSpacing: -0.3,
        fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
      ),
      titleLarge: baseText.titleLarge?.copyWith(
        fontWeight: FontWeight.w700,
        letterSpacing: -0.2,
      ),
      titleMedium: baseText.titleMedium?.copyWith(
        fontWeight: FontWeight.w600,
      ),
      labelLarge: baseText.labelLarge?.copyWith(
        fontWeight: FontWeight.w600,
        letterSpacing: 0.1,
      ),
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      textTheme: expressiveTextTheme,
      scaffoldBackgroundColor: colorScheme.surfaceContainerLowest,
      appBarTheme: AppBarTheme(
        centerTitle: false,
        elevation: 0,
        scrolledUnderElevation: 2,
        backgroundColor: colorScheme.surfaceContainerLowest,
        surfaceTintColor: colorScheme.surfaceTint,
        foregroundColor: colorScheme.onSurface,
        titleTextStyle: expressiveTextTheme.headlineSmall?.copyWith(
          color: colorScheme.onSurface,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.3,
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: BorderSide(
            color: colorScheme.outlineVariant.withValues(alpha: 0.55),
          ),
        ),
        color: colorScheme.surfaceContainerLow,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          shape: const StadiumBorder(),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          textStyle: const TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          shape: const StadiumBorder(),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          textStyle: const TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          shape: WidgetStateProperty.all(const StadiumBorder()),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        elevation: 0,
        height: 76,
        backgroundColor: colorScheme.surfaceContainer,
        indicatorColor: colorScheme.secondaryContainer,
        indicatorShape: const StadiumBorder(),
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 12,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected
                ? colorScheme.onSurface
                : colorScheme.onSurfaceVariant,
          );
        }),
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: colorScheme.surfaceContainer,
        indicatorColor: colorScheme.secondaryContainer,
        indicatorShape: const StadiumBorder(),
        labelType: NavigationRailLabelType.all,
        selectedLabelTextStyle: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: colorScheme.onSurface,
        ),
        unselectedLabelTextStyle: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w500,
          color: colorScheme.onSurfaceVariant,
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: colorScheme.surfaceContainerHigh,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(28),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        filled: true,
        fillColor: colorScheme.surfaceContainerHighest.withValues(alpha: 0.45),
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
