import 'dart:io';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/domain/entities/app_settings.dart';
import '../../../../core/domain/entities/enums.dart';
import '../../../../core/domain/providers/core_providers.dart';
import '../../../../core/l10n/app_localizations.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/horizon_widgets.dart';
import '../../../../core/utils/date_locale_utils.dart';
import '../../../analytics/presentation/providers/analytics_providers.dart';
import '../../../dashboard/presentation/providers/dashboard_providers.dart';
import '../../../profile/presentation/providers/user_providers.dart';
import '../providers/export_providers.dart';

/// Screen 4: Export, Health Connect sync, and JSON Backup reimagined with a
/// full-bleed Midnight Violet atmospheric horizon header and sleek dark/gallery
/// action panels.
class ExportScreen extends ConsumerWidget {
  const ExportScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final settings =
        ref.watch(appSettingsProvider).asData?.value ?? AppSettingsData.defaults;
    final activeUser = ref.watch(activeUserProvider).asData?.value;
    final exportState = ref.watch(exportProvider);
    final previewAsync = ref.watch(exportPreviewProvider);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final colorScheme = Theme.of(context).colorScheme;
    final reducedMotion = MediaQuery.disableAnimationsOf(context);

    final startText =
        DateLocaleUtils.formatDateForLocale(exportState.start, locale);
    final endText =
        DateLocaleUtils.formatDateForLocale(exportState.end, locale);

