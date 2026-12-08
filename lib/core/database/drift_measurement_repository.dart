import 'dart:async';

import 'package:drift/drift.dart';

import '../domain/entities/measurement.dart';
import '../domain/entities/stats.dart';
import '../domain/repositories/backup_service.dart';
import '../domain/repositories/measurement_repository.dart';
import '../errors/app_exception.dart';
import 'app_database.dart';

/// Drift-backed implementation of [MeasurementRepository] with ACID transactions
/// and post-commit debounced JSON backup.
class DriftMeasurementRepository implements MeasurementRepository {
  DriftMeasurementRepository(
    this._db, {
    this._backupService,
    this._backupDebounce = const Duration(milliseconds: 500),
  });

  final AppDatabase _db;
  final BackupService? _backupService;
  final Duration _backupDebounce;

  Timer? _backupTimer;
  Completer<void>? _pendingBackupCompleter;
  Future<void>? _inFlightBackup;
  bool _disposed = false;

  @override
  Future<int> saveMeasurement(
    RawMeasurementData raw,
    CalculatedMetricsData metrics, {
    WeeklyStatData? weeklyStat,
    MonthlyStatData? monthlyStat,
  }) async {
    final int measurementId;
    try {
      measurementId = await _db.transaction(() async {
        final rawId = await _db.into(_db.rawMeasurements).insert(
          RawMeasurementsCompanion.insert(
            userId: raw.userId,
            timestamp: raw.timestamp.toUtc(),
            weightKg: raw.weightKg,
            impedanceOhm: Value<int?>(raw.impedanceOhm),
            rawHex: raw.rawHex,
          ),
        );

        await _db.into(_db.calculatedMetrics).insert(
          CalculatedMetricsCompanion.insert(
            measurementId: rawId,
            bmi: metrics.bmi,
            bodyFatPct: metrics.bodyFatPct,
            muscleMassKg: metrics.muscleMassKg,
            waterPct: metrics.waterPct,
            visceralFat: metrics.visceralFat,
            boneMassKg: metrics.boneMassKg,
            bmrKcal: metrics.bmrKcal,
          ),
        );

        if (weeklyStat != null) {
          final weeklyCompanion = WeeklyStatsCompanion.insert(
            userId: weeklyStat.userId,
            periodStart: weeklyStat.periodStart.toUtc(),
            avgWeightKg: weeklyStat.avgWeightKg,
            minWeightKg: weeklyStat.minWeightKg,
            maxWeightKg: weeklyStat.maxWeightKg,
            medianWeightKg: weeklyStat.medianWeightKg,
            deltaFromPrevWeekKg: Value<double?>(weeklyStat.deltaFromPrevWeekKg),
            avgBodyFatPct: Value<double?>(weeklyStat.avgBodyFatPct),
            avgMuscleMassKg: Value<double?>(weeklyStat.avgMuscleMassKg),
            measurementCount: weeklyStat.measurementCount,
          );
          await _db.into(_db.weeklyStats).insert(
            weeklyCompanion,
            onConflict: DoUpdate<$WeeklyStatsTable, WeeklyStat>(
              (_) => weeklyCompanion,
              target: <Column<Object>>[
                _db.weeklyStats.userId,
                _db.weeklyStats.periodStart,
              ],
            ),
          );
        }

        if (monthlyStat != null) {
          final monthlyCompanion = MonthlyStatsCompanion.insert(
            userId: monthlyStat.userId,
            periodStart: monthlyStat.periodStart.toUtc(),
            avgWeightKg: monthlyStat.avgWeightKg,
            minWeightKg: monthlyStat.minWeightKg,
            maxWeightKg: monthlyStat.maxWeightKg,
            medianWeightKg: monthlyStat.medianWeightKg,
            deltaFromPrevMonthKg: Value<double?>(
              monthlyStat.deltaFromPrevMonthKg,
            ),
            fatChangeKg: Value<double?>(monthlyStat.fatChangeKg),
            muscleChangeKg: Value<double?>(monthlyStat.muscleChangeKg),
            goalAchievementPct: Value<double?>(monthlyStat.goalAchievementPct),
            measurementCount: monthlyStat.measurementCount,
          );
          await _db.into(_db.monthlyStats).insert(
            monthlyCompanion,
            onConflict: DoUpdate<$MonthlyStatsTable, MonthlyStat>(
              (_) => monthlyCompanion,
              target: <Column<Object>>[
                _db.monthlyStats.userId,
                _db.monthlyStats.periodStart,
              ],
            ),
          );
        }

        return rawId;
      });
    } catch (e, st) {
      throw DatabaseException(
        'Failed to save measurement transactionally',
        cause: e,
        stackTrace: st,
      );
    }

    _scheduleBackup();
    return measurementId;
  }

