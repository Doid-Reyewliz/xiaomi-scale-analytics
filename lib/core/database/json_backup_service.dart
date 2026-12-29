import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../domain/entities/enums.dart';
import '../domain/repositories/backup_service.dart';
import '../errors/app_exception.dart';
import 'app_database.dart';

/// Atomic local JSON backup and transactional restore service.
class JsonBackupService implements BackupService {
  JsonBackupService(
    this._db, {
    Future<Directory> Function()? directoryProvider,
    this._defaultFileName = 'xiaomi_scale_backup.json',
  }) : _directoryProvider =
           directoryProvider ?? getApplicationDocumentsDirectory;

  final AppDatabase _db;
  final Future<Directory> Function() _directoryProvider;
  final String _defaultFileName;

  @override
  Future<File> exportJsonBackup({
    String? targetPath,
    bool includeScaleConfigs = true,
  }) async {
    try {
      final File targetFile;
      if (targetPath != null) {
        targetFile = File(targetPath);
      } else {
        final dir = await _directoryProvider();
        targetFile = File(p.join(dir.path, _defaultFileName));
      }

      await targetFile.parent.create(recursive: true);

      final Map<String, Object?> payload = await _db.transaction(() async {
        final users = await _db.select(_db.users).get();
        final rawMeasurements = await _db.select(_db.rawMeasurements).get();
        final calculatedMetrics = await _db.select(_db.calculatedMetrics).get();
        final weeklyStats = await _db.select(_db.weeklyStats).get();
        final monthlyStats = await _db.select(_db.monthlyStats).get();
        final scaleConfigs = includeScaleConfigs
            ? await _db.select(_db.scaleConfigs).get()
            : const <ScaleConfig>[];

        return <String, Object?>{
          'schemaVersion': _db.schemaVersion,
          'exportedAt': DateTime.now().toUtc().toIso8601String(),
          'users': users
              .map(
                (User u) => <String, Object?>{
                  'id': u.id,
                  'name': u.name,
                  'gender': u.gender,
                  'birthdate': u.birthdate.toUtc().toIso8601String(),
                  'heightCm': u.heightCm,
                  'targetWeightKg': u.targetWeightKg,
                  if (u.avatarPath != null) 'avatarPath': u.avatarPath,
                },
              )
              .toList(),
          'rawMeasurements': rawMeasurements
              .map(
                (RawMeasurement r) => <String, Object?>{
                  'id': r.id,
                  'userId': r.userId,
                  'timestamp': r.timestamp.toUtc().toIso8601String(),
                  'weightKg': r.weightKg,
                  'impedanceOhm': r.impedanceOhm,
                  'rawHex': r.rawHex,
                },
              )
              .toList(),
          'calculatedMetrics': calculatedMetrics
              .map(
                (CalculatedMetric m) => <String, Object?>{
                  'id': m.id,
                  'measurementId': m.measurementId,
                  'bmi': m.bmi,
                  'bodyFatPct': m.bodyFatPct,
                  'muscleMassKg': m.muscleMassKg,
                  'waterPct': m.waterPct,
                  'visceralFat': m.visceralFat,
                  'boneMassKg': m.boneMassKg,
                  'bmrKcal': m.bmrKcal,
                },
              )
              .toList(),
          'weeklyStats': weeklyStats
              .map(
                (WeeklyStat w) => <String, Object?>{
                  'id': w.id,
                  'userId': w.userId,
                  'periodStart': w.periodStart.toUtc().toIso8601String(),
                  'avgWeightKg': w.avgWeightKg,
                  'minWeightKg': w.minWeightKg,
                  'maxWeightKg': w.maxWeightKg,
                  'medianWeightKg': w.medianWeightKg,
                  'deltaFromPrevWeekKg': w.deltaFromPrevWeekKg,
                  'avgBodyFatPct': w.avgBodyFatPct,
                  'avgMuscleMassKg': w.avgMuscleMassKg,
                  'measurementCount': w.measurementCount,
                },
              )
              .toList(),
          'monthlyStats': monthlyStats
              .map(
                (MonthlyStat m) => <String, Object?>{
                  'id': m.id,
                  'userId': m.userId,
                  'periodStart': m.periodStart.toUtc().toIso8601String(),
                  'avgWeightKg': m.avgWeightKg,
                  'minWeightKg': m.minWeightKg,
                  'maxWeightKg': m.maxWeightKg,
                  'medianWeightKg': m.medianWeightKg,
                  'deltaFromPrevMonthKg': m.deltaFromPrevMonthKg,
                  'fatChangeKg': m.fatChangeKg,
                  'muscleChangeKg': m.muscleChangeKg,
                  'goalAchievementPct': m.goalAchievementPct,
                  'measurementCount': m.measurementCount,
                },
              )
              .toList(),
          'scaleConfigs': scaleConfigs
              .map(
                (ScaleConfig s) => <String, Object?>{
                  'id': s.id,
                  'label': s.label,
                  'macAddress': s.macAddress,
                  'bindkeyHex': s.bindkeyHex,
                  'updatedAt': s.updatedAt.toUtc().toIso8601String(),
                },
              )
              .toList(),
        };
      });

      final tmpFile = File('${targetFile.path}.tmp');
      final encoded = const JsonEncoder.withIndent('  ').convert(payload);
      await tmpFile.writeAsString(encoded, flush: true);
      await tmpFile.rename(targetFile.path);
      return targetFile;
    } catch (e, st) {
      if (e is BackupException) rethrow;
      throw BackupException(
        'Failed to export JSON backup',
        cause: e,
        stackTrace: st,
      );
    }
  }

