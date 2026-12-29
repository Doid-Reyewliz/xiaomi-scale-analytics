// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/domain/entities/app_settings.dart';
import 'core/domain/providers/core_providers.dart';
import 'core/l10n/app_localizations.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'features/reporting/presentation/providers/export_providers.dart';

const MethodChannel _themeChannel = MethodChannel(
  'com.example.xiaomi_scale_analytics/theme',
);

/// Pair of exact Android system Material You [ColorScheme]s read directly
/// from `android.R.color.system_*` (API 34+ native roles; API 31–33 swatches).
class SystemColorSchemes {
  const SystemColorSchemes({
    required this.light,
    required this.dark,
  });

  final ColorScheme light;
  final ColorScheme dark;
}

Color? _colorFromMap(Map<Object?, Object?> map, String key) {
  final raw = map[key];
  if (raw is num) {
    return Color(raw.toInt());
  }
  return null;
}

ColorScheme? _parseSystemColorScheme(
  Object? raw,
  Brightness brightness,
) {
  if (raw is! Map<Object?, Object?>) return null;
  final primary = _colorFromMap(raw, 'primary');
  final onPrimary = _colorFromMap(raw, 'onPrimary');
  final primaryContainer = _colorFromMap(raw, 'primaryContainer');
  final onPrimaryContainer = _colorFromMap(raw, 'onPrimaryContainer');
  final secondary = _colorFromMap(raw, 'secondary');
  final onSecondary = _colorFromMap(raw, 'onSecondary');
  final secondaryContainer = _colorFromMap(raw, 'secondaryContainer');
  final onSecondaryContainer = _colorFromMap(raw, 'onSecondaryContainer');
  final tertiary = _colorFromMap(raw, 'tertiary');
  final onTertiary = _colorFromMap(raw, 'onTertiary');
  final tertiaryContainer = _colorFromMap(raw, 'tertiaryContainer');
  final onTertiaryContainer = _colorFromMap(raw, 'onTertiaryContainer');
  final surface = _colorFromMap(raw, 'surface');
  final onSurface = _colorFromMap(raw, 'onSurface');

  if (primary == null ||
      onPrimary == null ||
      surface == null ||
      onSurface == null) {
    return null;
  }

  final fallback = ColorScheme.fromSeed(
    seedColor: primary,
    secondary: secondary,
    tertiary: tertiary,
    dynamicSchemeVariant: DynamicSchemeVariant.tonalSpot,
    brightness: brightness,
  );

  return fallback.copyWith(
    primary: primary,
    onPrimary: onPrimary,
    primaryContainer: primaryContainer ?? fallback.primaryContainer,
    onPrimaryContainer: onPrimaryContainer ?? fallback.onPrimaryContainer,
    secondary: secondary ?? fallback.secondary,
    onSecondary: onSecondary ?? fallback.onSecondary,
    secondaryContainer: secondaryContainer ?? fallback.secondaryContainer,
    onSecondaryContainer: onSecondaryContainer ?? fallback.onSecondaryContainer,
    tertiary: tertiary ?? fallback.tertiary,
    onTertiary: onTertiary ?? fallback.onTertiary,
    tertiaryContainer: tertiaryContainer ?? fallback.tertiaryContainer,
    onTertiaryContainer: onTertiaryContainer ?? fallback.onTertiaryContainer,
    error: _colorFromMap(raw, 'error') ?? fallback.error,
    onError: _colorFromMap(raw, 'onError') ?? fallback.onError,
    errorContainer:
        _colorFromMap(raw, 'errorContainer') ?? fallback.errorContainer,
    onErrorContainer:
        _colorFromMap(raw, 'onErrorContainer') ?? fallback.onErrorContainer,
    surface: surface,
    onSurface: onSurface,
    onSurfaceVariant:
        _colorFromMap(raw, 'onSurfaceVariant') ?? fallback.onSurfaceVariant,
    surfaceDim: _colorFromMap(raw, 'surfaceDim') ?? fallback.surfaceDim,
    surfaceBright:
        _colorFromMap(raw, 'surfaceBright') ?? fallback.surfaceBright,
    surfaceContainerLowest: _colorFromMap(raw, 'surfaceContainerLowest') ??
        fallback.surfaceContainerLowest,
    surfaceContainerLow: _colorFromMap(raw, 'surfaceContainerLow') ??
        fallback.surfaceContainerLow,
    surfaceContainer:
        _colorFromMap(raw, 'surfaceContainer') ?? fallback.surfaceContainer,
    surfaceContainerHigh: _colorFromMap(raw, 'surfaceContainerHigh') ??
        fallback.surfaceContainerHigh,
    surfaceContainerHighest: _colorFromMap(raw, 'surfaceContainerHighest') ??
        fallback.surfaceContainerHighest,
    outline: _colorFromMap(raw, 'outline') ?? fallback.outline,
    outlineVariant:
        _colorFromMap(raw, 'outlineVariant') ?? fallback.outlineVariant,
    inverseSurface:
        _colorFromMap(raw, 'inverseSurface') ?? fallback.inverseSurface,
    onInverseSurface:
        _colorFromMap(raw, 'onInverseSurface') ?? fallback.onInverseSurface,
    inversePrimary:
        _colorFromMap(raw, 'inversePrimary') ?? fallback.inversePrimary,
  );
}

