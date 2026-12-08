import 'dart:async';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/domain/entities/app_settings.dart';
import '../../../../core/domain/entities/ble_scale_reading.dart';
import '../../../../core/domain/entities/enums.dart';
import '../../../../core/domain/entities/scale_config.dart';
import '../../../../core/domain/entities/user_profile.dart';
import '../../../../core/domain/providers/core_providers.dart';
import '../../../../core/l10n/app_localizations.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../profile/presentation/providers/user_providers.dart';
import '../../domain/scale_session_manager.dart';
import '../providers/live_capture_controller.dart';
import '../widgets/scale_config_dialog.dart';

/// Screen 1: Real-time BLE Xiaomi scale capture, stabilization, and auto-save UI.
/// All BLE session lifecycle, persistence queuing, and multi-user matching live
/// in [liveCaptureControllerProvider].
class LiveCaptureScreen extends ConsumerWidget {
  const LiveCaptureScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final state = ref.watch(liveCaptureControllerProvider);
    final controller = ref.read(liveCaptureControllerProvider.notifier);
    final settings =
        ref.watch(appSettingsProvider).asData?.value ?? AppSettingsData.defaults;
    final activeUser = ref.watch(activeUserProvider).asData?.value;
    final scaleConfigs =
        ref.watch(scaleConfigsProvider).asData?.value ?? const <ScaleConfig>[];
    final unconfiguredMac = ref.watch(unconfiguredScaleMacProvider).asData?.value;
    final colorScheme = Theme.of(context).colorScheme;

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

