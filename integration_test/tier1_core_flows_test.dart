import 'package:fl_chart/fl_chart.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:xiaomi_scale_analytics/core/domain/entities/entities.dart';

import 'helpers/pump_utils.dart';
import 'helpers/seed_fixtures.dart';
import 'helpers/test_app_harness.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  group('Tier 1: Core Happy-Path Flows (F1-F15)', () {
    testWidgets('T1-F1: App boots with Material 3 theme and navigates all routes',
        (tester) async {
      final harness = await TestAppHarness.create();
      await harness.pumpApp(tester);

      expect(find.byType(MaterialApp), findsOneWidget);
      final materialApp = tester.widget<MaterialApp>(find.byType(MaterialApp));
      expect(materialApp.theme?.useMaterial3, isTrue);

      await PumpUtils.goToLiveCapture(tester);
      expect(tester.takeException(), isNull);

      await PumpUtils.goToDashboard(tester);
      expect(tester.takeException(), isNull);

      await PumpUtils.goToAnalytics(tester);
      expect(tester.takeException(), isNull);

      await PumpUtils.goToExport(tester);
      expect(tester.takeException(), isNull);

      await PumpUtils.goToProfile(tester);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
        'T1-F2/F3: DB schema, PRAGMA foreign_keys, ACID save, watchLatest, and JSON backup round-trip',
        (tester) async {
      final harness = await TestAppHarness.create();

      // Verify PRAGMA foreign_keys = ON
      final fkRows =
          await harness.database.customSelect('PRAGMA foreign_keys').get();
      expect(fkRows.single.data.values.first, 1);

      // Upsert user and verify watchUsers / getUser
      final userId = await harness.users.upsertUser(SeedFixtures.adultMale());
      expect(userId, greaterThan(0));
      final loadedUser = await harness.users.getUser(userId);
      expect(loadedUser, isNotNull);
      expect(loadedUser!.name, 'Alex');

      final latestEvents = <MeasurementWithMetrics?>[];
      final sub = harness.measurements.watchLatest(userId).listen(
        latestEvents.add,
      );
      addTearDown(sub.cancel);

      // Compute biometrics & save atomically
      final raw = RawMeasurementData(
        userId: userId,
        timestamp: SeedFixtures.baseDate,
        weightKg: 76.4,
        impedanceOhm: 502,
        rawHex: '0222EA070B01080000F601B83B',
      );
      final metrics = harness.biometrics.calculate(raw: raw, user: loadedUser);
      expect(metrics.bmi, inInclusiveRange(15.0, 40.0));
      expect(metrics.bodyFatPct, isNotNull);
      expect(metrics.muscleMassKg, isNotNull);
      expect(metrics.waterPct, isNotNull);
      expect(metrics.visceralFat, inInclusiveRange(1, 50));
      expect(metrics.boneMassKg, isNotNull);
      expect(metrics.bmrKcal, greaterThan(1000));

      final measurementId =
          await harness.measurements.saveMeasurement(raw, metrics);
      expect(measurementId, greaterThan(0));

      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(latestEvents.whereType<MeasurementWithMetrics>(), isNotEmpty);

      final rangeResults = await harness.measurements.getInRange(
        userId,
        SeedFixtures.baseDate.subtract(const Duration(days: 1)),
        SeedFixtures.baseDate.add(const Duration(days: 1)),
      );
      expect(rangeResults, hasLength(1));
      expect(rangeResults.first.raw.weightKg, closeTo(76.4, 0.01));

      // Export JSON backup & restore into fresh harness
      final backupPath = '${harness.tempDir.path}/backup.json';
      final backupFile = await harness.backup.exportJsonBackup(
        targetPath: backupPath,
      );
      expect(backupFile.existsSync(), isTrue);
      expect(backupFile.lengthSync(), greaterThan(20));

      final freshHarness = await TestAppHarness.create();
      await freshHarness.backup.restoreFromJsonBackup(backupFile);
      final restoredUsers = await freshHarness.users.watchUsers().first;
      expect(restoredUsers, hasLength(1));
      expect(restoredUsers.first.name, 'Alex');

      final restoredMeasurements = await freshHarness.measurements.getInRange(
        restoredUsers.first.id!,
        SeedFixtures.baseDate.subtract(const Duration(days: 1)),
        SeedFixtures.baseDate.add(const Duration(days: 1)),
      );
      expect(restoredMeasurements, hasLength(1));
      expect(restoredMeasurements.first.raw.weightKg, closeTo(76.4, 0.01));
    });

    testWidgets(
        'T1-F4/F5/F8: Live Capture BLE scan, intermediate states, 0x181B & 0x181D persistence, and stopScan',
        (tester) async {
      final harness = await TestAppHarness.create();
      final userId = await harness.users.upsertUser(SeedFixtures.adultMale());
      await harness.pumpApp(tester);

      await PumpUtils.goToLiveCapture(tester);
      expect(harness.bleDataSource.scanStartCount, greaterThanOrEqualTo(1));

      // Intermediate unstabilized reading updates UI without writing to DB
      harness.bleDataSource.emitConnectionState(BleConnectionState.connected);
      harness.bleDataSource.emitReading(
        SeedFixtures.biaReading(
          weightKg: 75.9,
          isStabilized: false,
          isImpedanceCompleted: false,
          timestamp: SeedFixtures.baseDate,
        ),
      );
      await PumpUtils.pumpBounded(tester, frames: 8);
      expect(PumpUtils.textContaining('75.9'), findsWidgets);
      var saved = await harness.measurements.getInRange(
        userId,
        SeedFixtures.baseDate.subtract(const Duration(hours: 1)),
        SeedFixtures.baseDate.add(const Duration(hours: 1)),
      );
      expect(saved, isEmpty);

      // Emit full 0x181B weighing sequence
      await harness.bleDataSource.emitWeighingSequence(
        finalWeightKg: 75.2,
        impedanceOhm: 498,
        timestamp: SeedFixtures.baseDate,
      );
      await PumpUtils.pumpBounded(tester, frames: 15);

      // Live weight should be visible on screen
      expect(PumpUtils.textContaining('75.2'), findsWidgets);

      // Measurement should be persisted once in DB with exact timestamp
      saved = await harness.measurements.getInRange(
        userId,
        SeedFixtures.baseDate.subtract(const Duration(hours: 1)),
        SeedFixtures.baseDate.add(const Duration(hours: 1)),
      );
      expect(saved, hasLength(1));
      expect(saved.first.raw.weightKg, closeTo(75.2, 0.01));
      expect(saved.first.raw.impedanceOhm, 498);
      expect(saved.first.raw.timestamp, SeedFixtures.baseDate);

      // Step off scale, then emit 0x181D weight-only reading (T1-F4-02)
      harness.bleDataSource.emitReading(
        SeedFixtures.weightRemovedEvent(
          timestamp: SeedFixtures.baseDate.add(const Duration(seconds: 5)),
        ),
      );
      await PumpUtils.pumpBounded(tester, frames: 6);

      final t2 = SeedFixtures.baseDate.add(const Duration(minutes: 2));
      harness.bleDataSource.emitReading(
        SeedFixtures.weightOnlyReading(weightKg: 73.8, timestamp: t2),
      );
      await PumpUtils.pumpBounded(tester, frames: 15);

      saved = await harness.measurements.getInRange(
        userId,
        SeedFixtures.baseDate.subtract(const Duration(hours: 1)),
        t2.add(const Duration(hours: 1)),
      );
      expect(saved, hasLength(2));
      final weightOnlyRow = saved.last;
      expect(weightOnlyRow.raw.weightKg, closeTo(73.8, 0.01));
      expect(weightOnlyRow.raw.impedanceOhm, isNull);
      expect(weightOnlyRow.raw.timestamp, t2);
      expect(weightOnlyRow.metrics?.bmi.isFinite, isTrue);

      // Navigating away stops scan cleanly
      await PumpUtils.goToDashboard(tester);
      expect(harness.bleDataSource.scanStopCount, greaterThanOrEqualTo(1));
      expect(PumpUtils.textContaining('73.8'), findsWidgets);
    });

    testWidgets(
        'T1-F6/F7: Biometrics norms, male vs female BMR, 7d/30d SMA, median, weekly/monthly stats & EWMA',
        (tester) async {
      final harness = await TestAppHarness.create();
      final male = SeedFixtures.adultMale(id: 1);
      final female = SeedFixtures.adultFemale(id: 2);

      final rawSame = RawMeasurementData(
        userId: 1,
        timestamp: SeedFixtures.baseDate,
        weightKg: 70.0,
        impedanceOhm: 500,
        rawHex: '0222',
      );
      final maleMetrics = harness.biometrics.calculate(raw: rawSame, user: male);
      final femaleMetrics = harness.biometrics.calculate(
        raw: rawSame.copyWith(userId: 2),
        user: female,
      );

      expect(maleMetrics.bmrKcal, greaterThan(femaleMetrics.bmrKcal));
      final bmiNorm = harness.biometrics.evaluateNorm(
        MetricType.bmi,
        maleMetrics.bmi,
        male,
      );
      expect(bmiNorm, NormStatus.normal);

      // Higher impedance produces higher bodyFatPct and lower muscleMassKg
      final lowImp = harness.biometrics.calculate(
        raw: rawSame.copyWith(impedanceOhm: 420),
        user: male,
      );
      final highImp = harness.biometrics.calculate(
        raw: rawSame.copyWith(impedanceOhm: 620),
        user: male,
      );
      expect(highImp.bodyFatPct, greaterThan(lowImp.bodyFatPct));
      expect(highImp.muscleMassKg, lessThan(lowImp.muscleMassKg));

      // StatsAggregator checks with numerical SMA accuracy
      final series30 = SeedFixtures.thirtyDaySeriesWithWaterNoise(userId: 1);
      final sma7 = harness.stats.computeMovingAverage(series30, windowDays: 7);
      final sma30 = harness.stats.computeMovingAverage(series30, windowDays: 30);
      expect(sma7, hasLength(30));
      expect(sma30, hasLength(30));
      expect(sma7.first.movingAvgKg, closeTo(series30.first.weightKg, 0.001));
      final expectedDay6Sma7 =
          series30.take(7).map((r) => r.weightKg).reduce((a, b) => a + b) / 7.0;
      expect(sma7[6].movingAvgKg, closeTo(expectedDay6Sma7, 0.01));
      final expectedDay29Sma30 =
          series30.map((r) => r.weightKg).reduce((a, b) => a + b) / 30.0;
      expect(sma30[29].movingAvgKg, closeTo(expectedDay29Sma30, 0.01));

      expect(harness.stats.computeMedian([10.0, 30.0, 20.0]), closeTo(20.0, 0.001));
      expect(
        harness.stats.computeMedian([10.0, 40.0, 20.0, 30.0]),
        closeTo(25.0, 0.001),
      );

      final items = series30
          .map(
            (r) => MeasurementWithMetrics(
              raw: r,
              metrics: harness.biometrics.calculate(raw: r, user: male),
            ),
          )
          .toList();

      final week1 = harness.stats.computeWeeklyStat(
        items.sublist(0, 7),
        periodStart: SeedFixtures.baseDate,
      );
      final week2 = harness.stats.computeWeeklyStat(
        items.sublist(7, 14),
        periodStart: SeedFixtures.baseDate.add(const Duration(days: 7)),
        previousWeek: week1,
      );
      expect(week1.measurementCount, 7);
      expect(week2.deltaFromPrevWeekKg, isNotNull);
      expect(
        week2.deltaFromPrevWeekKg!,
        closeTo(week2.avgWeightKg - week1.avgWeightKg, 0.05),
      );

      final monthly = harness.stats.computeMonthlyStat(
        items,
        periodStart: SeedFixtures.baseDate,
        user: male,
      );
      expect(monthly.goalAchievementPct, isNotNull);

      final ewma = harness.stats.computeEwmaTrend(items, tauDays: 5.0);
      expect(ewma, hasLength(30));

      final insights = harness.stats.generateInsights(items, male);
      expect(insights, isNotEmpty);
    });

    testWidgets(
        'T1-F9/F10: Dashboard metrics/norms and Analytics fl_chart Weekly/Monthly toggle',
        (tester) async {
      final harness = await TestAppHarness.create();
      final user = SeedFixtures.adultMale();
      final userId = await harness.users.upsertUser(user);
      final savedUser = (await harness.users.getUser(userId))!;

      for (final raw in SeedFixtures.thirtyDaySeriesWithWaterNoise(
        userId: userId,
      )) {
        final metrics = harness.biometrics.calculate(raw: raw, user: savedUser);
        await harness.measurements.saveMeasurement(raw, metrics);
      }

      await harness.pumpApp(tester);
      await PumpUtils.goToDashboard(tester);
      expect(tester.takeException(), isNull);
      expect(PumpUtils.textContaining('BMI'), findsWidgets);
      expect(PumpUtils.textContaining('Fat'), findsWidgets);
      expect(PumpUtils.textContaining('Muscle'), findsWidgets);
      expect(PumpUtils.textContaining('Water'), findsWidgets);
      expect(PumpUtils.textContaining('Visceral'), findsWidgets);
      expect(PumpUtils.textContaining('Bone'), findsWidgets);
      expect(PumpUtils.textContaining('BMR'), findsWidgets);

      await PumpUtils.goToAnalytics(tester);
      expect(find.byType(LineChart), findsWidgets);
      // Toggle Weekly / Monthly view if present
      final monthlyToggle = PumpUtils.textContaining('Monthly');
      if (monthlyToggle.evaluate().isNotEmpty) {
        await tester.tap(monthlyToggle.first);
        await PumpUtils.settleBounded(tester);
      }
      final weeklyToggle = PumpUtils.textContaining('Weekly');
      if (weeklyToggle.evaluate().isNotEmpty) {
        await tester.tap(weeklyToggle.first);
        await PumpUtils.settleBounded(tester);
      }
      expect(tester.takeException(), isNull);

      // Profile screen smoke check
      await PumpUtils.goToProfile(tester);
      expect(PumpUtils.textContaining('Alex'), findsWidgets);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
        'T1-F11/F12/F13/F14: Export CSV (UTF-8 BOM + locale), 1-page PDF (%PDF- + /Count 1), and Share',
        (tester) async {
      final harness = await TestAppHarness.create();
      final user = SeedFixtures.adultMale();
      final userId = await harness.users.upsertUser(user);
      final savedUser = (await harness.users.getUser(userId))!;

      for (final raw in SeedFixtures.sevenDaySeries(userId: userId)) {
        final metrics = harness.biometrics.calculate(raw: raw, user: savedUser);
        await harness.measurements.saveMeasurement(raw, metrics);
      }

      final start = SeedFixtures.baseDate;
      final end = SeedFixtures.baseDate.add(const Duration(days: 7));

      // CSV export (en_US) with unit headers & locale dates
      final csvFile = await harness.reporting.exportCsv(
        userId: userId,
        start: start,
        end: end,
        locale: 'en_US',
      );
      expect(csvFile.existsSync(), isTrue);
      final csvBytes = await csvFile.readAsBytes();
      // UTF-8 BOM check: 0xEF, 0xBB, 0xBF
      expect(csvBytes.sublist(0, 3), equals(<int>[0xEF, 0xBB, 0xBF]));
      final csvText = await csvFile.readAsString();
      final headerLine = csvText.split('\n').first;
      expect(headerLine, contains('kg'));
      expect(headerLine, contains('%'));
      expect(headerLine, contains('kcal'));
      expect(csvText.trim().split('\n').length, greaterThanOrEqualTo(8));

      // Locale formatting comparison (en_US vs ru_RU)
      final csvRuFile = await harness.reporting.exportCsv(
        userId: userId,
        start: start,
        end: end,
        locale: 'ru_RU',
      );
      final csvRuText = await csvRuFile.readAsString();
      expect(csvRuText, isNot(equals(csvText)));

      // PDF export
      final pdfFile = await harness.reporting.generatePdfDashboard(
        userId: userId,
        start: start,
        end: end,
        period: ReportPeriod.weekly,
      );
      expect(pdfFile.existsSync(), isTrue);
      final pdfBytes = await pdfFile.readAsBytes();
      expect(String.fromCharCodes(pdfBytes.take(5)), '%PDF-');
      final pdfContent = String.fromCharCodes(pdfBytes);
      expect(pdfContent, matches(RegExp(r'/Count\s+1\b')));

      // Share integration & subject verification
      await harness.reporting.shareFile(
        pdfFile,
        subject: 'Weekly Body Composition Report',
      );
      expect(harness.recordedShareCalls, isNotEmpty);
      expect(
        harness.recordedShareCalls.last.arguments.toString(),
        contains('Weekly Body Composition Report'),
      );

      // Save-to-files integration
      final savedPath = await harness.reporting.saveToFiles(pdfFile);
      expect(savedPath, isNotNull);
      expect(savedPath, isNotEmpty);

      // Export UI check: presets & export buttons
      await harness.pumpApp(tester);
      await PumpUtils.goToExport(tester);
      expect(PumpUtils.textContaining('CSV'), findsWidgets);
      expect(PumpUtils.textContaining('PDF'), findsWidgets);
      expect(tester.takeException(), isNull);
    });
  });
}
