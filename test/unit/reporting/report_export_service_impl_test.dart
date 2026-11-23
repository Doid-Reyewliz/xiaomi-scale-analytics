import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:share_plus/share_plus.dart';
import 'package:xiaomi_scale_analytics/core/database/app_database.dart';
import 'package:xiaomi_scale_analytics/core/database/drift_measurement_repository.dart';
import 'package:xiaomi_scale_analytics/core/domain/entities/enums.dart';
import 'package:xiaomi_scale_analytics/core/domain/entities/measurement.dart';
import 'package:xiaomi_scale_analytics/core/domain/entities/user_profile.dart';
import 'package:xiaomi_scale_analytics/core/errors/app_exception.dart';
import 'package:xiaomi_scale_analytics/features/biometrics/data/dart_stats_aggregator.dart';
import 'package:xiaomi_scale_analytics/features/profile/data/drift_user_repository.dart';
import 'package:xiaomi_scale_analytics/features/reporting/data/csv_exporter.dart';
import 'package:xiaomi_scale_analytics/features/reporting/data/pdf_dashboard_generator.dart';
import 'package:xiaomi_scale_analytics/features/reporting/data/report_export_service_impl.dart';
import 'package:xiaomi_scale_analytics/features/reporting/data/share_service.dart';

void main() {
  group('ReportExportServiceImpl', () {
    late AppDatabase db;
    late DriftUserRepository userRepository;
    late DriftMeasurementRepository measurementRepository;
    late Directory tempDir;
    late Directory saveDir;
    late List<ShareParams> capturedShares;
    late ReportExportServiceImpl service;

    setUp(() async {
      db = AppDatabase.inMemory();
      userRepository = DriftUserRepository(db);
      measurementRepository = DriftMeasurementRepository(db);
      tempDir = await Directory.systemTemp.createTemp('report_service_tmp_');
      saveDir = await Directory.systemTemp.createTemp('report_service_save_');
      capturedShares = <ShareParams>[];

      service = ReportExportServiceImpl(
        measurementRepository: measurementRepository,
        userRepository: userRepository,
        csvExporter: CsvExporter(directoryProvider: () async => tempDir),
        pdfDashboardGenerator: PdfDashboardGenerator(
          statsAggregator: const DartStatsAggregator(),
          directoryProvider: () async => tempDir,
        ),
        shareService: ShareService(
          shareHandler: (ShareParams params) async {
            capturedShares.add(params);
            return ShareResult.unavailable;
          },
          saveDirectoryProvider: () async => saveDir,
        ),
      );
    });

    tearDown(() async {
      measurementRepository.dispose();
      await db.close();
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
      if (await saveDir.exists()) {
        await saveDir.delete(recursive: true);
      }
    });

    test('end-to-end CSV export, PDF dashboard generation, share, and save', () async {
      final userId = await userRepository.upsertUser(
        UserProfile(
          name: 'Test User',
          gender: Gender.female,
          birthdate: DateTime(1995, 3, 20),
          heightCm: 168,
          targetWeightKg: 60.0,
        ),
      );

      final t1 = DateTime.utc(2026, 11, 10, 8, 0);
      final t2 = DateTime.utc(2026, 11, 12, 8, 0);

      await measurementRepository.saveMeasurement(
        RawMeasurementData(
          userId: userId,
          timestamp: t1,
          weightKg: 63.5,
          impedanceOhm: 540,
          rawHex: '02A0B8E9070B0A080000',
        ),
        const CalculatedMetricsData(
          bmi: 22.5,
          bodyFatPct: 24.1,
          muscleMassKg: 45.2,
          waterPct: 54.0,
          visceralFat: 5.0,
          boneMassKg: 2.6,
          bmrKcal: 1380,
        ),
      );

      await measurementRepository.saveMeasurement(
        RawMeasurementData(
          userId: userId,
          timestamp: t2,
          weightKg: 63.1,
          impedanceOhm: 535,
          rawHex: '029CB8E9070B0C080000',
        ),
        const CalculatedMetricsData(
          bmi: 22.36,
          bodyFatPct: 23.8,
          muscleMassKg: 45.3,
          waterPct: 54.2,
          visceralFat: 5.0,
          boneMassKg: 2.6,
          bmrKcal: 1376,
        ),
      );

      final start = DateTime.utc(2026, 11, 1);
      final end = DateTime.utc(2026, 11, 17);

      final csvFile = await service.exportCsv(
        userId: userId,
        start: start,
        end: end,
        locale: 'en_US',
      );
      expect(await csvFile.exists(), isTrue);
      final csvBytes = await csvFile.readAsBytes();
      expect(csvBytes.sublist(0, 3), <int>[0xEF, 0xBB, 0xBF]);
      final csvText = utf8.decode(csvBytes);
      expect(csvText, contains('63.50'));
      expect(csvText, contains('63.10'));

      final pdfFile = await service.generatePdfDashboard(
        userId: userId,
        start: start,
        end: end,
        period: ReportPeriod.monthly,
      );
      expect(await pdfFile.exists(), isTrue);
      final pdfBytes = await pdfFile.readAsBytes();
      expect(latin1.decode(pdfBytes.sublist(0, 5)), '%PDF-');

      await service.shareFile(pdfFile, subject: 'Monthly Health Report');
      expect(capturedShares, hasLength(1));
      expect(capturedShares.first.subject, 'Monthly Health Report');
      expect(capturedShares.first.files?.single.path, pdfFile.path);

      final savedPath = await service.saveToFiles(csvFile);
      expect(savedPath, isNotNull);
      final savedFile = File(savedPath!);
      expect(await savedFile.exists(), isTrue);
      expect(savedFile.parent.path, endsWith('exports'));
    });

    test('throws ExportException when end is before start', () async {
      final start = DateTime.utc(2026, 11, 17);
      final end = DateTime.utc(2026, 11, 10);

      await expectLater(
        service.exportCsv(
          userId: 1,
          start: start,
          end: end,
          locale: 'en_US',
        ),
        throwsA(isA<ExportException>()),
      );

      await expectLater(
        service.generatePdfDashboard(
          userId: 1,
          start: start,
          end: end,
          period: ReportPeriod.weekly,
        ),
        throwsA(isA<ExportException>()),
      );
    });

    test('throws ExportException when user does not exist', () async {
      await expectLater(
        service.generatePdfDashboard(
          userId: 999,
          start: DateTime.utc(2026, 11, 1),
          end: DateTime.utc(2026, 11, 17),
          period: ReportPeriod.weekly,
        ),
        throwsA(isA<ExportException>()),
      );
    });

    test('throws ExportException when sharing or saving a missing file', () async {
      final missing = File('${tempDir.path}/does_not_exist.pdf');

      await expectLater(
        service.shareFile(missing),
        throwsA(isA<ExportException>()),
      );

      await expectLater(
        service.saveToFiles(missing),
        throwsA(isA<ExportException>()),
      );
    });
  });
}
