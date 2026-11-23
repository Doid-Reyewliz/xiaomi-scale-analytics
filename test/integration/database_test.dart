import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:xiaomi_scale_analytics/core/database/app_database.dart';
import 'package:xiaomi_scale_analytics/core/database/drift_measurement_repository.dart';
import 'package:xiaomi_scale_analytics/core/database/json_backup_service.dart';
import 'package:xiaomi_scale_analytics/core/domain/entities/entities.dart';
import 'package:xiaomi_scale_analytics/core/errors/app_exception.dart';
import 'package:xiaomi_scale_analytics/features/profile/data/drift_user_repository.dart';

void main() {
  group('Persistence Integration (Drift + Repositories + Backup)', () {
    late Directory tempDir;
    late AppDatabase db;
    late JsonBackupService backupService;
    late DriftUserRepository userRepo;
    late DriftMeasurementRepository measurementRepo;

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('db_integration_test_');
      db = AppDatabase.inMemory();
      backupService = JsonBackupService(
        db,
        directoryProvider: () async => tempDir,
      );
      userRepo = DriftUserRepository(db);
      measurementRepo = DriftMeasurementRepository(
        db,
        backupService: backupService,
        backupDebounce: const Duration(milliseconds: 50),
      );
    });

    tearDown(() async {
      measurementRepo.dispose();
      await db.close();
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    });

    test('DriftUserRepository CRUD and watchUsers stream', () async {
      final emitted = <List<UserProfile>>[];
      final sub = userRepo.watchUsers().listen(emitted.add);
      addTearDown(sub.cancel);

      final userId = await userRepo.upsertUser(
        UserProfile(
          name: 'Alex',
          gender: Gender.male,
          birthdate: DateTime.utc(1990, 4, 12),
          heightCm: 180.0,
          targetWeightKg: 76.0,
        ),
      );

      final loaded = await userRepo.getUser(userId);
      expect(loaded, isNotNull);
      expect(loaded!.name, 'Alex');

      await userRepo.upsertUser(loaded.copyWith(targetWeightKg: 74.5));
      final updated = await userRepo.getUser(userId);
      expect(updated!.targetWeightKg, 74.5);

      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(emitted.last.single.targetWeightKg, 74.5);
    });

    test('saveMeasurement persists raw + metrics + stats + debounced backup', () async {
      final userId = await userRepo.upsertUser(
        UserProfile(
          name: 'Dana',
          gender: Gender.female,
          birthdate: DateTime.utc(1993, 9, 5),
          heightCm: 166.0,
          targetWeightKg: 57.0,
        ),
      );

      final latestEvents = <MeasurementWithMetrics?>[];
      final sub = measurementRepo.watchLatest(userId).listen(latestEvents.add);
      addTearDown(sub.cancel);

      final t1 = DateTime.utc(2026, 11, 16, 8, 0);
      final id1 = await measurementRepo.saveMeasurement(
        RawMeasurementData(
          userId: userId,
          timestamp: t1,
          weightKg: 59.0,
          impedanceOhm: 500,
          rawHex: '010203',
        ),
        const CalculatedMetricsData(
          bmi: 21.4,
          bodyFatPct: 22.8,
          muscleMassKg: 42.1,
          waterPct: 55.2,
          visceralFat: 4.0,
          boneMassKg: 2.5,
          bmrKcal: 1320.0,
        ),
        weeklyStat: WeeklyStatData(
          userId: userId,
          periodStart: DateTime.utc(2026, 11, 16),
          avgWeightKg: 59.0,
          minWeightKg: 59.0,
          maxWeightKg: 59.0,
          medianWeightKg: 59.0,
          measurementCount: 1,
        ),
        monthlyStat: MonthlyStatData(
          userId: userId,
          periodStart: DateTime.utc(2026, 11, 1),
          avgWeightKg: 59.0,
          minWeightKg: 59.0,
          maxWeightKg: 59.0,
          medianWeightKg: 59.0,
          measurementCount: 1,
        ),
      );

      expect(id1, greaterThan(0));
      await measurementRepo.flushPendingBackup();

      final range = await measurementRepo.getInRange(
        userId,
        DateTime.utc(2026, 11, 1),
        DateTime.utc(2026, 11, 30),
      );
      expect(range, hasLength(1));
      expect(range.single.raw.weightKg, 59.0);
      expect(range.single.metrics?.bmi, 21.4);

      final weekly = await measurementRepo.getWeeklyStats(userId);
      expect(weekly, hasLength(1));
      expect(weekly.single.avgWeightKg, 59.0);

      final monthly = await measurementRepo.getMonthlyStats(userId);
      expect(monthly, hasLength(1));
      expect(monthly.single.avgWeightKg, 59.0);

      final backupFile = File('${tempDir.path}/xiaomi_scale_backup.json');
      expect(await backupFile.exists(), isTrue);

      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(latestEvents.last?.raw.id, id1);
    });

    test('saveMeasurement rolls back entire transaction on mid-transaction FK error', () async {
      final userId = await userRepo.upsertUser(
        UserProfile(
          name: 'Evan',
          gender: Gender.male,
          birthdate: DateTime.utc(1985, 2, 20),
          heightCm: 176.0,
          targetWeightKg: 72.0,
        ),
      );

      await expectLater(
        measurementRepo.saveMeasurement(
          RawMeasurementData(
            userId: userId,
            timestamp: DateTime.utc(2026, 11, 17, 9, 0),
            weightKg: 75.0,
            rawHex: 'AABBCC',
          ),
          const CalculatedMetricsData(
            bmi: 24.2,
            bodyFatPct: 19.5,
            muscleMassKg: 56.0,
            waterPct: 57.0,
            visceralFat: 7.0,
            boneMassKg: 3.1,
            bmrKcal: 1690.0,
          ),
          weeklyStat: WeeklyStatData(
            userId: 99999,
            periodStart: DateTime.utc(2026, 11, 16),
            avgWeightKg: 75.0,
            minWeightKg: 75.0,
            maxWeightKg: 75.0,
            medianWeightKg: 75.0,
            measurementCount: 1,
          ),
        ),
        throwsA(isA<DatabaseException>()),
      );

      expect(await db.select(db.rawMeasurements).get(), isEmpty);
      expect(await db.select(db.calculatedMetrics).get(), isEmpty);
      expect(await db.select(db.weeklyStats).get(), isEmpty);
    });
  });
}
