// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:xiaomi_scale_analytics/core/database/app_database.dart';
import 'package:xiaomi_scale_analytics/core/database/drift_app_settings_repository.dart';
import 'package:xiaomi_scale_analytics/core/database/drift_measurement_repository.dart';
import 'package:xiaomi_scale_analytics/core/domain/entities/enums.dart';
import 'package:xiaomi_scale_analytics/core/domain/entities/measurement.dart';
import 'package:xiaomi_scale_analytics/core/domain/entities/user_profile.dart';
import 'package:xiaomi_scale_analytics/features/biometrics/data/dart_stats_aggregator.dart';
import 'package:xiaomi_scale_analytics/features/biometrics/data/xiaomi_bia_calculator.dart';
import 'package:xiaomi_scale_analytics/features/biometrics/domain/process_measurement_use_case.dart';
import 'package:xiaomi_scale_analytics/features/ble_scale/domain/multi_user_matcher.dart';
import 'package:xiaomi_scale_analytics/features/profile/data/drift_user_repository.dart';

void main() {
  test('DriftAppSettingsRepository persists selectedUserId, sound, unit, theme, and locale', () async {
    final db = AppDatabase.inMemory();
    addTearDown(db.close);
    final repo = DriftAppSettingsRepository(db);

    final defaults = await repo.getSettings();
    expect(defaults.selectedUserId, isNull);
    expect(defaults.soundEnabled, isTrue);
    expect(defaults.weightUnit, 'kg');
    expect(defaults.themeMode, ThemeMode.system);
    expect(defaults.localeCode, 'system');

    await repo.setSelectedUserId(7);
    await repo.setSoundEnabled(false);
    await repo.setWeightUnit('lb');
    await repo.setThemeMode(ThemeMode.dark);
    await repo.setLocaleCode('ru');

    final loaded = await repo.getSettings();
    expect(loaded.selectedUserId, 7);
    expect(loaded.soundEnabled, isFalse);
    expect(loaded.weightUnit, 'lb');
    expect(loaded.usePounds, isTrue);
    expect(loaded.themeMode, ThemeMode.dark);
    expect(loaded.localeCode, 'ru');
    expect(loaded.resolvedLocale?.languageCode, 'ru');
  });

  test('ProcessMeasurementUseCase deletes, reassigns, and recalculates history & WoW deltas', () async {
    final db = AppDatabase.inMemory();
    addTearDown(db.close);
    final userRepo = DriftUserRepository(db);
    final measurementRepo = DriftMeasurementRepository(db);
    final useCase = ProcessMeasurementUseCase(
      userRepository: userRepo,
      measurementRepository: measurementRepo,
      calculator: const XiaomiBiaCalculator(),
      statsAggregator: const DartStatsAggregator(),
    );

    final u1 = await userRepo.upsertUser(
      UserProfile(
        name: 'Alice',
        gender: Gender.female,
        birthdate: DateTime.utc(1995, 1, 1),
        heightCm: 165,
        targetWeightKg: 58,
      ),
    );
    final u2 = await userRepo.upsertUser(
      UserProfile(
        name: 'Bob',
        gender: Gender.male,
        birthdate: DateTime.utc(1990, 1, 1),
        heightCm: 180,
        targetWeightKg: 78,
      ),
    );

    final m1 = await useCase.execute(
      RawMeasurementData(
        userId: u1,
        timestamp: DateTime(2026, 11, 2, 9, 0),
        weightKg: 62.0,
        impedanceOhm: 520,
        rawHex: 'MANUAL',
      ),
    );
    final m2 = await useCase.execute(
      RawMeasurementData(
        userId: u1,
        timestamp: DateTime(2026, 11, 9, 9, 0),
        weightKg: 60.0,
        impedanceOhm: 520,
        rawHex: 'MANUAL',
      ),
    );

    // Reassign m2 to Bob and confirm Alice's history shrinks and Bob gets 1 record
    await useCase.reassignMeasurementAndRecalculate(
      measurementId: m2.raw.id!,
      fromUserId: u1,
      toUserId: u2,
    );
    expect(await measurementRepo.getAllForUser(u1), hasLength(1));
    expect(await measurementRepo.getAllForUser(u2), hasLength(1));

    // Update Alice's height and recalculate history -> BMI changes
    final oldBmi = m1.metrics!.bmi;
    await userRepo.upsertUser(
      UserProfile(
        id: u1,
        name: 'Alice',
        gender: Gender.female,
        birthdate: DateTime.utc(1995, 1, 1),
        heightCm: 175,
        targetWeightKg: 58,
      ),
    );
    final recalcCount = await useCase.recalculateUserHistory(u1);
    expect(recalcCount, 1);
    final updated = (await measurementRepo.getAllForUser(u1)).first;
    expect(updated.metrics!.bmi, lessThan(oldBmi));

    // Delete m1 and verify Alice has 0 measurements and 0 weekly stats
    await useCase.deleteMeasurementAndRecalculate(
      measurementId: m1.raw.id!,
      userId: u1,
    );
    expect(await measurementRepo.getAllForUser(u1), isEmpty);
    expect(await measurementRepo.getWeeklyStats(u1), isEmpty);
  });

  test('MultiUserMatcher auto-matches closest profile and flags ambiguous overlap', () {
    final alice = UserProfile(
      id: 1,
      name: 'Alice',
      gender: Gender.female,
      birthdate: DateTime.utc(1995, 1, 1),
      heightCm: 165,
      targetWeightKg: 58,
    );
    final bob = UserProfile(
      id: 2,
      name: 'Bob',
      gender: Gender.male,
      birthdate: DateTime.utc(1990, 1, 1),
      heightCm: 180,
      targetWeightKg: 80,
    );

    final clearMatch = MultiUserMatcher.match(
      weightKg: 81.2,
      users: <UserProfile>[alice, bob],
      latestWeightByUserId: const <int, double>{1: 58.5, 2: 80.5},
      fallbackUser: alice,
    );
    expect(clearMatch.isAmbiguous, isFalse);
    expect(clearMatch.matchedUser?.id, 2);

    final ambiguous = MultiUserMatcher.match(
      weightKg: 65.0,
      users: <UserProfile>[alice, bob],
      latestWeightByUserId: const <int, double>{1: 64.5, 2: 65.8},
      fallbackUser: alice,
    );
    expect(ambiguous.isAmbiguous, isTrue);
    expect(ambiguous.candidates, hasLength(2));
  });
}
