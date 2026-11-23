import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:xiaomi_scale_analytics/core/domain/entities/enums.dart';

import 'helpers/pump_utils.dart';
import 'helpers/seed_fixtures.dart';
import 'helpers/test_app_harness.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  group('Tier 3: Cross-Feature Pairwise Combinations', () {
    testWidgets('T3-01: Profile Edit x Live Capture & BIA Recalculation',
        (tester) async {
      final harness = await TestAppHarness.create();
      final initialUser = SeedFixtures.adultMale(
        heightCm: 170.0,
        targetWeightKg: 75.0,
      );
      final userId = await harness.users.upsertUser(initialUser);

      // Update profile height & target weight
      final updatedUser = initialUser.copyWith(
        id: userId,
        heightCm: 182.0,
        targetWeightKg: 72.0,
      );
      await harness.users.upsertUser(updatedUser);

      await harness.pumpApp(tester);
      await PumpUtils.goToLiveCapture(tester);

      await harness.bleDataSource.emitWeighingSequence(
        finalWeightKg: 76.0,
        impedanceOhm: 500,
        timestamp: SeedFixtures.baseDate,
      );
      await PumpUtils.pumpBounded(tester, frames: 15);

      final saved = await harness.measurements.getInRange(
        userId,
        SeedFixtures.baseDate.subtract(const Duration(hours: 1)),
        SeedFixtures.baseDate.add(const Duration(hours: 1)),
      );
      expect(saved, hasLength(1));

      // BMI for 76 kg at 182 cm (~22.94), not 170 cm (~26.30)
      expect(saved.first.metrics?.bmi, inInclusiveRange(22.0, 23.8));

      await PumpUtils.goToDashboard(tester);
      expect(PumpUtils.textContaining('76.0'), findsWidgets);
    });

    testWidgets('T3-02: Live Capture x Dashboard & Analytics Live Refresh',
        (tester) async {
      final harness = await TestAppHarness.create();
      final userId = await harness.users.upsertUser(SeedFixtures.adultMale());
      final user = (await harness.users.getUser(userId))!;

      for (final raw in SeedFixtures.sevenDaySeries(userId: userId)) {
        final metrics = harness.biometrics.calculate(raw: raw, user: user);
        await harness.measurements.saveMeasurement(raw, metrics);
      }

      await harness.pumpApp(tester);
      await PumpUtils.goToLiveCapture(tester);

      final day8 = SeedFixtures.baseDate.add(const Duration(days: 7));
      await harness.bleDataSource.emitWeighingSequence(
        finalWeightKg: 74.5,
        impedanceOhm: 495,
        timestamp: day8,
      );
      await PumpUtils.pumpBounded(tester, frames: 15);

      final all = await harness.measurements.getInRange(
        userId,
        SeedFixtures.baseDate.subtract(const Duration(days: 1)),
        day8.add(const Duration(days: 1)),
      );
      expect(all, hasLength(8));

      final sma7 = harness.stats.computeMovingAverage(
        all.map((e) => e.raw).toList(),
        windowDays: 7,
      );
      expect(sma7, hasLength(8));

      await PumpUtils.goToDashboard(tester);
      expect(PumpUtils.textContaining('74.5'), findsWidgets);

      await PumpUtils.goToAnalytics(tester);
      expect(find.byType(LineChart), findsWidgets);
    });

    testWidgets('T3-03: Multi-Unit BLE (kg/lbs/jin) x Normalized DB & Analytics',
        (tester) async {
      final harness = await TestAppHarness.create();
      final userId = await harness.users.upsertUser(SeedFixtures.adultMale());
      await harness.pumpApp(tester);
      await PumpUtils.goToLiveCapture(tester);

      final t1 = SeedFixtures.baseDate;
      final t2 = t1.add(const Duration(days: 1));
      final t3 = t1.add(const Duration(days: 2));

      harness.bleDataSource.emitReading(
        SeedFixtures.biaReading(weightKg: 75.0, timestamp: t1),
      );
      await PumpUtils.pumpBounded(tester);
      harness.bleDataSource.emitReading(SeedFixtures.weightRemovedEvent(timestamp: t1.add(const Duration(seconds: 5))));
      await PumpUtils.pumpBounded(tester);

      harness.bleDataSource.emitReading(
        SeedFixtures.lbsNormalizedReading(lbs: 165.0, timestamp: t2),
      );
      await PumpUtils.pumpBounded(tester);
      harness.bleDataSource.emitReading(SeedFixtures.weightRemovedEvent(timestamp: t2.add(const Duration(seconds: 5))));
      await PumpUtils.pumpBounded(tester);

      harness.bleDataSource.emitReading(
        SeedFixtures.jinNormalizedReading(jin: 150.0, timestamp: t3),
      );
      await PumpUtils.pumpBounded(tester, frames: 12);

      final saved = await harness.measurements.getInRange(
        userId,
        t1.subtract(const Duration(hours: 1)),
        t3.add(const Duration(hours: 1)),
      );
      expect(saved, hasLength(3));
      for (final item in saved) {
        expect(item.raw.weightKg, inInclusiveRange(74.0, 76.0));
      }

      await PumpUtils.goToAnalytics(tester);
      expect(find.byType(LineChart), findsWidgets);
    });

    testWidgets('T3-04: Analytics Date Window x CSV & PDF Export Parity',
        (tester) async {
      final harness = await TestAppHarness.create();
      final userId = await harness.users.upsertUser(SeedFixtures.adultMale());
      final user = (await harness.users.getUser(userId))!;

      for (final raw in SeedFixtures.thirtyDaySeriesWithWaterNoise(
        userId: userId,
      )) {
        final metrics = harness.biometrics.calculate(raw: raw, user: user);
        await harness.measurements.saveMeasurement(raw, metrics);
      }

      final start = SeedFixtures.baseDate;
      final end = SeedFixtures.baseDate.add(const Duration(days: 30));

      final csvFile = await harness.reporting.exportCsv(
        userId: userId,
        start: start,
        end: end,
        locale: 'en_US',
      );
      final csvLines = (await csvFile.readAsLines())
          .where((l) => l.trim().isNotEmpty)
          .toList();
      expect(csvLines.length, 31); // 1 header + 30 measurement rows

      final pdfFile = await harness.reporting.generatePdfDashboard(
        userId: userId,
        start: start,
        end: end,
        period: ReportPeriod.monthly,
      );
      final pdfBytes = await pdfFile.readAsBytes();
      expect(String.fromCharCodes(pdfBytes.take(5)), '%PDF-');
      expect(String.fromCharCodes(pdfBytes), matches(RegExp(r'/Count\s+1\b')));
    });

    testWidgets('T3-05: ACID Save x Atomic JSON Backup & Fresh-DB Restore',
        (tester) async {
      final harness = await TestAppHarness.create();
      final userId = await harness.users.upsertUser(SeedFixtures.adultMale());
      final user = (await harness.users.getUser(userId))!;

      for (final raw in SeedFixtures.sevenDaySeries(userId: userId)) {
        final metrics = harness.biometrics.calculate(raw: raw, user: user);
        await harness.measurements.saveMeasurement(raw, metrics);
      }

      final backupFile = await harness.backup.exportJsonBackup(
        targetPath: '${harness.tempDir.path}/t3_05_backup.json',
      );
      expect(backupFile.existsSync(), isTrue);

      final freshHarness = await TestAppHarness.create();
      await freshHarness.backup.restoreFromJsonBackup(backupFile);

      final restoredUsers = await freshHarness.users.watchUsers().first;
      expect(restoredUsers, hasLength(1));
      final restoredId = restoredUsers.first.id!;

      final restoredMeasurements = await freshHarness.measurements.getInRange(
        restoredId,
        SeedFixtures.baseDate.subtract(const Duration(days: 1)),
        SeedFixtures.baseDate.add(const Duration(days: 10)),
      );
      expect(restoredMeasurements, hasLength(7));

      final csvAfterRestore = await freshHarness.reporting.exportCsv(
        userId: restoredId,
        start: SeedFixtures.baseDate,
        end: SeedFixtures.baseDate.add(const Duration(days: 7)),
        locale: 'en_US',
      );
      expect(csvAfterRestore.existsSync(), isTrue);
    });

    testWidgets('T3-06: weightRemoved Session Reset x Multi-Weigh-In DB Indexing',
        (tester) async {
      final harness = await TestAppHarness.create();
      final userId = await harness.users.upsertUser(SeedFixtures.adultMale());
      await harness.pumpApp(tester);
      await PumpUtils.goToLiveCapture(tester);

      final t1 = SeedFixtures.baseDate;
      final t2 = t1.add(const Duration(minutes: 2));

      // First weigh-in
      harness.bleDataSource.emitReading(
        SeedFixtures.biaReading(weightKg: 75.5, impedanceOhm: 500, timestamp: t1),
      );
      await PumpUtils.pumpBounded(tester, frames: 10);

      // Step off scale (weightRemoved = true)
      harness.bleDataSource.emitReading(
        SeedFixtures.weightRemovedEvent(timestamp: t1.add(const Duration(seconds: 10))),
      );
      await PumpUtils.pumpBounded(tester, frames: 6);

      // Second weigh-in at identical weight should NOT be deduplicated away
      harness.bleDataSource.emitReading(
        SeedFixtures.biaReading(weightKg: 75.5, impedanceOhm: 502, timestamp: t2),
      );
      await PumpUtils.pumpBounded(tester, frames: 10);

      final saved = await harness.measurements.getInRange(
        userId,
        t1.subtract(const Duration(minutes: 1)),
        t2.add(const Duration(minutes: 1)),
      );
      expect(saved, hasLength(2));
      expect(saved[0].raw.timestamp.isBefore(saved[1].raw.timestamp), isTrue);
    });
  });
}
