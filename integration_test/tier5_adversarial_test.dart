import 'dart:async';
import 'dart:io';

import 'package:fl_chart/fl_chart.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:xiaomi_scale_analytics/app.dart';
import 'package:xiaomi_scale_analytics/core/database/app_database.dart';
import 'package:xiaomi_scale_analytics/core/domain/entities/entities.dart';
import 'package:xiaomi_scale_analytics/core/domain/providers/core_providers.dart';
import 'package:xiaomi_scale_analytics/core/domain/repositories/ble_scale_data_source.dart';
import 'package:xiaomi_scale_analytics/core/domain/repositories/report_export_service.dart';
import 'package:xiaomi_scale_analytics/core/errors/app_exception.dart';
import 'package:xiaomi_scale_analytics/features/reporting/presentation/providers/export_providers.dart';

import 'helpers/pump_utils.dart';
import 'helpers/seed_fixtures.dart';
import 'helpers/test_app_harness.dart';

class _SlowOrFailingExportService implements ReportExportService {
  _SlowOrFailingExportService({
    this.csvCompleter,
    this.throwOnExport = false,
  });

  final Completer<File>? csvCompleter;
  final bool throwOnExport;
  int csvCalls = 0;
  int pdfCalls = 0;

  @override
  Future<File> exportCsv({
    required int userId,
    required DateTime start,
    required DateTime end,
    required String locale,
  }) async {
    csvCalls++;
    if (throwOnExport) {
      throw const ExportException('Simulated unwritable export directory');
    }
    if (csvCompleter != null) {
      return csvCompleter!.future;
    }
    throw const ExportException('No completer');
  }

  @override
  Future<File> generatePdfDashboard({
    required int userId,
    required DateTime start,
    required DateTime end,
    required ReportPeriod period,
  }) async {
    pdfCalls++;
    if (throwOnExport) {
      throw const ExportException('Simulated PDF write failure');
    }
    throw const ExportException('No completer');
  }

  @override
  Future<String?> saveToFiles(File file) async => null;

  @override
  Future<void> shareFile(File file, {String? subject}) async {}
}

class _SlowStartBleDataSource implements BleScaleDataSource {
  _SlowStartBleDataSource(this._startCompleter);

  final Completer<void> _startCompleter;
  final StreamController<BleConnectionState> _conn =
      StreamController<BleConnectionState>.broadcast();
  final StreamController<BleScaleReading> _readings =
      StreamController<BleScaleReading>.broadcast();

  int startCount = 0;
  int stopCount = 0;

  @override
  Stream<BleConnectionState> get connectionState => _conn.stream;

  @override
  Stream<BleScaleReading> get readings => _readings.stream;

  @override
  Future<void> startScan() async {
    startCount++;
    if (!_conn.isClosed) {
      _conn.add(BleConnectionState.scanning);
    }
    await _startCompleter.future;
  }

  @override
  Future<void> stopScan() async {
    stopCount++;
    if (!_conn.isClosed) {
      _conn.add(BleConnectionState.disconnected);
    }
  }

  @override
  Future<void> dispose() async {
    await _conn.close();
    await _readings.close();
  }
}

