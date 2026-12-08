import 'dart:convert';
import 'dart:io';

import 'package:csv/csv.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../../core/constants/bia_constants.dart';
import '../../../core/domain/entities/measurement.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/utils/date_locale_utils.dart';
import '../../health_connect/data/health_connect_service.dart';

/// Exports joined raw scale measurements and calculated BIA metrics to UTF-8 CSV
/// with a BOM header for Excel compatibility.
class CsvExporter {
  CsvExporter({Future<Directory> Function()? directoryProvider})
    : _directoryProvider = directoryProvider ?? getTemporaryDirectory;

  final Future<Directory> Function() _directoryProvider;

  static const List<String> headers = <String>[
    'Timestamp',
    'Weight (kg)',
    'Impedance (Ohm)',
    'BMI',
    'Body Fat (%)',
    'Muscle Mass (kg)',
    'Water (%)',
    'Visceral Fat',
    'Bone Mass (kg)',
    'BMR (kcal)',
    'Estimated',
  ];

  static const List<String> activityHeaders = <String>[
    ...headers,
    'Steps',
    'Sleep (hrs)',
  ];

  /// Builds a UTF-8 BOM-prefixed CSV string from [items] formatted for [locale].
  /// When [activityByDay] is non-empty, appends daily `Steps` and `Sleep (hrs)`
  /// columns pulled from Health Connect.
  Future<String> buildCsvContent(
    List<MeasurementWithMetrics> items, {
    required String locale,
    Map<String, DailyActivityData>? activityByDay,
  }) async {
    final effectiveLocale = await _resolveLocale(locale);
    final includeActivity = activityByDay != null && activityByDay.isNotEmpty;
    final rows = <List<dynamic>>[includeActivity ? activityHeaders : headers];

    for (final item in items) {
      final raw = item.raw;
      final metrics = item.metrics;
      final timestampStr = DateLocaleUtils.formatDateTimeForLocale(
        raw.timestamp,
        effectiveLocale,
      );

      final impedanceStr = raw.impedanceOhm?.toString() ?? '';
      final hasValidImpedance =
          raw.impedanceOhm != null &&
          raw.impedanceOhm! >= BiaConstants.minImpedanceOhm &&
          raw.impedanceOhm! <= BiaConstants.maxImpedanceOhm;

      final List<dynamic> activityCells;
      if (includeActivity) {
        final day = activityByDay[HealthConnectActivitySummary.dayKey(raw.timestamp)];
        activityCells = <dynamic>[
          day != null && day.steps > 0 ? day.steps.toString() : '',
          day != null && day.sleepMinutes > 0
              ? day.sleepHours.toStringAsFixed(2)
              : '',
        ];
      } else {
        activityCells = const <dynamic>[];
      }

      if (metrics == null) {
        rows.add(<dynamic>[
          timestampStr,
          raw.weightKg.toStringAsFixed(2),
          impedanceStr,
          '',
          '',
          '',
          '',
          '',
          '',
          '',
          '',
          ...activityCells,
        ]);
      } else {
        rows.add(<dynamic>[
          timestampStr,
          raw.weightKg.toStringAsFixed(2),
          impedanceStr,
          metrics.bmi.toStringAsFixed(2),
          metrics.bodyFatPct.toStringAsFixed(2),
          metrics.muscleMassKg.toStringAsFixed(2),
          metrics.waterPct.toStringAsFixed(2),
          metrics.visceralFat.toStringAsFixed(1),
          metrics.boneMassKg.toStringAsFixed(2),
          metrics.bmrKcal.toStringAsFixed(0),
          hasValidImpedance ? 'false' : 'true',
          ...activityCells,
        ]);
      }
    }

    return Csv(
      fieldDelimiter: ',',
      lineDelimiter: '\r\n',
      addBom: true,
    ).encode(rows);
  }

  /// Writes the CSV report for [items] to a file in the configured directory.
  Future<File> exportToFile({
    required List<MeasurementWithMetrics> items,
    required int userId,
    required DateTime start,
    required DateTime end,
    required String locale,
    Map<String, DailyActivityData>? activityByDay,
    String? fileName,
  }) async {
    try {
      final content = await buildCsvContent(
        items,
        locale: locale,
        activityByDay: activityByDay,
      );
      final dir = await _directoryProvider();
      await dir.create(recursive: true);

      final resolvedName =
          fileName ??
          'xiaomi_scale_user_${userId}_${_formatFileDate(start)}_to_${_formatFileDate(end)}.csv';
      final file = File(p.join(dir.path, resolvedName));
      await file.writeAsBytes(utf8.encode(content), flush: true);
      return file;
    } on ExportException {
      rethrow;
    } catch (e, st) {
      throw ExportException(
        'Failed to export measurements to CSV',
        cause: e,
        stackTrace: st,
      );
    }
  }

  Future<String> _resolveLocale(String locale) async {
    final trimmed = locale.trim();
    final candidate = trimmed.isEmpty ? 'en_US' : trimmed;
    try {
      await initializeDateFormatting(candidate);
      DateFormat.yMd(candidate);
      return candidate;
    } catch (_) {
      await initializeDateFormatting('en_US');
      return 'en_US';
    }
  }

  String _formatFileDate(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y$m$d';
  }
}