    return Scaffold(
      body: HorizonBackdrop(
        accentColor: colorScheme.primary,
        secondaryAccentColor: colorScheme.tertiary,
        glowAlignment: const Alignment(0.8, -0.58),
        reducedMotion: reducedMotion,
        child: SingleChildScrollView(
          padding: EdgeInsets.only(
            bottom: MediaQuery.paddingOf(context).bottom + 108,
          ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            // FULL-BLEED M3 EXPRESSIVE HORIZON HEADER
            HorizonStageHeader(
              accentColor: colorScheme.primary,
              secondaryAccentColor: colorScheme.tertiary,
              glowAlignment: const Alignment(0.8, 0.2),
              reducedMotion: reducedMotion,
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 20),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 640),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: Text(
                          l10n.navExport,
                          style: Theme.of(context)
                              .textTheme
                              .headlineMedium
                              ?.copyWith(
                                fontSize: 28,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.7,
                              ),
                        ),
                      ),
                      if (activeUser != null) ...<Widget>[
                        const SizedBox(height: 14),
                        SegmentedButton<ReportPeriod>(
                          expandedInsets: EdgeInsets.zero,
                          segments: <ButtonSegment<ReportPeriod>>[
                            ButtonSegment<ReportPeriod>(
                              value: ReportPeriod.weekly,
                              label: Text(
                                l10n.weekly,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              icon:
                                  const Icon(Icons.calendar_view_week_rounded),
                            ),
                            ButtonSegment<ReportPeriod>(
                              value: ReportPeriod.monthly,
                              label: Text(
                                l10n.monthly,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              icon: const Icon(Icons.calendar_month_rounded),
                            ),
                          ],
                          selected: <ReportPeriod>{exportState.period},
                          onSelectionChanged: (selection) {
                            if (selection.isNotEmpty) {
                              ref
                                  .read(exportProvider.notifier)
                                  .applyPreset(selection.first);
                            }
                          },
                        ),
                        const SizedBox(height: 10),
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            key: const ValueKey<String>(
                              'export_date_range_btn',
                            ),
                            onPressed: () => _pickDateRange(
                              context,
                              ref,
                              exportState.start,
                              exportState.end,
                            ),
                            icon: const Icon(
                              Icons.date_range_rounded,
                              size: 18,
                            ),
                            label: Text(
                              '$startText – $endText',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: Text(
                            l10n.reportPreviewFor(activeUser.name),
                            style: Theme.of(context)
                                .textTheme
                                .titleSmall
                                ?.copyWith(
                                  color: colorScheme.onSurface
                                      .withValues(alpha: 0.85),
                                  fontWeight: FontWeight.w700,
                                ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        previewAsync.when(
                          loading: () => const Text('Loading preview...'),
                          error: (error, _) =>
                              Text('Preview unavailable: $error'),
                          data: (preview) {
                            final hasSteps = preview.avgStepsPerDay != null;
                            final hasSleep = preview.avgSleepHours != null;
                            return Column(
                              children: <Widget>[
                                Row(
                                  children: <Widget>[
                                    Expanded(
                                      child: _PreviewMetric(
                                        label: l10n.measurementsLabel,
                                        value: '${preview.measurementCount}',
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: _PreviewMetric(
                                        label: l10n.averageWeight,
                                        value: preview.avgWeightKg == null
                                            ? '--'
                                            : settings.formatWeight(
                                                preview.avgWeightKg!,
                                              ),
                                      ),
                                    ),
                                  ],
                                ),
                                if (hasSteps || hasSleep) ...<Widget>[
                                  const SizedBox(height: 10),
                                  Row(
                                    children: <Widget>[
                                      if (hasSteps)
                                        Expanded(
                                          child: _PreviewMetric(
                                            label: l10n.avgStepsPerDay,
                                            value:
                                                '${preview.avgStepsPerDay!.round()}',
                                          ),
                                        ),
                                      if (hasSteps && hasSleep)
                                        const SizedBox(width: 10),
                                      if (hasSleep)
                                        Expanded(
                                          child: _PreviewMetric(
                                            label: l10n.avgSleep,
                                            value:
                                                '${preview.avgSleepHours!.toStringAsFixed(1)} hrs',
                                          ),
                                        ),
                                    ],
                                  ),
                                ],
                              ],
                            );
                          },
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),

            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 640),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      if (activeUser == null)
                        HorizonPanel(
                          borderRadius: 24,
                          padding: const EdgeInsets.all(20),
                          child: Wrap(
                            alignment: WrapAlignment.spaceBetween,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            spacing: 12,
                            runSpacing: 10,
                            children: <Widget>[
                              const Text(
                                'Create a profile before exporting reports.',
                              ),
                              FilledButton(
                                onPressed: () => context.go('/profile'),
                                child: const Text('Go to Profile'),
                              ),
                            ],
                          ),
                        )
                      else ...<Widget>[
                        HorizonPanel(
                          borderRadius: 28,
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            children: <Widget>[
                              Row(
                                children: <Widget>[
                                  Expanded(
                                    child: FilledButton.icon(
                                      key: const ValueKey<String>(
                                        'export_csv_btn',
                                      ),
                                      onPressed: exportState.isLoading
                                          ? null
                                          : () => ref
                                              .read(exportProvider.notifier)
                                              .exportCsv(
                                                userId: activeUser.id!,
                                                locale: locale,
                                              ),
                                      icon: const Icon(
                                        Icons.table_chart_outlined,
                                        size: 18,
                                      ),
                                      label: Text(
                                        l10n.exportCsv,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: FilledButton.tonalIcon(
                                      key: const ValueKey<String>(
                                        'export_pdf_btn',
                                      ),
                                      onPressed: exportState.isLoading
                                          ? null
                                          : () => ref
                                              .read(exportProvider.notifier)
                                              .exportPdf(
                                                userId: activeUser.id!,
                                              ),
                                      icon: const Icon(
                                        Icons.picture_as_pdf_outlined,
                                        size: 18,
                                      ),
                                      label: Text(
                                        l10n.exportPdf,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Row(
                                children: <Widget>[
                                  Expanded(
                                    child: OutlinedButton.icon(
                                      key: const ValueKey<String>(
                                        'export_share_btn',
                                      ),
                                      onPressed: exportState.isLoading
                                          ? null
                                          : () => ref
                                              .read(exportProvider.notifier)
                                              .share(
                                                userId: activeUser.id!,
                                                subject:
                                                    'Xiaomi Scale Report (${activeUser.name})',
                                              ),
                                      icon: const Icon(
                                        Icons.ios_share_rounded,
                                        size: 18,
                                      ),
                                      label: Text(
                                        l10n.share,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: OutlinedButton.icon(
                                      key: const ValueKey<String>(
                                        'export_save_btn',
                                      ),
                                      onPressed: exportState.isLoading
                                          ? null
                                          : () => ref
                                              .read(exportProvider.notifier)
                                              .saveToFiles(
                                                userId: activeUser.id!,
                                              ),
                                      icon: const Icon(
                                        Icons.save_alt_rounded,
                                        size: 18,
                                      ),
                                      label: Text(
                                        l10n.saveToFiles,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),
                        _HealthConnectCard(
                          userId: activeUser.id!,
                          isLoading: exportState.isLoading,
                        ),
                        const SizedBox(height: 14),
                        const _BackupRestoreCard(),
                        if (exportState.errorMessage != null) ...<Widget>[
                          const SizedBox(height: 14),
                          HorizonPanel(
                            key: const ValueKey<String>('export_error_card'),
                            borderRadius: 18,
                            padding: const EdgeInsets.all(14),
                            accentColor: colorScheme.error,
                            child: Row(
                              children: <Widget>[
                                Icon(
                                  Icons.error_outline_rounded,
                                  size: 18,
                                  color: colorScheme.error,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    exportState.errorMessage!,
                                    style: TextStyle(
                                      color: colorScheme.onSurface,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                        if (exportState.statusMessage != null) ...<Widget>[
                          const SizedBox(height: 14),
                          HorizonPanel(
                            key: const ValueKey<String>('export_status_card'),
                            borderRadius: 18,
                            padding: const EdgeInsets.all(14),
                            accentColor: AppTheme.colorForNormScheme(
                              NormStatus.normal,
                              colorScheme,
                            ),
                            child: Row(
                              children: <Widget>[
                                Icon(
                                  Icons.check_circle_rounded,
                                  size: 18,
                                  color: AppTheme.colorForNormScheme(
                                    NormStatus.normal,
                                    colorScheme,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    exportState.statusMessage!,
                                    style: TextStyle(
                                      color: colorScheme.onSurface,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
        ),
      ),
    );
  }

  Future<void> _pickDateRange(
    BuildContext context,
    WidgetRef ref,
    DateTime currentStart,
    DateTime currentEnd,
  ) async {
    final now = DateTime.now();
    final safeEnd = currentEnd.isAfter(now) ? now : currentEnd;
    final safeStart =
        currentStart.isAfter(safeEnd) ? safeEnd : currentStart;

    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2000, 1, 1),
      lastDate: now.add(const Duration(days: 365)),
      initialDateRange: DateTimeRange(start: safeStart, end: safeEnd),
    );

    if (!context.mounted) return;
    if (picked != null) {
      ref.read(exportProvider.notifier).setDateRange(picked.start, picked.end);
    }
  }
}

class _HealthConnectCard extends ConsumerWidget {
  const _HealthConnectCard({
    required this.userId,
    required this.isLoading,
  });

  final int userId;
  final bool isLoading;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final statusAsync = ref.watch(healthConnectStatusProvider);
    final colorScheme = Theme.of(context).colorScheme;
    final status = statusAsync.asData?.value;

    final String subtitle;
    final Color badgeColor;
    final Color badgeBg;
    if (status == null) {
      subtitle = 'Checking Health Connect availability...';
      badgeColor = colorScheme.onSurfaceVariant;
      badgeBg = colorScheme.surfaceContainerLow;
    } else if (!status.available) {
      subtitle = 'Available on Android devices with Health Connect';
      badgeColor = colorScheme.onSurfaceVariant;
      badgeBg = colorScheme.surfaceContainerLow;
    } else if (status.hasAllPermissions) {
      subtitle =
          'Auto-sync on · Weight, BIA, Steps & Sleep included in CSV/PDF exports (${status.grantedCount}/${status.requiredCount})';
      badgeColor = AppTheme.colorForNormScheme(NormStatus.normal, colorScheme);
      badgeBg =
          AppTheme.containerColorForNormScheme(NormStatus.normal, colorScheme);
    } else if (status.canSync) {
      subtitle =
          'Partially connected (${status.grantedCount}/${status.requiredCount}) — tap to grant Sleep & Steps for exports';
      badgeColor = AppTheme.colorForNormScheme(NormStatus.high, colorScheme);
      badgeBg =
          AppTheme.containerColorForNormScheme(NormStatus.high, colorScheme);
    } else {
      subtitle =
          'Sync weight & BIA to Health Connect and include Sleep & Steps in exports';
      badgeColor = AppTheme.colorForNormScheme(NormStatus.low, colorScheme);
      badgeBg =
          AppTheme.containerColorForNormScheme(NormStatus.low, colorScheme);
    }

    return HorizonPanel(
      key: const ValueKey<String>('health_connect_card'),
      borderRadius: 24,
      padding: const EdgeInsets.all(18),
      accentColor: status?.hasAllPermissions == true ? badgeColor : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: badgeBg,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Center(
                  child: AppIcon(
                    AppIconGlyph.healthConnect,
                    size: 20,
                    color: badgeColor,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Health Connect',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 14),
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              FilledButton.tonalIcon(
                key: const ValueKey<String>('export_health_connect_sync_btn'),
                onPressed: isLoading
                    ? null
                    : () => ref
                        .read(exportProvider.notifier)
                        .syncToHealthConnect(userId: userId),
                icon: const Icon(Icons.cloud_upload_outlined, size: 18),
                label: Text(
                  status?.hasAllPermissions == true
                      ? l10n.syncHealthConnect
                      : (status?.canSync == true
                          ? l10n.grantSleepStepsSync
                          : l10n.connectAndSync),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (status?.available == true) ...<Widget>[
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  key: const ValueKey<String>(
                    'export_health_connect_settings_btn',
                  ),
                  onPressed: isLoading
                      ? null
                      : () => ref
                          .read(exportProvider.notifier)
                          .openHealthConnectSettings(),
                  icon: const Icon(Icons.settings_outlined, size: 18),
                  label: Text(
                    l10n.hcSettings,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _BackupRestoreCard extends ConsumerStatefulWidget {
  const _BackupRestoreCard();

  @override
  ConsumerState<_BackupRestoreCard> createState() => _BackupRestoreCardState();
}

class _BackupRestoreCardState extends ConsumerState<_BackupRestoreCard> {
  static const MethodChannel _pickerChannel = MethodChannel(
    'com.example.xiaomi_scale_analytics/backup_picker',
  );

  bool _busy = false;
  bool _includeScaleKeys = false;
  String? _message;

  Future<void> _exportBackup() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      final file = await ref.read(backupServiceProvider).exportJsonBackup(
        includeScaleConfigs: _includeScaleKeys,
      );
      await ref
          .read(reportExportServiceProvider)
          .shareFile(file, subject: 'Xiaomi Scale Analytics Backup (JSON)');
      if (!mounted) return;
      setState(() {
        _busy = false;
        _message =
            'Backup created: ${file.path.split(Platform.pathSeparator).last}';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _message = 'Backup failed: $e';
      });
    }
  }

  Future<void> _restoreBackup() async {
    if (_busy) return;
    final l10n = AppLocalizations.of(context);
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      final path = await _pickerChannel.invokeMethod<String>(
        'pickJsonBackupFile',
      );
      if (path == null || !mounted) {
        if (mounted) setState(() => _busy = false);
        return;
      }

      final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(l10n.restoreConfirmTitle),
          content: Text(l10n.restoreConfirmBody),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: Text(l10n.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: Text(l10n.restoreAction),
            ),
          ],
        ),
      );
      if (confirmed != true || !mounted) {
        if (mounted) setState(() => _busy = false);
        return;
      }

      await ref.read(backupServiceProvider).restoreFromJsonBackup(File(path));
      ref.invalidate(usersStreamProvider);
      ref.invalidate(latestMeasurementProvider);
      ref.invalidate(sevenDayDeltaProvider);
      ref.invalidate(analyticsDataProvider);
      ref.invalidate(exportPreviewProvider);
      if (!mounted) return;
      setState(() {
        _busy = false;
        _message = 'Backup restored successfully.';
      });
    } on MissingPluginException {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _message = 'File picker is only available on Android devices.';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _message = 'Restore failed: $e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colorScheme = Theme.of(context).colorScheme;

    return HorizonPanel(
      key: const ValueKey<String>('export_backup_restore_card'),
      borderRadius: 24,
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Center(
                  child: AppIcon(
                    AppIconGlyph.backup,
                    size: 20,
                    color: colorScheme.onPrimaryContainer,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  l10n.backupRestoreTitle,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            l10n.backupRestoreSubtitle,
            style: Theme.of(context).textTheme.bodySmall,
          ),
          CheckboxListTile(
            key: const ValueKey<String>('backup_include_keys_checkbox'),
            contentPadding: EdgeInsets.zero,
            dense: true,
            controlAffinity: ListTileControlAffinity.leading,
            title: Text(
              l10n.includeScaleKeys,
              style: Theme.of(context).textTheme.bodySmall,
            ),
            value: _includeScaleKeys,
            onChanged: _busy
                ? null
                : (v) => setState(() => _includeScaleKeys = v ?? false),
          ),
          const SizedBox(height: 8),
          Row(
            children: <Widget>[
              Expanded(
                child: FilledButton.tonalIcon(
                  key: const ValueKey<String>('export_json_backup_btn'),
                  onPressed: _busy ? null : _exportBackup,
                  icon: const Icon(Icons.download_outlined, size: 18),
                  label: Text(
                    l10n.exportBackup,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  key: const ValueKey<String>('restore_json_backup_btn'),
                  onPressed: _busy ? null : _restoreBackup,
                  icon: const Icon(Icons.restore_outlined, size: 18),
                  label: Text(
                    l10n.restoreBackup,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
            ],
          ),
          if (_message != null) ...<Widget>[
            const SizedBox(height: 10),
            Text(
              _message!,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: colorScheme.primary,
                    fontWeight: FontWeight.w700,
                  ),
            ),
          ],
        ],
      ),
    );
  }
}

class _PreviewMetric extends StatelessWidget {
  const _PreviewMetric({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Material(
      color: colorScheme.surfaceContainerHigh,
      borderRadius: BorderRadius.circular(20),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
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
                    fontWeight: FontWeight.w600,
                  ),
            ),
            const SizedBox(height: 3),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                value,
                maxLines: 1,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: colorScheme.onSurface,
                      fontFeatures: const <FontFeature>[
                        FontFeature.tabularFigures(),
                      ],
                    ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
