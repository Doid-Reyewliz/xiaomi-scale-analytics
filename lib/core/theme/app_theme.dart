// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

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

/// Strictly adaptive Material 3 Expressive theme with offline rounded
/// Google Sans Flex typography (`ROND = 100`) and live Android 12+ Material You
/// wallpaper palettes ([DynamicSchemeVariant.expressive]).
abstract final class AppTheme {
  static const String fontFamily = 'GoogleSansFlex';

  /// Default seed color used only when dynamic wallpaper color is unavailable
  /// (desktop, web, headless widget tests, or Android < 12).
  static const Color fallbackSeed = Color(0xFFFF6900);

  // Legacy compatibility aliases mapped to fallback seed (unused by UI widgets).
  static const Color xiaomiOrange = fallbackSeed;
  static const Color tealAccent = Color(0xFF00897B);

  static final ThemeData light = buildExpressive(Brightness.light);
  static final ThemeData dark = buildExpressive(Brightness.dark);

  static List<FontVariation> flexVariations(FontWeight weight) =>
      <FontVariation>[
        FontVariation('wght', weight.value.toDouble()),
        const FontVariation('ROND', 100.0),
      ];

  static TextStyle _flexStyle(
    TextStyle? base, {
    required FontWeight weight,
    double? fontSize,
    double? height,
    double? letterSpacing,
    Color? color,
    bool tabular = false,
  }) {
    final baseStyle = base ?? const TextStyle();
    return baseStyle.copyWith(
      fontFamily: fontFamily,
      fontWeight: weight,
      fontSize: fontSize ?? baseStyle.fontSize,
      height: height ?? baseStyle.height,
      letterSpacing: letterSpacing ?? baseStyle.letterSpacing,
      color: color ?? baseStyle.color,
      fontVariations: flexVariations(weight),
      fontFeatures: tabular
          ? const <FontFeature>[FontFeature.tabularFigures()]
          : const <FontFeature>[],
    );
  }

  /// Backwards-compatible alias returning the Material 3 Expressive theme.
  static ThemeData buildHardwareTheme(Brightness brightness) =>
      buildExpressive(brightness);

