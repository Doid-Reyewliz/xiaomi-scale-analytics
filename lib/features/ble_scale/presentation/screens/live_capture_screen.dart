import 'dart:async';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/domain/entities/app_settings.dart';
import '../../../../core/domain/entities/ble_scale_reading.dart';
import '../../../../core/domain/entities/enums.dart';
import '../../../../core/domain/entities/measurement.dart';
import '../../../../core/domain/entities/scale_config.dart';
import '../../../../core/domain/entities/user_profile.dart';
import '../../../../core/domain/providers/core_providers.dart';
import '../../../../core/l10n/app_localizations.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/horizon_widgets.dart';
import '../../../profile/presentation/providers/user_providers.dart';
import '../../domain/scale_session_manager.dart';
import '../providers/live_capture_controller.dart';
import '../widgets/scale_config_dialog.dart';

/// Screen 1: Full-bleed atmospheric telemetry instrument inspired by
/// The Outsiders (OpenUI `APP-00001426`, `SCR-00161183`, Tile 5 spectrum ruler).
/// No boxed AppBar or small white card — the entire top canvas IS the live
/// state-reactive scale instrument bleeding edge-to-edge under the status bar.
class LiveCaptureScreen extends ConsumerStatefulWidget {
  const LiveCaptureScreen({super.key});

  @override
  ConsumerState<LiveCaptureScreen> createState() => _LiveCaptureScreenState();
}