  void _scheduleBackup() {
    if (_disposed || _backupService == null) {
      return;
    }
    _backupTimer?.cancel();
    _pendingBackupCompleter ??= Completer<void>();
    _backupTimer = Timer(_backupDebounce, () async {
      await _runBackup();
    });
  }

  Future<void> _runBackup({bool force = false}) async {
    final service = _backupService;
    final completer = _pendingBackupCompleter;
    _pendingBackupCompleter = null;
    if (service == null || (_disposed && !force)) {
      if (completer != null && !completer.isCompleted) {
        completer.complete();
      }
      return;
    }
    final backupFuture = service.exportJsonBackup();
    _inFlightBackup = backupFuture;
    try {
      await backupFuture;
      if (completer != null && !completer.isCompleted) {
        completer.complete();
      }
    } catch (e, st) {
      if (completer != null && !completer.isCompleted) {
        if (_disposed) {
          completer.complete();
        } else {
          completer.completeError(e, st);
        }
      }
    } finally {
      if (identical(_inFlightBackup, backupFuture)) {
        _inFlightBackup = null;
      }
    }
  }

  /// Flushes any debounced backup immediately and awaits completion.
  Future<void> flushPendingBackup() async {
    if (_backupTimer?.isActive ?? false) {
      _backupTimer?.cancel();
      _backupTimer = null;
      await _runBackup();
      return;
    }
    final inFlight = _inFlightBackup;
    if (inFlight != null) {
      await inFlight;
    }
    final pending = _pendingBackupCompleter;
    if (pending != null) {
      await pending.future;
    }
  }

  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    try {
      if (_backupTimer?.isActive ?? false) {
        _backupTimer?.cancel();
        _backupTimer = null;
        await _runBackup(force: true);
      } else if (_inFlightBackup != null) {
        await _inFlightBackup;
      }
    } catch (_) {
      // Ignore backup errors during repository teardown.
    } finally {
      _backupTimer?.cancel();
      _backupTimer = null;
      final completer = _pendingBackupCompleter;
      _pendingBackupCompleter = null;
      if (completer != null && !completer.isCompleted) {
        completer.complete();
      }
    }
  }

  @override
  Stream<MeasurementWithMetrics?> watchLatest(int userId) {
    final query =
        _db.select(_db.rawMeasurements).join(<Join<HasResultSet, dynamic>>[
            leftOuterJoin(
              _db.calculatedMetrics,
              _db.calculatedMetrics.measurementId.equalsExp(
                _db.rawMeasurements.id,
              ),
            ),
          ])
          ..where(_db.rawMeasurements.userId.equals(userId))
          ..orderBy(<OrderingTerm>[
            OrderingTerm.desc(_db.rawMeasurements.timestamp),
            OrderingTerm.desc(_db.rawMeasurements.id),
          ])
          ..limit(1);

    return query.watch().map((List<TypedResult> rows) {
      if (rows.isEmpty) {
        return null;
      }
      return _mapJoinedRow(rows.first);
    });
  }

  @override
  Future<List<MeasurementWithMetrics>> getInRange(
    int userId,
    DateTime start,
    DateTime end,
  ) async {
    try {
      final utcStart = start.toUtc();
      final utcEnd = end.toUtc();
      final query =
          _db.select(_db.rawMeasurements).join(<Join<HasResultSet, dynamic>>[
              leftOuterJoin(
                _db.calculatedMetrics,
                _db.calculatedMetrics.measurementId.equalsExp(
                  _db.rawMeasurements.id,
                ),
              ),
            ])
            ..where(
              _db.rawMeasurements.userId.equals(userId) &
                  _db.rawMeasurements.timestamp.isBiggerOrEqualValue(utcStart) &
                  _db.rawMeasurements.timestamp.isSmallerOrEqualValue(utcEnd),
            )
            ..orderBy(<OrderingTerm>[
              OrderingTerm.asc(_db.rawMeasurements.timestamp),
              OrderingTerm.asc(_db.rawMeasurements.id),
            ]);

      final rows = await query.get();
      return rows.map(_mapJoinedRow).toList();
    } catch (e, st) {
      throw DatabaseException(
        'Failed to query measurements in range',
        cause: e,
        stackTrace: st,
      );
    }
  }

  @override
  Future<List<WeeklyStatData>> getWeeklyStats(
    int userId, {
    int limit = 12,
  }) async {
    try {
      final query = _db.select(_db.weeklyStats)
        ..where(($WeeklyStatsTable tbl) => tbl.userId.equals(userId))
        ..orderBy(<OrderingTerm Function($WeeklyStatsTable)>[
          ($WeeklyStatsTable tbl) => OrderingTerm.desc(tbl.periodStart),
        ])
        ..limit(limit);
      final rows = await query.get();
      return rows
          .map(
            (WeeklyStat row) => WeeklyStatData(
              id: row.id,
              userId: row.userId,
              periodStart: row.periodStart.toUtc(),
              avgWeightKg: row.avgWeightKg,
              minWeightKg: row.minWeightKg,
              maxWeightKg: row.maxWeightKg,
              medianWeightKg: row.medianWeightKg,
              deltaFromPrevWeekKg: row.deltaFromPrevWeekKg,
              avgBodyFatPct: row.avgBodyFatPct,
              avgMuscleMassKg: row.avgMuscleMassKg,
              measurementCount: row.measurementCount,
            ),
          )
          .toList();
    } catch (e, st) {
      throw DatabaseException(
        'Failed to load weekly stats',
        cause: e,
        stackTrace: st,
      );
    }
  }

  @override
  Future<List<MonthlyStatData>> getMonthlyStats(
    int userId, {
    int limit = 12,
  }) async {
    try {
      final query = _db.select(_db.monthlyStats)
        ..where(($MonthlyStatsTable tbl) => tbl.userId.equals(userId))
        ..orderBy(<OrderingTerm Function($MonthlyStatsTable)>[
          ($MonthlyStatsTable tbl) => OrderingTerm.desc(tbl.periodStart),
        ])
        ..limit(limit);
      final rows = await query.get();
      return rows
          .map(
            (MonthlyStat row) => MonthlyStatData(
              id: row.id,
              userId: row.userId,
              periodStart: row.periodStart.toUtc(),
              avgWeightKg: row.avgWeightKg,
              minWeightKg: row.minWeightKg,
              maxWeightKg: row.maxWeightKg,
              medianWeightKg: row.medianWeightKg,
              deltaFromPrevMonthKg: row.deltaFromPrevMonthKg,
              fatChangeKg: row.fatChangeKg,
              muscleChangeKg: row.muscleChangeKg,
              goalAchievementPct: row.goalAchievementPct,
              measurementCount: row.measurementCount,
            ),
          )
          .toList();
    } catch (e, st) {
      throw DatabaseException(
        'Failed to load monthly stats',
        cause: e,
        stackTrace: st,
      );
    }
  }

  @override
  Future<List<MeasurementWithMetrics>> getAllForUser(int userId) async {
    try {
      final query =
          _db.select(_db.rawMeasurements).join(<Join<HasResultSet, dynamic>>[
              leftOuterJoin(
                _db.calculatedMetrics,
                _db.calculatedMetrics.measurementId.equalsExp(
                  _db.rawMeasurements.id,
                ),
              ),
            ])
            ..where(_db.rawMeasurements.userId.equals(userId))
            ..orderBy(<OrderingTerm>[
              OrderingTerm.desc(_db.rawMeasurements.timestamp),
              OrderingTerm.desc(_db.rawMeasurements.id),
            ]);
      final rows = await query.get();
      return rows.map(_mapJoinedRow).toList();
    } catch (e, st) {
      throw DatabaseException(
        'Failed to load measurement history',
        cause: e,
        stackTrace: st,
      );
    }
  }

  @override
  Future<void> deleteMeasurement(int measurementId) async {
    try {
      await (_db.delete(_db.rawMeasurements)
            ..where((tbl) => tbl.id.equals(measurementId)))
          .go();
    } catch (e, st) {
      throw DatabaseException(
        'Failed to delete measurement $measurementId',
        cause: e,
        stackTrace: st,
      );
    }
    _scheduleBackup();
  }

  @override
  Future<void> reassignMeasurement(int measurementId, int targetUserId) async {
    try {
      await (_db.update(_db.rawMeasurements)
            ..where((tbl) => tbl.id.equals(measurementId)))
          .write(
            RawMeasurementsCompanion(userId: Value<int>(targetUserId)),
          );
    } catch (e, st) {
      throw DatabaseException(
        'Failed to reassign measurement $measurementId to user $targetUserId',
        cause: e,
        stackTrace: st,
      );
    }
    _scheduleBackup();
  }

  @override
  Future<void> replaceUserCalculatedData({
    required int userId,
    required Map<int, CalculatedMetricsData> metricsByMeasurementId,
    required List<WeeklyStatData> weeklyStats,
    required List<MonthlyStatData> monthlyStats,
  }) async {
    try {
      await _db.transaction(() async {
        for (final entry in metricsByMeasurementId.entries) {
          final m = entry.value;
          final companion = CalculatedMetricsCompanion.insert(
            measurementId: entry.key,
            bmi: m.bmi,
            bodyFatPct: m.bodyFatPct,
            muscleMassKg: m.muscleMassKg,
            waterPct: m.waterPct,
            visceralFat: m.visceralFat,
            boneMassKg: m.boneMassKg,
            bmrKcal: m.bmrKcal,
          );
          await _db.into(_db.calculatedMetrics).insert(
            companion,
            onConflict: DoUpdate<$CalculatedMetricsTable, CalculatedMetric>(
              (_) => companion,
              target: <Column<Object>>[_db.calculatedMetrics.measurementId],
            ),
          );
        }

        await (_db.delete(_db.weeklyStats)
              ..where((tbl) => tbl.userId.equals(userId)))
            .go();
        for (final stat in weeklyStats) {
          await _db.into(_db.weeklyStats).insert(
            WeeklyStatsCompanion.insert(
              userId: stat.userId,
              periodStart: stat.periodStart.toUtc(),
              avgWeightKg: stat.avgWeightKg,
              minWeightKg: stat.minWeightKg,
              maxWeightKg: stat.maxWeightKg,
              medianWeightKg: stat.medianWeightKg,
              deltaFromPrevWeekKg: Value<double?>(stat.deltaFromPrevWeekKg),
              avgBodyFatPct: Value<double?>(stat.avgBodyFatPct),
              avgMuscleMassKg: Value<double?>(stat.avgMuscleMassKg),
              measurementCount: stat.measurementCount,
            ),
          );
        }

        await (_db.delete(_db.monthlyStats)
              ..where((tbl) => tbl.userId.equals(userId)))
            .go();
        for (final stat in monthlyStats) {
          await _db.into(_db.monthlyStats).insert(
            MonthlyStatsCompanion.insert(
              userId: stat.userId,
              periodStart: stat.periodStart.toUtc(),
              avgWeightKg: stat.avgWeightKg,
              minWeightKg: stat.minWeightKg,
              maxWeightKg: stat.maxWeightKg,
              medianWeightKg: stat.medianWeightKg,
              deltaFromPrevMonthKg: Value<double?>(stat.deltaFromPrevMonthKg),
              fatChangeKg: Value<double?>(stat.fatChangeKg),
              muscleChangeKg: Value<double?>(stat.muscleChangeKg),
              goalAchievementPct: Value<double?>(stat.goalAchievementPct),
              measurementCount: stat.measurementCount,
            ),
          );
        }
      });
    } catch (e, st) {
      throw DatabaseException(
        'Failed to replace recalculated data for user $userId',
        cause: e,
        stackTrace: st,
      );
    }
    _scheduleBackup();
  }

  MeasurementWithMetrics _mapJoinedRow(TypedResult row) {
    final raw = row.readTable(_db.rawMeasurements);
    final metrics = row.readTableOrNull(_db.calculatedMetrics);

    return MeasurementWithMetrics(
      raw: RawMeasurementData(
        id: raw.id,
        userId: raw.userId,
        timestamp: raw.timestamp.toUtc(),
        weightKg: raw.weightKg,
        impedanceOhm: raw.impedanceOhm,
        rawHex: raw.rawHex,
      ),
      metrics: metrics == null
          ? null
          : CalculatedMetricsData(
              id: metrics.id,
              measurementId: metrics.measurementId,
              bmi: metrics.bmi,
              bodyFatPct: metrics.bodyFatPct,
              muscleMassKg: metrics.muscleMassKg,
              waterPct: metrics.waterPct,
              visceralFat: metrics.visceralFat,
              boneMassKg: metrics.boneMassKg,
              bmrKcal: metrics.bmrKcal,
            ),
    );
  }
}