  @override
  Future<void> restoreFromJsonBackup(File file) async {
    try {
      if (!await file.exists()) {
        throw BackupException('Backup file does not exist: ${file.path}');
      }

      final rawContent = await file.readAsString();
      final decoded = jsonDecode(rawContent);
      if (decoded is! Map<String, dynamic>) {
        throw const BackupException('Backup root must be a JSON object');
      }

      final schemaVersion = decoded['schemaVersion'];
      if (schemaVersion is! int ||
          schemaVersion < 1 ||
          schemaVersion > _db.schemaVersion) {
        throw BackupException('Unsupported backup schemaVersion: $schemaVersion');
      }

      final users = _parseUsers(_requireList(decoded, 'users'));
      final rawMeasurements = _parseRawMeasurements(
        _requireList(decoded, 'rawMeasurements'),
      );
      final calculatedMetrics = _parseCalculatedMetrics(
        _requireList(decoded, 'calculatedMetrics'),
        schemaVersion: schemaVersion,
      );
      final weeklyStats = _parseWeeklyStats(
        _requireList(decoded, 'weeklyStats'),
      );
      final monthlyStats = _parseMonthlyStats(
        _requireList(decoded, 'monthlyStats'),
      );
      final hasScaleConfigs = decoded.containsKey('scaleConfigs');
      final scaleConfigs = hasScaleConfigs
          ? _parseScaleConfigs(_requireList(decoded, 'scaleConfigs'))
          : const <ScaleConfigsCompanion>[];

      await _db.transaction(() async {
        await _db.delete(_db.calculatedMetrics).go();
        await _db.delete(_db.weeklyStats).go();
        await _db.delete(_db.monthlyStats).go();
        await _db.delete(_db.rawMeasurements).go();
        await _db.delete(_db.users).go();
        if (hasScaleConfigs) {
          await _db.delete(_db.scaleConfigs).go();
        }

        await _db.batch((Batch b) {
          if (users.isNotEmpty) {
            b.insertAll(_db.users, users);
          }
          if (rawMeasurements.isNotEmpty) {
            b.insertAll(_db.rawMeasurements, rawMeasurements);
          }
          if (calculatedMetrics.isNotEmpty) {
            b.insertAll(_db.calculatedMetrics, calculatedMetrics);
          }
          if (weeklyStats.isNotEmpty) {
            b.insertAll(_db.weeklyStats, weeklyStats);
          }
          if (monthlyStats.isNotEmpty) {
            b.insertAll(_db.monthlyStats, monthlyStats);
          }
          if (scaleConfigs.isNotEmpty) {
            b.insertAll(_db.scaleConfigs, scaleConfigs);
          }
        });
      });
    } catch (e, st) {
      if (e is BackupException) rethrow;
      throw BackupException(
        'Failed to restore from JSON backup',
        cause: e,
        stackTrace: st,
      );
    }
  }

