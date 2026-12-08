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
import '../../../../core/utils/date_locale_utils.dart';
import '../../../analytics/presentation/providers/analytics_providers.dart';
import '../../../dashboard/presentation/providers/dashboard_providers.dart';
import '../../../profile/presentation/providers/user_providers.dart';
import '../providers/export_providers.dart';

/// Screen 4: Date range selection, report preview, and CSV/PDF export & sharing.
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

    final startText =
        DateLocaleUtils.formatDateForLocale(exportState.start, locale);
    final endText =
        DateLocaleUtils.formatDateForLocale(exportState.end, locale);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.navExport),
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          16,
          16,
          16,
          MediaQuery.paddingOf(context).bottom + 24,
        ),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                if (activeUser == null)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 12,
                        runSpacing: 8,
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
                    ),
                  )
                else ...<Widget>[
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            l10n.reportPeriod,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 12),
                          SegmentedButton<ReportPeriod>(
                            segments: <ButtonSegment<ReportPeriod>>[
                              ButtonSegment<ReportPeriod>(
                                value: ReportPeriod.weekly,
                                label: Text(l10n.weekly),
                                icon: const Icon(Icons.calendar_view_week),
                              ),
                              ButtonSegment<ReportPeriod>(
                                value: ReportPeriod.monthly,
                                label: Text(l10n.monthly),
                                icon: const Icon(Icons.calendar_month),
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
                          const SizedBox(height: 12),
                          OutlinedButton.icon(
                            key: const ValueKey<String>('export_date_range_btn'),
                            onPressed: () => _pickDateRange(
                              context,
                              ref,
                              exportState.start,
                              exportState.end,
                            ),
                            icon: const Icon(Icons.date_range),
                            label: Text('$startText – $endText'),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            l10n.reportPreviewFor(activeUser.name),
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 12),
                          previewAsync.when(
                            loading: () => const Text('Loading preview...'),
                            error: (error, _) =>
                                Text('Preview unavailable: $error'),
                            data: (preview) => Wrap(
                              spacing: 24,
                              runSpacing: 12,
                              children: <Widget>[
                                _PreviewMetric(
                                  label: l10n.measurementsLabel,
                                  value: '${preview.measurementCount}',
                                ),
                                _PreviewMetric(
                                  label: l10n.averageWeight,
                                  value: preview.avgWeightKg == null
                                      ? '--'
                                      : settings.formatWeight(
                                          preview.avgWeightKg!,
                                        ),
                                ),
                                _PreviewMetric(
                                  label: l10n.rangeLabel,
                                  value: '$startText – $endText',
                                ),
                                if (preview.avgStepsPerDay != null)
                                  _PreviewMetric(
                                    label: l10n.avgStepsPerDay,
                                    value:
                                        '${preview.avgStepsPerDay!.round()}',
                                  ),
                                if (preview.avgSleepHours != null)
                                  _PreviewMetric(
                                    label: l10n.avgSleep,
                                    value:
                                        '${preview.avgSleepHours!.toStringAsFixed(1)} hrs',
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: <Widget>[
                      FilledButton.icon(
                        key: const ValueKey<String>('export_csv_btn'),
                        onPressed: exportState.isLoading
                            ? null
                            : () => ref.read(exportProvider.notifier).exportCsv(
                                  userId: activeUser.id!,
                                  locale: locale,
                                ),
                        icon: const Icon(Icons.table_chart_outlined),
                        label: Text(l10n.exportCsv),
                      ),
                      FilledButton.tonalIcon(
                        key: const ValueKey<String>('export_pdf_btn'),
                        onPressed: exportState.isLoading
                            ? null
                            : () => ref
                                .read(exportProvider.notifier)
                                .exportPdf(userId: activeUser.id!),
                        icon: const Icon(Icons.picture_as_pdf_outlined),
                        label: Text(l10n.exportPdf),
                      ),
                      OutlinedButton.icon(
                        key: const ValueKey<String>('export_share_btn'),
                        onPressed: exportState.isLoading
                            ? null
                            : () => ref.read(exportProvider.notifier).share(
                                  userId: activeUser.id!,
                                  subject:
                                      'Xiaomi Scale Report (${activeUser.name})',
                                ),
                        icon: const Icon(Icons.ios_share),
                        label: Text(l10n.share),
                      ),
                      OutlinedButton.icon(
                        key: const ValueKey<String>('export_save_btn'),
                        onPressed: exportState.isLoading
                            ? null
                            : () => ref
                                .read(exportProvider.notifier)
                                .saveToFiles(userId: activeUser.id!),
                        icon: const Icon(Icons.save_alt),
                        label: Text(l10n.saveToFiles),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  _HealthConnectCard(
                    userId: activeUser.id!,
                    isLoading: exportState.isLoading,
                  ),
                  const SizedBox(height: 16),
                  const _BackupRestoreCard(),
                  if (exportState.errorMessage != null) ...<Widget>[
                    const SizedBox(height: 16),
                    Card(
                      key: const ValueKey<String>('export_error_card'),
                      color: Theme.of(context).colorScheme.errorContainer,
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Text(
                          exportState.errorMessage!,
                          style: TextStyle(
                            color:
                                Theme.of(context).colorScheme.onErrorContainer,
                          ),
                        ),
                      ),
                    ),
                  ],
                  if (exportState.statusMessage != null) ...<Widget>[
                    const SizedBox(height: 16),
                    Card(
                      key: const ValueKey<String>('export_status_card'),
                      color: Theme.of(context).colorScheme.secondaryContainer,
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Text(
                          exportState.statusMessage!,
                          style: TextStyle(
                            color: Theme.of(context)
                                .colorScheme
                                .onSecondaryContainer,
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ],
            ),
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
    final IconData badgeIcon;
    final Color badgeColor;
    if (status == null) {
      subtitle = 'Checking Health Connect availability...';
      badgeIcon = Icons.sync;
      badgeColor = colorScheme.onSurfaceVariant;
    } else if (!status.available) {
      subtitle = 'Available on Android devices with Health Connect';
      badgeIcon = Icons.health_and_safety_outlined;
      badgeColor = colorScheme.onSurfaceVariant;
    } else if (status.hasAllPermissions) {
      subtitle =
          'Auto-sync on · Weight, BIA, Steps & Sleep included in CSV/PDF exports (${status.grantedCount}/${status.requiredCount})';
      badgeIcon = Icons.verified_outlined;
      badgeColor = colorScheme.primary;
    } else if (status.canSync) {
      subtitle =
          'Partially connected (${status.grantedCount}/${status.requiredCount}) — tap to grant Sleep & Steps for exports';
      badgeIcon = Icons.health_and_safety;
      badgeColor = colorScheme.tertiary;
    } else {
      subtitle =
          'Sync weight & BIA to Health Connect and include Sleep & Steps in exports';
      badgeIcon = Icons.health_and_safety_outlined;
      badgeColor = colorScheme.secondary;
    }

    return Card(
      key: const ValueKey<String>('health_connect_card'),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Icon(badgeIcon, color: badgeColor),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Health Connect',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              subtitle,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 12,
              runSpacing: 8,
              children: <Widget>[
                FilledButton.tonalIcon(
                  key: const ValueKey<String>('export_health_connect_sync_btn'),
                  onPressed: isLoading
                      ? null
                      : () => ref
                          .read(exportProvider.notifier)
                          .syncToHealthConnect(userId: userId),
                  icon: const Icon(Icons.cloud_upload_outlined),
                  label: Text(
                    status?.hasAllPermissions == true
                        ? l10n.syncHealthConnect
                        : (status?.canSync == true
                            ? l10n.grantSleepStepsSync
                            : l10n.connectAndSync),
                  ),
                ),
                if (status?.available == true)
                  OutlinedButton.icon(
                    key: const ValueKey<String>(
                      'export_health_connect_settings_btn',
                    ),
                    onPressed: isLoading
                        ? null
                        : () => ref
                            .read(exportProvider.notifier)
                            .openHealthConnectSettings(),
                    icon: const Icon(Icons.settings_outlined),
                    label: Text(l10n.hcSettings),
                  ),
              ],
            ),
          ],
        ),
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
        _message = 'Backup created: ${file.path.split(Platform.pathSeparator).last}';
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

    return Card(
      key: const ValueKey<String>('export_backup_restore_card'),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Icon(Icons.backup_outlined, color: colorScheme.primary),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    l10n.backupRestoreTitle,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              l10n.backupRestoreSubtitle,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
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
            const SizedBox(height: 6),
            Wrap(
              spacing: 12,
              runSpacing: 8,
              children: <Widget>[
                FilledButton.tonalIcon(
                  key: const ValueKey<String>('export_json_backup_btn'),
                  onPressed: _busy ? null : _exportBackup,
                  icon: const Icon(Icons.download_outlined),
                  label: Text(l10n.exportBackup),
                ),
                OutlinedButton.icon(
                  key: const ValueKey<String>('restore_json_backup_btn'),
                  onPressed: _busy ? null : _restoreBackup,
                  icon: const Icon(Icons.restore_outlined),
                  label: Text(l10n.restoreBackup),
                ),
              ],
            ),
            if (_message != null) ...<Widget>[
              const SizedBox(height: 10),
              Text(
                _message!,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: colorScheme.primary,
                      fontWeight: FontWeight.w600,
                    ),
              ),
            ],
          ],
        ),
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Text(
          label,
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
        ),
      ],
    );
  }
}