    final isScanning = state.isScanning;
    final primaryScale = scaleConfigs.isNotEmpty ? scaleConfigs.first : null;
    final showInlineBindkeyButton =
        primaryScale == null || unconfiguredMac != null;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.navLiveCapture),
        actions: <Widget>[
          IconButton(
            key: const ValueKey<String>('live_sound_toggle_btn'),
            tooltip: settings.soundEnabled
                ? 'Mute completion sound'
                : 'Unmute completion sound',
            icon: Icon(
              settings.soundEnabled
                  ? Icons.volume_up_outlined
                  : Icons.volume_off_outlined,
            ),
            onPressed: () => unawaited(controller.toggleSound()),
          ),
          IconButton(
            key: const ValueKey<String>('live_scale_setup_btn'),
            tooltip: 'Scale Setup / Bindkey',
            icon: const Icon(Icons.vpn_key_outlined),
            onPressed: () => _openScaleConfigDialog(
              context,
              ref,
              prefillMac: unconfiguredMac,
            ),
          ),
          if (activeUser != null)
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: ActionChip(
                avatar: const Icon(Icons.person, size: 16),
                label: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 100),
                  child: Text(
                    activeUser.name,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                onPressed: () => context.go('/profile'),
              ),
            ),
        ],
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          16,
          16,
          16,
          MediaQuery.paddingOf(context).bottom + 28,
        ),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                if (activeUser == null)
                  Card(
                    color: colorScheme.errorContainer,
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 12,
                        runSpacing: 8,
                        children: <Widget>[
                          Text(
                            l10n.noProfileWarning,
                            style: TextStyle(
                              color: colorScheme.onErrorContainer,
                            ),
                          ),
                          TextButton(
                            onPressed: () => context.go('/profile'),
                            child: Text(l10n.createProfile),
                          ),
                        ],
                      ),
                    ),
                  ),
                if (unconfiguredMac != null) ...<Widget>[
                  const SizedBox(height: 12),
                  Card(
                    key: const ValueKey<String>('live_unconfigured_s400_card'),
                    color: colorScheme.tertiaryContainer,
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Row(
                            children: <Widget>[
                              Icon(
                                Icons.lock_outline,
                                color: colorScheme.onTertiaryContainer,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  'Encrypted Xiaomi S400 detected ($unconfiguredMac). Add your 32-hex BLE bindkey to read weight & impedance.',
                                  style: TextStyle(
                                    color: colorScheme.onTertiaryContainer,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          FilledButton.tonalIcon(
                            key: const ValueKey<String>(
                              'live_enter_bindkey_btn',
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
                      ),
                    ),
                  ),
                ],
                if (state.bleError != null) ...<Widget>[
                  const SizedBox(height: 12),
                  Card(
                    key: const ValueKey<String>('live_ble_error_card'),
                    color: colorScheme.errorContainer,
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        children: <Widget>[
                          Icon(
                            Icons.bluetooth_disabled,
                            color: colorScheme.onErrorContainer,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'BLE Error: ${state.bleError}',
                              style: TextStyle(
                                color: colorScheme.onErrorContainer,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                _LiveWeightRingCard(
                  reading: state.latestReading,
                  sessionState: state.sessionState,
                  connectionState: state.connectionState,
                  isScanRequested: state.isScanRequested,
                  settings: settings,
                  configuredScale: primaryScale,
                ),
                const SizedBox(height: 16),
                _StatusIndicatorsRow(
                  reading: state.latestReading,
                  sessionState: state.sessionState,
                ),
                const SizedBox(height: 16),
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 12,
                  runSpacing: 12,
                  children: <Widget>[
                    FilledButton.icon(
                      key: const ValueKey<String>('live_start_scan_btn'),
                      onPressed: isScanning
                          ? null
                          : () => unawaited(controller.startScan()),
                      icon: const Icon(Icons.bluetooth_searching),
                      label: Text(l10n.startScan),
                    ),
                    OutlinedButton.icon(
                      key: const ValueKey<String>('live_stop_scan_btn'),
                      onPressed: isScanning
                          ? () => unawaited(controller.stopScan())
                          : null,
                      icon: const Icon(Icons.stop_circle_outlined),
                      label: Text(l10n.stopScan),
                    ),
                    if (showInlineBindkeyButton)
                      OutlinedButton.icon(
                        key: const ValueKey<String>('live_bindkey_status_btn'),
                        onPressed: () => _openScaleConfigDialog(
                          context,
                          ref,
                          prefillMac: unconfiguredMac,
                        ),
                        icon: const Icon(Icons.vpn_key_outlined),
                        label: Text(l10n.scaleBindkey),
                      ),
                  ],
                ),
                if (state.isSaving) ...<Widget>[
                  const SizedBox(height: 16),
                  const Center(child: CircularProgressIndicator()),
                ],
                if (state.saveNotice != null) ...<Widget>[
                  const SizedBox(height: 16),
                  Card(
                    key: const ValueKey<String>('live_save_notice_card'),
                    color: colorScheme.secondaryContainer,
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        children: <Widget>[
                          Icon(
                            state.savedMeasurement != null
                                ? Icons.check_circle_outline
                                : Icons.info_outline,
                            color: colorScheme.onSecondaryContainer,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              state.saveNotice!,
                              style: TextStyle(
                                color: colorScheme.onSecondaryContainer,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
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

class _LiveWeightRingCard extends StatelessWidget {
  const _LiveWeightRingCard({
    required this.reading,
    required this.sessionState,
    required this.connectionState,
    required this.isScanRequested,
    required this.settings,
    required this.configuredScale,
  });

  final BleScaleReading? reading;
  final ScaleSessionState sessionState;
  final BleConnectionState connectionState;
  final bool isScanRequested;
  final AppSettingsData settings;
  final ScaleConfig? configuredScale;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colorScheme = Theme.of(context).colorScheme;
    final weightText = reading != null
        ? settings.displayWeight(reading!.weightKg).toStringAsFixed(1)
        : '--.-';

    final isStabilized = reading?.isStabilized == true ||
        sessionState == ScaleSessionState.stabilized ||
        sessionState == ScaleSessionState.measuringImpedance ||
        sessionState == ScaleSessionState.completed;

    final successColor = AppTheme.colorForNorm(
      NormStatus.normal,
      Theme.of(context).brightness,
    );
    final ringColor = switch (sessionState) {
      ScaleSessionState.completed => successColor,
      ScaleSessionState.measuringImpedance => colorScheme.tertiary,
      ScaleSessionState.stabilized => colorScheme.primary,
      ScaleSessionState.weighing => colorScheme.primary.withValues(alpha: 0.7),
      ScaleSessionState.weightRemoved => colorScheme.outline,
      ScaleSessionState.scanning => colorScheme.outlineVariant,
    };

    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 16),
        child: Column(
          children: <Widget>[
            Text(
              _statusLabel(l10n),
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
            ),
            const SizedBox(height: 20),
            AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              width: 210,
              height: 210,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: ringColor,
                  width: isStabilized ? 8 : 5,
                ),
                color: colorScheme.surfaceContainerLowest,
              ),
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text(
                      weightText,
                      key: const ValueKey<String>('live_weight_value'),
                      style: Theme.of(context).textTheme.displayMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                    ),
                    Text(
                      settings.weightUnitLabel,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                    ),
                  ],
                ),
              ),
            ),
            if (configuredScale != null) ...<Widget>[
              const SizedBox(height: 14),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Icon(
                    Icons.verified_user_outlined,
                    size: 15,
                    color: colorScheme.primary,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    configuredScale!.macAddress != null
                        ? '${configuredScale!.label} · ${configuredScale!.macAddress}'
                        : configuredScale!.label,
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  String _statusLabel(AppLocalizations l10n) {
    if (connectionState == BleConnectionState.disconnected &&
        !isScanRequested &&
        reading == null) {
      return l10n.readyToScan;
    }
    return switch (sessionState) {
      ScaleSessionState.scanning => l10n.scanningForScale,
      ScaleSessionState.weighing => l10n.weighingInProgress,
      ScaleSessionState.stabilized => l10n.weightStabilized,
      ScaleSessionState.measuringImpedance => l10n.measuringImpedance,
      ScaleSessionState.completed => l10n.measurementComplete,
      ScaleSessionState.weightRemoved => l10n.steppedOffScale,
    };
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
    final isStabilized = reading?.isStabilized == true ||
        sessionState == ScaleSessionState.stabilized ||
        sessionState == ScaleSessionState.measuringImpedance ||
        sessionState == ScaleSessionState.completed;

    final isMeasuringImpedance =
        sessionState == ScaleSessionState.measuringImpedance;

    final colorScheme = Theme.of(context).colorScheme;
    final successColor = AppTheme.colorForNorm(
      NormStatus.normal,
      Theme.of(context).brightness,
    );
    final impedanceOhm = reading?.impedanceOhm;
    final hasImpedance =
        reading?.isImpedanceCompleted == true || impedanceOhm != null;

    return Wrap(
      spacing: 12,
      runSpacing: 8,
      alignment: WrapAlignment.center,
      children: <Widget>[
        Chip(
          avatar: Icon(
            isStabilized ? Icons.check_circle : Icons.hourglass_bottom,
            size: 18,
            color: isStabilized ? successColor : null,
          ),
          label: Text(isStabilized ? l10n.stabilized : l10n.unstabilized),
        ),
        Chip(
          avatar: Icon(
            hasImpedance
                ? Icons.bolt
                : (isMeasuringImpedance ? Icons.sensors : Icons.sensors_off),
            size: 18,
            color: hasImpedance ? colorScheme.tertiary : null,
          ),
          label: Text(
            hasImpedance
                ? 'Impedance: ${impedanceOhm ?? '--'} Ω'
                : (isMeasuringImpedance
                    ? (l10n.isRu ? 'Измерение импеданса' : 'Measuring Impedance')
                    : l10n.noImpedance),
          ),
        ),
      ],
    );
  }
}
