import 'dart:io';

import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqlite3/sqlite3.dart' as sql;

import 'package:xiaomi_scale_analytics/core/database/app_database.dart';

void main() {
  group('AppDatabase', () {
    late AppDatabase db;

    setUp(() {
      db = AppDatabase.inMemory();
    });

    tearDown(() async {
      await db.close();
    });

    test('enables PRAGMA foreign_keys = ON on open', () async {
      final row = await db.customSelect('PRAGMA foreign_keys').getSingle();
      expect(row.read<int>('foreign_keys'), 1);
    });

    test('enforces foreign key constraints on insert', () async {
      await expectLater(
        db
            .into(db.rawMeasurements)
            .insert(
              RawMeasurementsCompanion.insert(
                userId: 999,
                timestamp: DateTime.utc(2026, 11, 17, 8, 0),
                weightKg: 72.5,
                rawHex: '02A6B8E9070B11080000',
              ),
            ),
        throwsA(isA<Exception>()),
      );

      await expectLater(
        db
            .into(db.calculatedMetrics)
            .insert(
              CalculatedMetricsCompanion.insert(
                measurementId: 999,
                bmi: 22.5,
                bodyFatPct: 18.0,
                muscleMassKg: 55.0,
                waterPct: 58.0,
                visceralFat: 6.0,
                boneMassKg: 3.1,
                bmrKcal: 1680.0,
              ),
            ),
        throwsA(isA<Exception>()),
      );
    });

    test('cascades delete from Users to all child tables', () async {
      final userId = await db
          .into(db.users)
          .insert(
            UsersCompanion.insert(
              name: 'Alice',
              gender: 'female',
              birthdate: DateTime.utc(1992, 5, 14),
              heightCm: 168.0,
              targetWeightKg: 60.0,
            ),
          );

      final measurementId = await db
          .into(db.rawMeasurements)
          .insert(
            RawMeasurementsCompanion.insert(
              userId: userId,
              timestamp: DateTime.utc(2026, 11, 17, 8, 30),
              weightKg: 62.4,
              impedanceOhm: const Value<int?>(512),
              rawHex: '02A6B8E9070B11081E00020030',
            ),
          );

      await db
          .into(db.calculatedMetrics)
          .insert(
            CalculatedMetricsCompanion.insert(
              measurementId: measurementId,
              bmi: 22.1,
              bodyFatPct: 24.5,
              muscleMassKg: 43.2,
              waterPct: 53.0,
              visceralFat: 4.0,
              boneMassKg: 2.5,
              bmrKcal: 1380.0,
            ),
          );

      await db
          .into(db.weeklyStats)
          .insert(
            WeeklyStatsCompanion.insert(
              userId: userId,
              periodStart: DateTime.utc(2026, 11, 16),
              avgWeightKg: 62.4,
              minWeightKg: 62.4,
              maxWeightKg: 62.4,
              medianWeightKg: 62.4,
              measurementCount: 1,
            ),
          );

      await db
          .into(db.monthlyStats)
          .insert(
            MonthlyStatsCompanion.insert(
              userId: userId,
              periodStart: DateTime.utc(2026, 11, 1),
              avgWeightKg: 62.4,
              minWeightKg: 62.4,
              maxWeightKg: 62.4,
              medianWeightKg: 62.4,
              measurementCount: 1,
            ),
          );

      await (db.delete(db.users)..where(($UsersTable t) => t.id.equals(userId))).go();

      expect(await db.select(db.rawMeasurements).get(), isEmpty);
      expect(await db.select(db.calculatedMetrics).get(), isEmpty);
      expect(await db.select(db.weeklyStats).get(), isEmpty);
      expect(await db.select(db.monthlyStats).get(), isEmpty);
    });

    test('creates composite indexes and uses idx_raw_user_timestamp in query plan', () async {
      final indexRows = await db
          .customSelect(
            "SELECT name FROM sqlite_master WHERE type = 'index' AND name IN "
            "('idx_raw_user_timestamp', 'idx_weekly_user_period', 'idx_monthly_user_period')",
          )
          .get();
      final indexNames = indexRows
          .map((QueryRow r) => r.read<String>('name'))
          .toSet();
      expect(
        indexNames,
        containsAll(<String>[
          'idx_raw_user_timestamp',
          'idx_weekly_user_period',
          'idx_monthly_user_period',
        ]),
      );

      final planRows = await db
          .customSelect(
            'EXPLAIN QUERY PLAN '
            'SELECT * FROM raw_measurements '
            'WHERE user_id = 1 AND timestamp >= 0 '
            'ORDER BY timestamp DESC',
          )
          .get();
      final details = planRows
          .map((QueryRow r) => r.read<String>('detail'))
          .join(' | ');
      expect(details, contains('idx_raw_user_timestamp'));
    });

    test('migrates v1 SQLite fixture to v2 adding bmi and bone_mass_kg', () async {
      final tempDir = await Directory.systemTemp.createTemp('drift_mig_test_');
      addTearDown(() async {
        if (await tempDir.exists()) {
          await tempDir.delete(recursive: true);
        }
      });
      final dbFile = File(p.join(tempDir.path, 'v1_fixture.sqlite'));

      final rawDb = sql.sqlite3.open(dbFile.path);
      try {
        rawDb.execute('''
          PRAGMA foreign_keys = ON;
          CREATE TABLE users (
            id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL,
            gender TEXT NOT NULL,
            birthdate INTEGER NOT NULL,
            height_cm REAL NOT NULL,
            target_weight_kg REAL NOT NULL
          );
          CREATE TABLE raw_measurements (
            id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
            user_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
            timestamp INTEGER NOT NULL,
            weight_kg REAL NOT NULL,
            impedance_ohm INTEGER NULL,
            raw_hex TEXT NOT NULL
          );
          CREATE TABLE calculated_metrics (
            id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
            measurement_id INTEGER NOT NULL UNIQUE REFERENCES raw_measurements(id) ON DELETE CASCADE,
            body_fat_pct REAL NOT NULL,
            muscle_mass_kg REAL NOT NULL,
            water_pct REAL NOT NULL,
            visceral_fat REAL NOT NULL,
            bmr_kcal REAL NOT NULL
          );
          CREATE TABLE weekly_stats (
            id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
            user_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
            period_start INTEGER NOT NULL,
            avg_weight_kg REAL NOT NULL,
            min_weight_kg REAL NOT NULL,
            max_weight_kg REAL NOT NULL,
            median_weight_kg REAL NOT NULL,
            delta_from_prev_week_kg REAL NULL,
            avg_body_fat_pct REAL NULL,
            avg_muscle_mass_kg REAL NULL,
            measurement_count INTEGER NOT NULL,
            UNIQUE (user_id, period_start)
          );
          CREATE TABLE monthly_stats (
            id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
            user_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
            period_start INTEGER NOT NULL,
            avg_weight_kg REAL NOT NULL,
            min_weight_kg REAL NOT NULL,
            max_weight_kg REAL NOT NULL,
            median_weight_kg REAL NOT NULL,
            delta_from_prev_month_kg REAL NULL,
            fat_change_kg REAL NULL,
            muscle_change_kg REAL NULL,
            goal_achievement_pct REAL NULL,
            measurement_count INTEGER NOT NULL,
            UNIQUE (user_id, period_start)
          );
          INSERT INTO users (id, name, gender, birthdate, height_cm, target_weight_kg)
          VALUES (1, 'Legacy User', 'male', 631152000, 180.0, 75.0);
          INSERT INTO raw_measurements (id, user_id, timestamp, weight_kg, impedance_ohm, raw_hex)
          VALUES (1, 1, 1700000000, 80.0, 500, 'AABBCC');
          INSERT INTO calculated_metrics (id, measurement_id, body_fat_pct, muscle_mass_kg, water_pct, visceral_fat, bmr_kcal)
          VALUES (1, 1, 20.5, 58.0, 56.0, 8.0, 1750.0);
          PRAGMA user_version = 1;
        ''');
      } finally {
        rawDb.close();
      }

      final upgradedDb = AppDatabase(NativeDatabase(dbFile));
      addTearDown(() async => upgradedDb.close());

      final tableInfo = await upgradedDb
          .customSelect('PRAGMA table_info(calculated_metrics)')
          .get();
      final colNames = tableInfo
          .map((QueryRow r) => r.read<String>('name'))
          .toSet();
      expect(colNames, containsAll(<String>['bmi', 'bone_mass_kg']));

      final migratedMetrics = await upgradedDb
          .select(upgradedDb.calculatedMetrics)
          .getSingle();
      expect(migratedMetrics.bodyFatPct, 20.5);
      expect(migratedMetrics.bmi, 0.0);
      expect(migratedMetrics.boneMassKg, 0.0);

      final userVersionRow = await upgradedDb
          .customSelect('PRAGMA user_version')
          .getSingle();
      expect(userVersionRow.read<int>('user_version'), 5);
    });

    test('migrates v2 SQLite fixture to v3 preserving users/measurements and adding scale_configs', () async {
      final tempDir = await Directory.systemTemp.createTemp('drift_mig_v2_v3_');
      addTearDown(() async {
        if (await tempDir.exists()) {
          await tempDir.delete(recursive: true);
        }
      });
      final dbFile = File(p.join(tempDir.path, 'v2_fixture.sqlite'));

      final rawDb = sql.sqlite3.open(dbFile.path);
      try {
        rawDb.execute('''
          PRAGMA foreign_keys = ON;
          CREATE TABLE users (
            id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL,
            gender TEXT NOT NULL,
            birthdate INTEGER NOT NULL,
            height_cm REAL NOT NULL,
            target_weight_kg REAL NOT NULL
          );
          CREATE TABLE raw_measurements (
            id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
            user_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
            timestamp INTEGER NOT NULL,
            weight_kg REAL NOT NULL,
            impedance_ohm INTEGER NULL,
            raw_hex TEXT NOT NULL
          );
          CREATE TABLE calculated_metrics (
            id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
            measurement_id INTEGER NOT NULL UNIQUE REFERENCES raw_measurements(id) ON DELETE CASCADE,
            bmi REAL NOT NULL,
            body_fat_pct REAL NOT NULL,
            muscle_mass_kg REAL NOT NULL,
            water_pct REAL NOT NULL,
            visceral_fat REAL NOT NULL,
            bone_mass_kg REAL NOT NULL,
            bmr_kcal REAL NOT NULL
          );
          CREATE TABLE weekly_stats (
            id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
            user_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
            period_start INTEGER NOT NULL,
            avg_weight_kg REAL NOT NULL,
            min_weight_kg REAL NOT NULL,
            max_weight_kg REAL NOT NULL,
            median_weight_kg REAL NOT NULL,
            delta_from_prev_week_kg REAL NULL,
            avg_body_fat_pct REAL NULL,
            avg_muscle_mass_kg REAL NULL,
            measurement_count INTEGER NOT NULL,
            UNIQUE (user_id, period_start)
          );
          CREATE TABLE monthly_stats (
            id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
            user_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
            period_start INTEGER NOT NULL,
            avg_weight_kg REAL NOT NULL,
            min_weight_kg REAL NOT NULL,
            max_weight_kg REAL NOT NULL,
            median_weight_kg REAL NOT NULL,
            delta_from_prev_month_kg REAL NULL,
            fat_change_kg REAL NULL,
            muscle_change_kg REAL NULL,
            goal_achievement_pct REAL NULL,
            measurement_count INTEGER NOT NULL,
            UNIQUE (user_id, period_start)
          );
          INSERT INTO users (id, name, gender, birthdate, height_cm, target_weight_kg)
          VALUES (1, 'Fara', 'male', 788918400, 173.0, 63.0);
          INSERT INTO raw_measurements (id, user_id, timestamp, weight_kg, impedance_ohm, raw_hex)
          VALUES (1, 1, 1700000000, 69.9, 543, 'AABBCC');
          INSERT INTO calculated_metrics (id, measurement_id, bmi, body_fat_pct, muscle_mass_kg, water_pct, visceral_fat, bone_mass_kg, bmr_kcal)
          VALUES (1, 1, 23.4, 18.0, 54.0, 58.0, 7.0, 2.9, 1650.0);
          PRAGMA user_version = 2;
        ''');
      } finally {
        rawDb.close();
      }

      final upgradedDb = AppDatabase(NativeDatabase(dbFile));
      addTearDown(() async => upgradedDb.close());

      final preservedUser = await upgradedDb.select(upgradedDb.users).getSingle();
      expect(preservedUser.name, 'Fara');
      expect(preservedUser.heightCm, 173.0);
      expect(preservedUser.targetWeightKg, 63.0);

      final preservedRaw = await upgradedDb.select(upgradedDb.rawMeasurements).getSingle();
      expect(preservedRaw.weightKg, 69.9);
      expect(preservedRaw.impedanceOhm, 543);

      final preservedMetrics = await upgradedDb.select(upgradedDb.calculatedMetrics).getSingle();
      expect(preservedMetrics.bmi, 23.4);

      final scaleTables = await upgradedDb
          .customSelect(
            "SELECT name FROM sqlite_master WHERE type = 'table' AND name = 'scale_configs'",
          )
          .get();
      expect(scaleTables, hasLength(1));

      final insertedId = await upgradedDb
          .into(upgradedDb.scaleConfigs)
          .insert(
            ScaleConfigsCompanion.insert(
              macAddress: const Value<String?>('8C:D0:B2:F6:BE:EF'),
              bindkeyHex: '0728974d657a4b60964c1b1677f35f7c',
              updatedAt: DateTime.utc(2026, 11, 24),
            ),
          );
      expect(insertedId, greaterThan(0));

      final userVersionRow = await upgradedDb
          .customSelect('PRAGMA user_version')
          .getSingle();
      expect(userVersionRow.read<int>('user_version'), 5);
    });
  });
}