class _LiveCaptureScreenState extends ConsumerState<LiveCaptureScreen> {
  Timer? _slowScanTimer;
  bool _showSlowScanHint = false;
  int? _lastAnnouncedMeasurementKey;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _syncSlowScanTimer(ref.read(liveCaptureControllerProvider));
    });
  }

  @override
  void dispose() {
    _slowScanTimer?.cancel();
    super.dispose();
  }

  void _syncSlowScanTimer(LiveCaptureState state) {
    final waitingForFirstReading = state.isScanning &&
        state.latestReading == null &&
        state.bleError == null;
    if (!waitingForFirstReading) {
      _slowScanTimer?.cancel();
      _slowScanTimer = null;
      if (_showSlowScanHint && mounted) {
        setState(() => _showSlowScanHint = false);
      }
      return;
    }

    _slowScanTimer ??= Timer(const Duration(seconds: 12), () {
      if (!mounted) return;
      final current = ref.read(liveCaptureControllerProvider);
      if (current.isScanning &&
          current.latestReading == null &&
          current.bleError == null) {
        setState(() => _showSlowScanHint = true);
      }
    });
  }

  void _announceCommittedIfNeeded(
    BuildContext context,
    MeasurementWithMetrics? saved,
    AppSettingsData settings,
  ) {
    if (saved == null) return;
    final key = saved.raw.id ?? saved.raw.timestamp.millisecondsSinceEpoch;
    if (_lastAnnouncedMeasurementKey == key) return;
    _lastAnnouncedMeasurementKey = key;

    final l10n = AppLocalizations.of(context);
    final weightText = settings.formatWeight(saved.raw.weightKg);
    final view = View.of(context);
    SemanticsService.sendAnnouncement(
      view,
      l10n.committedWeightAnnouncement(weightText),
      Directionality.of(context),
    );
  }

  bool _isPermissionOrAdapterError(String message) {
    final lower = message.toLowerCase();
    return lower.contains('permission') ||
        lower.contains('adapter') ||
        lower.contains('bluetooth') ||
        lower.contains('denied') ||
        lower.contains('location') ||
        lower.contains('разреш');
  }

  (Color primary, Color secondary) _horizonColors(
    LiveCaptureState state,
    ColorScheme colorScheme,
  ) {
    if (state.bleError != null) {
      return (colorScheme.error, colorScheme.errorContainer);
    }
    return switch (state.sessionState) {
      ScaleSessionState.completed => (
          AppTheme.colorForNormScheme(NormStatus.normal, colorScheme),
          colorScheme.secondary,
        ),
      ScaleSessionState.measuringImpedance => (
          colorScheme.tertiary,
          colorScheme.primary,
        ),
      ScaleSessionState.stabilized => (
          AppTheme.colorForNormScheme(NormStatus.normal, colorScheme),
          colorScheme.primary,
        ),
      ScaleSessionState.weighing => (
          AppTheme.colorForNormScheme(NormStatus.high, colorScheme),
          colorScheme.primary,
        ),
      ScaleSessionState.weightRemoved => (
          colorScheme.secondary,
          colorScheme.tertiary,
        ),
      ScaleSessionState.scanning => (
          colorScheme.primary,
          colorScheme.tertiary,
        ),
    };
  }

  String _statusLabel(
    AppLocalizations l10n,
    LiveCaptureState state,
  ) {
    if (state.connectionState == BleConnectionState.disconnected &&
        !state.isScanRequested &&
        state.latestReading == null) {
      return l10n.readyToScan;
    }
    return switch (state.sessionState) {
      ScaleSessionState.scanning => l10n.scanningForScale,
      ScaleSessionState.weighing => l10n.weighingInProgress,
      ScaleSessionState.stabilized => l10n.weightStabilized,
      ScaleSessionState.measuringImpedance => l10n.measuringImpedance,
      ScaleSessionState.completed => l10n.measurementComplete,
      ScaleSessionState.weightRemoved => l10n.steppedOffScale,
    };
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final state = ref.watch(liveCaptureControllerProvider);
    final controller = ref.read(liveCaptureControllerProvider.notifier);
    final settings =
        ref.watch(appSettingsProvider).asData?.value ?? AppSettingsData.defaults;
    final activeUser = ref.watch(activeUserProvider).asData?.value;
    final scaleConfigs =
        ref.watch(scaleConfigsProvider).asData?.value ?? const <ScaleConfig>[];
    final unconfiguredMac = ref.watch(unconfiguredScaleMacProvider).asData?.value;
    final brightness = Theme.of(context).brightness;
    final isDark = brightness == Brightness.dark;
    final colorScheme = Theme.of(context).colorScheme;
    final reducedMotion = MediaQuery.disableAnimationsOf(context);

    ref.listen<List<UserProfile>>(
      liveCaptureControllerProvider.select((s) => s.pendingAmbiguousCandidates),
      (previous, next) {
        if (next.isNotEmpty && (previous == null || previous.isEmpty)) {
          final weights =
              ref.read(liveCaptureControllerProvider).pendingAmbiguousWeights;
          unawaited(
            _showAmbiguousProfilePicker(
              context: context,
              candidates: next,
              latestWeights: weights,
              settings: settings,
              onResolved: controller.resolveAmbiguousProfile,
            ),
          );
        }
      },
    );

    ref.listen<LiveCaptureState>(
      liveCaptureControllerProvider,
      (_, next) => _syncSlowScanTimer(next),
    );

    ref.listen<MeasurementWithMetrics?>(
      liveCaptureControllerProvider.select((s) => s.savedMeasurement),
      (previous, next) {
        if (next != null && !identical(previous, next)) {
          _announceCommittedIfNeeded(context, next, settings);
        }
      },
    );

    final isScanning = state.isScanning;
    final primaryScale = scaleConfigs.isNotEmpty ? scaleConfigs.first : null;
    final showInlineBindkeyButton =
        primaryScale == null || unconfiguredMac != null;
    final showSlowHint = _showSlowScanHint &&
        isScanning &&
        state.latestReading == null &&
        state.bleError == null;
    final (accentColor, secondaryAccent) = _horizonColors(state, colorScheme);
    final reading = state.latestReading;
    final weightText = reading != null
        ? settings.displayWeight(reading.weightKg).toStringAsFixed(1)
        : '--.-';
    final isMeasuringImpedance =
        state.sessionState == ScaleSessionState.measuringImpedance;
    final electrodeActive =
        state.sessionState == ScaleSessionState.completed ||
        state.sessionState == ScaleSessionState.measuringImpedance ||
        state.sessionState == ScaleSessionState.stabilized ||
        state.sessionState == ScaleSessionState.weighing;

    // Spectrum needle mapped around user's target weight (±25 kg span)
    final targetKg = activeUser?.targetWeightKg ?? 75.0;
    final double spectrumPos;
    if (reading == null) {
      spectrumPos = 0.5;
    } else {
      final delta = (reading.weightKg - targetKg).clamp(-20.0, 20.0);
      spectrumPos = 0.5 + (delta / 44.0);
    }

    return Scaffold(
      body: SingleChildScrollView(
        padding: EdgeInsets.only(
          bottom: MediaQuery.paddingOf(context).bottom + 94,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            // FULL-BLEED ATMOSPHERIC TELEMETRY STAGE (no AppBar, no card box)
            HorizonStageHeader(
              accentColor: accentColor,
              secondaryAccentColor: secondaryAccent,
              glowAlignment: const Alignment(0.7, 0.35),
              reducedMotion: reducedMotion,
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 26),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 540),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      // Floating header row
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: Text(
                              l10n.navLiveCapture,
                              style: Theme.of(context)
                                  .textTheme
                                  .headlineMedium
                                  ?.copyWith(
                                    fontSize: 28,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: -0.7,
                                  ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          HorizonGlassButton(
                            key: const ValueKey<String>(
                              'live_sound_toggle_btn',
                            ),
                            tooltip: settings.soundEnabled
                                ? 'Mute completion sound'
                                : 'Unmute completion sound',
                            customIcon: settings.soundEnabled
                                ? AppIconGlyph.soundOn
                                : AppIconGlyph.soundOff,
                            accentColor:
                                settings.soundEnabled ? accentColor : null,
                            onPressed: () =>
                                unawaited(controller.toggleSound()),
                          ),
                          const SizedBox(width: 8),
                          HorizonGlassButton(
                            key: const ValueKey<String>('live_scale_setup_btn'),
                            tooltip: 'Scale Setup / Bindkey',
                            customIcon: AppIconGlyph.bindkey,
                            onPressed: () => _openScaleConfigDialog(
                              context,
                              ref,
                              prefillMac: unconfiguredMac,
                            ),
                          ),
                          if (activeUser != null) ...<Widget>[
                            const SizedBox(width: 8),
                            ActionChip(
                              visualDensity: VisualDensity.compact,
                              avatar: CircleAvatar(
                                radius: 10,
                                backgroundColor: colorScheme.primary,
                                foregroundColor: colorScheme.onPrimary,
                                child: Text(
                                  activeUser.name.isNotEmpty
                                      ? activeUser.name[0].toUpperCase()
                                      : '?',
                                  style: const TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                              label: ConstrainedBox(
                                constraints: const BoxConstraints(maxWidth: 76),
                                child: Text(
                                  activeUser.name,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              onPressed: () => context.go('/profile'),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 22),
                      // Live phase indicator pill
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: isDark
                              ? colorScheme.surfaceContainerHighest.withValues(
                                  alpha: 0.55,
                                )
                              : colorScheme.surfaceContainerLowest.withValues(
                                  alpha: 0.78,
                                ),
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: accentColor.withValues(alpha: 0.4),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            Container(
                              width: 8,
                              height: 8,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: accentColor,
                                boxShadow: <BoxShadow>[
                                  BoxShadow(
                                    color: accentColor.withValues(alpha: 0.6),
                                    blurRadius: 6,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Flexible(
                              child: Text(
                                _statusLabel(l10n, state),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context)
                                    .textTheme
                                    .labelMedium
                                    ?.copyWith(
                                      fontWeight: FontWeight.w700,
                                      color: colorScheme.onSurface,
                                    ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      // Giant unboxed tabular weight floating directly on the horizon
                      Semantics(
                        label: l10n.liveWeightSemantics,
                        value: reading != null
                            ? '$weightText ${settings.weightUnitLabel}'
                            : '—',
                        excludeSemantics: true,
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.baseline,
                            textBaseline: TextBaseline.alphabetic,
                            children: <Widget>[
                              Text(
                                weightText,
                                key: const ValueKey<String>(
                                  'live_weight_value',
                                ),
                                style: Theme.of(context)
                                    .textTheme
                                    .displayLarge
                                    ?.copyWith(
                                      fontSize: 72,
                                      height: 0.98,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: -2.4,
                                      color: colorScheme.onSurface,
                                      fontFeatures: const <FontFeature>[
                                        FontFeature.tabularFigures(),
                                      ],
                                    ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                settings.weightUnitLabel,
                                style: Theme.of(context)
                                    .textTheme
                                    .headlineSmall
                                    ?.copyWith(
                                      color: colorScheme.onSurface
                                          .withValues(alpha: 0.65),
                                      fontWeight: FontWeight.w600,
                                    ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),
                      // Precision spectrum needle bar (The Outsiders Tile 5)
                      HorizonSpectrumBar(
                        value: spectrumPos,
                        activeColor: accentColor,
                        targetCenter: 0.5,
                        reducedMotion: reducedMotion,
                        leftLabel: settings
                            .displayWeight(targetKg - 15)
                            .toStringAsFixed(0),
                        centerLabel: activeUser != null
                            ? '${l10n.isRu ? 'Цель' : 'Goal'} ${settings.formatWeight(targetKg)}'
                            : null,
                        rightLabel: settings
                            .displayWeight(targetKg + 15)
                            .toStringAsFixed(0),
                      ),
                      if (isMeasuringImpedance) ...<Widget>[
                        const SizedBox(height: 14),
                        TweenAnimationBuilder<double>(
                          key: const ValueKey<String>(
                            'live_impedance_progress',
                          ),
                          tween: Tween<double>(begin: 0.0, end: 0.92),
                          duration: reducedMotion
                              ? Duration.zero
                              : const Duration(milliseconds: 900),
                          curve: Curves.easeOutCubic,
                          builder: (context, value, _) {
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(999),
                                  child: LinearProgressIndicator(
                                    value: reducedMotion ? 0.5 : value,
                                    minHeight: 5,
                                    backgroundColor: colorScheme.onSurface
                                        .withValues(alpha: 0.12),
                                    valueColor: AlwaysStoppedAnimation<Color>(
                                      accentColor,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  l10n.impedanceWaitHint,
                                  style: Theme.of(context)
                                      .textTheme
                                      .labelSmall
                                      ?.copyWith(
                                        color: colorScheme.onSurfaceVariant,
                                      ),
                                ),
                              ],
                            );
                          },
                        ),
                      ],
                      const SizedBox(height: 16),
                      // Bottom telemetry strip: 4 BIA electrode dots + hardware MAC
                      Row(
                        children: <Widget>[
                          for (var i = 0; i < 4; i++) ...<Widget>[
                            AnimatedContainer(
                              duration: reducedMotion
                                  ? Duration.zero
                                  : const Duration(milliseconds: 220),
                              width: electrodeActive ? 10 : 7,
                              height: electrodeActive ? 10 : 7,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: electrodeActive
                                    ? accentColor
                                    : colorScheme.onSurface
                                        .withValues(alpha: 0.24),
                              ),
                            ),
                            if (i < 3) const SizedBox(width: 6),
                          ],
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              primaryScale != null
                                  ? (primaryScale.macAddress != null
                                      ? '${primaryScale.label} · ${primaryScale.macAddress}'
                                      : primaryScale.label)
                                  : 'Xiaomi Scale S400 · BLE',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context)
                                  .textTheme
                                  .labelSmall
                                  ?.copyWith(
                                    fontFamily: 'monospace',
                                    color: colorScheme.onSurfaceVariant,
                                  ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // LOWER EDITORIAL CANVAS
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 540),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      if (activeUser == null) ...<Widget>[
                        HorizonPanel(
                          accentColor: colorScheme.error,
                          child: Wrap(
                            alignment: WrapAlignment.spaceBetween,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            spacing: 12,
                            runSpacing: 8,
                            children: <Widget>[
                              Text(
                                l10n.noProfileWarning,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              FilledButton.tonal(
                                onPressed: () => context.go('/profile'),
                                child: Text(l10n.createProfile),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                      ],
                      if (unconfiguredMac != null) ...<Widget>[
                        HorizonPanel(
                          key: const ValueKey<String>(
                            'live_unconfigured_s400_card',
                          ),
                          accentColor: colorScheme.tertiary,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Row(
                                children: <Widget>[
                                  Icon(
                                    Icons.lock_outline_rounded,
                                    color: colorScheme.tertiary,
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      'Encrypted Xiaomi S400 detected ($unconfiguredMac). Add your 32-hex BLE bindkey to read weight & impedance.',
                                      style:
                                          Theme.of(context).textTheme.bodySmall,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              FilledButton.tonalIcon(
                                key: const ValueKey<String>(
                                  'live_enter_bindkey_btn',
                                ),
                                onPressed: () => _openScaleConfigDialog(
                                  context,
                                  ref,
                                  prefillMac: unconfiguredMac,
                                ),
                                icon: const Icon(
                                  Icons.vpn_key_outlined,
                                  size: 18,
                                ),
                                label: Text(l10n.scaleBindkey),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                      ],
                      if (state.bleError != null) ...<Widget>[
                        HorizonPanel(
                          key: const ValueKey<String>('live_ble_error_card'),
                          accentColor: colorScheme.error,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Row(
                                children: <Widget>[
                                  Icon(
                                    Icons.bluetooth_disabled_rounded,
                                    color: colorScheme.error,
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      'BLE Error: ${state.bleError}',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              if (_isPermissionOrAdapterError(
                                state.bleError!,
                              )) ...<Widget>[
                                const SizedBox(height: 6),
                                Text(
                                  l10n.blePermissionHint,
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ],
                              const SizedBox(height: 12),
                              FilledButton.tonalIcon(
                                key: const ValueKey<String>(
                                  'live_retry_scan_btn',
                                ),
                                onPressed: () =>
                                    unawaited(controller.startScan()),
                                icon: const Icon(
                                  Icons.refresh_rounded,
                                  size: 18,
                                ),
                                label: Text(l10n.retryScan),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                      ],
                      if (showSlowHint) ...<Widget>[
                        HorizonPanel(
                          key: const ValueKey<String>('live_slow_scan_hint'),
                          borderRadius: 18,
                          padding: const EdgeInsets.all(14),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Icon(
                                Icons.hourglass_top_rounded,
                                size: 18,
                                color: colorScheme.primary,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  l10n.slowScanHint,
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                      ],
                      _StatusIndicatorsRow(
                        reading: state.latestReading,
                        sessionState: state.sessionState,
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: <Widget>[
                          Expanded(
                            flex: 3,
                            child: FilledButton.icon(
                              key: const ValueKey<String>(
                                'live_start_scan_btn',
                              ),
                              onPressed: isScanning
                                  ? null
                                  : () => unawaited(controller.startScan()),
                              icon: const Icon(
                                Icons.bluetooth_searching_rounded,
                                size: 18,
                              ),
                              label: Text(
                                l10n.startScan,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            flex: 2,
                            child: OutlinedButton.icon(
                              key: const ValueKey<String>('live_stop_scan_btn'),
                              onPressed: isScanning
                                  ? () => unawaited(controller.stopScan())
                                  : null,
                              icon: const Icon(
                                Icons.stop_circle_outlined,
                                size: 18,
                              ),
                              label: Text(
                                l10n.stopScan,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (showInlineBindkeyButton) ...<Widget>[
                        const SizedBox(height: 10),
                        OutlinedButton.icon(
                          key: const ValueKey<String>(
                            'live_bindkey_status_btn',
                          ),
                          onPressed: () => _openScaleConfigDialog(
                            context,
                            ref,
                            prefillMac: unconfiguredMac,
                          ),
                          icon: const Icon(Icons.vpn_key_outlined, size: 18),
                          label: Text(l10n.scaleBindkey),
                        ),
                      ],
                      if (state.isSaving) ...<Widget>[
                        const SizedBox(height: 16),
                        const Center(child: CircularProgressIndicator()),
                      ],
                      if (state.saveNotice != null) ...<Widget>[
                        const SizedBox(height: 14),
                        HorizonPanel(
                          key: const ValueKey<String>('live_save_notice_card'),
                          borderRadius: 18,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          accentColor: state.savedMeasurement != null
                              ? AppTheme.colorForNormScheme(
                                  NormStatus.normal,
                                  colorScheme,
                                )
                              : null,
                          child: Row(
                            children: <Widget>[
                              Icon(
                                state.savedMeasurement != null
                                    ? Icons.check_circle_rounded
                                    : Icons.info_outline_rounded,
                                size: 20,
                                color: state.savedMeasurement != null
                                    ? AppTheme.colorForNormScheme(
                                        NormStatus.normal,
                                        colorScheme,
                                      )
                                    : colorScheme.onSurfaceVariant,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Semantics(
                                  liveRegion: true,
                                  child: Text(
                                    state.saveNotice!,
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodyMedium
                                        ?.copyWith(fontWeight: FontWeight.w600),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      AnimatedSwitcher(
                        duration: reducedMotion
                            ? Duration.zero
                            : const Duration(milliseconds: 280),
                        switchInCurve: Curves.easeOutCubic,
                        switchOutCurve: Curves.easeIn,
                        child: state.savedMeasurement != null
                            ? Padding(
                                key: ValueKey<String>(
                                  'committed_${state.savedMeasurement!.raw.id ?? state.savedMeasurement!.raw.timestamp.millisecondsSinceEpoch}',
                                ),
                                padding: const EdgeInsets.only(top: 12),
                                child: _CommittedBreakdownCard(
                                  saved: state.savedMeasurement!,
                                  settings: settings,
                                  onViewDashboard: () =>
                                      context.go('/dashboard'),
                                  onNewWeighIn: () => unawaited(
                                    controller.resetSessionAndScan(),
                                  ),
                                ),
                              )
                            : const SizedBox.shrink(),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openScaleConfigDialog(
    BuildContext context,
    WidgetRef ref, {
    String? prefillMac,
  }) async {
    final saved = await showScaleConfigDialog(
      context,
      ref,
      suggestedMac: prefillMac,
    );
    if (saved == true && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Scale bindkey saved')),
      );
      unawaited(ref.read(liveCaptureControllerProvider.notifier).startScan());
    }
  }

  Future<void> _showAmbiguousProfilePicker({
    required BuildContext context,
    required List<UserProfile> candidates,
    required Map<int, double> latestWeights,
    required AppSettingsData settings,
    required ValueChanged<UserProfile?> onResolved,
  }) async {
    final l10n = AppLocalizations.of(context);
    final chosen = await showDialog<UserProfile>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: Text(l10n.chooseProfileTitle),
        children: <Widget>[
          for (final candidate in candidates)
            SimpleDialogOption(
              onPressed: () => Navigator.of(ctx).pop(candidate),
              child: ListTile(
                contentPadding: EdgeInsets.zero,
                leading: CircleAvatar(
                  child: Text(
                    candidate.name.isNotEmpty
                        ? candidate.name[0].toUpperCase()
                        : '?',
                  ),
                ),
                title: Text(candidate.name),
                subtitle: Text(
                  settings.formatWeight(
                    latestWeights[candidate.id] ?? candidate.targetWeightKg,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
    onResolved(chosen);
  }
}

class _CommittedBreakdownCard extends StatelessWidget {
  const _CommittedBreakdownCard({
    required this.saved,
    required this.settings,
    required this.onViewDashboard,
    required this.onNewWeighIn,
  });

  final MeasurementWithMetrics saved;
  final AppSettingsData settings;
  final VoidCallback onViewDashboard;
  final VoidCallback onNewWeighIn;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colorScheme = Theme.of(context).colorScheme;
    final metrics = saved.metrics;
    final mintColor = AppTheme.colorForNormScheme(NormStatus.normal, colorScheme);

    return HorizonPanel(
      key: const ValueKey<String>('live_committed_breakdown_card'),
      borderRadius: 24,
      accentColor: mintColor,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(Icons.insights_rounded, size: 20, color: mintColor),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  l10n.committedBreakdownTitle,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              Text(
                settings.formatWeight(saved.raw.weightKg),
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: colorScheme.onSurface,
                      fontFeatures: const <FontFeature>[
                        FontFeature.tabularFigures(),
                      ],
                    ),
              ),
            ],
          ),
          if (metrics != null) ...<Widget>[
            const SizedBox(height: 14),
            Row(
              children: <Widget>[
                Expanded(
                  child: _CompactMetricTile(
                    label: l10n.metricBmi,
                    value: metrics.bmi.toStringAsFixed(1),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _CompactMetricTile(
                    label: l10n.metricBodyFat,
                    value: '${metrics.bodyFatPct.toStringAsFixed(1)}%',
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _CompactMetricTile(
                    label: l10n.metricMuscleMass,
                    value: settings.formatWeight(metrics.muscleMassKg),
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: <Widget>[
              FilledButton.icon(
                key: const ValueKey<String>('live_view_dashboard_btn'),
                onPressed: onViewDashboard,
                icon: const Icon(Icons.dashboard_outlined, size: 18),
                label: Text(l10n.viewDashboard),
              ),
              OutlinedButton.icon(
                key: const ValueKey<String>('live_new_weigh_in_btn'),
                onPressed: onNewWeighIn,
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: Text(l10n.newWeighIn),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CompactMetricTile extends StatelessWidget {
  const _CompactMetricTile({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        color: isDark
            ? Colors.white.withValues(alpha: 0.06)
            : colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
          ),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    fontFeatures: const <FontFeature>[
                      FontFeature.tabularFigures(),
                    ],
                  ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusIndicatorsRow extends StatelessWidget {
  const _StatusIndicatorsRow({
    required this.reading,
    required this.sessionState,
  });

  final BleScaleReading? reading;
  final ScaleSessionState sessionState;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colorScheme = Theme.of(context).colorScheme;

    final isStabilized = reading?.isStabilized == true ||
        sessionState == ScaleSessionState.stabilized ||
        sessionState == ScaleSessionState.measuringImpedance ||
        sessionState == ScaleSessionState.completed;

    final isMeasuringImpedance =
        sessionState == ScaleSessionState.measuringImpedance;

    final successColor =
        AppTheme.colorForNormScheme(NormStatus.normal, colorScheme);
    final successBg =
        AppTheme.containerColorForNormScheme(NormStatus.normal, colorScheme);
    final successFg =
        AppTheme.onContainerColorForNormScheme(NormStatus.normal, colorScheme);
    final impedanceColor =
        AppTheme.colorForNormScheme(NormStatus.low, colorScheme);
    final impedanceBg =
        AppTheme.containerColorForNormScheme(NormStatus.low, colorScheme);
    final impedanceFg =
        AppTheme.onContainerColorForNormScheme(NormStatus.low, colorScheme);

    final impedanceOhm = reading?.impedanceOhm;
    final hasImpedance =
        reading?.isImpedanceCompleted == true || impedanceOhm != null;

    return Wrap(
      spacing: 10,
      runSpacing: 8,
      alignment: WrapAlignment.start,
      children: <Widget>[
        Chip(
          backgroundColor: isStabilized ? successBg : null,
          side: BorderSide(
            color: isStabilized
                ? successColor.withValues(alpha: 0.4)
                : colorScheme.outlineVariant,
          ),
          avatar: Icon(
            isStabilized ? Icons.check_circle_rounded : Icons.hourglass_bottom,
            size: 16,
            color: isStabilized ? successColor : colorScheme.onSurfaceVariant,
          ),
          label: Text(
            isStabilized ? l10n.stabilized : l10n.unstabilized,
            style: TextStyle(
              color: isStabilized ? successFg : colorScheme.onSurface,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        Chip(
          backgroundColor:
              hasImpedance || isMeasuringImpedance ? impedanceBg : null,
          side: BorderSide(
            color: hasImpedance || isMeasuringImpedance
                ? impedanceColor.withValues(alpha: 0.4)
                : colorScheme.outlineVariant,
          ),
          avatar: Icon(
            hasImpedance
                ? Icons.bolt_rounded
                : (isMeasuringImpedance
                    ? Icons.sensors_rounded
                    : Icons.sensors_off_rounded),
            size: 16,
            color: hasImpedance || isMeasuringImpedance
                ? impedanceColor
                : colorScheme.onSurfaceVariant,
          ),
          label: Text(
            hasImpedance
                ? 'Impedance: ${impedanceOhm ?? '--'} Ω'
                : (isMeasuringImpedance
                    ? (l10n.isRu
                        ? 'Измерение импеданса'
                        : 'Measuring Impedance')
                    : l10n.noImpedance),
            style: TextStyle(
              color: hasImpedance || isMeasuringImpedance
                  ? impedanceFg
                  : colorScheme.onSurface,
              fontWeight: FontWeight.w700,
              fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
            ),
          ),
        ),
      ],
    );
  }
}
