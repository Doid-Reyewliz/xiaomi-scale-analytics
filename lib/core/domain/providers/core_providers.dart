import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../features/biometrics/data/dart_stats_aggregator.dart';
import '../../../features/biometrics/data/xiaomi_bia_calculator.dart';
import '../../../features/biometrics/domain/process_measurement_use_case.dart';
import '../../../features/ble_scale/data/datasources/flutter_blue_plus_data_source.dart';
import '../../../features/ble_scale/data/parsers/xiaomi_scale_packet_parser.dart';
import '../../../features/ble_scale/data/repositories/drift_scale_config_repository.dart';
import '../../../features/ble_scale/domain/scale_completion_sound_service.dart';
import '../../../features/health_connect/data/health_connect_service.dart';
import '../../../features/profile/data/drift_user_repository.dart';
import '../../../features/reporting/data/report_export_service_impl.dart';
import '../../database/app_database.dart' hide ScaleConfig;
import '../../database/drift_app_settings_repository.dart';
import '../../database/drift_measurement_repository.dart';
import '../../database/json_backup_service.dart';
import '../entities/app_settings.dart';
import '../entities/scale_config.dart';
import '../repositories/backup_service.dart';
import '../repositories/biometrics_calculator.dart';
import '../repositories/ble_scale_data_source.dart';
import '../repositories/measurement_repository.dart';
import '../repositories/report_export_service.dart';
import '../repositories/scale_config_repository.dart';
import '../repositories/stats_aggregator.dart';
import '../repositories/user_repository.dart';

/// Provides the singleton local Drift [AppDatabase] and closes it on dispose.
final appDatabaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(() => unawaited(db.close()));
  return db;
});

/// Provides the [AppSettingsRepository] backed by Drift (`AppSettings` table).
final appSettingsRepositoryProvider = Provider<AppSettingsRepository>((ref) {
  return DriftAppSettingsRepository(ref.watch(appDatabaseProvider));
});

/// Streams persisted [AppSettingsData] (selected profile, sound, unit, theme, locale).
final appSettingsProvider = StreamProvider<AppSettingsData>((ref) async* {
  try {
    yield* ref.watch(appSettingsRepositoryProvider).watchSettings();
  } catch (_) {
    yield AppSettingsData.defaults;
  }
});

/// Provides the [ScaleConfigRepository] backed by Drift.
final scaleConfigRepositoryProvider = Provider<ScaleConfigRepository>((ref) {
  return DriftScaleConfigRepository(ref.watch(appDatabaseProvider));
});

/// Watches all configured Xiaomi MiBeacon scale bindkeys.
final scaleConfigsProvider = StreamProvider<List<ScaleConfig>>((ref) {
  return ref.watch(scaleConfigRepositoryProvider).watchConfigs();
});

/// Returns the most recently updated scale configuration, if any.
final activeScaleConfigProvider = Provider<ScaleConfig?>((ref) {
  final configs = ref.watch(scaleConfigsProvider).asData?.value;
  if (configs == null || configs.isEmpty) return null;
  return configs.first;
});

/// Provides the active [BleScaleDataSource] and disposes its streams on dispose.
final bleScaleDataSourceProvider = Provider<BleScaleDataSource>((ref) {
  final configRepo = ref.watch(scaleConfigRepositoryProvider);
  final ds = FlutterBluePlusDataSource(
    parser: const XiaomiScalePacketParser(),
    scaleConfigsLoader: configRepo.getAllConfigs,
  );
  ref.listen<AsyncValue<List<ScaleConfig>>>(
    scaleConfigsProvider,
    (_, next) {
      final configs = next.asData?.value;
      if (configs != null) {
        ds.updateScaleConfigs(configs);
      }
    },
    fireImmediately: true,
  );
  ref.onDispose(() => unawaited(ds.dispose()));
  return ds;
});

/// Streams detected MAC address of an encrypted `0xFE95` scale without a valid bindkey.
final unconfiguredScaleMacProvider = StreamProvider<String?>((ref) {
  final ds = ref.watch(bleScaleDataSourceProvider);
  if (ds is FlutterBluePlusDataSource) {
    return ds.unconfiguredScaleMacs;
  }
  return const Stream<String?>.empty();
});

/// Provides the local JSON [BackupService].
final backupServiceProvider = Provider<BackupService>((ref) {
  return JsonBackupService(ref.watch(appDatabaseProvider));
});

/// Provides the [UserRepository] backed by Drift.
final userRepositoryProvider = Provider<UserRepository>((ref) {
  return DriftUserRepository(ref.watch(appDatabaseProvider));
});

/// Provides the [MeasurementRepository] backed by Drift with debounced JSON backup.
final measurementRepositoryProvider = Provider<MeasurementRepository>((ref) {
  final repo = DriftMeasurementRepository(
    ref.watch(appDatabaseProvider),
    backupService: ref.watch(backupServiceProvider),
  );
  ref.onDispose(repo.dispose);
  return repo;
});

/// Provides the BIA [BiometricsCalculator].
final biometricsCalculatorProvider = Provider<BiometricsCalculator>((ref) {
  return const XiaomiBiaCalculator();
});

/// Provides the [StatsAggregator] for moving averages, stats, and insights.
final statsAggregatorProvider = Provider<StatsAggregator>((ref) {
  return const DartStatsAggregator();
});

/// Provides the [ReportExportService] backed by CSV/PDF exporters and OS share.
final reportExportServiceProvider = Provider<ReportExportService>((ref) {
  return ReportExportServiceImpl(
    measurementRepository: ref.watch(measurementRepositoryProvider),
    userRepository: ref.watch(userRepositoryProvider),
    statsAggregator: ref.watch(statsAggregatorProvider),
    healthConnectService: ref.watch(healthConnectServiceProvider),
  );
});

/// Provides the [ProcessMeasurementUseCase] for BIA calculation and persistence.
final processMeasurementUseCaseProvider = Provider<ProcessMeasurementUseCase>((
  ref,
) {
  return ProcessMeasurementUseCase(
    userRepository: ref.watch(userRepositoryProvider),
    measurementRepository: ref.watch(measurementRepositoryProvider),
    calculator: ref.watch(biometricsCalculatorProvider),
    statsAggregator: ref.watch(statsAggregatorProvider),
  );
});

/// Provides the [ScaleCompletionSoundService] for audible capture completion cues.
final scaleCompletionSoundServiceProvider =
    Provider<ScaleCompletionSoundService>(
  (ref) => const MethodChannelScaleCompletionSoundService(),
);

/// Provides the [HealthConnectService] for syncing metrics to Android Health Connect.
final healthConnectServiceProvider = Provider<HealthConnectService>(
  (ref) => const MethodChannelHealthConnectService(),
);