void main() {
  group('Tier 5 Adversarial E2E Tests', () {
    testWidgets(
      'ProfileScreen validates empty name, invalid height, negative target weight & DashboardScreen switches active user cleanly',
      (tester) async {
        final harness = await TestAppHarness.create();
        final user1Id = await harness.users.upsertUser(
          SeedFixtures.adultMale(name: 'Alex'),
        );
        final user2Id = await harness.users.upsertUser(
          SeedFixtures.adultFemale(name: 'Elena'),
        );

        // Seed User 1 with BIA measurement + prior week measurement.
        final now = DateTime.now().toUtc();
        final raw1Old = RawMeasurementData(
          userId: user1Id,
          timestamp: now.subtract(const Duration(days: 7)),
          weightKg: 80.0,
          impedanceOhm: 500,
          rawHex: '02A600',
        );
        final u1 = (await harness.users.getUser(user1Id))!;
        await harness.measurements.saveMeasurement(
          raw1Old,
          harness.biometrics.calculate(raw: raw1Old, user: u1),
        );
        final raw1New = RawMeasurementData(
          userId: user1Id,
          timestamp: now.subtract(const Duration(hours: 2)),
          weightKg: 78.5,
          impedanceOhm: 495,
          rawHex: '02A601',
        );
        await harness.measurements.saveMeasurement(
          raw1New,
          harness.biometrics.calculate(raw: raw1New, user: u1),
        );

        // Seed User 2 with a single weight-only (no impedance) measurement.
        final u2 = (await harness.users.getUser(user2Id))!;
        final raw2Only = RawMeasurementData(
          userId: user2Id,
          timestamp: now.subtract(const Duration(hours: 1)),
          weightKg: 61.2,
          impedanceOhm: null,
          rawHex: '02A200',
        );
        await harness.measurements.saveMeasurement(
          raw2Only,
          harness.biometrics.calculate(raw: raw2Only, user: u2),
        );

        await harness.pumpApp(tester);
        await PumpUtils.goToProfile(tester);

        // Open Add Profile dialog and test form validation.
        await tester.tap(find.byTooltip('Add Profile'));
        await PumpUtils.settleBounded(tester);

        await tester.enterText(
          find.byKey(const ValueKey<String>('profile_name_field')),
          '   ',
        );
        await tester.enterText(
          find.byKey(const ValueKey<String>('profile_height_field')),
          '0',
        );
        await tester.enterText(
          find.byKey(const ValueKey<String>('profile_target_weight_field')),
          '-10',
        );
        await tester.tap(
          find.byKey(const ValueKey<String>('profile_save_button')),
        );
        await PumpUtils.settleBounded(tester);

        expect(find.text('Name is required'), findsOneWidget);
        expect(find.text('Enter valid height (50–250 cm)'), findsOneWidget);
        expect(find.text('Enter valid weight (20–300 kg)'), findsOneWidget);

        await tester.tap(find.text('Cancel'));
        await PumpUtils.settleBounded(tester);

        // Switch active user to Elena and verify DashboardScreen updates.
        await tester.tap(find.text('Elena'));
        await PumpUtils.settleBounded(tester);

        await PumpUtils.goToDashboard(tester);
        expect(find.textContaining('61.2'), findsWidgets);
        expect(find.text('Weight-only (estimated BIA)'), findsOneWidget);
        expect(find.text('--'), findsOneWidget);
      },
    );

    testWidgets(
      'ExportScreen handles empty range, start == end single-day export, rapid double-tap, and ExportException feedback',
      (tester) async {
        final harness = await TestAppHarness.create();
        final userId = await harness.users.upsertUser(
          SeedFixtures.adultMale(name: 'Exporter'),
        );
        final user = (await harness.users.getUser(userId))!;

        final targetDay = DateTime.now().toUtc();
        final raw = RawMeasurementData(
          userId: userId,
          timestamp: DateTime.utc(
            targetDay.year,
            targetDay.month,
            targetDay.day,
            9,
            30,
          ),
          weightKg: 74.5,
          impedanceOhm: 500,
          rawHex: '02A600',
        );
        await harness.measurements.saveMeasurement(
          raw,
          harness.biometrics.calculate(raw: raw, user: user),
        );

        await harness.pumpApp(tester);
        await PumpUtils.goToExport(tester);

        // Empty range check: set date range to a past range with 0 measurements.
        harness.container.read(exportProvider.notifier).setDateRange(
              DateTime.utc(2020, 1, 1),
              DateTime.utc(2020, 1, 7),
            );
        await PumpUtils.settleBounded(tester);
        expect(find.text('0'), findsOneWidget);
        expect(find.text('--'), findsOneWidget);

        // Single-day range where start == end (normalized to 00:00:00..23:59:59).
        harness.container.read(exportProvider.notifier).setDateRange(
              targetDay,
              targetDay,
            );
        await PumpUtils.settleBounded(tester);
        expect(find.text('1'), findsOneWidget);
        expect(find.text('74.5 kg'), findsOneWidget);

        // Rapid double-tap on Export CSV with in-flight completer.
        final csvCompleter = Completer<File>();
        final slowService = _SlowOrFailingExportService(
          csvCompleter: csvCompleter,
        );
        final slowHarness = await TestAppHarness.create(
          extraOverrides: [
            reportExportServiceProvider.overrideWithValue(slowService),
          ],
        );
        await slowHarness.users.upsertUser(
          SeedFixtures.adultMale(name: 'SlowUser'),
        );
        await slowHarness.pumpApp(tester);
        await PumpUtils.goToExport(tester);

        final csvBtn = find.byKey(const ValueKey<String>('export_csv_btn'));
        await tester.tap(csvBtn);
        await tester.pump();
        await tester.tap(csvBtn, warnIfMissed: false);
        await tester.pump();
        expect(slowService.csvCalls, 1);

        final outFile = File('${slowHarness.tempDir.path}/double_tap.csv')
          ..writeAsStringSync('header\n');
        csvCompleter.complete(outFile);
        await PumpUtils.settleBounded(tester);
        expect(find.textContaining('CSV exported:'), findsWidgets);

        // ExportException error feedback.
        final failingService = _SlowOrFailingExportService(throwOnExport: true);
        final failHarness = await TestAppHarness.create(
          extraOverrides: [
            reportExportServiceProvider.overrideWithValue(failingService),
          ],
        );
        await failHarness.users.upsertUser(
          SeedFixtures.adultMale(name: 'FailUser'),
        );
        await failHarness.pumpApp(tester);
        await PumpUtils.goToExport(tester);

        await tester.tap(find.byKey(const ValueKey<String>('export_pdf_btn')));
        await PumpUtils.settleBounded(tester);
        expect(find.text('Simulated PDF write failure'), findsWidgets);
      },
    );

    testWidgets(
      'AnalyticsScreen renders 0, 1, and flat-weight fl_chart bounds and handles rapid Weekly/Monthly toggle',
      (tester) async {
        final harness = await TestAppHarness.create();
        final userId = await harness.users.upsertUser(
          SeedFixtures.adultMale(name: 'ChartsUser'),
        );
        final user = (await harness.users.getUser(userId))!;

        await harness.pumpApp(tester);
        await PumpUtils.goToAnalytics(tester);

        // 0 measurements -> empty state without fl_chart crash.
        expect(find.text('No Measurements Yet'), findsOneWidget);

        // 1 measurement -> renders LineChart safely.
        final now = DateTime.now().toUtc();
        final firstRaw = RawMeasurementData(
          userId: userId,
          timestamp: now.subtract(const Duration(days: 5)),
          weightKg: 75.0,
          impedanceOhm: 500,
          rawHex: '02A600',
        );
        await harness.measurements.saveMeasurement(
          firstRaw,
          harness.biometrics.calculate(raw: firstRaw, user: user),
        );
        await PumpUtils.settleBounded(tester);
        expect(find.byType(LineChart), findsWidgets);

        // Flat weights across multiple days (min == max).
        for (var d = 4; d >= 1; d--) {
          final flatRaw = RawMeasurementData(
            userId: userId,
            timestamp: now.subtract(Duration(days: d)),
            weightKg: 75.0,
            impedanceOhm: 500,
            rawHex: '02A60$d',
          );
          await harness.measurements.saveMeasurement(
            flatRaw,
            harness.biometrics.calculate(raw: flatRaw, user: user),
          );
        }
        await PumpUtils.settleBounded(tester);
        expect(find.byType(LineChart), findsWidgets);

        // Rapid Weekly / Monthly toggle.
        for (var i = 0; i < 4; i++) {
          await tester.tap(find.text('Monthly'));
          await tester.pump(const Duration(milliseconds: 20));
          await tester.tap(find.text('Weekly'));
          await tester.pump(const Duration(milliseconds: 20));
        }
        await PumpUtils.settleBounded(tester);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'LiveCaptureScreen handles rapid mid-scan tab switch and widget teardown without StateError or leaked timers',
      (tester) async {
        final startCompleter = Completer<void>();
        final slowBle = _SlowStartBleDataSource(startCompleter);
        final db = AppDatabase.inMemory();

        final container = ProviderContainer(
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
            bleScaleDataSourceProvider.overrideWithValue(slowBle),
          ],
        );
        addTearDown(() async {
          await slowBle.dispose();
          container.dispose();
          await db.close();
        });

        await container.read(userRepositoryProvider).upsertUser(
              SeedFixtures.adultMale(name: 'ScannerUser'),
            );

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: const XiaomiScaleApp(),
          ),
        );
        await PumpUtils.settleBounded(tester);
        await PumpUtils.goToLiveCapture(tester);
        expect(slowBle.startCount, 1);

        // Switch away while startScan() is still awaiting startCompleter.
        await PumpUtils.goToDashboard(tester);
        expect(slowBle.stopCount, 1);

        // Complete startScan() after navigating away; LiveCaptureScreen should
        // stopScan cleanly so no native scan leaks.
        startCompleter.complete();
        await PumpUtils.settleBounded(tester);
        expect(slowBle.stopCount, greaterThanOrEqualTo(2));
        expect(tester.takeException(), isNull);

        // Unmount app cleanly.
        await tester.pumpWidget(const SizedBox.shrink());
        await PumpUtils.settleBounded(tester);
        expect(tester.takeException(), isNull);
      },
    );
  });
}
