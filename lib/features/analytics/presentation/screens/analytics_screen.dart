import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/domain/entities/enums.dart';
import '../../../../core/domain/entities/measurement.dart';
import '../../../../core/domain/entities/stats.dart';
import '../providers/analytics_providers.dart';

/// Screen 3: Weekly & Monthly analytics with fl_chart trends and summaries.
class AnalyticsScreen extends ConsumerWidget {
  const AnalyticsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final period = ref.watch(analyticsPeriodProvider);
    final analyticsAsync = ref.watch(analyticsDataProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Analytics'),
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
              title: 'No Active Profile',
              message: 'Create a profile to view weekly and monthly analytics.',
              actionLabel: 'Go to Profile',
              onAction: () => context.go('/profile'),
            );
          }

          if (data.items.isEmpty) {
            return _EmptyAnalyticsView(
              title: 'No Measurements Yet',
              message:
                  'Record at least one weigh-in to unlock weight trends and body composition charts.',
              actionLabel: 'Start Live Capture',
              onAction: () => context.go('/live-capture'),
            );
          }

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Center(
                  child: SegmentedButton<ReportPeriod>(
                    key: const ValueKey<String>('analytics_period_toggle'),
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
                ),
                const SizedBox(height: 16),
                _CompositionChartCard(items: data.items),
                const SizedBox(height: 16),
                if (period == ReportPeriod.weekly && data.weeklyStat != null)
                  _WeeklySummaryCard(stat: data.weeklyStat!)
                else if (period == ReportPeriod.monthly &&
                    data.monthlyStat != null)
                  _MonthlySummaryCard(stat: data.monthlyStat!),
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
  });

  final List<MovingAveragePoint> movingAverage;
  final ReportPeriod period;

  @override
  Widget build(BuildContext context) {
    if (movingAverage.isEmpty) {
      return const SizedBox.shrink();
    }

    final colorScheme = Theme.of(context).colorScheme;
    final rawSpots = <FlSpot>[];
    final avgSpots = <FlSpot>[];
    var minY = double.infinity;
    var maxY = double.negativeInfinity;

    for (var i = 0; i < movingAverage.length; i++) {
      final pt = movingAverage[i];
      rawSpots.add(FlSpot(i.toDouble(), pt.rawWeightKg));
      avgSpots.add(FlSpot(i.toDouble(), pt.movingAvgKg));
      minY = math.min(minY, math.min(pt.rawWeightKg, pt.movingAvgKg));
      maxY = math.max(maxY, math.max(pt.rawWeightKg, pt.movingAvgKg));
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
                  ? 'Weight & 7-Day Moving Average'
                  : 'Weight & 30-Day Moving Average',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 16,
              children: <Widget>[
                _LegendDot(color: colorScheme.primary, label: 'Weight (kg)'),
                _LegendDot(
                  color: colorScheme.tertiary,
                  label: 'Moving Avg (kg)',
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
                  gridData: const FlGridData(show: true),
                  borderData: FlBorderData(show: false),
                  titlesData: const FlTitlesData(
                    topTitles: AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    rightTitles: AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 44,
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
  const _CompositionChartCard({required this.items});

  final List<MeasurementWithMetrics> items;

  @override
  Widget build(BuildContext context) {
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
      fatSpots.add(FlSpot(i.toDouble(), metrics.bodyFatPct));
      muscleSpots.add(FlSpot(i.toDouble(), metrics.muscleMassKg));
      minY = math.min(minY, math.min(metrics.bodyFatPct, metrics.muscleMassKg));
      maxY = math.max(maxY, math.max(metrics.bodyFatPct, metrics.muscleMassKg));
    }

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
              'Body Fat % vs Muscle Mass (kg)',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            const Wrap(
              spacing: 16,
              children: <Widget>[
                _LegendDot(color: Colors.deepOrange, label: 'Body Fat %'),
                _LegendDot(color: Colors.teal, label: 'Muscle Mass (kg)'),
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
                  gridData: const FlGridData(show: true),
                  borderData: FlBorderData(show: false),
                  titlesData: const FlTitlesData(
                    topTitles: AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    rightTitles: AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 44,
                      ),
                    ),
                  ),
                  lineBarsData: <LineChartBarData>[
                    LineChartBarData(
                      spots: fatSpots,
                      isCurved: fatSpots.length > 2,
                      color: Colors.deepOrange,
                      barWidth: 2.5,
                      dotData: FlDotData(show: fatSpots.length <= 10),
                    ),
                    LineChartBarData(
                      spots: muscleSpots,
                      isCurved: muscleSpots.length > 2,
                      color: Colors.teal,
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
  const _WeeklySummaryCard({required this.stat});

  final WeeklyStatData stat;

  @override
  Widget build(BuildContext context) {
    final delta = stat.deltaFromPrevWeekKg;
    final deltaText = delta == null
        ? '--'
        : '${delta >= 0 ? '+' : ''}${delta.toStringAsFixed(1)} kg';

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              'Weekly Summary',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 20,
              runSpacing: 12,
              children: <Widget>[
                _StatItem(
                  label: 'Average',
                  value: '${stat.avgWeightKg.toStringAsFixed(1)} kg',
                ),
                _StatItem(
                  label: 'Min / Max',
                  value:
                      '${stat.minWeightKg.toStringAsFixed(1)} / ${stat.maxWeightKg.toStringAsFixed(1)} kg',
                ),
                _StatItem(
                  label: 'vs Last Week',
                  value: deltaText,
                ),
                _StatItem(
                  label: 'Measurements',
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
  const _MonthlySummaryCard({required this.stat});

  final MonthlyStatData stat;

  @override
  Widget build(BuildContext context) {
    final fatChange = stat.fatChangeKg;
    final muscleChange = stat.muscleChangeKg;
    final goalPct = stat.goalAchievementPct;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              'Monthly Summary (30-Day Dynamics)',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 20,
              runSpacing: 12,
              children: <Widget>[
                _StatItem(
                  label: 'Average',
                  value: '${stat.avgWeightKg.toStringAsFixed(1)} kg',
                ),
                _StatItem(
                  label: 'Fat Change',
                  value: fatChange == null
                      ? '--'
                      : '${fatChange >= 0 ? '+' : ''}${fatChange.toStringAsFixed(2)} kg',
                ),
                _StatItem(
                  label: 'Muscle Change',
                  value: muscleChange == null
                      ? '--'
                      : '${muscleChange >= 0 ? '+' : ''}${muscleChange.toStringAsFixed(2)} kg',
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
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              'Trend Insights',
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
