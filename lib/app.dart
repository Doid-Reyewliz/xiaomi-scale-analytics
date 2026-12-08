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

/// Reads the Android 12+ Material You dynamic wallpaper palette from the
/// platform, returning `null` on unsupported platforms or in headless tests.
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

/// Root Material 3 Expressive adaptive application widget wired to [appRouterProvider].
/// Automatically refreshes the Android Material You dynamic palette whenever
/// system brightness changes or the app resumes after a wallpaper update.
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

  @override
  void didChangePlatformBrightness() {
    ref.invalidate(dynamicPaletteProvider);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      ref.invalidate(dynamicPaletteProvider);
      ref.invalidate(healthConnectStatusProvider);
      ref.invalidate(exportPreviewProvider);
    }
  }

  @override
  Widget build(BuildContext context) {
    final router = ref.watch(appRouterProvider);
    final palette = ref.watch(dynamicPaletteProvider).asData?.value;
    final settings =
        ref.watch(appSettingsProvider).asData?.value ?? AppSettingsData.defaults;
    ref.watch(healthConnectAutoSyncProvider);

    final lightTheme = palette == null
        ? AppTheme.light
        : AppTheme.buildExpressive(
            Brightness.light,
            dynamicPalette: palette,
          );
    final darkTheme = palette == null
        ? AppTheme.dark
        : AppTheme.buildExpressive(
            Brightness.dark,
            dynamicPalette: palette,
          );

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
