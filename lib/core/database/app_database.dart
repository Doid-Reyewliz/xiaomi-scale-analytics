import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:drift_flutter/drift_flutter.dart';

import 'tables.dart';

part 'app_database.g.dart';

@DriftDatabase(
  tables: <Type>[
    Users,
    RawMeasurements,
    CalculatedMetrics,
    WeeklyStats,
    MonthlyStats,
    ScaleConfigs,
    AppSettings,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor]) : super(executor ?? _openConnection());

  factory AppDatabase.inMemory() => AppDatabase(NativeDatabase.memory());

  @override
  int get schemaVersion => 5;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (Migrator m) async {
      await m.createAll();
    },
    onUpgrade: (Migrator m, int from, int to) async {
      if (from < 2) {
        await customStatement(
          'ALTER TABLE calculated_metrics ADD COLUMN bmi REAL NOT NULL DEFAULT 0.0',
        );
        await customStatement(
          'ALTER TABLE calculated_metrics ADD COLUMN bone_mass_kg REAL NOT NULL DEFAULT 0.0',
        );
      }
      if (from < 3) {
        await m.createTable(scaleConfigs);
      }
      if (from < 4) {
        await m.createTable(appSettings);
      }
      if (from < 5) {
        await customStatement(
          'ALTER TABLE users ADD COLUMN avatar_path TEXT',
        );
      }
    },
    beforeOpen: (OpeningDetails details) async {
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );

  static QueryExecutor _openConnection() {
    return driftDatabase(name: 'xiaomi_scale_analytics');
  }
}
