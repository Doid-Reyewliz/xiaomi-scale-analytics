import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/domain/entities/app_settings.dart';
import '../../../../core/domain/entities/enums.dart';
import '../../../../core/domain/entities/measurement.dart';
import '../../../../core/domain/entities/stats.dart';
import '../../../../core/domain/providers/core_providers.dart';
import '../../../../core/l10n/app_localizations.dart';
import '../providers/analytics_providers.dart';

/// Screen 3: Weekly & Monthly analytics with fl_chart trends and summaries.
class AnalyticsScreen extends ConsumerWidget {
  const AnalyticsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final settings =
        ref.watch(appSettingsProvider).asData?.value ?? AppSettingsData.defaults;
    final period = ref.watch(analyticsPeriodProvider);
    final analyticsAsync = ref.watch(analyticsDataProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.navAnalytics),
      ),
      body: analyticsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text('Error loading analytics: $error'),
          ),
        ),
        data: (data) {
          if (data == null) {
            return _EmptyAnalyticsView(
              title: l10n.noActiveProfile,
              message: 'Create a profile to view weekly and monthly analytics.',
              actionLabel: l10n.goToProfile,
              onAction: () => context.go('/profile'),
            );
          }

          if (data.items.isEmpty) {
            return _EmptyAnalyticsView(
              title: l10n.noMeasurementsYet,
              message:
                  'Record at least one weigh-in to unlock weight trends and body composition charts.',
              actionLabel: l10n.startLiveCapture,
              onAction: () => context.go('/live-capture'),
            );
          }

          return SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
              16,
              16,
              16,
              MediaQuery.paddingOf(context).bottom + 28,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Center(
                  child: SegmentedButton<ReportPeriod>(
                    key: const ValueKey<String>('analytics_period_toggle'),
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
                    selected: <ReportPeriod>{period},
                    onSelectionChanged: (selection) {
                      if (selection.isNotEmpty) {
                        ref
                            .read(analyticsPeriodProvider.notifier)
                            .setPeriod(selection.first);
                      }
                    },
                  ),
                ),
                const SizedBox(height: 16),
                _WeightTrendChartCard(
                  movingAverage: data.movingAverage,
                  period: period,
                  settings: settings,
                ),
                const SizedBox(height: 16),
                _CompositionChartCard(items: data.items, settings: settings),
                const SizedBox(height: 16),
                if (period == ReportPeriod.weekly && data.weeklyStat != null)
                  _WeeklySummaryCard(stat: data.weeklyStat!, settings: settings)
                else if (period == ReportPeriod.monthly &&
                    data.monthlyStat != null)
                  _MonthlySummaryCard(
                    stat: data.monthlyStat!,
                    settings: settings,
                  ),
                if (data.insights.isNotEmpty) ...<Widget>[
                  const SizedBox(height: 16),
                  _InsightsCard(insights: data.insights),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}

class _EmptyAnalyticsView extends StatelessWidget {
  const _EmptyAnalyticsView({
    required this.title,
    required this.message,
    required this.actionLabel,
    required this.onAction,
  });

  final String title;
  final String message;
  final String actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(
              Icons.show_chart,
              size: 64,
              color: Theme.of(context).colorScheme.primary,
            ),
            const SizedBox(height: 16),
            Text(
              title,
              style: Theme.of(context).textTheme.headlineSmall,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: onAction,
              child: Text(actionLabel),
            ),
          ],
        ),
      ),
    );
  }
}

class _WeightTrendChartCard extends StatelessWidget {
  const _WeightTrendChartCard({
    required this.movingAverage,
    required this.period,
    required this.settings,
  });

  final List<MovingAveragePoint> movingAverage;
  final ReportPeriod period;
  final AppSettingsData settings;