  /// Builds a strict Material 3 Expressive theme using exact Android system
  /// dynamic [systemColorScheme] roles when available, falling back cleanly to
  /// [dynamicPalette] / [dynamicSeedColor] with [DynamicSchemeVariant.tonalSpot].
  static ThemeData buildExpressive(
    Brightness brightness, {
    Color? dynamicSeedColor,
    DynamicPalette? dynamicPalette,
    ColorScheme? systemColorScheme,
  }) {
    final isDark = brightness == Brightness.dark;
    final seed = dynamicPalette?.primary ?? dynamicSeedColor ?? fallbackSeed;
    final colorScheme = systemColorScheme ??
        ColorScheme.fromSeed(
          seedColor: seed,
          secondary: dynamicPalette?.secondary,
          tertiary: dynamicPalette?.tertiary,
          dynamicSchemeVariant: DynamicSchemeVariant.tonalSpot,
          brightness: brightness,
        );

    final baseText = isDark
        ? Typography.material2021().white
        : Typography.material2021().black;

    final expressiveTextTheme = baseText.copyWith(
      displayLarge: _flexStyle(
        baseText.displayLarge,
        weight: FontWeight.w800,
        letterSpacing: -1.4,
        color: colorScheme.onSurface,
        tabular: true,
      ),
      displayMedium: _flexStyle(
        baseText.displayMedium,
        weight: FontWeight.w800,
        letterSpacing: -1.0,
        color: colorScheme.onSurface,
        tabular: true,
      ),
      displaySmall: _flexStyle(
        baseText.displaySmall,
        weight: FontWeight.w700,
        letterSpacing: -0.6,
        color: colorScheme.onSurface,
        tabular: true,
      ),
      headlineLarge: _flexStyle(
        baseText.headlineLarge,
        weight: FontWeight.w700,
        letterSpacing: -0.5,
        color: colorScheme.onSurface,
        tabular: true,
      ),
      headlineMedium: _flexStyle(
        baseText.headlineMedium,
        weight: FontWeight.w700,
        letterSpacing: -0.4,
        color: colorScheme.onSurface,
        tabular: true,
      ),
      headlineSmall: _flexStyle(
        baseText.headlineSmall,
        weight: FontWeight.w700,
        letterSpacing: -0.25,
        color: colorScheme.onSurface,
        tabular: true,
      ),
      titleLarge: _flexStyle(
        baseText.titleLarge,
        weight: FontWeight.w700,
        letterSpacing: -0.2,
        color: colorScheme.onSurface,
        tabular: true,
      ),
      titleMedium: _flexStyle(
        baseText.titleMedium,
        weight: FontWeight.w600,
        letterSpacing: 0.0,
        color: colorScheme.onSurface,
        tabular: true,
      ),
      titleSmall: _flexStyle(
        baseText.titleSmall,
        weight: FontWeight.w600,
        letterSpacing: 0.05,
        color: colorScheme.onSurfaceVariant,
        tabular: true,
      ),
      bodyLarge: _flexStyle(
        baseText.bodyLarge,
        weight: FontWeight.w400,
        color: colorScheme.onSurface,
        tabular: true,
      ),
      bodyMedium: _flexStyle(
        baseText.bodyMedium,
        weight: FontWeight.w400,
        color: colorScheme.onSurface,
        tabular: true,
      ),
      bodySmall: _flexStyle(
        baseText.bodySmall,
        weight: FontWeight.w400,
        color: colorScheme.onSurfaceVariant,
        tabular: true,
      ),
      labelLarge: _flexStyle(
        baseText.labelLarge,
        weight: FontWeight.w600,
        letterSpacing: 0.1,
        tabular: true,
      ),
      labelMedium: _flexStyle(
        baseText.labelMedium,
        weight: FontWeight.w600,
        letterSpacing: 0.15,
        tabular: true,
      ),
      labelSmall: _flexStyle(
        baseText.labelSmall,
        weight: FontWeight.w600,
        letterSpacing: 0.2,
        tabular: true,
      ),
    );

    final overlayStyle = isDark
        ? SystemUiOverlayStyle.light.copyWith(
            statusBarColor: Colors.transparent,
            systemNavigationBarColor: Colors.transparent,
          )
        : SystemUiOverlayStyle.dark.copyWith(
            statusBarColor: Colors.transparent,
            systemNavigationBarColor: Colors.transparent,
          );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      fontFamily: fontFamily,
      colorScheme: colorScheme,
      textTheme: expressiveTextTheme,
      scaffoldBackgroundColor: colorScheme.surfaceContainerLowest,
      dividerColor: colorScheme.outlineVariant,
      dividerTheme: DividerThemeData(
        color: colorScheme.outlineVariant.withValues(alpha: 0.55),
        thickness: 1,
        space: 1,
      ),
      appBarTheme: AppBarTheme(
        centerTitle: false,
        elevation: 0,
        scrolledUnderElevation: 0,
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        foregroundColor: colorScheme.onSurface,
        systemOverlayStyle: overlayStyle,
        titleTextStyle: _flexStyle(
          expressiveTextTheme.headlineSmall,
          weight: FontWeight.w700,
          fontSize: 26,
          letterSpacing: -0.4,
          color: colorScheme.onSurface,
          tabular: true,
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        margin: EdgeInsets.zero,
        color: colorScheme.surfaceContainerLow,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(28),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          shape: const StadiumBorder(),
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 15),
          textStyle: TextStyle(
            fontFamily: fontFamily,
            fontSize: 14.5,
            fontWeight: FontWeight.w600,
            fontVariations: flexVariations(FontWeight.w600),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          backgroundColor: colorScheme.surfaceContainerLow,
          shape: const StadiumBorder(),
          side: BorderSide(color: colorScheme.outlineVariant),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          textStyle: TextStyle(
            fontFamily: fontFamily,
            fontSize: 14,
            fontWeight: FontWeight.w600,
            fontVariations: flexVariations(FontWeight.w600),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          shape: const StadiumBorder(),
          textStyle: TextStyle(
            fontFamily: fontFamily,
            fontWeight: FontWeight.w600,
            fontVariations: flexVariations(FontWeight.w600),
          ),
        ),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          shape: WidgetStateProperty.all(const StadiumBorder()),
          side: WidgetStateProperty.all(
            BorderSide(color: colorScheme.outlineVariant),
          ),
          backgroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return colorScheme.secondaryContainer;
            }
            return colorScheme.surfaceContainerLow;
          }),
          foregroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return colorScheme.onSecondaryContainer;
            }
            return colorScheme.onSurfaceVariant;
          }),
          textStyle: WidgetStateProperty.all(
            TextStyle(
              fontFamily: fontFamily,
              fontSize: 13,
              fontWeight: FontWeight.w600,
              fontVariations: flexVariations(FontWeight.w600),
            ),
          ),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: colorScheme.surfaceContainerHigh,
        selectedColor: colorScheme.secondaryContainer,
        side: BorderSide.none,
        shape: const StadiumBorder(),
        labelStyle: TextStyle(
          fontFamily: fontFamily,
          fontSize: 12.5,
          fontWeight: FontWeight.w600,
          color: colorScheme.onSurface,
          fontVariations: flexVariations(FontWeight.w600),
        ),
        iconTheme: IconThemeData(color: colorScheme.onSurfaceVariant, size: 16),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return colorScheme.onPrimary;
          }
          return colorScheme.outline;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return colorScheme.primary;
          }
          return colorScheme.surfaceContainerHighest;
        }),
        trackOutlineColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return Colors.transparent;
          }
          return colorScheme.outline;
        }),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: colorScheme.primary,
        linearTrackColor: colorScheme.secondaryContainer,
        circularTrackColor: colorScheme.secondaryContainer,
        borderRadius: BorderRadius.circular(999),
      ),
      navigationBarTheme: NavigationBarThemeData(
        elevation: 0,
        height: 76,
        backgroundColor: colorScheme.surfaceContainerHigh,
        indicatorColor: colorScheme.secondaryContainer,
        indicatorShape: const StadiumBorder(),
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          final weight = selected ? FontWeight.w700 : FontWeight.w500;
          return TextStyle(
            fontFamily: fontFamily,
            fontSize: 12,
            fontWeight: weight,
            color: selected
                ? colorScheme.onSecondaryContainer
                : colorScheme.onSurfaceVariant,
            fontVariations: flexVariations(weight),
          );
        }),
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: colorScheme.surfaceContainer,
        indicatorColor: colorScheme.secondaryContainer,
        indicatorShape: const StadiumBorder(),
        selectedIconTheme:
            IconThemeData(color: colorScheme.onSecondaryContainer),
        unselectedIconTheme: IconThemeData(color: colorScheme.onSurfaceVariant),
        labelType: NavigationRailLabelType.all,
        selectedLabelTextStyle: TextStyle(
          fontFamily: fontFamily,
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: colorScheme.onSurface,
          fontVariations: flexVariations(FontWeight.w700),
        ),
        unselectedLabelTextStyle: TextStyle(
          fontFamily: fontFamily,
          fontSize: 12,
          fontWeight: FontWeight.w500,
          color: colorScheme.onSurfaceVariant,
          fontVariations: flexVariations(FontWeight.w500),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: colorScheme.surfaceContainerHigh,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(28),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: colorScheme.surfaceContainerLow,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(20),
          borderSide: BorderSide(color: colorScheme.outlineVariant),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(20),
          borderSide: BorderSide(color: colorScheme.outlineVariant),
        ),
        filled: true,
        fillColor: colorScheme.surfaceContainerHighest.withValues(alpha: 0.45),
      ),
    );
  }

  /// Strict adaptive Material 3 Expressive foreground role for [NormStatus].
  static Color colorForNormScheme(NormStatus status, ColorScheme scheme) {
    return switch (status) {
      NormStatus.low => scheme.secondary,
      NormStatus.normal => scheme.primary,
      NormStatus.high => scheme.tertiary,
      NormStatus.veryHigh => scheme.error,
    };
  }

  /// Strict adaptive Material 3 Expressive container role for [NormStatus].
  static Color containerColorForNormScheme(
    NormStatus status,
    ColorScheme scheme,
  ) {
    return switch (status) {
      NormStatus.low => scheme.secondaryContainer,
      NormStatus.normal => scheme.primaryContainer,
      NormStatus.high => scheme.tertiaryContainer,
      NormStatus.veryHigh => scheme.errorContainer,
    };
  }

  /// Strict adaptive Material 3 Expressive text/icon role inside container.
  static Color onContainerColorForNormScheme(
    NormStatus status,
    ColorScheme scheme,
  ) {
    return switch (status) {
      NormStatus.low => scheme.onSecondaryContainer,
      NormStatus.normal => scheme.onPrimaryContainer,
      NormStatus.high => scheme.onTertiaryContainer,
      NormStatus.veryHigh => scheme.onErrorContainer,
    };
  }

  /// Backwards-compatible helper delegating to default expressive ColorScheme.
  static Color colorForNorm(NormStatus status, Brightness brightness) {
    final scheme = brightness == Brightness.dark
        ? dark.colorScheme
        : light.colorScheme;
    return colorForNormScheme(status, scheme);
  }

  /// Backwards-compatible helper delegating to default expressive ColorScheme.
  static Color containerColorForNorm(NormStatus status, Brightness brightness) {
    final scheme = brightness == Brightness.dark
        ? dark.colorScheme
        : light.colorScheme;
    return containerColorForNormScheme(status, scheme);
  }

  /// Backwards-compatible helper delegating to default expressive ColorScheme.
  static Color onContainerColorForNorm(
    NormStatus status,
    Brightness brightness,
  ) {
    final scheme = brightness == Brightness.dark
        ? dark.colorScheme
        : light.colorScheme;
    return onContainerColorForNormScheme(status, scheme);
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

/// Circular M3 Expressive tonal icon button for top app bars and headers.
class HardwareIconButton extends StatelessWidget {
  const HardwareIconButton({
    super.key,
    required this.icon,
    required this.onPressed,
    this.tooltip,
    this.accentColor,
  });

  final IconData icon;
  final VoidCallback? onPressed;
  final String? tooltip;
  final Color? accentColor;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Tooltip(
      message: tooltip ?? '',
      child: Material(
        color: colorScheme.surfaceContainerHigh,
        shape: const CircleBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onPressed,
          customBorder: const CircleBorder(),
          child: SizedBox(
            width: 40,
            height: 40,
            child: Icon(
              icon,
              size: 20,
              color: onPressed == null
                  ? colorScheme.onSurfaceVariant.withValues(alpha: 0.4)
                  : (accentColor ?? colorScheme.onSurface),
            ),
          ),
        ),
      ),
    );
  }
}