  List<Map<String, dynamic>> _requireList(
    Map<String, dynamic> root,
    String key,
  ) {
    final value = root[key];
    if (value is! List<dynamic>) {
      throw BackupException('Backup missing list "$key"');
    }
    return value.map((dynamic item) {
      if (item is! Map<String, dynamic>) {
        throw BackupException('Invalid item in "$key": expected JSON object');
      }
      return item;
    }).toList();
  }

  List<UsersCompanion> _parseUsers(List<Map<String, dynamic>> items) {
    return items.map((Map<String, dynamic> m) {
      final rawGender = _requireString(m, 'gender');
      final Gender gender;
      try {
        gender = Gender.fromStorage(rawGender);
      } on ArgumentError catch (e) {
        throw BackupException('Invalid gender "$rawGender"', cause: e);
      }
      return UsersCompanion.insert(
        id: Value<int>(_requireInt(m, 'id')),
        name: _requireString(m, 'name'),
        gender: gender.name,
        birthdate: _requireDateTime(m, 'birthdate'),
        heightCm: _requirePositiveDouble(m, 'heightCm'),
        targetWeightKg: _requirePositiveDouble(m, 'targetWeightKg'),
        avatarPath: Value<String?>(
          m['avatarPath'] is String && (m['avatarPath'] as String).isNotEmpty
              ? m['avatarPath'] as String
              : null,
        ),
      );
    }).toList();
  }

  List<RawMeasurementsCompanion> _parseRawMeasurements(
    List<Map<String, dynamic>> items,
  ) {
    return items.map((Map<String, dynamic> m) {
      return RawMeasurementsCompanion.insert(
        id: Value<int>(_requireInt(m, 'id')),
        userId: _requireInt(m, 'userId'),
        timestamp: _requireDateTime(m, 'timestamp'),
        weightKg: _requirePositiveDouble(m, 'weightKg'),
        impedanceOhm: Value<int?>(_optionalInt(m, 'impedanceOhm')),
        rawHex: _requireString(m, 'rawHex'),
      );
    }).toList();
  }

  List<CalculatedMetricsCompanion> _parseCalculatedMetrics(
    List<Map<String, dynamic>> items, {
    required int schemaVersion,
  }) {
    return items.map((Map<String, dynamic> m) {
      final bmi = schemaVersion == 1
          ? (_optionalDouble(m, 'bmi') ?? 0.0)
          : _requireDouble(m, 'bmi');
      final boneMassKg = schemaVersion == 1
          ? (_optionalDouble(m, 'boneMassKg') ?? 0.0)
          : _requireDouble(m, 'boneMassKg');
      return CalculatedMetricsCompanion.insert(
        id: Value<int>(_requireInt(m, 'id')),
        measurementId: _requireInt(m, 'measurementId'),
        bmi: bmi,
        bodyFatPct: _requireDouble(m, 'bodyFatPct'),
        muscleMassKg: _requireDouble(m, 'muscleMassKg'),
        waterPct: _requireDouble(m, 'waterPct'),
        visceralFat: _requireDouble(m, 'visceralFat'),
        boneMassKg: boneMassKg,
        bmrKcal: _requireDouble(m, 'bmrKcal'),
      );
    }).toList();
  }

  List<WeeklyStatsCompanion> _parseWeeklyStats(
    List<Map<String, dynamic>> items,
  ) {
    return items.map((Map<String, dynamic> m) {
      return WeeklyStatsCompanion.insert(
        id: Value<int>(_requireInt(m, 'id')),
        userId: _requireInt(m, 'userId'),
        periodStart: _requireDateTime(m, 'periodStart'),
        avgWeightKg: _requireDouble(m, 'avgWeightKg'),
        minWeightKg: _requireDouble(m, 'minWeightKg'),
        maxWeightKg: _requireDouble(m, 'maxWeightKg'),
        medianWeightKg: _requireDouble(m, 'medianWeightKg'),
        deltaFromPrevWeekKg: Value<double?>(
          _optionalDouble(m, 'deltaFromPrevWeekKg'),
        ),
        avgBodyFatPct: Value<double?>(_optionalDouble(m, 'avgBodyFatPct')),
        avgMuscleMassKg: Value<double?>(_optionalDouble(m, 'avgMuscleMassKg')),
        measurementCount: _requireInt(m, 'measurementCount'),
      );
    }).toList();
  }