/// Reads exact system Material You light/dark [ColorScheme]s from Android.
final systemColorSchemesProvider =
    FutureProvider<SystemColorSchemes?>((ref) async {
  try {
    final raw = await _themeChannel.invokeMapMethod<String, dynamic>(
      'getSystemColorSchemes',
    );
    if (raw == null) return null;
    final light = _parseSystemColorScheme(raw['light'], Brightness.light);
    final dark = _parseSystemColorScheme(raw['dark'], Brightness.dark);
    if (light == null || dark == null) return null;
    return SystemColorSchemes(light: light, dark: dark);
  } on MissingPluginException {
    return null;
  } on PlatformException {
    return null;
  }
});

/// Fallback wallpaper seed palette reader for older platforms or tests.
final dynamicPaletteProvider = FutureProvider<DynamicPalette?>((ref) async {
  try {
    final raw = await _themeChannel.invokeMapMethod<String, dynamic>(
      'getDynamicPalette',
    );
    final primary = (raw?['primary'] as num?)?.toInt();
    if (primary != null) {
      final secondary = (raw?['secondary'] as num?)?.toInt();
      final tertiary = (raw?['tertiary'] as num?)?.toInt();
      return DynamicPalette(
        primary: Color(primary),
        secondary: secondary != null ? Color(secondary) : null,
        tertiary: tertiary != null ? Color(tertiary) : null,
      );
    }
    final fallback = await _themeChannel.invokeMethod<int>(
      'getDynamicSeedColor',
    );
    if (fallback != null) {
      return DynamicPalette(primary: Color(fallback));
    }
    return null;
  } on MissingPluginException {
    return null;
  } on PlatformException {
    return null;
  }
});

/// Root Material 3 Expressive adaptive application widget wired to
/// [appRouterProvider], consuming exact Android system Material You colors.
/// Automatically refreshes system colors whenever brightness changes or the
/// app resumes after a wallpaper/theme update.
class XiaomiScaleApp extends ConsumerStatefulWidget {
  const XiaomiScaleApp({super.key});

  @override
  ConsumerState<XiaomiScaleApp> createState() => _XiaomiScaleAppState();
}

class _XiaomiScaleAppState extends ConsumerState<XiaomiScaleApp>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  void _refreshSystemTheme() {
    ref.invalidate(systemColorSchemesProvider);
    ref.invalidate(dynamicPaletteProvider);
  }

  @override
  void didChangePlatformBrightness() {
    _refreshSystemTheme();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _refreshSystemTheme();
      ref.invalidate(healthConnectStatusProvider);
      ref.invalidate(exportPreviewProvider);
    }
  }

  @override
  Widget build(BuildContext context) {
    final router = ref.watch(appRouterProvider);
    final systemSchemes = ref.watch(systemColorSchemesProvider).asData?.value;
    final palette = ref.watch(dynamicPaletteProvider).asData?.value;
    final settings =
        ref.watch(appSettingsProvider).asData?.value ?? AppSettingsData.defaults;
    ref.watch(healthConnectAutoSyncProvider);

    final lightTheme = systemSchemes != null
        ? AppTheme.buildExpressive(
            Brightness.light,
            systemColorScheme: systemSchemes.light,
          )
        : (palette == null
            ? AppTheme.light
            : AppTheme.buildExpressive(
                Brightness.light,
                dynamicPalette: palette,
              ));
    final darkTheme = systemSchemes != null
        ? AppTheme.buildExpressive(
            Brightness.dark,
            systemColorScheme: systemSchemes.dark,
          )
        : (palette == null
            ? AppTheme.dark
            : AppTheme.buildExpressive(
                Brightness.dark,
                dynamicPalette: palette,
              ));

    return MaterialApp.router(
      title: 'Xiaomi Scale Analytics',
      debugShowCheckedModeBanner: false,
      theme: lightTheme,
      darkTheme: darkTheme,
      themeMode: settings.themeMode,
      locale: settings.resolvedLocale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
        // ignore: deprecated_member_use
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        // ignore: deprecated_member_use
        GlobalCupertinoLocalizations.delegate,
      ],
      routerConfig: router,
    );
  }
}
