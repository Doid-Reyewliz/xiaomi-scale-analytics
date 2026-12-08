import 'package:drift/drift.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../domain/entities/app_settings.dart';
import 'app_database.dart';

/// Persistence contract for singleton [AppSettingsData].
abstract interface class AppSettingsRepository {
  Future<AppSettingsData> getSettings();
  Stream<AppSettingsData> watchSettings();
  Future<void> setSelectedUserId(int? userId);
  Future<void> setSoundEnabled(bool enabled);
  Future<void> setWeightUnit(String unit);
  Future<void> setThemeMode(ThemeMode mode);
  Future<void> setLocaleCode(String localeCode);
}

/// Drift-backed implementation storing settings in singleton row `id = 1`.
class DriftAppSettingsRepository implements AppSettingsRepository {
  const DriftAppSettingsRepository(this._db);

  static const int _singletonId = 1;
  final AppDatabase _db;

  @override
  Future<AppSettingsData> getSettings() async {
    final row = await (_db.select(_db.appSettings)
          ..where((tbl) => tbl.id.equals(_singletonId)))
        .getSingleOrNull();
    return row == null ? AppSettingsData.defaults : _mapRow(row);
  }

  @override
  Stream<AppSettingsData> watchSettings() {
    return (_db.select(_db.appSettings)
          ..where((tbl) => tbl.id.equals(_singletonId)))
        .watchSingleOrNull()
        .map((row) => row == null ? AppSettingsData.defaults : _mapRow(row));
  }

  @override
  Future<void> setSelectedUserId(int? userId) async {
    final current = await getSettings();
    await _upsert(
      current.copyWith(
        selectedUserId: userId,
        clearSelectedUserId: userId == null,
      ),
    );
  }

  @override
  Future<void> setSoundEnabled(bool enabled) async {
    final current = await getSettings();
    await _upsert(current.copyWith(soundEnabled: enabled));
  }

  @override
  Future<void> setWeightUnit(String unit) async {
    final normalized = unit == 'lb' ? 'lb' : 'kg';
    final current = await getSettings();
    await _upsert(current.copyWith(weightUnit: normalized));
  }

  @override
  Future<void> setThemeMode(ThemeMode mode) async {
    final current = await getSettings();
    await _upsert(current.copyWith(themeMode: mode));
  }

  @override
  Future<void> setLocaleCode(String localeCode) async {
    final normalized = switch (localeCode) {
      'ru' => 'ru',
      'en' => 'en',
      _ => 'system',
    };
    final current = await getSettings();
    await _upsert(current.copyWith(localeCode: normalized));
  }

  Future<void> _upsert(AppSettingsData data) async {
    await _db.into(_db.appSettings).insertOnConflictUpdate(
      AppSettingsCompanion(
        id: const Value<int>(_singletonId),
        selectedUserId: Value<int?>(data.selectedUserId),
        soundEnabled: Value<bool>(data.soundEnabled),
        weightUnit: Value<String>(data.weightUnit),
        themeMode: Value<String>(
          AppSettingsData.serializeThemeMode(data.themeMode),
        ),
        localeCode: Value<String>(data.localeCode),
      ),
    );
  }

  AppSettingsData _mapRow(AppSetting row) {
    return AppSettingsData(
      selectedUserId: row.selectedUserId,
      soundEnabled: row.soundEnabled,
      weightUnit: row.weightUnit,
      themeMode: AppSettingsData.parseThemeMode(row.themeMode),
      localeCode: row.localeCode,
    );
  }
}
