import 'dart:io';
import 'dart:ui' show Size;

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

class NoopBackupService implements BackupService {
  @override
  Future<File> exportJsonBackup({String? targetPath}) async {
    return File(targetPath ?? '/tmp/noop_backup.json');
  }

  @override
  Future<void> restoreFromJsonBackup(File file) async {}
}

class WidgetTestEnv {
  WidgetTestEnv({
    required this.db,
    required this.bleDataSource,
    required this.container,
  });

  final AppDatabase db;
  final MockBleDataSource bleDataSource;
  final ProviderContainer container;

  static Future<WidgetTestEnv> create({
    List<Override> extraOverrides = const <Override>[],
    BleScaleDataSource? bleOverride,
  }) async {
    final db = AppDatabase.inMemory();
    final bleDataSource = MockBleDataSource();
    final backup = NoopBackupService();

    final container = ProviderContainer(
      overrides: <Override>[
        appDatabaseProvider.overrideWithValue(db),
        bleScaleDataSourceProvider.overrideWithValue(
          bleOverride ?? bleDataSource,
        ),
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
  }) async {
    if (viewportSize != null) {
      tester.view.physicalSize = viewportSize;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });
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
