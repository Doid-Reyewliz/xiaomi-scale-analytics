import 'package:drift/drift.dart';

import '../../../../core/database/app_database.dart' as db;
import '../../../../core/domain/entities/scale_config.dart';
import '../../../../core/domain/repositories/scale_config_repository.dart';
import '../../../../core/errors/app_exception.dart';

/// Drift-backed implementation of [ScaleConfigRepository].
class DriftScaleConfigRepository implements ScaleConfigRepository {
  DriftScaleConfigRepository(this._db);

  final db.AppDatabase _db;

  @override
  Future<int> upsertConfig(ScaleConfig config) async {
    final normalizedKey = ScaleConfig.normalizeBindkeyHex(config.bindkeyHex);
    if (!ScaleConfig.isValidBindkeyHex(normalizedKey)) {
      throw const ValidationException(
        'BLE bindkey must be exactly 32 hexadecimal characters.',
      );
    }
    final normalizedMac = ScaleConfig.normalizeMacAddress(config.macAddress);
    if (!ScaleConfig.isValidOptionalMacAddress(normalizedMac)) {
      throw const ValidationException(
        'MAC address must be in XX:XX:XX:XX:XX:XX format.',
      );
    }
    final label = config.label.trim().isEmpty
        ? 'Xiaomi Scale S400'
        : config.label.trim();
    final updatedAt = config.updatedAt.toUtc();

    try {
      if (config.id == null) {
        return await _db.into(_db.scaleConfigs).insert(
          db.ScaleConfigsCompanion.insert(
            label: Value<String>(label),
            macAddress: Value<String?>(normalizedMac),
            bindkeyHex: normalizedKey,
            updatedAt: updatedAt,
          ),
        );
      }

      await _db.into(_db.scaleConfigs).insertOnConflictUpdate(
        db.ScaleConfigsCompanion(
          id: Value<int>(config.id!),
          label: Value<String>(label),
          macAddress: Value<String?>(normalizedMac),
          bindkeyHex: Value<String>(normalizedKey),
          updatedAt: Value<DateTime>(updatedAt),
        ),
      );
      return config.id!;
    } catch (e, st) {
      throw DatabaseException(
        'Failed to save scale configuration "${config.label}"',
        cause: e,
        stackTrace: st,
      );
    }
  }

  @override
  Future<void> deleteConfig(int id) async {
    try {
      await (_db.delete(_db.scaleConfigs)
            ..where((db.$ScaleConfigsTable t) => t.id.equals(id)))
          .go();
    } catch (e, st) {
      throw DatabaseException(
        'Failed to delete scale configuration $id',
        cause: e,
        stackTrace: st,
      );
    }
  }

  @override
  Future<List<ScaleConfig>> getAllConfigs() async {
    try {
      final rows = await (_db.select(_db.scaleConfigs)
            ..orderBy(<OrderingTerm Function(db.$ScaleConfigsTable)>[
              (db.$ScaleConfigsTable t) => OrderingTerm.desc(t.updatedAt),
              (db.$ScaleConfigsTable t) => OrderingTerm.desc(t.id),
            ]))
          .get();
      return rows.map(_mapRow).toList(growable: false);
    } catch (e, st) {
      throw DatabaseException(
        'Failed to load scale configurations',
        cause: e,
        stackTrace: st,
      );
    }
  }

  @override
  Stream<List<ScaleConfig>> watchConfigs() {
    final query = _db.select(_db.scaleConfigs)
      ..orderBy(<OrderingTerm Function(db.$ScaleConfigsTable)>[
        (db.$ScaleConfigsTable t) => OrderingTerm.desc(t.updatedAt),
        (db.$ScaleConfigsTable t) => OrderingTerm.desc(t.id),
      ]);
    return query.watch().map(
      (List<db.ScaleConfig> rows) => rows.map(_mapRow).toList(growable: false),
    );
  }

  ScaleConfig _mapRow(db.ScaleConfig row) {
    return ScaleConfig(
      id: row.id,
      label: row.label,
      macAddress: row.macAddress,
      bindkeyHex: row.bindkeyHex,
      updatedAt: row.updatedAt.toUtc(),
    );
  }
}
