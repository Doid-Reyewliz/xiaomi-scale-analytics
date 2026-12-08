import 'dart:io';
import 'dart:math' as math;

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../../core/domain/entities/enums.dart';
import '../../../core/domain/entities/measurement.dart';
import '../../../core/domain/entities/stats.dart';
import '../../../core/domain/entities/user_profile.dart';
import '../../../core/domain/repositories/stats_aggregator.dart';
import '../../../core/errors/app_exception.dart';
import '../../health_connect/data/health_connect_service.dart';

/// Generates a single-page A4 PDF health dashboard with KPI cards,
/// a vector weight/moving-average trend chart, recent measurements table,
/// and rule-based insights.
class PdfDashboardGenerator {
  PdfDashboardGenerator({
    required this._statsAggregator,
    Future<Directory> Function()? directoryProvider,
  }) : _directoryProvider = directoryProvider ?? getTemporaryDirectory;

  final StatsAggregator _statsAggregator;
  final Future<Directory> Function() _directoryProvider;

  static const int _maxTableRows = 10;

  /// Generates a single-page A4 PDF dashboard and writes it to a file.
  Future<File> generateDashboard({
    required UserProfile user,
    required List<MeasurementWithMetrics> items,
    required DateTime start,
    required DateTime end,
    required ReportPeriod period,
    WeeklyStatData? previousWeek,
    MonthlyStatData? previousMonth,
    HealthConnectActivitySummary? activitySummary,
    String? fileName,
  }) async {
    try {
      final sorted = List<MeasurementWithMetrics>.of(items)
        ..sort((a, b) => a.raw.timestamp.compareTo(b.raw.timestamp));

      final doc = pw.Document();
      doc.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(24),
          build: (pw.Context context) {
            return pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.stretch,
              children: <pw.Widget>[
                _buildHeader(user, start, end, period),
                pw.SizedBox(height: 10),
                _buildKpiSection(
                  user: user,
                  sorted: sorted,
                  start: start,
                  period: period,
                  previousWeek: previousWeek,
                  previousMonth: previousMonth,
                ),
                if (activitySummary != null && activitySummary.hasData) ...<pw.Widget>[
                  pw.SizedBox(height: 8),
                  _buildActivitySleepBanner(activitySummary),
                ],
                pw.SizedBox(height: 10),
                _buildChartSection(sorted),
                pw.SizedBox(height: 10),
                _buildTableSection(sorted),
                pw.SizedBox(height: 8),
                _buildInsightsSection(sorted, user),
              ],
            );
          },
        ),
      );

      final bytes = await doc.save();
      final dir = await _directoryProvider();
      await dir.create(recursive: true);

      final userId = user.id ?? 0;
      final resolvedName =
          fileName ??
          'xiaomi_scale_dashboard_${userId}_${period.name}_${_formatCompactDate(start)}_${_formatCompactDate(end)}.pdf';
      final file = File(p.join(dir.path, resolvedName));
      await file.writeAsBytes(bytes, flush: true);
      return file;
    } on ExportException {
      rethrow;
    } catch (e, st) {
      throw ExportException(
        'Failed to generate PDF dashboard',
        cause: e,
        stackTrace: st,
      );
    }
  }

  pw.Widget _buildHeader(
    UserProfile user,
    DateTime start,
    DateTime end,
    ReportPeriod period,
  ) {
    final periodLabel = period == ReportPeriod.weekly ? 'Weekly' : 'Monthly';
    final sanitizedName = _asciiSafe(user.name);
    final safeName = sanitizedName.isEmpty
        ? 'User ${user.id ?? ''}'.trim()
        : sanitizedName;
    final rangeText =
        '${_formatIsoDate(start)} to ${_formatIsoDate(end)} ($periodLabel)';

    return pw.Container(
      padding: const pw.EdgeInsets.all(12),
      decoration: pw.BoxDecoration(
        color: PdfColors.blueGrey800,
        borderRadius: pw.BorderRadius.circular(6),
      ),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: <pw.Widget>[
          pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: <pw.Widget>[
              pw.Text(
                'Xiaomi Scale Analytics',
                style: pw.TextStyle(
                  color: PdfColors.white,
                  fontSize: 16,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
              pw.SizedBox(height: 2),
              pw.Text(
                '$periodLabel Body Composition Dashboard',
                style: const pw.TextStyle(
                  color: PdfColors.blueGrey100,
                  fontSize: 10,
                ),
              ),
            ],
          ),
          pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.end,
            children: <pw.Widget>[
              pw.Text(
                'Profile: $safeName',
                style: pw.TextStyle(
                  color: PdfColors.white,
                  fontSize: 10,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
              pw.SizedBox(height: 2),
              pw.Text(
                'Height: ${user.heightCm.toStringAsFixed(0)} cm | Target: ${user.targetWeightKg.toStringAsFixed(1)} kg',
                style: const pw.TextStyle(
                  color: PdfColors.blueGrey100,
                  fontSize: 9,
                ),
              ),
              pw.SizedBox(height: 2),
              pw.Text(
                rangeText,
                style: const pw.TextStyle(
                  color: PdfColors.blueGrey100,
                  fontSize: 9,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  pw.Widget _buildActivitySleepBanner(HealthConnectActivitySummary summary) {
    final avgSteps = summary.avgStepsPerDay != null
        ? '${summary.avgStepsPerDay!.round()} steps/day'
        : '--';
    final totalSteps = summary.totalSteps > 0 ? '${summary.totalSteps}' : '--';
    final avgSleep = summary.avgSleepHours != null
        ? '${summary.avgSleepHours!.toStringAsFixed(1)} hrs/night'
        : '--';

    return pw.Container(
      padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: pw.BoxDecoration(
        color: PdfColors.blueGrey50,
        borderRadius: pw.BorderRadius.circular(5),
        border: pw.Border.all(color: PdfColors.blueGrey200, width: 0.7),
      ),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: <pw.Widget>[
          pw.Text(
            'Health Connect Activity & Sleep',
            style: pw.TextStyle(
              fontSize: 9,
              fontWeight: pw.FontWeight.bold,
              color: PdfColors.blueGrey900,
            ),
          ),
          pw.Text(
            'Avg Steps: $avgSteps  |  Total Steps: $totalSteps  |  Avg Sleep: $avgSleep',
            style: const pw.TextStyle(
              fontSize: 9,
              color: PdfColors.blueGrey800,
            ),
          ),
        ],
      ),
    );
  }

  pw.Widget _buildKpiSection({
    required UserProfile user,
    required List<MeasurementWithMetrics> sorted,
    required DateTime start,
    required ReportPeriod period,
    WeeklyStatData? previousWeek,
    MonthlyStatData? previousMonth,
  }) {
    if (sorted.isEmpty) {
      return pw.Row(
        children: <pw.Widget>[
          _kpiCard('Current Weight', 'N/A', 'Target: ${user.targetWeightKg.toStringAsFixed(1)} kg'),
          pw.SizedBox(width: 8),
          _kpiCard('Average / Range', 'N/A', '0 weigh-ins'),
          pw.SizedBox(width: 8),
          _kpiCard('Period Delta', 'N/A', period == ReportPeriod.weekly ? 'WoW' : 'MoM'),
          pw.SizedBox(width: 8),
          _kpiCard('Composition', 'N/A', 'Fat % / Muscle kg'),
          pw.SizedBox(width: 8),
          _kpiCard('Goal Progress', '0.0%', 'Target ${user.targetWeightKg.toStringAsFixed(1)} kg'),
        ],
      );
    }

    final latest = sorted.last;
    final currentWeight = latest.raw.weightKg;

    final double avgWeight;
    final double minWeight;
    final double maxWeight;
    final double? periodDelta;
    final double? avgBodyFatPct;
    final double? avgMuscleMassKg;
    final double goalPct;

    if (period == ReportPeriod.weekly) {
      final weekly = _statsAggregator.computeWeeklyStat(
        sorted,
        periodStart: start,
        previousWeek: previousWeek,
      );
      avgWeight = weekly.avgWeightKg;
      minWeight = weekly.minWeightKg;
      maxWeight = weekly.maxWeightKg;
      periodDelta = weekly.deltaFromPrevWeekKg;
      avgBodyFatPct = weekly.avgBodyFatPct;
      avgMuscleMassKg = weekly.avgMuscleMassKg;
      goalPct = _computeGoalProgress(sorted, user);
    } else {
      final monthly = _statsAggregator.computeMonthlyStat(
        sorted,
        periodStart: start,
        user: user,
        previousMonth: previousMonth,
      );
      avgWeight = monthly.avgWeightKg;
      minWeight = monthly.minWeightKg;
      maxWeight = monthly.maxWeightKg;
      periodDelta = monthly.deltaFromPrevMonthKg;
      avgBodyFatPct = _averageBodyFat(sorted);
      avgMuscleMassKg = _averageMuscleMass(sorted);
      goalPct = monthly.goalAchievementPct ?? _computeGoalProgress(sorted, user);
    }

    final deltaValue = periodDelta != null
        ? '${periodDelta >= 0 ? '+' : ''}${periodDelta.toStringAsFixed(2)} kg'
        : (sorted.length >= 2
              ? '${(sorted.last.raw.weightKg - sorted.first.raw.weightKg) >= 0 ? '+' : ''}${(sorted.last.raw.weightKg - sorted.first.raw.weightKg).toStringAsFixed(2)} kg'
              : '0.00 kg');
    final deltaSub = periodDelta != null
        ? (period == ReportPeriod.weekly ? 'vs prev week' : 'vs prev month')
        : 'in-period change';

    final fatText = avgBodyFatPct != null
        ? '${avgBodyFatPct.toStringAsFixed(1)}%'
        : 'N/A';
    final muscleText = avgMuscleMassKg != null
        ? '${avgMuscleMassKg.toStringAsFixed(1)} kg'
        : 'N/A';

    return pw.Row(
      children: <pw.Widget>[
        _kpiCard(
          'Current Weight',
          '${currentWeight.toStringAsFixed(1)} kg',
          'Target: ${user.targetWeightKg.toStringAsFixed(1)} kg',
        ),
        pw.SizedBox(width: 8),
        _kpiCard(
          'Avg Weight',
          '${avgWeight.toStringAsFixed(1)} kg',
          '${minWeight.toStringAsFixed(1)} - ${maxWeight.toStringAsFixed(1)} kg',
        ),
        pw.SizedBox(width: 8),
        _kpiCard('Period Delta', deltaValue, deltaSub),
        pw.SizedBox(width: 8),
        _kpiCard('Body Fat / Muscle', fatText, 'Muscle: $muscleText'),
        pw.SizedBox(width: 8),
        _kpiCard(
          'Goal Progress',
          '${goalPct.toStringAsFixed(0)}%',
          '${sorted.length} weigh-ins',
        ),
      ],
    );
  }

  pw.Widget _kpiCard(String title, String value, String subtitle) {
    return pw.Expanded(
      child: pw.Container(
        padding: const pw.EdgeInsets.all(8),
        decoration: pw.BoxDecoration(
          color: PdfColors.grey100,
          border: pw.Border.all(color: PdfColors.grey300, width: 0.8),
          borderRadius: pw.BorderRadius.circular(4),
        ),
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: <pw.Widget>[
            pw.Text(
              title,
              style: const pw.TextStyle(color: PdfColors.grey700, fontSize: 8),
            ),
            pw.SizedBox(height: 3),
            pw.Text(
              value,
              style: pw.TextStyle(
                color: PdfColors.blueGrey900,
                fontSize: 12,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
            pw.SizedBox(height: 2),
            pw.Text(
              subtitle,
              style: const pw.TextStyle(color: PdfColors.grey600, fontSize: 7.5),
            ),
          ],
        ),
      ),
    );
  }

  pw.Widget _buildChartSection(List<MeasurementWithMetrics> sorted) {
    final rawList = sorted.map((MeasurementWithMetrics e) => e.raw).toList();
    final maPoints = _statsAggregator.computeMovingAverage(
      rawList,
      windowDays: 7,
    );

    return pw.Container(
      padding: const pw.EdgeInsets.all(10),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: PdfColors.grey300, width: 0.8),
        borderRadius: pw.BorderRadius.circular(4),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: <pw.Widget>[
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: <pw.Widget>[
              pw.Text(
                'Weight Trend & 7-Day Moving Average (kg)',
                style: pw.TextStyle(
                  fontSize: 10,
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColors.blueGrey900,
                ),
              ),
              pw.Text(
                'Blue: Raw Weight | Orange: Moving Avg',
                style: const pw.TextStyle(
                  fontSize: 8,
                  color: PdfColors.grey700,
                ),
              ),
            ],
          ),
          pw.SizedBox(height: 8),
          if (maPoints.isEmpty)
            pw.Container(
              height: 130,
              alignment: pw.Alignment.center,
              child: pw.Text(
                'No weight measurements recorded in this date range.',
                style: const pw.TextStyle(
                  fontSize: 9,
                  color: PdfColors.grey600,
                ),
              ),
            )
          else
            pw.SizedBox(
              height: 145,
              child: _buildWeightChart(maPoints),
            ),
        ],
      ),
    );
  }

  pw.Widget _buildWeightChart(List<MovingAveragePoint> points) {
    final rawValues = <pw.PointChartValue>[];
    final maValues = <pw.PointChartValue>[];

    var minY = double.infinity;
    var maxY = double.negativeInfinity;

    for (var i = 0; i < points.length; i++) {
      final pt = points[i];
      final x = i.toDouble();
      rawValues.add(pw.PointChartValue(x, pt.rawWeightKg));
      maValues.add(pw.PointChartValue(x, pt.movingAvgKg));
      minY = math.min(minY, math.min(pt.rawWeightKg, pt.movingAvgKg));
      maxY = math.max(maxY, math.max(pt.rawWeightKg, pt.movingAvgKg));
    }

    if ((maxY - minY).abs() < 0.5) {
      minY = minY - 1.0;
      maxY = maxY + 1.0;
    } else {
      final pad = (maxY - minY) * 0.15;
      minY = minY - pad;
      maxY = maxY + pad;
    }

    final yTicks = <double>[
      minY,
      (minY + maxY) / 2.0,
      maxY,
    ];

    final xMax = points.length <= 1 ? 1.0 : (points.length - 1).toDouble();
    final xTicks = points.length <= 1
        ? <double>[0.0, 1.0]
        : <double>[0.0, xMax / 2.0, xMax];

    return pw.Chart(
      grid: pw.CartesianGrid(
        xAxis: pw.FixedAxis(
          xTicks,
          format: (num val) {
            final idx = val.round();
            if (idx < 0 || idx >= points.length) {
              return '';
            }
            return _formatShortDate(points[idx].timestamp);
          },
          textStyle: const pw.TextStyle(fontSize: 7, color: PdfColors.grey700),
        ),
        yAxis: pw.FixedAxis(
          yTicks,
          divisions: true,
          format: (num val) => val.toStringAsFixed(1),
          textStyle: const pw.TextStyle(fontSize: 7, color: PdfColors.grey700),
        ),
      ),
      datasets: <pw.Dataset>[
        pw.LineDataSet<pw.PointChartValue>(
          legend: 'Weight',
          drawPoints: points.length <= 15,
          drawLine: points.length > 1,
          pointSize: 2.5,
          color: PdfColors.blue600,
          data: rawValues,
        ),
        pw.LineDataSet<pw.PointChartValue>(
          legend: '7d Avg',
          drawPoints: points.length == 1,
          drawLine: points.length > 1,
          pointSize: 2.5,
          color: PdfColors.orange600,
          data: maValues,
        ),
      ],
    );
  }

  pw.Widget _buildTableSection(List<MeasurementWithMetrics> sorted) {
    final recent = sorted.length > _maxTableRows
        ? sorted.sublist(sorted.length - _maxTableRows)
        : sorted;
    final displayRows = recent.reversed.toList();

    final data = displayRows.map((MeasurementWithMetrics item) {
      final m = item.metrics;
      return <String>[
        _formatIsoDateTime(item.raw.timestamp),
        item.raw.weightKg.toStringAsFixed(2),
        m != null ? m.bmi.toStringAsFixed(1) : '-',
        m != null ? m.bodyFatPct.toStringAsFixed(1) : '-',
        m != null ? m.muscleMassKg.toStringAsFixed(1) : '-',
        m != null ? m.waterPct.toStringAsFixed(1) : '-',
      ];
    }).toList();

    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: <pw.Widget>[
        pw.Text(
          'Recent Measurements (up to $_maxTableRows)',
          style: pw.TextStyle(
            fontSize: 10,
            fontWeight: pw.FontWeight.bold,
            color: PdfColors.blueGrey900,
          ),
        ),
        pw.SizedBox(height: 6),
        if (data.isEmpty)
          pw.Text(
            'No measurements to display.',
            style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey600),
          )
        else
          pw.TableHelper.fromTextArray(
            headers: const <String>[
              'Date & Time',
              'Weight (kg)',
              'BMI',
              'Body Fat (%)',
              'Muscle (kg)',
              'Water (%)',
            ],
            data: data,
            headerStyle: pw.TextStyle(
              fontSize: 8,
              fontWeight: pw.FontWeight.bold,
              color: PdfColors.white,
            ),
            headerDecoration: const pw.BoxDecoration(
              color: PdfColors.blueGrey700,
            ),
            cellStyle: const pw.TextStyle(fontSize: 8),
            cellAlignment: pw.Alignment.centerLeft,
            cellPadding: const pw.EdgeInsets.symmetric(
              horizontal: 6,
              vertical: 4,
            ),
            oddRowDecoration: const pw.BoxDecoration(
              color: PdfColors.grey100,
            ),
          ),
      ],
    );
  }

  pw.Widget _buildInsightsSection(
    List<MeasurementWithMetrics> sorted,
    UserProfile user,
  ) {
    final insights = _statsAggregator.generateInsights(sorted, user);
    final capped = insights.take(4).toList();

    return pw.Container(
      padding: const pw.EdgeInsets.all(10),
      decoration: pw.BoxDecoration(
        color: PdfColors.blueGrey50,
        borderRadius: pw.BorderRadius.circular(4),
        border: pw.Border.all(color: PdfColors.blueGrey200, width: 0.8),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: <pw.Widget>[
          pw.Text(
            'Insights & Conclusions',
            style: pw.TextStyle(
              fontSize: 10,
              fontWeight: pw.FontWeight.bold,
              color: PdfColors.blueGrey900,
            ),
          ),
          pw.SizedBox(height: 4),
          ...capped.map(
            (String line) => pw.Padding(
              padding: const pw.EdgeInsets.only(bottom: 2),
              child: pw.Text(
                '- ${_asciiSafe(line)}',
                style: const pw.TextStyle(
                  fontSize: 8.5,
                  color: PdfColors.blueGrey800,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  double _computeGoalProgress(
    List<MeasurementWithMetrics> sorted,
    UserProfile user,
  ) {
    if (sorted.isEmpty) return 0.0;
    final startWeight = sorted.first.raw.weightKg;
    final currentWeight = sorted.last.raw.weightKg;
    final totalDelta = startWeight - user.targetWeightKg;
    if (totalDelta.abs() < 1e-6) {
      return (currentWeight - user.targetWeightKg).abs() < 1e-6 ? 100.0 : 0.0;
    }
    final progress = ((startWeight - currentWeight) / totalDelta) * 100.0;
    return progress.clamp(0.0, 100.0).toDouble();
  }

  double? _averageBodyFat(List<MeasurementWithMetrics> sorted) {
    final withMetrics = sorted
        .where((MeasurementWithMetrics e) => e.metrics != null)
        .toList();
    if (withMetrics.isEmpty) return null;
    final sum = withMetrics.fold<double>(
      0.0,
      (double acc, MeasurementWithMetrics e) => acc + e.metrics!.bodyFatPct,
    );
    return sum / withMetrics.length;
  }

  double? _averageMuscleMass(List<MeasurementWithMetrics> sorted) {
    final withMetrics = sorted
        .where((MeasurementWithMetrics e) => e.metrics != null)
        .toList();
    if (withMetrics.isEmpty) return null;
    final sum = withMetrics.fold<double>(
      0.0,
      (double acc, MeasurementWithMetrics e) => acc + e.metrics!.muscleMassKg,
    );
    return sum / withMetrics.length;
  }

  String _asciiSafe(String input) {
    final buffer = StringBuffer();
    for (final codeUnit in input.codeUnits) {
      if (codeUnit >= 0x20 && codeUnit <= 0x7E) {
        buffer.writeCharCode(codeUnit);
      } else {
        buffer.write(' ');
      }
    }
    return buffer.toString().trim();
  }

  String _formatIsoDate(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  String _formatShortDate(DateTime date) {
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$m/$d';
  }

  String _formatIsoDateTime(DateTime date) {
    final h = date.hour.toString().padLeft(2, '0');
    final min = date.minute.toString().padLeft(2, '0');
    return '${_formatIsoDate(date)} $h:$min';
  }

  String _formatCompactDate(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y$m$d';
  }
}
