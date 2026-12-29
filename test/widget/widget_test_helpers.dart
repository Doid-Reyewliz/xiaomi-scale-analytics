import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:xiaomi_scale_analytics/app.dart';
import 'package:xiaomi_scale_analytics/core/database/app_database.dart';
import 'package:xiaomi_scale_analytics/core/database/drift_measurement_repository.dart';
import 'package:xiaomi_scale_analytics/core/domain/entities/enums.dart';
import 'package:xiaomi_scale_analytics/core/domain/entities/user_profile.dart';
import 'package:xiaomi_scale_analytics/core/domain/providers/core_providers.dart';
import 'package:xiaomi_scale_analytics/core/domain/repositories/backup_service.dart';
import 'package:xiaomi_scale_analytics/core/domain/repositories/ble_scale_data_source.dart';
import 'package:xiaomi_scale_analytics/features/ble_scale/data/datasources/mock_ble_data_source.dart';
import 'package:xiaomi_scale_analytics/features/ble_scale/domain/scale_completion_sound_service.dart';

class FakeScaleCompletionSoundService implements ScaleCompletionSoundService {
  int playCount = 0;

  @override
  Future<void> playCompletionSound() async {
    playCount += 1;
  }
}

class NoopBackupService implements BackupService {
  @override
  Future<File> exportJsonBackup({
    String? targetPath,
    bool includeScaleConfigs = true,
  }) async {
    return File(targetPath ?? '/tmp/noop_backup.json');
  }

  @override
  Future<void> restoreFromJsonBackup(File file) async {}
}

class WidgetTestEnv {
  WidgetTestEnv({
    required this.db,
    required this.bleDataSource,
    required this.soundService,
    required this.container,
  });

  final AppDatabase db;
  final MockBleDataSource bleDataSource;
  final FakeScaleCompletionSoundService soundService;
  final ProviderContainer container;

  static Future<WidgetTestEnv> create({
    List<Override> extraOverrides = const <Override>[],
    BleScaleDataSource? bleOverride,
  }) async {
    final db = AppDatabase.inMemory();
    final bleDataSource = MockBleDataSource();
    final soundService = FakeScaleCompletionSoundService();
    final backup = NoopBackupService();

    final container = ProviderContainer(
      overrides: <Override>[
        appDatabaseProvider.overrideWithValue(db),
        bleScaleDataSourceProvider.overrideWithValue(
          bleOverride ?? bleDataSource,
        ),
        scaleCompletionSoundServiceProvider.overrideWithValue(soundService),
        backupServiceProvider.overrideWithValue(backup),
        measurementRepositoryProvider.overrideWith((ref) {
          final repo = DriftMeasurementRepository(db, backupService: backup);
          ref.onDispose(repo.dispose);
          return repo;
        }),
        ...extraOverrides,
      ],
    );

    final env = WidgetTestEnv(
      db: db,
      bleDataSource: bleDataSource,
      soundService: soundService,
      container: container,
    );

    addTearDown(() async {
      await bleDataSource.dispose();
      container.dispose();
      await db.close();
    });

    return env;
  }

  Future<void> pumpApp(
    WidgetTester tester, {
    Size? viewportSize,
    MediaQueryData? mediaQueryData,
  }) async {
    if (viewportSize != null) {
      tester.view.physicalSize = viewportSize;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });
    }
    if (mediaQueryData?.disableAnimations == true) {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
    }

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const XiaomiScaleApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  static UserProfile sampleUser({
    String name = 'Alex',
    Gender gender = Gender.male,
    double heightCm = 178,
    double targetWeightKg = 74.0,
  }) {
    return UserProfile(
      name: name,
      gender: gender,
      birthdate: DateTime.utc(1992, 5, 15),
      heightCm: heightCm,
      targetWeightKg: targetWeightKg,
    );
  }
}
