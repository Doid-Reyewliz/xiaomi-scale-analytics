import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:xiaomi_scale_analytics/core/domain/entities/entities.dart';

import 'helpers/pump_utils.dart';
import 'helpers/seed_fixtures.dart';
import 'helpers/test_app_harness.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  group('Tier 4: Real-World Application Scenarios (T4-01 to T4-05)', () {
    testWidgets('T4-01: 30-Day Weight-Loss Journey with Water Fluctuations',
        (tester) async {
      final harness = await TestAppHarness.create();
      final userId = await harness.users.upsertUser(
        SeedFixtures.adultMale(targetWeightKg: 74.0),
      );
      final user = (await harness.users.getUser(userId))!;

      for (final raw in SeedFixtures.thirtyDaySeriesWithWaterNoise(
        userId: userId,
        startWeightKg: 80.0,
        dailyFatLossKg: 0.1,
      )) {
        final metrics = harness.biometrics.calculate(raw: raw, user: user);
        await harness.measurements.saveMeasurement(raw, metrics);
      }

      // Day 31 live BLE weigh-in
      await harness.pumpApp(tester);
      await PumpUtils.goToLiveCapture(tester);
      final day31 = SeedFixtures.baseDate.add(const Duration(days: 30));
      await harness.bleDataSource.emitWeighingSequence(
        finalWeightKg: 76.9,
        impedanceOhm: 492,
        timestamp: day31,
      );
      await PumpUtils.pumpBounded(tester, frames: 15);

      final items = await harness.measurements.getInRange(
        userId,
        SeedFixtures.baseDate.subtract(const Duration(days: 1)),
        day31.add(const Duration(days: 1)),
      );
      expect(items, hasLength(31));

      // Verify EWMA smoothing & insights (smaller max day-to-day delta than raw weights)
      final ewma = harness.stats.computeEwmaTrend(items, tauDays: 5.0);
      expect(ewma, hasLength(31));
      expect(ewma.last.ewmaWeightKg, lessThan(ewma.first.ewmaWeightKg));
      double maxRawDelta = 0.0;
      double maxEwmaDelta = 0.0;
      for (var i = 1; i < ewma.length; i++) {
        final rawDelta = (ewma[i].rawWeightKg - ewma[i - 1].rawWeightKg).abs();
        final ewmaDelta = (ewma[i].ewmaWeightKg - ewma[i - 1].ewmaWeightKg).abs();
        if (rawDelta > maxRawDelta) maxRawDelta = rawDelta;
        if (ewmaDelta > maxEwmaDelta) maxEwmaDelta = ewmaDelta;
      }
      expect(maxEwmaDelta, lessThan(maxRawDelta));
      expect(harness.stats.generateInsights(items, user), isNotEmpty);

      // Analytics UI renders cleanly
      await PumpUtils.goToAnalytics(tester);
      expect(find.byType(LineChart), findsWidgets);

      // Export Monthly PDF & localized CSV
      final pdf = await harness.reporting.generatePdfDashboard(
        userId: userId,
        start: SeedFixtures.baseDate,
        end: day31,
        period: ReportPeriod.monthly,
      );
      final csv = await harness.reporting.exportCsv(
        userId: userId,
        start: SeedFixtures.baseDate,
        end: day31,
        locale: 'en_US',
      );
      expect(pdf.existsSync(), isTrue);
      expect(csv.existsSync(), isTrue);
    });

    testWidgets('T4-02: Multi-User Household Isolation', (tester) async {
      final harness = await TestAppHarness.create();
      final alexId = await harness.users.upsertUser(
        SeedFixtures.adultMale(name: 'Alex'),
      );
      final elenaId = await harness.users.upsertUser(
        SeedFixtures.adultFemale(name: 'Elena'),
      );
      final alex = (await harness.users.getUser(alexId))!;
      final elena = (await harness.users.getUser(elenaId))!;

      for (final raw in SeedFixtures.sevenDaySeries(
        userId: alexId,
        startWeightKg: 82.0,
      )) {
        await harness.measurements.saveMeasurement(
          raw,
          harness.biometrics.calculate(raw: raw, user: alex),
        );
      }

      for (final raw in SeedFixtures.sevenDaySeries(
        userId: elenaId,
        startWeightKg: 59.0,
      )) {
        await harness.measurements.saveMeasurement(
          raw,
          harness.biometrics.calculate(raw: raw, user: elena),
        );
      }

      final start = SeedFixtures.baseDate.subtract(const Duration(days: 1));
      final end = SeedFixtures.baseDate.add(const Duration(days: 10));

      final alexRows = await harness.measurements.getInRange(alexId, start, end);
      final elenaRows =
          await harness.measurements.getInRange(elenaId, start, end);
      expect(alexRows, hasLength(7));
      expect(elenaRows, hasLength(7));
      expect(alexRows.every((r) => r.raw.userId == alexId), isTrue);
      expect(elenaRows.every((r) => r.raw.userId == elenaId), isTrue);

      // CSV export for Elena must not contain Alex's 82kg measurements
      final elenaCsv = await harness.reporting.exportCsv(
        userId: elenaId,
        start: start,
        end: end,
        locale: 'en_US',
      );
      final csvText = await elenaCsv.readAsString();
      expect(csvText, isNot(contains('82.0')));
    });

    testWidgets(
        'T4-03: Mixed History — Weight-Only (0x181D) Followed by BIA (0x181B)',
        (tester) async {
      final harness = await TestAppHarness.create();
      final userId = await harness.users.upsertUser(SeedFixtures.adultMale());
      final user = (await harness.users.getUser(userId))!;

      // 4 days of 0x181D weight-only measurements
      for (var i = 0; i < 4; i++) {
        final ts = SeedFixtures.baseDate.add(Duration(days: i));
        final raw = SeedFixtures.sevenDaySeries(userId: userId)[i]
            .copyWith(clearImpedance: true, timestamp: ts);
        expect(raw.impedanceOhm, isNull);
        final metrics = harness.biometrics.calculate(raw: raw, user: user);
        await harness.measurements.saveMeasurement(raw, metrics);
      }

      // 3 days of 0x181B BIA measurements
      for (var i = 4; i < 7; i++) {
        final ts = SeedFixtures.baseDate.add(Duration(days: i));
        final raw = SeedFixtures.sevenDaySeries(userId: userId)[i]
            .copyWith(impedanceOhm: 500 + i, timestamp: ts);
        final metrics = harness.biometrics.calculate(raw: raw, user: user);
        await harness.measurements.saveMeasurement(raw, metrics);
      }

      final mixedRows = await harness.measurements.getInRange(
        userId,
        SeedFixtures.baseDate.subtract(const Duration(hours: 1)),
        SeedFixtures.baseDate.add(const Duration(days: 7)),
      );
      expect(mixedRows, hasLength(7));
      expect(mixedRows.take(4).every((r) => r.raw.impedanceOhm == null), isTrue);
      expect(mixedRows.skip(4).every((r) => r.raw.impedanceOhm != null), isTrue);

      await harness.pumpApp(tester);
      await PumpUtils.goToDashboard(tester);
      expect(tester.takeException(), isNull);

      await PumpUtils.goToAnalytics(tester);
      expect(find.byType(LineChart), findsWidgets);
      expect(tester.takeException(), isNull);

      final start = SeedFixtures.baseDate;
      final end = SeedFixtures.baseDate.add(const Duration(days: 7));
      final pdf = await harness.reporting.generatePdfDashboard(
        userId: userId,
        start: start,
        end: end,
        period: ReportPeriod.weekly,
      );
      expect(
        String.fromCharCodes(await pdf.readAsBytes()),
        matches(RegExp(r'/Count\s+1\b')),
      );
    });

    testWidgets('T4-04: Flaky BLE Hardware Recovery & Leak-Free Session',
        (tester) async {
      final harness = await TestAppHarness.create();
      final userId = await harness.users.upsertUser(SeedFixtures.adultMale());

      await harness.pumpApp(tester);
      await PumpUtils.goToLiveCapture(tester);

      // Emit unstabilized value then disconnect with BLE error mid-weighing
      harness.bleDataSource.emitConnectionState(BleConnectionState.connected);
      harness.bleDataSource.emitReading(
        SeedFixtures.biaReading(
          weightKg: 76.1,
          isStabilized: false,
          isImpedanceCompleted: false,
        ),
      );
      await PumpUtils.pumpBounded(tester);

      harness.bleDataSource.emitError(StateError('GATT_ERROR 133'));
      await PumpUtils.pumpBounded(tester);
      expect(tester.takeException(), isNull);

      // Reconnect and complete full stabilized + impedance reading
      await harness.bleDataSource.emitWeighingSequence(
        finalWeightKg: 76.0,
        impedanceOhm: 504,
        timestamp: SeedFixtures.baseDate,
      );
      await PumpUtils.pumpBounded(tester, frames: 15);

      final saved = await harness.measurements.getInRange(
        userId,
        SeedFixtures.baseDate.subtract(const Duration(hours: 1)),
        SeedFixtures.baseDate.add(const Duration(hours: 1)),
      );
      expect(saved, hasLength(1));

      await PumpUtils.goToDashboard(tester);
      expect(harness.bleDataSource.scanStopCount, greaterThanOrEqualTo(1));
      expect(PumpUtils.textContaining('76.0'), findsWidgets);
    });

    testWidgets('T4-05: Offline Device Migration & Weekly Doctor Report Share',
        (tester) async {
      final harness = await TestAppHarness.create();
      final userId = await harness.users.upsertUser(SeedFixtures.adultMale());
      final user = (await harness.users.getUser(userId))!;

      for (var i = 0; i < 14; i++) {
        final raw = SeedFixtures.thirtyDaySeriesWithWaterNoise(
          userId: userId,
        )[i];
        await harness.measurements.saveMeasurement(
          raw,
          harness.biometrics.calculate(raw: raw, user: user),
        );
      }

      final backupFile = await harness.backup.exportJsonBackup(
        targetPath: '${harness.tempDir.path}/migration.json',
      );

      // Restore into fresh in-memory DB
      final newDevice = await TestAppHarness.create();
      await newDevice.backup.restoreFromJsonBackup(backupFile);

      final restoredUsers = await newDevice.users.watchUsers().first;
      expect(restoredUsers, hasLength(1));
      final restoredId = restoredUsers.first.id!;

      final items = await newDevice.measurements.getInRange(
        restoredId,
        SeedFixtures.baseDate.subtract(const Duration(days: 1)),
        SeedFixtures.baseDate.add(const Duration(days: 15)),
      );
      expect(items, hasLength(14));

      final List<MeasurementWithMetrics> week1Items = items.sublist(0, 7);
      final List<MeasurementWithMetrics> week2Items = items.sublist(7, 14);
      final w1 = newDevice.stats.computeWeeklyStat(
        week1Items,
        periodStart: SeedFixtures.baseDate,
      );
      final w2 = newDevice.stats.computeWeeklyStat(
        week2Items,
        periodStart: SeedFixtures.baseDate.add(const Duration(days: 7)),
        previousWeek: w1,
      );
      expect(w2.deltaFromPrevWeekKg, isNotNull);

      final weekStart = SeedFixtures.baseDate.add(const Duration(days: 7));
      final weekEnd = SeedFixtures.baseDate.add(const Duration(days: 14));
      final weeklyPdf = await newDevice.reporting.generatePdfDashboard(
        userId: restoredId,
        start: weekStart,
        end: weekEnd,
        period: ReportPeriod.weekly,
      );
      final weeklyCsv = await newDevice.reporting.exportCsv(
        userId: restoredId,
        start: weekStart,
        end: weekEnd,
        locale: 'en_US',
      );

      await newDevice.reporting.shareFile(
        weeklyPdf,
        subject: 'Weekly Doctor Summary',
      );
      await newDevice.reporting.shareFile(
        weeklyCsv,
        subject: 'Weekly Measurements CSV',
      );
      expect(newDevice.recordedShareCalls, hasLength(2));
      expect(
        newDevice.recordedShareCalls[0].arguments.toString(),
        contains('Weekly Doctor Summary'),
      );
      expect(
        newDevice.recordedShareCalls[1].arguments.toString(),
        contains('Weekly Measurements CSV'),
      );
    });
  });
}
