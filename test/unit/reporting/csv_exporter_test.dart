import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:xiaomi_scale_analytics/core/domain/entities/measurement.dart';
import 'package:xiaomi_scale_analytics/core/errors/app_exception.dart';
import 'package:xiaomi_scale_analytics/core/utils/date_locale_utils.dart';
import 'package:xiaomi_scale_analytics/features/reporting/data/csv_exporter.dart';

void main() {
  group('CsvExporter', () {
    late Directory tempDir;
    late CsvExporter exporter;

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('csv_exporter_test_');
      exporter = CsvExporter(directoryProvider: () async => tempDir);
    });

    tearDown(() async {
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    });

    test('prepends UTF-8 BOM and writes explicit headers with units', () async {
      final start = DateTime(2026, 11, 1);
      final end = DateTime(2026, 11, 17);

      final file = await exporter.exportToFile(
        items: const <MeasurementWithMetrics>[],
        userId: 1,
        start: start,
        end: end,
        locale: 'en_US',
      );

      expect(await file.exists(), isTrue);
      final bytes = await file.readAsBytes();
      expect(bytes.length, greaterThanOrEqualTo(3));
      expect(bytes.sublist(0, 3), <int>[0xEF, 0xBB, 0xBF]);

      final rawString = await exporter.buildCsvContent(
        const <MeasurementWithMetrics>[],
        locale: 'en_US',
      );
      expect(rawString.startsWith('\uFEFF'), isTrue);

      final content = utf8.decode(bytes.sublist(3));
      final lines = content.trimRight().split('\r\n');
      expect(lines, hasLength(1));
      expect(
        lines.first,
        'Timestamp,Weight (kg),Impedance (Ohm),BMI,Body Fat (%),Muscle Mass (kg),Water (%),Visceral Fat,Bone Mass (kg),BMR (kcal),Estimated',
      );
    });

    test('exports joined raw and calculated rows including nullable impedance and metrics', () async {
      final ts1 = DateTime(2026, 11, 10, 8, 30);
      final ts2 = DateTime(2026, 11, 11, 9, 15);
      final ts3 = DateTime(2026, 11, 12, 7, 45);

      final items = <MeasurementWithMetrics>[
        MeasurementWithMetrics(
          raw: RawMeasurementData(
            id: 1,
            userId: 1,
            timestamp: ts1,
            weightKg: 72.5,
            impedanceOhm: 510,
            rawHex: '02A6B8E9070B0A081E00',
          ),
          metrics: const CalculatedMetricsData(
            id: 1,
            measurementId: 1,
            bmi: 22.89,
            bodyFatPct: 18.4,
            muscleMassKg: 56.2,
            waterPct: 58.1,
            visceralFat: 7.0,
            boneMassKg: 3.1,
            bmrKcal: 1680,
          ),
        ),
        MeasurementWithMetrics(
          raw: RawMeasurementData(
            id: 2,
            userId: 1,
            timestamp: ts2,
            weightKg: 72.1,
            impedanceOhm: null,
            rawHex: '02A2B8E9070B0B090F00',
          ),
          metrics: const CalculatedMetricsData(
            id: 2,
            measurementId: 2,
            bmi: 22.76,
            bodyFatPct: 19.0,
            muscleMassKg: 55.4,
            waterPct: 57.5,
            visceralFat: 7.0,
            boneMassKg: 3.0,
            bmrKcal: 1665,
          ),
        ),
        MeasurementWithMetrics(
          raw: RawMeasurementData(
            id: 3,
            userId: 1,
            timestamp: ts3,
            weightKg: 71.9,
            impedanceOhm: null,
            rawHex: '02A0B8E9070B0C072D00',
          ),
          metrics: null,
        ),
      ];

      final file = await exporter.exportToFile(
        items: items,
        userId: 1,
        start: DateTime(2026, 11, 10),
        end: DateTime(2026, 11, 12),
        locale: 'en_US',
      );

      final bytes = await file.readAsBytes();
      expect(bytes.sublist(0, 3), <int>[0xEF, 0xBB, 0xBF]);
      final content = utf8.decode(bytes.sublist(3));
      final lines = content.trimRight().split('\r\n');
      expect(lines, hasLength(4));

      await initializeDateFormatting('en_US');
      final expectedTs1 = DateLocaleUtils.formatDateTimeForLocale(ts1, 'en_US');
      final expectedTs2 = DateLocaleUtils.formatDateTimeForLocale(ts2, 'en_US');
      final expectedTs3 = DateLocaleUtils.formatDateTimeForLocale(ts3, 'en_US');

      expect(
        lines[1],
        '$expectedTs1,72.50,510,22.89,18.40,56.20,58.10,7.0,3.10,1680,false',
      );
      expect(
        lines[2],
        '$expectedTs2,72.10,,22.76,19.00,55.40,57.50,7.0,3.00,1665,true',
      );
      expect(
        lines[3],
        '$expectedTs3,71.90,,,,,,,,,' ,
      );
    });

    test('formats dates according to locale (en_US, ru_RU) and falls back safely on unknown locale', () async {
      final ts = DateTime(2026, 11, 17, 14, 5);
      final items = <MeasurementWithMetrics>[
        MeasurementWithMetrics(
          raw: RawMeasurementData(
            userId: 1,
            timestamp: ts,
            weightKg: 70.0,
            rawHex: '00',
          ),
        ),
      ];

      final ruCsv = await exporter.buildCsvContent(items, locale: 'ru_RU');
      await initializeDateFormatting('ru_RU');
      final expectedRuTs = DateLocaleUtils.formatDateTimeForLocale(ts, 'ru_RU');
      expect(ruCsv, contains(expectedRuTs));

      final enCsv = await exporter.buildCsvContent(items, locale: 'en_US');
      await initializeDateFormatting('en_US');
      final expectedEnTs = DateLocaleUtils.formatDateTimeForLocale(ts, 'en_US');
      expect(enCsv, contains(expectedEnTs));

      final fallbackCsv = await exporter.buildCsvContent(
        items,
        locale: 'zz_UNKNOWN_LOCALE',
      );
      expect(fallbackCsv, contains(expectedEnTs));
    });

    test('wraps directory errors in ExportException', () async {
      final failingExporter = CsvExporter(
        directoryProvider: () async => throw const FileSystemException('disk full'),
      );

      await expectLater(
        failingExporter.exportToFile(
          items: const <MeasurementWithMetrics>[],
          userId: 1,
          start: DateTime(2026, 11, 1),
          end: DateTime(2026, 11, 2),
          locale: 'en_US',
        ),
        throwsA(isA<ExportException>()),
      );
    });
  });
}
