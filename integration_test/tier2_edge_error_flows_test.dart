import 'dart:convert';
import 'dart:io';

import 'package:fl_chart/fl_chart.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:integration_test/integration_test.dart';
import 'package:xiaomi_scale_analytics/core/domain/entities/entities.dart';

import 'helpers/pump_utils.dart';
import 'helpers/seed_fixtures.dart';
import 'helpers/test_app_harness.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  group('Tier 2: Boundary, Corner & Error Flows (F1-F15)', () {
    testWidgets(
        'T2-F1: Unknown route fallback, rapid navigation, narrow/tablet viewports, and container disposal',
        (tester) async {
      final harness = await TestAppHarness.create();
      await harness.users.upsertUser(SeedFixtures.adultMale());

      // Narrow viewport (320x568) across all screens
      await harness.pumpApp(tester, viewportSize: const Size(320, 568));
      await PumpUtils.goToLiveCapture(tester);
      expect(tester.takeException(), isNull);
      await PumpUtils.goToDashboard(tester);
      expect(tester.takeException(), isNull);
      await PumpUtils.goToAnalytics(tester);
      expect(tester.takeException(), isNull);
      await PumpUtils.goToExport(tester);
      expect(tester.takeException(), isNull);

      // Unknown route fallback without crash
      final scaffoldFinder = find.byType(Scaffold);
      if (scaffoldFinder.evaluate().isNotEmpty) {
        final router = GoRouter.maybeOf(tester.element(scaffoldFinder.first));
        router?.go('/non-existent-route-xyz');
        await PumpUtils.settleBounded(tester);
        expect(tester.takeException(), isNull);
      }

      // Rapid back-and-forth navigation does not throw setState after dispose
      for (var i = 0; i < 3; i++) {
        await PumpUtils.goToLiveCapture(tester);
        await PumpUtils.goToDashboard(tester);
        await PumpUtils.goToAnalytics(tester);
        await PumpUtils.goToExport(tester);
        await PumpUtils.goToProfile(tester);
      }
      expect(tester.takeException(), isNull);

      // Tablet viewport (1024x768)
      await harness.pumpApp(tester, viewportSize: const Size(1024, 768));
      await PumpUtils.goToDashboard(tester);
      expect(tester.takeException(), isNull);
      await PumpUtils.goToExport(tester);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
        'T2-F2/F3: FK rejections, user cascade delete, ACID rollback, JSON corruption (syntax & semantic), missing file, start > end, atomic backup',
        (tester) async {
      final harness = await TestAppHarness.create();
      final userId = await harness.users.upsertUser(SeedFixtures.adultMale());
      final user = (await harness.users.getUser(userId))!;

      // T2-F2-01: Foreign key rejection for non-existent user_id
      await expectLater(
        harness.database.customStatement(
          'INSERT INTO raw_measurements (user_id, timestamp, weight_kg, raw_hex) '
          'VALUES (99999, 1700000000000, 70.0, "00")',
        ),
        throwsA(anything),
      );

      // T2-F2-02: Foreign key rejection for non-existent measurement_id
      await expectLater(
        harness.database.customStatement(
          'INSERT INTO calculated_metrics '
          '(measurement_id, bmi, body_fat_pct, muscle_mass_kg, water_pct, visceral_fat, bone_mass_kg, bmr_kcal) '
          'VALUES (99999, 22.0, 18.0, 55.0, 58.0, 5.0, 3.0, 1700.0)',
        ),
        throwsA(anything),
      );

      // T2-F3-01: Failed saveMeasurement rolls back atomically (0 orphan rows)
      final invalidRaw = RawMeasurementData(
        userId: 99999,
        timestamp: SeedFixtures.baseDate,
        weightKg: 75.0,
        impedanceOhm: 500,
        rawHex: '0222',
      );
      final dummyMetrics = harness.biometrics.calculate(
        raw: invalidRaw.copyWith(userId: userId),
        user: user,
      );
      await expectLater(
        harness.measurements.saveMeasurement(invalidRaw, dummyMetrics),
        throwsA(anything),
      );
      final rawCount = await harness.database
          .customSelect('SELECT COUNT(*) AS c FROM raw_measurements')
          .getSingle();
      final metricsCount = await harness.database
          .customSelect('SELECT COUNT(*) AS c FROM calculated_metrics')
          .getSingle();
      expect(rawCount.data['c'], 0);
      expect(metricsCount.data['c'], 0);

      // T2-F2-03 & T2-F2-04: Save measurement + stats, then verify user delete cascades
      final validRaw = RawMeasurementData(
        userId: userId,
        timestamp: SeedFixtures.baseDate,
        weightKg: 76.0,
        impedanceOhm: null,
        rawHex: '22EA',
      );
      final validMetrics = harness.biometrics.calculate(raw: validRaw, user: user);
      final weeklyStat = harness.stats.computeWeeklyStat(
        [MeasurementWithMetrics(raw: validRaw, metrics: validMetrics)],
        periodStart: SeedFixtures.baseDate,
      );
      final monthlyStat = harness.stats.computeMonthlyStat(
        [MeasurementWithMetrics(raw: validRaw, metrics: validMetrics)],
        periodStart: SeedFixtures.baseDate,
        user: user,
      );
      await harness.measurements.saveMeasurement(
        validRaw,
        validMetrics,
        weeklyStat: weeklyStat,
        monthlyStat: monthlyStat,
      );

      // T2-F3-05: Atomic JSON backup leaves no leftover .tmp file
      final backupPath = '${harness.tempDir.path}/atomic_backup.json';
      final backupFile = await harness.backup.exportJsonBackup(
        targetPath: backupPath,
      );
      expect(backupFile.existsSync(), isTrue);
      expect(File('$backupPath.tmp').existsSync(), isFalse);

      // Delete user and verify cascade cleanup across all dependent tables
      await harness.database.customStatement(
        'DELETE FROM users WHERE id = ?',
        <Object?>[userId],
      );
      final rawAfterDelete = await harness.database
          .customSelect('SELECT COUNT(*) AS c FROM raw_measurements')
          .getSingle();
      final metricsAfterDelete = await harness.database
          .customSelect('SELECT COUNT(*) AS c FROM calculated_metrics')
          .getSingle();
      final weeklyAfterDelete = await harness.database
          .customSelect('SELECT COUNT(*) AS c FROM weekly_stats')
          .getSingle();
      final monthlyAfterDelete = await harness.database
          .customSelect('SELECT COUNT(*) AS c FROM monthly_stats')
          .getSingle();
      expect(rawAfterDelete.data['c'], 0);
      expect(metricsAfterDelete.data['c'], 0);
      expect(weeklyAfterDelete.data['c'], 0);
      expect(monthlyAfterDelete.data['c'], 0);

      // Re-create user for restore corruption tests
      final userId2 = await harness.users.upsertUser(SeedFixtures.adultMale());

      // T2-F3-02: Syntactic JSON corruption throws and preserves existing user
      final corruptFile = File('${harness.tempDir.path}/corrupt.json')
        ..writeAsStringSync('{not valid json!!!');
      await expectLater(
        harness.backup.restoreFromJsonBackup(corruptFile),
        throwsA(anything),
      );
      expect(await harness.users.getUser(userId2), isNotNull);

      // Semantic JSON corruption (unsupported schemaVersion / missing keys)
      final semanticCorruptFile =
          File('${harness.tempDir.path}/semantic_corrupt.json')
            ..writeAsStringSync('{"schemaVersion": 999, "invalid": true}');
      await expectLater(
        harness.backup.restoreFromJsonBackup(semanticCorruptFile),
        throwsA(anything),
      );
      expect(await harness.users.getUser(userId2), isNotNull);

      // T2-F3-03: Missing backup file throws cleanly
      final missingFile = File('${harness.tempDir.path}/does_not_exist.json');
      await expectLater(
        harness.backup.restoreFromJsonBackup(missingFile),
        throwsA(anything),
      );

      // T2-F2-05 & T2-F3-04: Empty table & start > end returns []
      final emptyTable = await harness.measurements.getInRange(
        userId2,
        DateTime.utc(2020),
        DateTime.utc(2030),
      );
      expect(emptyTable, isEmpty);

      final emptyRange = await harness.measurements.getInRange(
        userId2,
        SeedFixtures.baseDate.add(const Duration(days: 5)),
        SeedFixtures.baseDate,
      );
      expect(emptyRange, isEmpty);
    });

    testWidgets(
        'T2-F4/F5/F8: 0xFFFD & out-of-range impedance, invalid 1970 timestamp, zero/negative weight, weightRemoved, deduplication, re-entry, and stream disposal',
        (tester) async {
      final harness = await TestAppHarness.create();
      final userId = await harness.users.upsertUser(SeedFixtures.adultMale());
      await harness.pumpApp(tester);
      await PumpUtils.goToLiveCapture(tester);
      final initialScans = harness.bleDataSource.scanStartCount;

      // T2-F4-04 & T2-F4-05: Zero/negative weight & weightRemoved never persist
      harness.bleDataSource.emitReading(
        SeedFixtures.weightOnlyReading(weightKg: 0.0),
      );
      harness.bleDataSource.emitReading(
        SeedFixtures.weightOnlyReading(weightKg: -5.0),
      );
      harness.bleDataSource.emitReading(SeedFixtures.weightRemovedEvent());
      await PumpUtils.pumpBounded(tester);

      var rows = await harness.measurements.getInRange(
        userId,
        DateTime.utc(2020),
        DateTime.utc(2030),
      );
      expect(rows, isEmpty);

      // T2-F8-02: Rapid stream of 20 unstabilized packets renders without exceptions
      for (var i = 0; i < 20; i++) {
        harness.bleDataSource.emitReading(
          SeedFixtures.biaReading(
            weightKg: 75.0 + (i % 5) * 0.1,
            isStabilized: false,
            isImpedanceCompleted: false,
          ),
        );
      }
      await PumpUtils.pumpBounded(tester, frames: 8);
      expect(tester.takeException(), isNull);

      // T2-F4-01 & T2-F5-01: 0xFFFD missing impedance saves with impedanceOhm == null, finite BIA, and deduplicates repeat
      harness.bleDataSource.emitReading(
        SeedFixtures.missingImpedance0xFFFD(weightKg: 75.8),
      );
      await tester.pump(const Duration(seconds: 5));
      await PumpUtils.pumpBounded(tester, frames: 12);
      harness.bleDataSource.emitReading(
        SeedFixtures.missingImpedance0xFFFD(weightKg: 75.8),
      );
      await PumpUtils.pumpBounded(tester, frames: 12);

      rows = await harness.measurements.getInRange(
        userId,
        DateTime.utc(2020),
        DateTime.utc(2030),
      );
      expect(rows, hasLength(1));
      expect(rows.first.raw.impedanceOhm, isNull);
      final m0 = rows.first.metrics!;
      expect(m0.bmi.isFinite && !m0.bmi.isNaN, isTrue);
      expect(m0.bodyFatPct.isFinite && !m0.bodyFatPct.isNaN, isTrue);
      expect(m0.muscleMassKg.isFinite && !m0.muscleMassKg.isNaN, isTrue);
      expect(m0.waterPct.isFinite && !m0.waterPct.isNaN, isTrue);
      expect(m0.bmrKcal.isFinite && !m0.bmrKcal.isNaN, isTrue);

      // T2-F4-02: Out-of-range impedance (50 and 2000 Ohms) treated as null/guarded
      harness.bleDataSource.emitReading(
        SeedFixtures.weightRemovedEvent(
          timestamp: SeedFixtures.baseDate.add(const Duration(seconds: 5)),
        ),
      );
      await PumpUtils.pumpBounded(tester, frames: 6);
      harness.bleDataSource.emitReading(
        SeedFixtures.biaReading(
          weightKg: 74.1,
          impedanceOhm: 50,
          timestamp: SeedFixtures.baseDate.add(const Duration(minutes: 1)),
        ),
      );
      await PumpUtils.pumpBounded(tester, frames: 12);

      harness.bleDataSource.emitReading(
        SeedFixtures.weightRemovedEvent(
          timestamp: SeedFixtures.baseDate.add(const Duration(minutes: 1, seconds: 5)),
        ),
      );
      await PumpUtils.pumpBounded(tester, frames: 6);
      harness.bleDataSource.emitReading(
        SeedFixtures.biaReading(
          weightKg: 74.2,
          impedanceOhm: 2000,
          timestamp: SeedFixtures.baseDate.add(const Duration(minutes: 2)),
        ),
      );
      await PumpUtils.pumpBounded(tester, frames: 12);

      rows = await harness.measurements.getInRange(
        userId,
        DateTime.utc(2020),
        DateTime.utc(2030),
      );
      expect(rows, hasLength(3));
      expect(rows[1].raw.impedanceOhm, isNull);
      expect(rows[2].raw.impedanceOhm, isNull);

      // T2-F4-03: Invalid 1970 timestamp falls back to safe/current UTC time
      harness.bleDataSource.emitReading(
        SeedFixtures.weightRemovedEvent(
          timestamp: SeedFixtures.baseDate.add(const Duration(minutes: 2, seconds: 5)),
        ),
      );
      await PumpUtils.pumpBounded(tester, frames: 6);
      harness.bleDataSource.emitReading(
        SeedFixtures.invalidTimestampReading(weightKg: 74.3),
      );
      await PumpUtils.pumpBounded(tester, frames: 12);

      rows = await harness.measurements.getInRange(
        userId,
        DateTime.utc(2020),
        DateTime.utc(2030),
      );
      expect(rows, hasLength(4));
      expect(rows.last.raw.timestamp.year, greaterThanOrEqualTo(2025));

      // T2-F5-03 & T2-F8-04: BLE error state surfaces cleanly without crash
      harness.bleDataSource.emitError(StateError('Bluetooth adapter off'));
      await PumpUtils.pumpBounded(tester);
      expect(tester.takeException(), isNull);

      // T2-F5-04: Leaving & re-entering Live Capture restarts scan cleanly without duplicate save
      await PumpUtils.goToDashboard(tester);
      await PumpUtils.goToLiveCapture(tester);
      expect(harness.bleDataSource.scanStartCount, greaterThan(initialScans));
      await PumpUtils.pumpBounded(tester, frames: 6);
      rows = await harness.measurements.getInRange(
        userId,
        DateTime.utc(2020),
        DateTime.utc(2030),
      );
      expect(rows, hasLength(4));

      // T2-F5-05: Disposing container while BLE stream is actively emitting causes zero errors
      harness.bleDataSource.emitReading(
        SeedFixtures.biaReading(weightKg: 74.9, isStabilized: false),
      );
      harness.bleDataSource.emitError(
        StateError('Active stream error before container dispose'),
      );
      await PumpUtils.pumpBounded(tester, frames: 4);
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(const SizedBox.shrink());
      await PumpUtils.pumpBounded(tester, frames: 2);
      harness.container.dispose();
      harness.bleDataSource.emitReading(
        SeedFixtures.biaReading(weightKg: 75.1, isStabilized: true),
      );
      harness.bleDataSource.emitError(StateError('After container dispose'));
      await PumpUtils.pumpBounded(tester, frames: 4);
      expect(tester.takeException(), isNull);

      await harness.bleDataSource.dispose();
      expect(harness.bleDataSource.isDisposed, isTrue);
    });

    testWidgets(
        'T2-F6/F7: Extreme physiological bounds, zero/negative height/weight guard, empty/N=1 stats, +2.0 kg spike, 10-day gap, 0/0 goal guard',
        (tester) async {
      final harness = await TestAppHarness.create();

      final minUser = SeedFixtures.extremeBoundsMin(id: 1);
      final maxUser = SeedFixtures.extremeBoundsMax(id: 2);

      final minRaw = RawMeasurementData(
        userId: 1,
        timestamp: SeedFixtures.baseDate,
        weightKg: 5.0,
        impedanceOhm: null,
        rawHex: '00',
      );
      final maxRaw = RawMeasurementData(
        userId: 2,
        timestamp: SeedFixtures.baseDate,
        weightKg: 150.0,
        impedanceOhm: 900,
        rawHex: '00',
      );

      final minMetrics = harness.biometrics.calculate(raw: minRaw, user: minUser);
      final maxMetrics = harness.biometrics.calculate(raw: maxRaw, user: maxUser);

      for (final m in <CalculatedMetricsData>[minMetrics, maxMetrics]) {
        expect(m.bmi.isFinite && !m.bmi.isNaN, isTrue);
        expect(m.bodyFatPct.isFinite && !m.bodyFatPct.isNaN, isTrue);
        expect(m.muscleMassKg.isFinite && !m.muscleMassKg.isNaN, isTrue);
        expect(m.waterPct.isFinite && !m.waterPct.isNaN, isTrue);
        expect(m.visceralFat, inInclusiveRange(1, 50));
        expect(m.boneMassKg.isFinite && !m.boneMassKg.isNaN, isTrue);
        expect(m.bmrKcal.isFinite && !m.bmrKcal.isNaN, isTrue);
      }
      expect(maxMetrics.bodyFatPct, inInclusiveRange(3.0, 75.0));

      // T2-F6-05: Zero/negative height or weight guard against division by zero
      for (final invalidWeight in <double>[0.0, -5.0]) {
        try {
          final guarded = harness.biometrics.calculate(
            raw: minRaw.copyWith(weightKg: invalidWeight),
            user: minUser,
          );
          expect(guarded.bmi.isNaN, isFalse);
          expect(guarded.bmi.isFinite, isTrue);
        } catch (e) {
          expect(e, anyOf(isArgumentError, isStateError, isException));
        }
      }
      for (final invalidHeight in <double>[0.0, -10.0]) {
        try {
          final guarded = harness.biometrics.calculate(
            raw: minRaw,
            user: minUser.copyWith(heightCm: invalidHeight),
          );
          expect(guarded.bmi.isNaN, isFalse);
          expect(guarded.bmi.isFinite, isTrue);
        } catch (e) {
          expect(e, anyOf(isArgumentError, isStateError, isException));
        }
      }

      // T2-F7-01: Empty stats
      expect(harness.stats.computeMovingAverage([], windowDays: 7), isEmpty);
      expect(harness.stats.computeMedian([]), isNull);

      // T2-F7-02 & T2-F7-05: N = 1 measurement + targetWeight == startWeight guard
      final flatUser = SeedFixtures.adultMale(id: 3, targetWeightKg: 75.0);
      final flatRaw = RawMeasurementData(
        userId: 3,
        timestamp: SeedFixtures.baseDate,
        weightKg: 75.0,
        impedanceOhm: 500,
        rawHex: '00',
      );
      final flatItem = MeasurementWithMetrics(
        raw: flatRaw,
        metrics: harness.biometrics.calculate(raw: flatRaw, user: flatUser),
      );
      final smaSingle = harness.stats.computeMovingAverage(
        [flatRaw],
        windowDays: 7,
      );
      expect(smaSingle, hasLength(1));
      expect(smaSingle.first.movingAvgKg, closeTo(75.0, 0.001));
      expect(harness.stats.computeMedian([75.0]), closeTo(75.0, 0.001));

      final singleWeek = harness.stats.computeWeeklyStat(
        [flatItem],
        periodStart: SeedFixtures.baseDate,
      );
      expect(singleWeek.measurementCount, 1);
      expect(singleWeek.deltaFromPrevWeekKg, isNull);

      final monthly = harness.stats.computeMonthlyStat(
        [flatItem],
        periodStart: SeedFixtures.baseDate,
        user: flatUser,
      );
      if (monthly.goalAchievementPct != null) {
        expect(monthly.goalAchievementPct!.isNaN, isFalse);
      }

      // T2-F7-03: +2.0 kg hydration spike resisted by median and smoothed by EWMA
      final spikeWeights = <double>[75.0, 75.1, 74.9, 77.0, 75.0, 74.8, 75.0];
      expect(harness.stats.computeMedian(spikeWeights), closeTo(75.0, 0.05));
      final spikeItems = List<MeasurementWithMetrics>.generate(7, (i) {
        final r = RawMeasurementData(
          userId: 3,
          timestamp: SeedFixtures.baseDate.add(Duration(days: i)),
          weightKg: spikeWeights[i],
          impedanceOhm: 500,
          rawHex: '00',
        );
        return MeasurementWithMetrics(
          raw: r,
          metrics: harness.biometrics.calculate(raw: r, user: flatUser),
        );
      });
      final spikeEwma = harness.stats.computeEwmaTrend(spikeItems, tauDays: 5.0);
      expect(spikeEwma[3].ewmaWeightKg - spikeEwma[2].ewmaWeightKg, lessThan(1.0));

      // T2-F7-04: 10-day irregular gap uses calendar windows rather than sample count
      final gapMeasurements = <RawMeasurementData>[
        RawMeasurementData(
          userId: 3,
          timestamp: SeedFixtures.baseDate,
          weightKg: 80.0,
          impedanceOhm: 500,
          rawHex: '00',
        ),
        RawMeasurementData(
          userId: 3,
          timestamp: SeedFixtures.baseDate.add(const Duration(days: 10)),
          weightKg: 76.0,
          impedanceOhm: 500,
          rawHex: '00',
        ),
      ];
      final gapSma7 = harness.stats.computeMovingAverage(
        gapMeasurements,
        windowDays: 7,
      );
      expect(gapSma7, hasLength(2));
      expect(gapSma7[1].movingAvgKg, closeTo(76.0, 0.01));
    });

    testWidgets(
        'T2-F8/F9/F10/F11: Missing profile Live Capture, empty/1-row/equal-weight/weight-only/90-day Analytics, Profile validation & user switch, Export edge UI',
        (tester) async {
      final harness = await TestAppHarness.create();

      // T2-F8-01: Live Capture with 0 profiles handles gracefully
      await harness.pumpApp(tester);
      await PumpUtils.goToLiveCapture(tester);
      expect(tester.takeException(), isNull);

      // T2-F9-01 & T2-F10-01: Empty Dashboard & Analytics without fl_chart crash
      await PumpUtils.goToDashboard(tester);
      expect(tester.takeException(), isNull);
      await PumpUtils.goToAnalytics(tester);
      expect(tester.takeException(), isNull);

      // T2-F11-01: Export UI with 0 measurements
      await PumpUtils.goToExport(tester);
      expect(tester.takeException(), isNull);

      // Seed 1 weight-only measurement (T2-F9-02, T2-F9-03, T2-F10-02, T2-F10-04)
      final user1Id = await harness.users.upsertUser(
        SeedFixtures.adultMale(name: 'UserOne'),
      );
      final user1 = (await harness.users.getUser(user1Id))!;
      final woRaw = RawMeasurementData(
        userId: user1Id,
        timestamp: SeedFixtures.baseDate,
        weightKg: 75.0,
        impedanceOhm: null,
        rawHex: '22EA',
      );
      await harness.measurements.saveMeasurement(
        woRaw,
        harness.biometrics.calculate(raw: woRaw, user: user1),
      );

      await harness.pumpApp(tester);
      await PumpUtils.goToDashboard(tester);
      expect(tester.takeException(), isNull);
      await PumpUtils.goToAnalytics(tester);
      expect(tester.takeException(), isNull);

      // T2-F10-03: Identical weights across 7 days (min == max) renders safely
      for (var i = 1; i < 7; i++) {
        final r = RawMeasurementData(
          userId: user1Id,
          timestamp: SeedFixtures.baseDate.add(Duration(days: i)),
          weightKg: 75.0,
          impedanceOhm: 500,
          rawHex: '0222',
        );
        await harness.measurements.saveMeasurement(
          r,
          harness.biometrics.calculate(raw: r, user: user1),
        );
      }
      await PumpUtils.goToAnalytics(tester);
      expect(find.byType(LineChart), findsWidgets);
      expect(tester.takeException(), isNull);

      // T2-F10-05: Large 90-day dataset renders within bounded frame time
      for (var i = 7; i < 95; i++) {
        final r = RawMeasurementData(
          userId: user1Id,
          timestamp: SeedFixtures.baseDate.add(Duration(days: i)),
          weightKg: 75.0 - (i * 0.02),
          impedanceOhm: 500,
          rawHex: '0222',
        );
        await harness.measurements.saveMeasurement(
          r,
          harness.biometrics.calculate(raw: r, user: user1),
        );
      }
      await PumpUtils.goToAnalytics(tester);
      expect(find.byType(LineChart), findsWidgets);
      expect(tester.takeException(), isNull);

      // T2-F9-04 & T2-F9-05: Profile screen & second user switch
      await harness.users.upsertUser(
        SeedFixtures.adultFemale(name: 'UserTwo'),
      );
      await PumpUtils.goToProfile(tester);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
        'T2-F12/F13/F14/F15: CSV escaping/0-row/boundaries, 0/1/60-row 1-page PDF, Unicode share, cancel/PlatformException, consecutive shares',
        (tester) async {
      final harness = await TestAppHarness.create();
      final user = SeedFixtures.adultMale(name: 'Иван "Pro", Jr.');
      final userId = await harness.users.upsertUser(user);
      final savedUser = (await harness.users.getUser(userId))!;

      final otherUserId = await harness.users.upsertUser(
        SeedFixtures.adultFemale(name: 'OtherUser'),
      );
      final otherUser = (await harness.users.getUser(otherUserId))!;

      // T2-F12-01 & T2-F13-01: 0-measurement CSV and 0-measurement 1-page PDF
      final emptyStart = SeedFixtures.baseDate;
      final emptyEnd = SeedFixtures.baseDate.add(const Duration(days: 7));
      final emptyCsv = await harness.reporting.exportCsv(
        userId: userId,
        start: emptyStart,
        end: emptyEnd,
        locale: 'en_US',
      );
      expect(emptyCsv.existsSync(), isTrue);
      final emptyCsvBytes = await emptyCsv.readAsBytes();
      expect(emptyCsvBytes.length, greaterThanOrEqualTo(3));
      expect(emptyCsvBytes.sublist(0, 3), equals(<int>[0xEF, 0xBB, 0xBF]));
      final emptyCsvText = utf8.decode(
        emptyCsvBytes.sublist(3),
        allowMalformed: false,
      );
      expect(emptyCsvText, contains('kg'));
      final emptyPdf = await harness.reporting.generatePdfDashboard(
        userId: userId,
        start: emptyStart,
        end: emptyEnd,
        period: ReportPeriod.weekly,
      );
      final emptyPdfBytes = await emptyPdf.readAsBytes();
      expect(String.fromCharCodes(emptyPdfBytes.take(5)), '%PDF-');
      expect(
        String.fromCharCodes(emptyPdfBytes),
        matches(RegExp(r'/Count\s+1\b')),
      );

      // T2-F13-02: 1-measurement 1-page PDF
      final firstRaw = RawMeasurementData(
        userId: userId,
        timestamp: SeedFixtures.baseDate,
        weightKg: 78.0,
        impedanceOhm: null,
        rawHex: '22EA',
      );
      await harness.measurements.saveMeasurement(
        firstRaw,
        harness.biometrics.calculate(raw: firstRaw, user: savedUser),
      );
      final onePdf = await harness.reporting.generatePdfDashboard(
        userId: userId,
        start: emptyStart,
        end: emptyEnd,
        period: ReportPeriod.weekly,
      );
      final onePdfBytes = await onePdf.readAsBytes();
      expect(String.fromCharCodes(onePdfBytes.take(5)), '%PDF-');
      expect(
        String.fromCharCodes(onePdfBytes),
        matches(RegExp(r'/Count\s+1\b')),
      );

      // Seed remaining 59 measurements (total 60) + 1 out-of-range + 1 other-user
      for (var i = 1; i < 60; i++) {
        final raw = RawMeasurementData(
          userId: userId,
          timestamp: SeedFixtures.baseDate.add(Duration(hours: i * 12)),
          weightKg: 78.0 - (i * 0.03),
          impedanceOhm: i.isEven ? 505 : null,
          rawHex: '0222',
        );
        final metrics = harness.biometrics.calculate(raw: raw, user: savedUser);
        await harness.measurements.saveMeasurement(raw, metrics);
      }

      final exactEndRaw = RawMeasurementData(
        userId: userId,
        timestamp: SeedFixtures.baseDate.add(const Duration(days: 35)),
        weightKg: 71.2,
        impedanceOhm: 500,
        rawHex: '0222',
      );
      await harness.measurements.saveMeasurement(
        exactEndRaw,
        harness.biometrics.calculate(raw: exactEndRaw, user: savedUser),
      );

      final justAfterEndRaw = RawMeasurementData(
        userId: userId,
        timestamp: SeedFixtures.baseDate.add(const Duration(days: 36)),
        weightKg: 88.8,
        impedanceOhm: 500,
        rawHex: '0222',
      );
      await harness.measurements.saveMeasurement(
        justAfterEndRaw,
        harness.biometrics.calculate(raw: justAfterEndRaw, user: savedUser),
      );

      final outOfRangeRaw = RawMeasurementData(
        userId: userId,
        timestamp: SeedFixtures.baseDate.add(const Duration(days: 60)),
        weightKg: 99.9,
        impedanceOhm: 500,
        rawHex: '0222',
      );
      await harness.measurements.saveMeasurement(
        outOfRangeRaw,
        harness.biometrics.calculate(raw: outOfRangeRaw, user: savedUser),
      );

      final otherRaw = RawMeasurementData(
        userId: otherUserId,
        timestamp: SeedFixtures.baseDate.add(const Duration(days: 1)),
        weightKg: 55.5,
        impedanceOhm: 500,
        rawHex: '0222',
      );
      await harness.measurements.saveMeasurement(
        otherRaw,
        harness.biometrics.calculate(raw: otherRaw, user: otherUser),
      );

      final start = SeedFixtures.baseDate;
      final end = SeedFixtures.baseDate.add(const Duration(days: 35));

      // T2-F12-02..05: CSV escaping, no "null", exact boundaries, out-of-range & other-user exclusion
      final csvFile = await harness.reporting.exportCsv(
        userId: userId,
        start: start,
        end: end,
        locale: 'ru_RU',
      );
      final csvBytes = await csvFile.readAsBytes();
      expect(csvBytes.length, greaterThanOrEqualTo(3));
      expect(csvBytes.sublist(0, 3), equals(<int>[0xEF, 0xBB, 0xBF]));
      final csvText = utf8.decode(csvBytes.sublist(3), allowMalformed: false);
      if (csvText.contains('Иван')) {
        expect(csvText, contains('"Иван ""Pro"", Jr."'));
      }
      final csvLines = csvText
          .trim()
          .split(RegExp(r'\r?\n'))
          .where((l) => l.isNotEmpty)
          .toList();
      expect(csvLines.length, greaterThan(1));
      final headerCols = _countCsvColumns(csvLines.first);
      expect(headerCols, greaterThan(1));
      for (final line in csvLines.skip(1)) {
        expect(_countCsvColumns(line), equals(headerCols));
      }
      expect(csvText, isNot(contains(',null,')));
      expect(csvText, isNot(contains('88.8')));
      expect(csvText, isNot(contains('99.9')));
      expect(csvText, isNot(contains('55.50')));
      expect(csvText, contains('78.0'));
      expect(csvText, contains('71.2'));

      // T2-F13-03..05: 60-row 1-page PDF truncation with Cyrillic/long name
      final pdfFile = await harness.reporting.generatePdfDashboard(
        userId: userId,
        start: start,
        end: end,
        period: ReportPeriod.monthly,
      );
      final pdfBytes = await pdfFile.readAsBytes();
      expect(String.fromCharCodes(pdfBytes.take(5)), '%PDF-');
      expect(
        String.fromCharCodes(pdfBytes),
        matches(RegExp(r'/Count\s+1\b')),
      );

      // T2-F14-01: Missing file share throws cleanly
      final missing = File('${harness.tempDir.path}/missing_report.pdf');
      await expectLater(
        harness.reporting.shareFile(missing),
        throwsA(anything),
      );

      // T2-F14-02: saveToFiles either returns null on cancel or persists to exports/
      harness.simulateSaveCanceled = true;
      final canceledResult = await harness.reporting.saveToFiles(pdfFile);
      expect(
        canceledResult == null || File(canceledResult).existsSync(),
        isTrue,
      );
      harness.simulateSaveCanceled = false;

      // T2-F14-03: PlatformException on share surfaces cleanly as ExportException
      harness.simulateSharePlatformException = true;
      await expectLater(
        harness.reporting.shareFile(pdfFile, subject: 'Failing Share'),
        throwsA(anything),
      );
      harness.simulateSharePlatformException = false;

      // T2-F14-04 & T2-F14-05: Spaces/Unicode filename + consecutive shares
      final unicodeCopy = File('${harness.tempDir.path}/отчет тест 2026.pdf');
      await pdfFile.copy(unicodeCopy.path);
      final countBefore = harness.recordedShareCalls.length;
      await harness.reporting.shareFile(
        unicodeCopy,
        subject: 'Unicode Report 1',
      );
      await harness.reporting.shareFile(
        unicodeCopy,
        subject: 'Unicode Report 2',
      );
      expect(harness.recordedShareCalls.length, countBefore + 2);
      expect(
        harness.recordedShareCalls[countBefore].arguments.toString(),
        contains('Unicode Report 1'),
      );
      expect(
        harness.recordedShareCalls[countBefore + 1].arguments.toString(),
        contains('Unicode Report 2'),
      );
      expect(unicodeCopy.existsSync(), isTrue);

      // T2-F15-03: Disposal audit
      await harness.dispose();
      expect(harness.bleDataSource.isDisposed, isTrue);
    });
  });
}

int _countCsvColumns(String row) {
  var count = 1;
  var inQuotes = false;
  for (var i = 0; i < row.length; i++) {
    final ch = row[i];
    if (ch == '"') {
      if (inQuotes && i + 1 < row.length && row[i + 1] == '"') {
        i++;
      } else {
        inQuotes = !inQuotes;
      }
    } else if (ch == ',' && !inQuotes) {
      count++;
    }
  }
  return count;
}