  @override
  Widget build(BuildContext context) {
    if (movingAverage.isEmpty) {
      return const SizedBox.shrink();
    }

    final l10n = AppLocalizations.of(context);
    final unit = settings.weightUnitLabel;
    final colorScheme = Theme.of(context).colorScheme;
    final rawSpots = <FlSpot>[];
    final avgSpots = <FlSpot>[];
    var minY = double.infinity;
    var maxY = double.negativeInfinity;

    for (var i = 0; i < movingAverage.length; i++) {
      final pt = movingAverage[i];
      final rawW = settings.displayWeight(pt.rawWeightKg);
      final avgW = settings.displayWeight(pt.movingAvgKg);
      rawSpots.add(FlSpot(i.toDouble(), rawW));
      avgSpots.add(FlSpot(i.toDouble(), avgW));
      minY = math.min(minY, math.min(rawW, avgW));
      maxY = math.max(maxY, math.max(rawW, avgW));
    }

    final bounds = _safeYBounds(minY, maxY);
    final maxX = movingAverage.length <= 1
        ? 1.0
        : (movingAverage.length - 1).toDouble();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              period == ReportPeriod.weekly
                  ? l10n.weightChartWeekly
                  : l10n.weightChartMonthly,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 16,
              children: <Widget>[
                _LegendDot(
                  color: colorScheme.primary,
                  label: '${l10n.legendWeight} ($unit)',
                ),
                _LegendDot(
                  color: colorScheme.tertiary,
                  label: '${l10n.legendMovingAvg} ($unit)',
                ),
              ],
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 200,
              child: LineChart(
                LineChartData(
                  minX: 0,
                  maxX: maxX,
                  minY: bounds.$1,
                  maxY: bounds.$2,
                  gridData: FlGridData(
                    show: true,
                    getDrawingHorizontalLine: (_) => FlLine(
                      color: colorScheme.outlineVariant.withValues(alpha: 0.45),
                      strokeWidth: 1,
                      dashArray: const <int>[4, 4],
                    ),
                    getDrawingVerticalLine: (_) => FlLine(
                      color: colorScheme.outlineVariant.withValues(alpha: 0.3),
                      strokeWidth: 1,
                      dashArray: const <int>[4, 4],
                    ),
                  ),
                  borderData: FlBorderData(show: false),
                  lineTouchData: _buildChartTouchData(
                    context: context,
                    seriesLabels: <({String label, String unit})>[
                      (label: l10n.legendWeight, unit: ' $unit'),
                      (label: l10n.legendMovingAvg, unit: ' $unit'),
                    ],
                  ),
                  titlesData: FlTitlesData(
                    topTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    rightTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    bottomTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 52,
                        minIncluded: false,
                        maxIncluded: false,
                        getTitlesWidget: (value, meta) =>
                            _buildLeftAxisTitle(context, meta),
                      ),
                    ),
                  ),
                  lineBarsData: <LineChartBarData>[
                    LineChartBarData(
                      spots: rawSpots,
                      isCurved: rawSpots.length > 2,
                      color: colorScheme.primary,
                      barWidth: 2.5,
                      dotData: FlDotData(show: rawSpots.length <= 10),
                    ),
                    LineChartBarData(
                      spots: avgSpots,
                      isCurved: avgSpots.length > 2,
                      color: colorScheme.tertiary,
                      barWidth: 2.5,
                      dashArray: const <int>[6, 4],
                      dotData: const FlDotData(show: false),
                    ),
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

class _CompositionChartCard extends StatelessWidget {
  const _CompositionChartCard({required this.items, required this.settings});

  final List<MeasurementWithMetrics> items;
  final AppSettingsData settings;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final unit = settings.weightUnitLabel;
    final withMetrics = items
        .where((item) => item.metrics != null)
        .toList(growable: false);

    if (withMetrics.isEmpty) {
      return const Card(
        child: Padding(
          padding: EdgeInsets.all(16),
          child: Text('No body composition metrics available for chart.'),
        ),
      );
    }

    final fatSpots = <FlSpot>[];
    final muscleSpots = <FlSpot>[];
    var minY = double.infinity;
    var maxY = double.negativeInfinity;

    for (var i = 0; i < withMetrics.length; i++) {
      final metrics = withMetrics[i].metrics!;
      final muscle = settings.displayWeight(metrics.muscleMassKg);
      fatSpots.add(FlSpot(i.toDouble(), metrics.bodyFatPct));
      muscleSpots.add(FlSpot(i.toDouble(), muscle));
      minY = math.min(minY, math.min(metrics.bodyFatPct, muscle));
      maxY = math.max(maxY, math.max(metrics.bodyFatPct, muscle));
    }

    final colorScheme = Theme.of(context).colorScheme;
    final fatColor = colorScheme.tertiary;
    final muscleColor = colorScheme.primary;
    final bounds = _safeYBounds(minY, maxY);
    final maxX =
        withMetrics.length <= 1 ? 1.0 : (withMetrics.length - 1).toDouble();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              '${l10n.compositionChartTitle} ($unit)',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 16,
              children: <Widget>[
                _LegendDot(color: fatColor, label: l10n.legendBodyFat),
                _LegendDot(
                  color: muscleColor,
                  label: '${l10n.legendMuscleMass} ($unit)',
                ),
              ],
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 200,
              child: LineChart(
                LineChartData(
                  minX: 0,
                  maxX: maxX,
                  minY: bounds.$1,
                  maxY: bounds.$2,
                  gridData: FlGridData(
                    show: true,
                    getDrawingHorizontalLine: (_) => FlLine(
                      color: colorScheme.outlineVariant.withValues(alpha: 0.45),
                      strokeWidth: 1,
                      dashArray: const <int>[4, 4],
                    ),
                    getDrawingVerticalLine: (_) => FlLine(
                      color: colorScheme.outlineVariant.withValues(alpha: 0.3),
                      strokeWidth: 1,
                      dashArray: const <int>[4, 4],
                    ),
                  ),
                  borderData: FlBorderData(show: false),
                  lineTouchData: _buildChartTouchData(
                    context: context,
                    seriesLabels: <({String label, String unit})>[
                      (label: l10n.isRu ? 'Жир' : 'Body Fat', unit: '%'),
                      (label: l10n.legendMuscleMass, unit: ' $unit'),
                    ],
                  ),
                  titlesData: FlTitlesData(
                    topTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    rightTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    bottomTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 52,
                        minIncluded: false,
                        maxIncluded: false,
                        getTitlesWidget: (value, meta) =>
                            _buildLeftAxisTitle(context, meta),
                      ),
                    ),
                  ),
                  lineBarsData: <LineChartBarData>[
                    LineChartBarData(
                      spots: fatSpots,
                      isCurved: fatSpots.length > 2,
                      color: fatColor,
                      barWidth: 2.5,
                      dotData: FlDotData(show: fatSpots.length <= 10),
                    ),
                    LineChartBarData(
                      spots: muscleSpots,
                      isCurved: muscleSpots.length > 2,
                      color: muscleColor,
                      barWidth: 2.5,
                      dotData: FlDotData(show: muscleSpots.length <= 10),
                    ),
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

class _WeeklySummaryCard extends StatelessWidget {
  const _WeeklySummaryCard({required this.stat, required this.settings});

  final WeeklyStatData stat;
  final AppSettingsData settings;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final unit = settings.weightUnitLabel;
    final delta = stat.deltaFromPrevWeekKg == null
        ? null
        : settings.displayWeight(stat.deltaFromPrevWeekKg!);
    final deltaText = delta == null
        ? '--'
        : '${delta >= 0 ? '+' : ''}${delta.toStringAsFixed(1)} $unit';

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              l10n.weeklySummary,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 20,
              runSpacing: 12,
              children: <Widget>[
                _StatItem(
                  label: l10n.avgLabel,
                  value: settings.formatWeight(stat.avgWeightKg),
                ),
                _StatItem(
                  label: l10n.minMaxLabel,
                  value:
                      '${settings.displayWeight(stat.minWeightKg).toStringAsFixed(1)} / ${settings.displayWeight(stat.maxWeightKg).toStringAsFixed(1)} $unit',
                ),
                _StatItem(
                  label: l10n.vsLastWeek,
                  value: deltaText,
                ),
                _StatItem(
                  label: l10n.measurementsLabel,
                  value: '${stat.measurementCount}',
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _MonthlySummaryCard extends StatelessWidget {
  const _MonthlySummaryCard({required this.stat, required this.settings});

  final MonthlyStatData stat;
  final AppSettingsData settings;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final unit = settings.weightUnitLabel;
    final fatChange = stat.fatChangeKg == null
        ? null
        : settings.displayWeight(stat.fatChangeKg!);
    final muscleChange = stat.muscleChangeKg == null
        ? null
        : settings.displayWeight(stat.muscleChangeKg!);
    final goalPct = stat.goalAchievementPct;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              l10n.monthlySummary,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 20,
              runSpacing: 12,
              children: <Widget>[
                _StatItem(
                  label: l10n.avgLabel,
                  value: settings.formatWeight(stat.avgWeightKg),
                ),
                _StatItem(
                  label: 'Fat Change',
                  value: fatChange == null
                      ? '--'
                      : '${fatChange >= 0 ? '+' : ''}${fatChange.toStringAsFixed(2)} $unit',
                ),
                _StatItem(
                  label: 'Muscle Change',
                  value: muscleChange == null
                      ? '--'
                      : '${muscleChange >= 0 ? '+' : ''}${muscleChange.toStringAsFixed(2)} $unit',
                ),
                _StatItem(
                  label: 'Goal Achievement',
                  value: goalPct == null
                      ? '--'
                      : '${goalPct.toStringAsFixed(0)}%',
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _InsightsCard extends StatelessWidget {
  const _InsightsCard({required this.insights});

  final List<String> insights;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              l10n.insightsTitle,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            for (final insight in insights)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    const Icon(Icons.insights, size: 18),
                    const SizedBox(width: 8),
                    Expanded(child: Text(insight)),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _StatItem extends StatelessWidget {
  const _StatItem({required this.label, required this.value});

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

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(label, style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }
}

/// Ensures `minY < maxY` even when all points are identical or there is only 1 point.
(double, double) _safeYBounds(double minY, double maxY) {
  if (!minY.isFinite || !maxY.isFinite) {
    return (0.0, 100.0);
  }
  final span = maxY - minY;
  if (span.abs() < 0.01) {
    return (minY - 1.0, maxY + 1.0);
  }
  final pad = span * 0.1;
  return (minY - pad, maxY + pad);
}

Widget _buildLeftAxisTitle(BuildContext context, TitleMeta meta) {
  return SideTitleWidget(
    meta: meta,
    space: 6,
    child: Text(
      meta.formattedValue,
      maxLines: 1,
      softWrap: false,
      overflow: TextOverflow.visible,
      style: Theme.of(context).textTheme.labelSmall?.copyWith(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
    ),
  );
}

LineTouchData _buildChartTouchData({
  required BuildContext context,
  required List<({String label, String unit})> seriesLabels,
}) {
  final colorScheme = Theme.of(context).colorScheme;
  return LineTouchData(
    handleBuiltInTouches: true,
    touchTooltipData: LineTouchTooltipData(
      getTooltipColor: (_) => colorScheme.inverseSurface,
      tooltipBorderRadius: BorderRadius.circular(14),
      tooltipPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      fitInsideHorizontally: true,
      fitInsideVertically: true,
      getTooltipItems: (touchedSpots) {
        return touchedSpots.map((spot) {
          final info = spot.barIndex >= 0 && spot.barIndex < seriesLabels.length
              ? seriesLabels[spot.barIndex]
              : (label: 'Value', unit: '');
          final rounded = spot.y.toStringAsFixed(1);
          return LineTooltipItem(
            '● ${info.label}: $rounded${info.unit}',
            TextStyle(
              color: colorScheme.onInverseSurface,
              fontWeight: FontWeight.w600,
              fontSize: 12,
              fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
            ),
          );
        }).toList(growable: false);
      },
    ),
  );
}
