// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/domain/entities/enums.dart';
import '../../../../core/utils/date_locale_utils.dart';
import '../../../profile/presentation/providers/user_providers.dart';
import '../providers/export_providers.dart';

/// Screen 4: Date range selection, report preview, and CSV/PDF export & sharing.
class ExportScreen extends ConsumerWidget {
  const ExportScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final activeUser = ref.watch(activeUserProvider).asData?.value;
    final exportState = ref.watch(exportProvider);
    final previewAsync = ref.watch(exportPreviewProvider);
    final locale = Localizations.localeOf(context).toLanguageTag();

    ref.listen<ExportState>(exportProvider, (previous, next) {
      if (!context.mounted) return;
      if (next.errorMessage != null &&
          next.errorMessage != previous?.errorMessage) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(next.errorMessage!)),
        );
      } else if (next.statusMessage != null &&
          next.statusMessage != previous?.statusMessage) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(next.statusMessage!)),
        );
      }
    });

    final startText =
        DateLocaleUtils.formatDateForLocale(exportState.start, locale);
    final endText =
        DateLocaleUtils.formatDateForLocale(exportState.end, locale);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Export'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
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
                            'Report Period',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 12),
                          SegmentedButton<ReportPeriod>(
                            segments: const <ButtonSegment<ReportPeriod>>[
                              ButtonSegment<ReportPeriod>(
                                value: ReportPeriod.weekly,
                                label: Text('Weekly'),
                                icon: Icon(Icons.calendar_view_week),
                              ),
                              ButtonSegment<ReportPeriod>(
                                value: ReportPeriod.monthly,
                                label: Text('Monthly'),
                                icon: Icon(Icons.calendar_month),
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
                            'Report Preview (${activeUser.name})',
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
                                  label: 'Measurements',
                                  value: '${preview.measurementCount}',
                                ),
                                _PreviewMetric(
                                  label: 'Average Weight',
                                  value: preview.avgWeightKg == null
                                      ? '--'
                                      : '${preview.avgWeightKg!.toStringAsFixed(1)} kg',
                                ),
                                _PreviewMetric(
                                  label: 'Range',
                                  value: '$startText – $endText',
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (exportState.errorMessage != null) ...<Widget>[
                    Card(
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
                    const SizedBox(height: 12),
                  ],
                  if (exportState.statusMessage != null) ...<Widget>[
                    Card(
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
                    const SizedBox(height: 12),
                  ],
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
                        label: const Text('Export CSV'),
                      ),
                      FilledButton.tonalIcon(
                        key: const ValueKey<String>('export_pdf_btn'),
                        onPressed: exportState.isLoading
                            ? null
                            : () => ref
                                .read(exportProvider.notifier)
                                .exportPdf(userId: activeUser.id!),
                        icon: const Icon(Icons.picture_as_pdf_outlined),
                        label: const Text('Export PDF'),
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
                        label: const Text('Share'),
                      ),
                      OutlinedButton.icon(
                        key: const ValueKey<String>('export_save_btn'),
                        onPressed: exportState.isLoading
                            ? null
                            : () => ref
                                .read(exportProvider.notifier)
                                .saveToFiles(userId: activeUser.id!),
                        icon: const Icon(Icons.save_alt),
                        label: const Text('Save to Files'),
                      ),
                    ],
                  ),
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
