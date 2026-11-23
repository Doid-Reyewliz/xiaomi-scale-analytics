import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../features/biometrics/data/dart_stats_aggregator.dart';
import '../../../features/biometrics/data/xiaomi_bia_calculator.dart';
import '../../../features/biometrics/domain/process_measurement_use_case.dart';
import '../../../features/ble_scale/data/datasources/flutter_blue_plus_data_source.dart';
import '../../../features/ble_scale/data/parsers/xiaomi_scale_packet_parser.dart';
import '../../../features/profile/data/drift_user_repository.dart';
import '../../../features/reporting/data/report_export_service_impl.dart';
import '../../database/app_database.dart';
import '../../database/drift_measurement_repository.dart';
import '../../database/json_backup_service.dart';
import '../repositories/backup_service.dart';
import '../repositories/biometrics_calculator.dart';
import '../repositories/ble_scale_data_source.dart';
import '../repositories/measurement_repository.dart';
import '../repositories/report_export_service.dart';
import '../repositories/stats_aggregator.dart';
import '../repositories/user_repository.dart';

/// Provides the singleton local Drift [AppDatabase] and closes it on dispose.
final appDatabaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(() => unawaited(db.close()));
  return db;
});

/// Provides the active [BleScaleDataSource] and disposes its streams on dispose.
final bleScaleDataSourceProvider = Provider<BleScaleDataSource>((ref) {
  final ds = FlutterBluePlusDataSource(
    parser: const XiaomiScalePacketParser(),
  );
  ref.onDispose(() => unawaited(ds.dispose()));
  return ds;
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
