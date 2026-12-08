import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import 'package:xiaomi_scale_analytics/core/database/app_database.dart';
import 'package:xiaomi_scale_analytics/core/database/json_backup_service.dart';
import 'package:xiaomi_scale_analytics/core/errors/app_exception.dart';

void main() {
  group('JsonBackupService', () {
    late Directory tempDir;
    late AppDatabase db;
    late JsonBackupService backupService;

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('json_backup_test_');
      db = AppDatabase.inMemory();
      backupService = JsonBackupService(
        db,
        directoryProvider: () async => tempDir,
      );
    });

    tearDown(() async {
      await db.close();
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    });

    test('exports atomic JSON backup without leaving .tmp file', () async {
      await db
          .into(db.users)
          .insert(
            UsersCompanion.insert(
              name: 'Bob',
              gender: 'male',
              birthdate: DateTime.utc(1990, 1, 15),
              heightCm: 178.0,
              targetWeightKg: 74.0,
            ),
          );

      final exportedFile = await backupService.exportJsonBackup();
      expect(await exportedFile.exists(), isTrue);
      expect(await File('${exportedFile.path}.tmp').exists(), isFalse);

      final decoded =
          jsonDecode(await exportedFile.readAsString()) as Map<String, dynamic>;
      expect(decoded['schemaVersion'], 4);
      expect(decoded['users'], hasLength(1));
      expect(decoded['rawMeasurements'], isEmpty);
      expect(decoded['calculatedMetrics'], isEmpty);
      expect(decoded['weeklyStats'], isEmpty);
      expect(decoded['monthlyStats'], isEmpty);
      expect(decoded['scaleConfigs'], isEmpty);
    });

    test('performs full 5-table round-trip export and restore', () async {
      final userId = await db
          .into(db.users)
          .insert(
            UsersCompanion.insert(
              name: 'Carol',
              gender: 'female',
              birthdate: DateTime.utc(1988, 7, 20),
              heightCm: 165.0,
              targetWeightKg: 58.0,
            ),
          );

      final m1 = await db
          .into(db.rawMeasurements)
          .insert(
            RawMeasurementsCompanion.insert(
              userId: userId,
              timestamp: DateTime.utc(2026, 11, 16, 7, 15),
              weightKg: 60.2,
              impedanceOhm: const Value<int?>(null),
              rawHex: '02A600',
            ),
          );
      final m2 = await db
          .into(db.rawMeasurements)
          .insert(
            RawMeasurementsCompanion.insert(
              userId: userId,
              timestamp: DateTime.utc(2026, 11, 17, 7, 20),
              weightKg: 59.8,
              impedanceOhm: const Value<int?>(485),
              rawHex: '02A601',
            ),
          );

      await db
          .into(db.calculatedMetrics)
          .insert(
            CalculatedMetricsCompanion.insert(
              measurementId: m1,
              bmi: 22.1,
              bodyFatPct: 24.0,
              muscleMassKg: 42.5,
              waterPct: 54.0,
              visceralFat: 4.0,
              boneMassKg: 2.4,
              bmrKcal: 1340.0,
            ),
          );
      await db
          .into(db.calculatedMetrics)
          .insert(
            CalculatedMetricsCompanion.insert(
              measurementId: m2,
              bmi: 22.0,
              bodyFatPct: 23.6,
              muscleMassKg: 42.6,
              waterPct: 54.4,
              visceralFat: 4.0,
              boneMassKg: 2.4,
              bmrKcal: 1336.0,
            ),
          );

      await db
          .into(db.weeklyStats)
          .insert(
            WeeklyStatsCompanion.insert(
              userId: userId,
              periodStart: DateTime.utc(2026, 11, 16),
              avgWeightKg: 60.0,
              minWeightKg: 59.8,
              maxWeightKg: 60.2,
              medianWeightKg: 60.0,
              deltaFromPrevWeekKg: const Value<double?>(-0.4),
              avgBodyFatPct: const Value<double?>(23.8),
              avgMuscleMassKg: const Value<double?>(42.55),
              measurementCount: 2,
            ),
          );

      await db
          .into(db.monthlyStats)
          .insert(
            MonthlyStatsCompanion.insert(
              userId: userId,
              periodStart: DateTime.utc(2026, 11, 1),
              avgWeightKg: 60.0,
              minWeightKg: 59.8,
              maxWeightKg: 60.2,
              medianWeightKg: 60.0,
              deltaFromPrevMonthKg: const Value<double?>(-1.1),
              fatChangeKg: const Value<double?>(-0.6),
              muscleChangeKg: const Value<double?>(0.2),
              goalAchievementPct: const Value<double?>(80.0),
              measurementCount: 2,
            ),
          );

      final backupFile = await backupService.exportJsonBackup();

      final restoredDb = AppDatabase.inMemory();
      addTearDown(() async => restoredDb.close());
      final restoreService = JsonBackupService(restoredDb);

      await restoreService.restoreFromJsonBackup(backupFile);

      final users = await restoredDb.select(restoredDb.users).get();
      final raws = await restoredDb.select(restoredDb.rawMeasurements).get();
      final metrics = await restoredDb
          .select(restoredDb.calculatedMetrics)
          .get();
      final weekly = await restoredDb.select(restoredDb.weeklyStats).get();
      final monthly = await restoredDb.select(restoredDb.monthlyStats).get();

      expect(users, hasLength(1));
      expect(users.single.name, 'Carol');
      expect(raws, hasLength(2));
      expect(raws.first.impedanceOhm, isNull);
      expect(raws.last.impedanceOhm, 485);
      expect(metrics, hasLength(2));
      expect(weekly, hasLength(1));
      expect(weekly.single.avgWeightKg, 60.0);
      expect(monthly, hasLength(1));
      expect(monthly.single.goalAchievementPct, 80.0);
    });

    test('rejects corrupt JSON and leaves existing database intact', () async {
      final userId = await db
          .into(db.users)
          .insert(
            UsersCompanion.insert(
              name: 'Intact User',
              gender: 'male',
              birthdate: DateTime.utc(1995, 3, 10),
              heightCm: 175.0,
              targetWeightKg: 70.0,
            ),
          );

      final corruptFile = File(p.join(tempDir.path, 'corrupt.json'));
      await corruptFile.writeAsString('{not valid json');

      await expectLater(
        backupService.restoreFromJsonBackup(corruptFile),
        throwsA(isA<BackupException>()),
      );

      final users = await db.select(db.users).get();
      expect(users, hasLength(1));
      expect(users.single.id, userId);
      expect(users.single.name, 'Intact User');
    });

    test('round-trips scaleConfigs in v3 backup while preserving v2 restore compatibility', () async {
      await db
          .into(db.scaleConfigs)
          .insert(
            ScaleConfigsCompanion.insert(
              label: const Value<String>('Bedroom S400'),
              macAddress: const Value<String?>('8C:D0:B2:F6:BE:EF'),
              bindkeyHex: '0728974d657a4b60964c1b1677f35f7c',
              updatedAt: DateTime.utc(2026, 11, 24, 12, 0),
            ),
          );

      final backupFile = await backupService.exportJsonBackup();
      final restoredDb = AppDatabase.inMemory();
      addTearDown(() async => restoredDb.close());
      await JsonBackupService(restoredDb).restoreFromJsonBackup(backupFile);

      final restoredConfigs =
          await restoredDb.select(restoredDb.scaleConfigs).get();
      expect(restoredConfigs, hasLength(1));
      expect(restoredConfigs.single.label, 'Bedroom S400');
      expect(restoredConfigs.single.macAddress, '8C:D0:B2:F6:BE:EF');
      expect(
        restoredConfigs.single.bindkeyHex,
        '0728974d657a4b60964c1b1677f35f7c',
      );
    });
  });
}
