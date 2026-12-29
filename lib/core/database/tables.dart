import 'package:drift/drift.dart';

/// User profiles table.
class Users extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();
  TextColumn get gender => text()();
  DateTimeColumn get birthdate => dateTime()();
  RealColumn get heightCm => real()();
  RealColumn get targetWeightKg => real()();
  TextColumn get avatarPath => text().nullable()();
}

/// Raw BLE measurements table.
@TableIndex(name: 'idx_raw_user_timestamp', columns: {#userId, #timestamp})
class RawMeasurements extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get userId =>
      integer().references(Users, #id, onDelete: KeyAction.cascade)();
  DateTimeColumn get timestamp => dateTime()();
  RealColumn get weightKg => real()();
  IntColumn get impedanceOhm => integer().nullable()();
  TextColumn get rawHex => text()();
}

/// Calculated BIA body composition metrics table (1:1 with RawMeasurements).
class CalculatedMetrics extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get measurementId => integer().unique().references(
    RawMeasurements,
    #id,
    onDelete: KeyAction.cascade,
  )();
  RealColumn get bmi => real()();
  RealColumn get bodyFatPct => real()();
  RealColumn get muscleMassKg => real()();
  RealColumn get waterPct => real()();
  RealColumn get visceralFat => real()();
  RealColumn get boneMassKg => real()();
  RealColumn get bmrKcal => real()();
}

/// Cached weekly aggregated statistics table.
@TableIndex(name: 'idx_weekly_user_period', columns: {#userId, #periodStart})
class WeeklyStats extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get userId =>
      integer().references(Users, #id, onDelete: KeyAction.cascade)();
  DateTimeColumn get periodStart => dateTime()();
  RealColumn get avgWeightKg => real()();
  RealColumn get minWeightKg => real()();
  RealColumn get maxWeightKg => real()();
  RealColumn get medianWeightKg => real()();
  RealColumn get deltaFromPrevWeekKg => real().nullable()();
  RealColumn get avgBodyFatPct => real().nullable()();
  RealColumn get avgMuscleMassKg => real().nullable()();
  IntColumn get measurementCount => integer()();

  @override
  List<Set<Column<Object>>> get uniqueKeys => <Set<Column<Object>>>[
    <Column<Object>>{userId, periodStart},
  ];
}

/// Cached monthly aggregated statistics table.
@TableIndex(name: 'idx_monthly_user_period', columns: {#userId, #periodStart})
class MonthlyStats extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get userId =>
      integer().references(Users, #id, onDelete: KeyAction.cascade)();
  DateTimeColumn get periodStart => dateTime()();
  RealColumn get avgWeightKg => real()();
  RealColumn get minWeightKg => real()();
  RealColumn get maxWeightKg => real()();
  RealColumn get medianWeightKg => real()();
  RealColumn get deltaFromPrevMonthKg => real().nullable()();
  RealColumn get fatChangeKg => real().nullable()();
  RealColumn get muscleChangeKg => real().nullable()();
  RealColumn get goalAchievementPct => real().nullable()();
  IntColumn get measurementCount => integer()();

  @override
  List<Set<Column<Object>>> get uniqueKeys => <Set<Column<Object>>>[
    <Column<Object>>{userId, periodStart},
  ];
}

/// Configured encrypted Xiaomi MiBeacon BLE scales (e.g. S400 / S200).
class ScaleConfigs extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get label =>
      text().withDefault(const Constant<String>('Xiaomi Scale S400'))();
  TextColumn get macAddress => text().nullable()();
  TextColumn get bindkeyHex => text()();
  DateTimeColumn get updatedAt => dateTime()();
}

/// Singleton persisted application settings table (row id = 1).
class AppSettings extends Table {
  IntColumn get id => integer()();
  IntColumn get selectedUserId => integer().nullable()();
  BoolColumn get soundEnabled =>
      boolean().withDefault(const Constant<bool>(true))();
  TextColumn get weightUnit =>
      text().withDefault(const Constant<String>('kg'))();
  TextColumn get themeMode =>
      text().withDefault(const Constant<String>('system'))();
  TextColumn get localeCode =>
      text().withDefault(const Constant<String>('system'))();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{id};
}
