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
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/horizon_widgets.dart';
import '../../../../core/utils/date_locale_utils.dart';
import '../providers/analytics_providers.dart';

/// Screen 3: Ground-up Analytics inspired by The Outsiders Tiles 7 & 8
/// (`Workouts` / `SCR-00213261`):
/// - Full-bleed abyssal-teal atmospheric horizon with edge-to-edge weight curve
/// - Signature 2×2 Bento Summary with solid Electric Cyan primary KPI tile
/// - Body composition dual-trend canvas & editorial insights
class AnalyticsScreen extends ConsumerWidget {
  const AnalyticsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final settings =
        ref.watch(appSettingsProvider).asData?.value ?? AppSettingsData.defaults;
    final period = ref.watch(analyticsPeriodProvider);
    final analyticsAsync = ref.watch(analyticsDataProvider);
    final colorScheme = Theme.of(context).colorScheme;
    final reducedMotion = MediaQuery.disableAnimationsOf(context);
    final switchDuration = reducedMotion
        ? Duration.zero
        : const Duration(milliseconds: 240);

    return Scaffold(
      body: HorizonBackdrop(
        accentColor: colorScheme.primary,
        secondaryAccentColor: colorScheme.secondary,
        glowAlignment: const Alignment(0.0, -0.60),
        reducedMotion: reducedMotion,
        child: analyticsAsync.when(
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
            padding: EdgeInsets.only(
              bottom: MediaQuery.paddingOf(context).bottom + 94,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                // FULL-BLEED ATMOSPHERIC WEIGHT CHART HORIZON (M3 Expressive gradient)
                HorizonStageHeader(
                  accentColor: Theme.of(context).colorScheme.primary,
                  secondaryAccentColor: Theme.of(context).colorScheme.secondary,
                  glowAlignment: const Alignment(0.0, 0.0),
                  reducedMotion: reducedMotion,
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: Text(
                          l10n.navAnalytics,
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
                      const SizedBox(height: 14),
                      Center(
                        child: SegmentedButton<ReportPeriod>(
                          key: const ValueKey<String>(
                            'analytics_period_toggle',
                          ),
                          segments: <ButtonSegment<ReportPeriod>>[
                            ButtonSegment<ReportPeriod>(
                              value: ReportPeriod.weekly,
                              label: Text(l10n.weekly),
                              icon:
                                  const Icon(Icons.calendar_view_week_rounded),
                            ),
                            ButtonSegment<ReportPeriod>(
                              value: ReportPeriod.monthly,
                              label: Text(l10n.monthly),
                              icon: const Icon(Icons.calendar_month_rounded),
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
                      _WeightTrendHorizonChart(
                        movingAverage: data.movingAverage,
                        period: period,
                        settings: settings,
                        reducedMotion: reducedMotion,
                      ),
                    ],
                  ),
                ),

                // LOWER CANVAS: BENTO SUMMARY + BODY COMPOSITION + INSIGHTS
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      AnimatedSwitcher(
                        duration: switchDuration,
                        switchInCurve: Curves.easeOutCubic,
                        switchOutCurve: Curves.easeIn,
                        child: period == ReportPeriod.weekly &&
                                data.weeklyStat != null
                            ? KeyedSubtree(
                                key: const ValueKey<String>('summary_weekly'),
                                child: _WeeklySummaryBento(
                                  stat: data.weeklyStat!,
                                  settings: settings,
                                ),
                              )
                            : (period == ReportPeriod.monthly &&
                                    data.monthlyStat != null
                                ? KeyedSubtree(
                                    key: const ValueKey<String>(
                                      'summary_monthly',
                                    ),
                                    child: _MonthlySummaryBento(
                                      stat: data.monthlyStat!,
                                      settings: settings,
                                    ),
                                  )
                                : const SizedBox.shrink()),
                      ),
                      const SizedBox(height: 18),
                      _CompositionChartCard(
                        items: data.items,
                        settings: settings,
                      ),
                      if (data.insights.isNotEmpty) ...<Widget>[
                        const SizedBox(height: 16),
                        _InsightsCard(insights: data.insights),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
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
    final l10n = AppLocalizations.of(context);
    final colorScheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        HorizonStageHeader(
          accentColor: colorScheme.primary,
          secondaryAccentColor: colorScheme.tertiary,
          child: Text(
            l10n.navAnalytics,
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                ),
          ),
        ),
        Expanded(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 92),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 400),
                child: HorizonPanel(
                  borderRadius: 28,
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Icon(
                        Icons.show_chart_rounded,
                        size: 46,
                        color: colorScheme.primary,
                      ),
                      const SizedBox(height: 14),
                      Text(
                        title,
                        style: Theme.of(context).textTheme.headlineSmall,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        message,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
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
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Edge-to-edge unboxed weight trend chart floating directly on the
/// abyssal-teal atmospheric horizon (The Outsiders Tile 7 & `1626096961`).
class _WeightTrendHorizonChart extends StatefulWidget {
  const _WeightTrendHorizonChart({
    required this.movingAverage,
    required this.period,
    required this.settings,
    required this.reducedMotion,
  });

  final List<MovingAveragePoint> movingAverage;
  final ReportPeriod period;
  final AppSettingsData settings;
  final bool reducedMotion;

  @override
  State<_WeightTrendHorizonChart> createState() =>
      _WeightTrendHorizonChartState();
}

class _WeightTrendHorizonChartState extends State<_WeightTrendHorizonChart> {
  int? _committedIndex;

  @override
  void didUpdateWidget(covariant _WeightTrendHorizonChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_committedIndex != null &&
        _committedIndex! >= widget.movingAverage.length) {
      _committedIndex = widget.movingAverage.isEmpty
          ? null
          : widget.movingAverage.length - 1;
    }
  }

  void _stepPoint(int delta) {
    final len = widget.movingAverage.length;
    if (len == 0) return;
    setState(() {
      if (_committedIndex == null) {
        _committedIndex = delta < 0 ? len - 1 : 0;
      } else {
        _committedIndex = (_committedIndex! + delta).clamp(0, len - 1);
      }
    });
  }

  void _clearSelection() {
    if (_committedIndex == null) return;
    setState(() => _committedIndex = null);
  }

  @override
  Widget build(BuildContext context) {
    final movingAverage = widget.movingAverage;
    if (movingAverage.isEmpty) {
      return const SizedBox.shrink();
    }

    final l10n = AppLocalizations.of(context);
    final unit = widget.settings.weightUnitLabel;
    final brightness = Theme.of(context).brightness;
    final isDark = brightness == Brightness.dark;
    final colorScheme = Theme.of(context).colorScheme;
    final localeTag = Localizations.localeOf(context).toLanguageTag();
    final weightColor = colorScheme.primary;
    final movingAvgColor = colorScheme.tertiary;
    final rawSpots = <FlSpot>[];
    final avgSpots = <FlSpot>[];
    var minY = double.infinity;
    var maxY = double.negativeInfinity;

    for (var i = 0; i < movingAverage.length; i++) {
      final pt = movingAverage[i];
      final rawW = widget.settings.displayWeight(pt.rawWeightKg);
      final avgW = widget.settings.displayWeight(pt.movingAvgKg);
      rawSpots.add(FlSpot(i.toDouble(), rawW));
      avgSpots.add(FlSpot(i.toDouble(), avgW));
      minY = math.min(minY, math.min(rawW, avgW));
      maxY = math.max(maxY, math.max(rawW, avgW));
    }

    final bounds = _safeYBounds(minY, maxY);
    final maxX = movingAverage.length <= 1
        ? 1.0
        : (movingAverage.length - 1).toDouble();
    final safeIdx = _committedIndex != null &&
            _committedIndex! >= 0 &&
            _committedIndex! < movingAverage.length
        ? _committedIndex
        : null;
    final selectedPoint = safeIdx != null ? movingAverage[safeIdx] : null;
    final previousPoint =
        safeIdx != null && safeIdx > 0 ? movingAverage[safeIdx - 1] : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Text(
            widget.period == ReportPeriod.weekly
                ? l10n.weightChartWeekly
                : l10n.weightChartMonthly,
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  color: colorScheme.onSurface.withValues(alpha: 0.85),
                  fontWeight: FontWeight.w700,
                ),
          ),
        ),
        const SizedBox(height: 8),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Wrap(
            spacing: 10,
            runSpacing: 6,
            children: <Widget>[
              _LegendPill(
                color: weightColor,
                label: '${l10n.legendWeight} ($unit)',
              ),
              _LegendPill(
                color: movingAvgColor,
                label: '${l10n.legendMovingAvg} ($unit)',
                dashed: true,
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        SizedBox(
          height: 212,
          child: LineChart(
            LineChartData(
              minX: 0,
              maxX: maxX,
              minY: bounds.$1,
              maxY: bounds.$2,
              extraLinesData: safeIdx != null
                  ? ExtraLinesData(
                      verticalLines: <VerticalLine>[
                        VerticalLine(
                          x: safeIdx.toDouble(),
                          color: weightColor.withValues(alpha: 0.7),
                          strokeWidth: 1.6,
                          dashArray: const <int>[4, 4],
                        ),
                      ],
                    )
                  : const ExtraLinesData(),
              gridData: FlGridData(
                show: true,
                drawVerticalLine: false,
                getDrawingHorizontalLine: (_) => FlLine(
                  color: colorScheme.onSurface.withValues(
                    alpha: isDark ? 0.10 : 0.08,
                  ),
                  strokeWidth: 1,
                ),
              ),
              borderData: FlBorderData(show: false),
              lineTouchData: _buildChartTouchData(
                context: context,
                seriesLabels: <({String label, String unit})>[
                  (label: l10n.legendWeight, unit: ' $unit'),
                  (label: l10n.legendMovingAvg, unit: ' $unit'),
                ],
                onCommitSpotIndex: (idx) {
                  if (!mounted || idx < 0 || idx >= movingAverage.length) {
                    return;
                  }
                  if (_committedIndex != idx) {
                    setState(() => _committedIndex = idx);
                  }
                },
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
                  color: weightColor,
                  barWidth: 2.8,
                  isStrokeCapRound: true,
                  belowBarData: BarAreaData(
                    show: true,
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: <Color>[
                        weightColor.withValues(alpha: isDark ? 0.28 : 0.20),
                        weightColor.withValues(alpha: 0.0),
                      ],
                    ),
                  ),
                  dotData: FlDotData(
                    show: rawSpots.length <= 12 || safeIdx != null,
                    checkToShowDot: (spot, _) {
                      if (rawSpots.length <= 12) return true;
                      return safeIdx != null && spot.x.round() == safeIdx;
                    },
                    getDotPainter: (spot, _, _, _) {
                      final isSelected =
                          safeIdx != null && spot.x.round() == safeIdx;
                      return FlDotCirclePainter(
                        radius: isSelected ? 5.5 : 3.2,
                        color: weightColor,
                        strokeWidth: isSelected ? 2.5 : 1.6,
                        strokeColor: colorScheme.surface,
                      );
                    },
                  ),
                ),
                LineChartBarData(
                  spots: avgSpots,
                  isCurved: avgSpots.length > 2,
                  color: movingAvgColor,
                  barWidth: 2,
                  isStrokeCapRound: true,
                  dashArray: const <int>[5, 4],
                  dotData: const FlDotData(show: false),
                ),
              ],
            ),
            duration: widget.reducedMotion
                ? Duration.zero
                : const Duration(milliseconds: 220),
          ),
        ),
        const SizedBox(height: 12),
        _ChartInspectorBar(
          selectedIndex: safeIdx,
          totalCount: movingAverage.length,
          selectedPoint: selectedPoint,
          previousPoint: previousPoint,
          settings: widget.settings,
          localeTag: localeTag,
          onPrevious:
              movingAverage.length > 1 && (safeIdx == null || safeIdx > 0)
                  ? () => _stepPoint(-1)
                  : null,
          onNext: movingAverage.length > 1 &&
                  (safeIdx == null || safeIdx < movingAverage.length - 1)
              ? () => _stepPoint(1)
              : null,
          onClear: safeIdx != null ? _clearSelection : null,
        ),
        if (movingAverage.length == 1) ...<Widget>[
          const SizedBox(height: 10),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Row(
              children: <Widget>[
                Icon(
                  Icons.info_outline_rounded,
                  size: 15,
                  color: colorScheme.onSurfaceVariant,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    l10n.singlePointHint,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

/// Accessible keyboard & button point inspector bar.
class _ChartInspectorBar extends StatelessWidget {
  const _ChartInspectorBar({
    required this.selectedIndex,
    required this.totalCount,
    required this.selectedPoint,
    required this.previousPoint,
    required this.settings,
    required this.localeTag,
    required this.onPrevious,
    required this.onNext,
    required this.onClear,
  });

  final int? selectedIndex;
  final int totalCount;
  final MovingAveragePoint? selectedPoint;
  final MovingAveragePoint? previousPoint;
  final AppSettingsData settings;
  final String localeTag;
  final VoidCallback? onPrevious;
  final VoidCallback? onNext;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colorScheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final unit = settings.weightUnitLabel;

    final String readoutText;
    if (selectedPoint != null && selectedIndex != null) {
      final dateStr = DateLocaleUtils.formatDateForLocale(
        selectedPoint!.timestamp.toLocal(),
        localeTag,
      );
      final rawStr =
          settings.displayWeight(selectedPoint!.rawWeightKg).toStringAsFixed(1);
      final avgStr =
          settings.displayWeight(selectedPoint!.movingAvgKg).toStringAsFixed(1);
      final deltaPart = previousPoint != null
          ? () {
              final d = settings.displayWeight(
                selectedPoint!.rawWeightKg - previousPoint!.rawWeightKg,
              );
              return ' (${d >= 0 ? '+' : ''}${d.toStringAsFixed(1)} $unit)';
            }()
          : '';
      readoutText =
          '$dateStr · $rawStr $unit$deltaPart · ${l10n.movingAvgShort} $avgStr';
    } else {
      readoutText = l10n.inspectHint;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: BoxDecoration(
        color: isDark
            ? Colors.white.withValues(alpha: 0.08)
            : Colors.white.withValues(alpha: 0.8),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark
              ? Colors.white.withValues(alpha: 0.1)
              : colorScheme.outlineVariant,
        ),
      ),
      child: Row(
        children: <Widget>[
          IconButton(
            key: const ValueKey<String>('analytics_prev_point_btn'),
            visualDensity: VisualDensity.compact,
            constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
            tooltip: l10n.inspectPreviousPoint,
            onPressed: onPrevious,
            icon: const Icon(Icons.chevron_left_rounded, size: 20),
          ),
          Expanded(
            child: Semantics(
              liveRegion: selectedPoint != null,
              label: selectedIndex != null
                  ? '${l10n.pointOfTotal(selectedIndex! + 1, totalCount)}: $readoutText'
                  : readoutText,
              excludeSemantics: true,
              child: Text(
                readoutText,
                key: const ValueKey<String>('analytics_inspect_readout'),
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: selectedPoint != null
                          ? colorScheme.onSurface
                          : colorScheme.onSurfaceVariant,
                      fontWeight: selectedPoint != null
                          ? FontWeight.w700
                          : FontWeight.w500,
                      fontFeatures: const <FontFeature>[
                        FontFeature.tabularFigures(),
                      ],
                    ),
              ),
            ),
          ),
          IconButton(
            key: const ValueKey<String>('analytics_next_point_btn'),
            visualDensity: VisualDensity.compact,
            constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
            tooltip: l10n.inspectNextPoint,
            onPressed: onNext,
            icon: const Icon(Icons.chevron_right_rounded, size: 20),
          ),
          if (onClear != null)
            IconButton(
              key: const ValueKey<String>('analytics_clear_inspect_btn'),
              visualDensity: VisualDensity.compact,
              constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
              tooltip: l10n.inspectClear,
              onPressed: onClear,
              icon: const Icon(Icons.close_rounded, size: 16),
            ),
        ],
      ),
    );
  }
}

/// 2×2 Bento Summary inspired by The Outsiders Tile 7 (`Training Load` solid
/// electric cyan hero KPI paired with dark obsidian sibling tiles).
class _WeeklySummaryBento extends StatelessWidget {
  const _WeeklySummaryBento({required this.stat, required this.settings});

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

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        HorizonSectionLabel(
          title: l10n.weeklySummary,
          subtitle: '7-DAY SUMMARY',
        ),
        const SizedBox(height: 10),
        Row(
          children: <Widget>[
            Expanded(
              child: _BentoStatTile(
                label: l10n.avgLabel,
                value: settings.formatWeight(stat.avgWeightKg),
                highlighted: true,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _BentoStatTile(
                label: l10n.vsLastWeek,
                value: deltaText,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: <Widget>[
            Expanded(
              child: _BentoStatTile(
                label: l10n.minMaxLabel,
                value:
                    '${settings.displayWeight(stat.minWeightKg).toStringAsFixed(1)} / ${settings.displayWeight(stat.maxWeightKg).toStringAsFixed(1)} $unit',
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _BentoStatTile(
                label: l10n.measurementsLabel,
                value: '${stat.measurementCount}',
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _MonthlySummaryBento extends StatelessWidget {
  const _MonthlySummaryBento({required this.stat, required this.settings});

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

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        HorizonSectionLabel(
          title: l10n.monthlySummary,
          subtitle: '30-DAY SUMMARY',
        ),
        const SizedBox(height: 10),
        Row(
          children: <Widget>[
            Expanded(
              child: _BentoStatTile(
                label: l10n.avgLabel,
                value: settings.formatWeight(stat.avgWeightKg),
                highlighted: true,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _BentoStatTile(
                label: 'Goal Achievement',
                value: goalPct == null ? '--' : '${goalPct.toStringAsFixed(0)}%',
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: <Widget>[
            Expanded(
              child: _BentoStatTile(
                label: 'Fat Change',
                value: fatChange == null
                    ? '--'
                    : '${fatChange >= 0 ? '+' : ''}${fatChange.toStringAsFixed(2)} $unit',
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _BentoStatTile(
                label: 'Muscle Change',
                value: muscleChange == null
                    ? '--'
                    : '${muscleChange >= 0 ? '+' : ''}${muscleChange.toStringAsFixed(2)} $unit',
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _BentoStatTile extends StatelessWidget {
  const _BentoStatTile({
    required this.label,
    required this.value,
    this.highlighted = false,
  });

  final String label;
  final String value;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final fg = highlighted ? colorScheme.onPrimary : colorScheme.onSurface;
    final subFg = highlighted
        ? colorScheme.onPrimary.withValues(alpha: 0.78)
        : colorScheme.onSurfaceVariant;

    return HorizonPanel(
      borderRadius: 20,
      padding: const EdgeInsets.all(15),
      accentColor: highlighted ? colorScheme.primary : null,
      solidAccent: highlighted,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: subFg,
                  fontWeight: FontWeight.w700,
                ),
          ),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: fg,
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
      return const HorizonPanel(
        child: Text('No body composition metrics available for chart.'),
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

    final brightness = Theme.of(context).brightness;
    final isDark = brightness == Brightness.dark;
    final colorScheme = Theme.of(context).colorScheme;
    final fatColor = AppTheme.colorForNormScheme(NormStatus.high, colorScheme);
    final muscleColor =
        AppTheme.colorForNormScheme(NormStatus.normal, colorScheme);
    final bounds = _safeYBounds(minY, maxY);
    final maxX =
        withMetrics.length <= 1 ? 1.0 : (withMetrics.length - 1).toDouble();

    return HorizonPanel(
      borderRadius: 24,
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            '${l10n.compositionChartTitle} ($unit)',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 10,
            runSpacing: 6,
            children: <Widget>[
              _LegendPill(color: fatColor, label: l10n.legendBodyFat),
              _LegendPill(
                color: muscleColor,
                label: '${l10n.legendMuscleMass} ($unit)',
              ),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 204,
            child: LineChart(
              LineChartData(
                minX: 0,
                maxX: maxX,
                minY: bounds.$1,
                maxY: bounds.$2,
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  getDrawingHorizontalLine: (_) => FlLine(
                    color: colorScheme.outlineVariant.withValues(alpha: 0.45),
                    strokeWidth: 1,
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
                    isStrokeCapRound: true,
                    belowBarData: BarAreaData(
                      show: true,
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: <Color>[
                          fatColor.withValues(alpha: isDark ? 0.18 : 0.12),
                          fatColor.withValues(alpha: 0.0),
                        ],
                      ),
                    ),
                    dotData: FlDotData(
                      show: fatSpots.length <= 10,
                      getDotPainter: (_, _, _, _) => FlDotCirclePainter(
                        radius: 3,
                        color: fatColor,
                        strokeWidth: 1.5,
                        strokeColor: colorScheme.surfaceContainerLowest,
                      ),
                    ),
                  ),
                  LineChartBarData(
                    spots: muscleSpots,
                    isCurved: muscleSpots.length > 2,
                    color: muscleColor,
                    barWidth: 2.5,
                    isStrokeCapRound: true,
                    belowBarData: BarAreaData(
                      show: true,
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: <Color>[
                          muscleColor.withValues(alpha: isDark ? 0.18 : 0.12),
                          muscleColor.withValues(alpha: 0.0),
                        ],
                      ),
                    ),
                    dotData: FlDotData(
                      show: muscleSpots.length <= 10,
                      getDotPainter: (_, _, _, _) => FlDotCirclePainter(
                        radius: 3,
                        color: muscleColor,
                        strokeWidth: 1.5,
                        strokeColor: colorScheme.surfaceContainerLowest,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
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
    final colorScheme = Theme.of(context).colorScheme;
    return HorizonPanel(
      borderRadius: 24,
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            l10n.insightsTitle,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 10),
          for (final insight in insights)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 5),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Container(
                    width: 26,
                    height: 26,
                    decoration: BoxDecoration(
                      color: colorScheme.primaryContainer,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(
                      Icons.insights_rounded,
                      size: 15,
                      color: colorScheme.onPrimaryContainer,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(top: 3),
                      child: Text(
                        insight,
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _LegendPill extends StatelessWidget {
  const _LegendPill({
    required this.color,
    required this.label,
    this.dashed = false,
  });

  final Color color;
  final String label;
  final bool dashed;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: isDark
            ? Colors.white.withValues(alpha: 0.08)
            : Colors.white.withValues(alpha: 0.78),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Container(
            width: dashed ? 10 : 8,
            height: dashed ? 2.5 : 8,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(999),
            ),
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: colorScheme.onSurface,
                  fontWeight: FontWeight.w700,
                ),
          ),
        ],
      ),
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
  final pad = span * 0.12;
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
  ValueChanged<int>? onCommitSpotIndex,
}) {
  final colorScheme = Theme.of(context).colorScheme;
  return LineTouchData(
    handleBuiltInTouches: true,
    touchCallback: (event, response) {
      if (onCommitSpotIndex == null) return;
      final spots = response?.lineBarSpots;
      if (spots == null || spots.isEmpty) return;
      if (event is FlTapUpEvent ||
          event is FlPanEndEvent ||
          event is FlLongPressEnd) {
        onCommitSpotIndex(spots.first.x.round());
      }
    },
    getTouchedSpotIndicator: (barData, spotIndexes) {
      return spotIndexes.map((_) {
        return TouchedSpotIndicatorData(
          FlLine(
            color: (barData.color ?? colorScheme.primary).withValues(
              alpha: 0.65,
            ),
            strokeWidth: 1.5,
            dashArray: const <int>[4, 4],
          ),
          FlDotData(
            show: true,
            getDotPainter: (_, _, _, _) => FlDotCirclePainter(
              radius: 5,
              color: barData.color ?? colorScheme.primary,
              strokeWidth: 2.2,
              strokeColor: colorScheme.surface,
            ),
          ),
        );
      }).toList(growable: false);
    },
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
              fontWeight: FontWeight.w700,
              fontSize: 12,
              fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
            ),
          );
        }).toList(growable: false);
      },
    ),
  );
}
