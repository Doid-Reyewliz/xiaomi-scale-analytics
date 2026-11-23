import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:xiaomi_scale_analytics/core/domain/entities/enums.dart';
import 'package:xiaomi_scale_analytics/core/domain/entities/measurement.dart';
import 'package:xiaomi_scale_analytics/core/domain/entities/user_profile.dart';
import 'package:xiaomi_scale_analytics/core/errors/app_exception.dart';
import 'package:xiaomi_scale_analytics/features/biometrics/data/dart_stats_aggregator.dart';
import 'package:xiaomi_scale_analytics/features/reporting/data/pdf_dashboard_generator.dart';

void main() {
  group('PdfDashboardGenerator', () {
    late Directory tempDir;
    late PdfDashboardGenerator generator;

    final user = UserProfile(
      id: 1,
      name: 'Alex Ivanov',
      gender: Gender.male,
      birthdate: DateTime(1992, 5, 10),
      heightCm: 178,
      targetWeightKg: 72.0,
    );

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('pdf_generator_test_');
      generator = PdfDashboardGenerator(
        statsAggregator: const DartStatsAggregator(),
        directoryProvider: () async => tempDir,
      );
    });

    tearDown(() async {
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    });

    int countPdfPages(List<int> bytes) {
      final raw = latin1.decode(bytes, allowInvalid: true);
      return RegExp(r'/Type\s*/Page\b(?!s)').allMatches(raw).length;
    }

    List<MeasurementWithMetrics> buildSeries(int count) {
      final base = DateTime(2026, 10, 1, 8, 0);
      return List<MeasurementWithMetrics>.generate(count, (int i) {
        final weight = 76.0 - (i * 0.08) + ((i % 3) - 1) * 0.25;
        return MeasurementWithMetrics(
          raw: RawMeasurementData(
            id: i + 1,
            userId: 1,
            timestamp: base.add(Duration(days: i)),
            weightKg: weight,
            impedanceOhm: 500 + (i % 15),
            rawHex: '02A6B8E9070A01080000',
          ),
          metrics: CalculatedMetricsData(
            id: i + 1,
            measurementId: i + 1,
            bmi: weight / (1.78 * 1.78),
            bodyFatPct: 20.0 - (i * 0.05),
            muscleMassKg: 55.0 + (i * 0.02),
            waterPct: 57.0 + (i % 4) * 0.5,
            visceralFat: 8.0,
            boneMassKg: 3.1,
            bmrKcal: 1700,
          ),
        );
      });
    }

    for (final period in ReportPeriod.values) {
      for (final count in <int>[0, 1, 20, 50]) {
        test('generates single-page valid PDF for $count points (${period.name})', () async {
          final items = buildSeries(count);
          final start = DateTime(2026, 10, 1);
          final end = DateTime(2026, 11, 20);

          final file = await generator.generateDashboard(
            user: user,
            items: items,
            start: start,
            end: end,
            period: period,
          );

          expect(await file.exists(), isTrue);
          final bytes = await file.readAsBytes();
          expect(bytes.length, greaterThan(100));
          expect(latin1.decode(bytes.sublist(0, 5)), '%PDF-');
          expect(countPdfPages(bytes), 1);
        });
      }
    }

    test('handles non-ASCII user names safely without crashing', () async {
      final unicodeUser = user.copyWith(name: 'Алексей 🚀');
      final file = await generator.generateDashboard(
        user: unicodeUser,
        items: buildSeries(5),
        start: DateTime(2026, 10, 1),
        end: DateTime(2026, 10, 10),
        period: ReportPeriod.weekly,
      );

      expect(await file.exists(), isTrue);
      final bytes = await file.readAsBytes();
      expect(latin1.decode(bytes.sublist(0, 5)), '%PDF-');
      expect(countPdfPages(bytes), 1);
    });

    test('wraps directory errors in ExportException', () async {
      final failingGenerator = PdfDashboardGenerator(
        statsAggregator: const DartStatsAggregator(),
        directoryProvider: () async => throw const FileSystemException('no permission'),
      );

      await expectLater(
        failingGenerator.generateDashboard(
          user: user,
          items: const <MeasurementWithMetrics>[],
          start: DateTime(2026, 10, 1),
          end: DateTime(2026, 10, 7),
          period: ReportPeriod.weekly,
        ),
        throwsA(isA<ExportException>()),
      );
    });
  });
}