  List<MonthlyStatsCompanion> _parseMonthlyStats(
    List<Map<String, dynamic>> items,
  ) {
    return items.map((Map<String, dynamic> m) {
      return MonthlyStatsCompanion.insert(
        id: Value<int>(_requireInt(m, 'id')),
        userId: _requireInt(m, 'userId'),
        periodStart: _requireDateTime(m, 'periodStart'),
        avgWeightKg: _requireDouble(m, 'avgWeightKg'),
        minWeightKg: _requireDouble(m, 'minWeightKg'),
        maxWeightKg: _requireDouble(m, 'maxWeightKg'),
        medianWeightKg: _requireDouble(m, 'medianWeightKg'),
        deltaFromPrevMonthKg: Value<double?>(
          _optionalDouble(m, 'deltaFromPrevMonthKg'),
        ),
        fatChangeKg: Value<double?>(_optionalDouble(m, 'fatChangeKg')),
        muscleChangeKg: Value<double?>(_optionalDouble(m, 'muscleChangeKg')),
        goalAchievementPct: Value<double?>(
          _optionalDouble(m, 'goalAchievementPct'),
        ),
        measurementCount: _requireInt(m, 'measurementCount'),
      );
    }).toList();
  }

  List<ScaleConfigsCompanion> _parseScaleConfigs(
    List<Map<String, dynamic>> items,
  ) {
    return items.map((Map<String, dynamic> m) {
      final macRaw = m['macAddress'];
      if (macRaw != null && macRaw is! String) {
        throw const BackupException('Invalid String field "macAddress"');
      }
      return ScaleConfigsCompanion.insert(
        id: Value<int>(_requireInt(m, 'id')),
        label: Value<String>(_requireString(m, 'label')),
        macAddress: Value<String?>(macRaw as String?),
        bindkeyHex: _requireString(m, 'bindkeyHex'),
        updatedAt: _requireDateTime(m, 'updatedAt'),
      );
    }).toList();
  }

  int _requireInt(Map<String, dynamic> m, String key) {
    final v = m[key];
    if (v is int) return v;
    throw BackupException('Missing or invalid int field "$key"');
  }

  int? _optionalInt(Map<String, dynamic> m, String key) {
    final v = m[key];
    if (v == null) return null;
    if (v is int) return v;
    throw BackupException('Invalid int field "$key"');
  }

  double _requireDouble(Map<String, dynamic> m, String key) {
    final v = m[key];
    if (v is num) {
      final d = v.toDouble();
      if (d.isFinite) return d;
    }
    throw BackupException('Missing or invalid double field "$key"');
  }

  double _requirePositiveDouble(Map<String, dynamic> m, String key) {
    final value = _requireDouble(m, key);
    if (!value.isFinite || value <= 0) {
      throw BackupException(
        'Field "$key" must be finite and greater than 0, got $value',
      );
    }
    return value;
  }

  double? _optionalDouble(Map<String, dynamic> m, String key) {
    final v = m[key];
    if (v == null) return null;
    if (v is num) {
      final d = v.toDouble();
      if (d.isFinite) return d;
    }
    throw BackupException('Invalid double field "$key"');
  }

  String _requireString(Map<String, dynamic> m, String key) {
    final v = m[key];
    if (v is String) return v;
    throw BackupException('Missing or invalid String field "$key"');
  }

  DateTime _requireDateTime(Map<String, dynamic> m, String key) {
    final v = m[key];
    if (v is String) {
      final parsed = DateTime.tryParse(v);
      if (parsed != null) return parsed;
    }
    throw BackupException('Missing or invalid DateTime field "$key"');
  }
}
