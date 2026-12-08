import 'dart:async';
import 'dart:convert';
import 'dart:io';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:xiaomi_scale_analytics/core/database/app_database.dart';
import 'package:xiaomi_scale_analytics/core/database/drift_measurement_repository.dart';
import 'package:xiaomi_scale_analytics/core/database/json_backup_service.dart';
import 'package:xiaomi_scale_analytics/core/domain/entities/ble_scale_reading.dart';
import 'package:xiaomi_scale_analytics/core/domain/entities/enums.dart';
import 'package:xiaomi_scale_analytics/core/domain/entities/measurement.dart';
import 'package:xiaomi_scale_analytics/core/domain/entities/stats.dart';
import 'package:xiaomi_scale_analytics/core/domain/entities/user_profile.dart';
import 'package:xiaomi_scale_analytics/core/domain/providers/core_providers.dart';
import 'package:xiaomi_scale_analytics/core/domain/repositories/ble_scale_data_source.dart';
import 'package:xiaomi_scale_analytics/core/domain/repositories/report_export_service.dart';
import 'package:xiaomi_scale_analytics/core/errors/app_exception.dart';
import 'package:xiaomi_scale_analytics/features/biometrics/data/dart_stats_aggregator.dart';
import 'package:xiaomi_scale_analytics/features/ble_scale/data/datasources/flutter_blue_plus_data_source.dart';
import 'package:xiaomi_scale_analytics/features/ble_scale/domain/scale_session_manager.dart';
import 'package:xiaomi_scale_analytics/features/ble_scale/presentation/screens/live_capture_screen.dart';
import 'package:xiaomi_scale_analytics/features/profile/data/drift_user_repository.dart';
import 'package:xiaomi_scale_analytics/features/profile/presentation/providers/user_providers.dart';
import 'package:xiaomi_scale_analytics/features/reporting/presentation/providers/export_providers.dart';

class _FakeReportExportService implements ReportExportService {
  _FakeReportExportService({
    required this.onExportCsv,
    required this.onGeneratePdf,
  });

  final Future<File> Function(int userId) onExportCsv;
  final Future<File> Function(int userId) onGeneratePdf;
  int csvCallCount = 0;
  int pdfCallCount = 0;

  @override
  Future<File> exportCsv({
    required int userId,
    required DateTime start,
    required DateTime end,
    required String locale,
  }) {
    csvCallCount++;
    return onExportCsv(userId);
  }

  @override
  Future<File> generatePdfDashboard({
    required int userId,
    required DateTime start,
    required DateTime end,
    required ReportPeriod period,
  }) {
    pdfCallCount++;
    return onGeneratePdf(userId);
  }

  @override
  Future<String?> saveToFiles(File file) async => file.path;

  @override
  Future<void> shareFile(File file, {String? subject}) async {}
}

class _ControllableBleDataSource implements BleScaleDataSource {
  final _connectionController = StreamController<BleConnectionState>.broadcast();
  final _readingsController = StreamController<BleScaleReading>.broadcast();

  @override
  Stream<BleConnectionState> get connectionState => _connectionController.stream;

  @override
  Stream<BleScaleReading> get readings => _readingsController.stream;

  @override
  Future<void> startScan() async {
    if (!_connectionController.isClosed) {
      _connectionController.add(BleConnectionState.scanning);
    }
  }

  @override
  Future<void> stopScan() async {
    if (!_connectionController.isClosed) {
      _connectionController.add(BleConnectionState.disconnected);
    }
  }

  void emitReading(BleScaleReading reading) {
    if (!_readingsController.isClosed) {
      _readingsController.add(reading);
    }
  }

  @override
  Future<void> dispose() async {
    await _connectionController.close();
    await _readingsController.close();
  }
}

void main() {
  group('Tier 5 Adversarial Unit Tests', () {
    test('DartStatsAggregator rejects NaN and Infinity weights with ValidationException', () {
      const aggregator = DartStatsAggregator();
      final ts = DateTime.utc(2026, 10, 1);
      final user = UserProfile(
        id: 1,
        name: 'Test',
        gender: Gender.male,
        birthdate: DateTime.utc(1990, 1, 1),
        heightCm: 175,
        targetWeightKg: 70,
      );

      final nanRaw = RawMeasurementData(
        userId: 1,
        timestamp: ts,
        weightKg: double.nan,
        rawHex: '00',
      );
      final infItem = MeasurementWithMetrics(
        raw: RawMeasurementData(
          userId: 1,
          timestamp: ts,
          weightKg: double.infinity,
          rawHex: '00',
        ),
      );
      final validItem = MeasurementWithMetrics(
        raw: RawMeasurementData(
          userId: 1,
          timestamp: ts,
          weightKg: 72.0,
          rawHex: '00',
        ),
      );

      expect(
        () => aggregator.computeMovingAverage([nanRaw], windowDays: 7),
        throwsA(isA<ValidationException>()),
      );
      expect(
        () => aggregator.computeWeeklyStat([infItem], periodStart: ts),
        throwsA(isA<ValidationException>()),
      );
      expect(
        () => aggregator.computeMonthlyStat([infItem], periodStart: ts, user: user),
        throwsA(isA<ValidationException>()),
      );
      expect(
        () => aggregator.computeMonthlyStat(
          [validItem],
          periodStart: ts,
          user: user.copyWith(targetWeightKg: double.nan),
        ),
        throwsA(isA<ValidationException>()),
      );
      expect(
        () => aggregator.computeEwmaTrend([infItem]),
        throwsA(isA<ValidationException>()),
      );
      expect(
        () => aggregator.generateInsights(
          [validItem],
          user.copyWith(targetWeightKg: double.infinity),
        ),
        throwsA(isA<ValidationException>()),
      );
    });

    group('JsonBackupService adversarial validation & v1 restore', () {
      late AppDatabase db;
      late Directory tempDir;
      late JsonBackupService backupService;

      setUp(() async {
        db = AppDatabase.inMemory();
        tempDir = await Directory.systemTemp.createTemp('tier5_backup_');
        backupService = JsonBackupService(
          db,
          directoryProvider: () async => tempDir,
        );
      });

      tearDown(() async {
        await db.close();
        if (await tempDir.exists()) {
          await tempDir.delete(recursive: true);
        }
      });

      test('restores v1 backup with omitted bmi and boneMassKg defaulting to 0.0', () async {
        final v1File = File('${tempDir.path}/v1.json');
        await v1File.writeAsString(jsonEncode({
          'schemaVersion': 1,
          'users': [
            {
              'id': 1,
              'name': 'V1 User',
              'gender': 'female',
              'birthdate': '1992-03-15T00:00:00Z',
              'heightCm': 165.0,
              'targetWeightKg': 58.0,
            },
          ],
          'rawMeasurements': [
            {
              'id': 10,
              'userId': 1,
              'timestamp': '2026-10-01T08:00:00Z',
              'weightKg': 60.0,
              'impedanceOhm': 510,
              'rawHex': '02A6',
            },
          ],
          'calculatedMetrics': [
            {
              'id': 100,
              'measurementId': 10,
              'bodyFatPct': 24.0,
              'muscleMassKg': 42.0,
              'waterPct': 53.0,
              'visceralFat': 5.0,
              'bmrKcal': 1350.0,
            },
          ],
          'weeklyStats': <Object>[],
          'monthlyStats': <Object>[],
        }));

        await backupService.restoreFromJsonBackup(v1File);

        final repo = DriftMeasurementRepository(db);
        final items = await repo.getInRange(
          1,
          DateTime.utc(2026, 9, 1),
          DateTime.utc(2026, 11, 1),
        );
        expect(items, hasLength(1));
        expect(items.first.metrics!.bmi, 0.0);
        expect(items.first.metrics!.boneMassKg, 0.0);
        await repo.dispose();
      });

      test('rejects invalid gender and non-positive heightCm/targetWeightKg/weightKg', () async {
        Future<void> expectRejected(Map<String, dynamic> payload) async {
          final file = File('${tempDir.path}/bad.json');
          await file.writeAsString(jsonEncode(payload));
          await expectLater(
            backupService.restoreFromJsonBackup(file),
            throwsA(isA<BackupException>()),
          );
        }

        await expectRejected({
          'schemaVersion': 2,
          'users': [
            {
              'id': 1,
              'name': 'Bad Gender',
              'gender': 'unknown',
              'birthdate': '1990-01-01T00:00:00Z',
              'heightCm': 170.0,
              'targetWeightKg': 65.0,
            },
          ],
          'rawMeasurements': <Object>[],
          'calculatedMetrics': <Object>[],
          'weeklyStats': <Object>[],
          'monthlyStats': <Object>[],
        });

        await expectRejected({
          'schemaVersion': 2,
          'users': [
            {
              'id': 1,
              'name': 'Zero Height',
              'gender': 'male',
              'birthdate': '1990-01-01T00:00:00Z',
              'heightCm': 0.0,
              'targetWeightKg': 65.0,
            },
          ],
          'rawMeasurements': <Object>[],
          'calculatedMetrics': <Object>[],
          'weeklyStats': <Object>[],
          'monthlyStats': <Object>[],
        });

        await expectRejected({
          'schemaVersion': 2,
          'users': [
            {
              'id': 1,
              'name': 'Negative Weight',
              'gender': 'male',
              'birthdate': '1990-01-01T00:00:00Z',
              'heightCm': 175.0,
              'targetWeightKg': 70.0,
            },
          ],
          'rawMeasurements': [
            {
              'id': 1,
              'userId': 1,
              'timestamp': '2026-10-01T08:00:00Z',
              'weightKg': -5.0,
              'rawHex': '00',
            },
          ],
          'calculatedMetrics': <Object>[],
          'weeklyStats': <Object>[],
          'monthlyStats': <Object>[],
        });
      });
    });

    test('DriftMeasurementRepository normalizes UTC periodStart upserts & DriftUserRepository normalizes birthdate', () async {
      final db = AppDatabase.inMemory();
      final userRepo = DriftUserRepository(db);
      final measurementRepo = DriftMeasurementRepository(db);

      final localBirthdate = DateTime(1994, 6, 15, 12, 0);
      final userId = await userRepo.upsertUser(
        UserProfile(
          name: 'UTC User',
          gender: Gender.male,
          birthdate: localBirthdate,
          heightCm: 180,
          targetWeightKg: 75,
        ),
      );
      final loadedUser = await userRepo.getUser(userId);
      expect(loadedUser, isNotNull);
      expect(loadedUser!.birthdate.isUtc, isTrue);
      expect(loadedUser.birthdate, localBirthdate.toUtc());

      final localPeriodStart = DateTime(2026, 10, 5, 0, 0);
      final utcPeriodStart = localPeriodStart.toUtc();

      const metrics = CalculatedMetricsData(
        bmi: 23.0,
        bodyFatPct: 18.0,
        muscleMassKg: 58.0,
        waterPct: 58.0,
        visceralFat: 7.0,
        boneMassKg: 3.1,
        bmrKcal: 1750,
      );

      await measurementRepo.saveMeasurement(
        RawMeasurementData(
          userId: userId,
          timestamp: DateTime(2026, 10, 5, 8, 0),
          weightKg: 75.0,
          rawHex: '01',
        ),
        metrics,
        weeklyStat: WeeklyStatData(
          userId: userId,
          periodStart: localPeriodStart,
          avgWeightKg: 75.0,
          minWeightKg: 75.0,
          maxWeightKg: 75.0,
          medianWeightKg: 75.0,
          measurementCount: 1,
        ),
      );

      await measurementRepo.saveMeasurement(
        RawMeasurementData(
          userId: userId,
          timestamp: DateTime(2026, 10, 6, 8, 0).toUtc(),
          weightKg: 74.0,
          rawHex: '02',
        ),
        metrics,
        weeklyStat: WeeklyStatData(
          userId: userId,
          periodStart: utcPeriodStart,
          avgWeightKg: 74.5,
          minWeightKg: 74.0,
          maxWeightKg: 75.0,
          medianWeightKg: 74.5,
          measurementCount: 2,
        ),
      );

      final weekly = await measurementRepo.getWeeklyStats(userId);
      expect(weekly, hasLength(1));
      expect(weekly.first.measurementCount, 2);
      expect(weekly.first.avgWeightKg, 74.5);

      await measurementRepo.dispose();
      await db.close();
    });

    test('ScaleSessionManager dispose() while streaming causes zero Bad state errors', () async {
      final manager = ScaleSessionManager(
        impedanceTimeout: const Duration(milliseconds: 50),
      );
      final errors = <Object>[];

      manager.stateStream.listen((_) {}, onError: errors.add);
      manager.liveReadings.listen((_) {}, onError: errors.add);
      manager.completedReadings.listen((_) {}, onError: errors.add);

      manager.processReading(
        BleScaleReading(
          weightKg: 70.0,
          unit: WeightUnit.kg,
          timestamp: DateTime.utc(2026, 10, 1, 8, 0),
          isStabilized: true,
          isImpedanceCompleted: false,
          weightRemoved: false,
          rawHex: '02A60000000000000000000000',
        ),
      );

      await manager.dispose();

      // Feeding readings after dispose must be a safe no-op.
      manager.processReading(
        BleScaleReading(
          weightKg: 70.0,
          unit: WeightUnit.kg,
          timestamp: DateTime.utc(2026, 10, 1, 8, 0, 1),
          isStabilized: true,
          isImpedanceCompleted: true,
          weightRemoved: false,
          impedanceOhm: 500,
          rawHex: '02A60000000000000000000000',
        ),
      );

      await Future<void>.delayed(const Duration(milliseconds: 80));
      expect(errors, isEmpty);
    });

    test('ExportNotifier guards double-tap re-entrancy and isolates user-switch across await', () async {
      final tempDir = await Directory.systemTemp.createTemp('tier5_export_');
      addTearDown(() async {
        if (await tempDir.exists()) {
          await tempDir.delete(recursive: true);
        }
      });

      final csvCompleter = Completer<File>();
      final fakeService = _FakeReportExportService(
        onExportCsv: (_) => csvCompleter.future,
        onGeneratePdf: (_) async => File('${tempDir.path}/r.pdf')..writeAsBytesSync([1]),
      );

      final user1 = UserProfile(
        id: 1,
        name: 'User One',
        gender: Gender.male,
        birthdate: DateTime.utc(1990, 1, 1),
        heightCm: 175,
        targetWeightKg: 70,
      );
      final user2 = UserProfile(
        id: 2,
        name: 'User Two',
        gender: Gender.female,
        birthdate: DateTime.utc(1992, 1, 1),
        heightCm: 165,
        targetWeightKg: 58,
      );

      final db = AppDatabase.inMemory();
      addTearDown(db.close);

      final container = ProviderContainer(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          reportExportServiceProvider.overrideWithValue(fakeService),
          usersStreamProvider.overrideWith(
            (ref) => Stream.value([user1, user2]),
          ),
        ],
      );
      addTearDown(container.dispose);

      // Keep providers active across async gaps.
      container.listen(activeUserProvider, (_, _) {});
      container.listen(exportProvider, (_, _) {});

      // Wait for usersStreamProvider to emit.
      await container.read(usersStreamProvider.future);

      final notifier = container.read(exportProvider.notifier);
      final firstCall = notifier.exportCsv(userId: 1, locale: 'en_US');
      final secondCall = notifier.exportCsv(userId: 1, locale: 'en_US');

      expect(fakeService.csvCallCount, 1);
      expect(await secondCall, isNull);

      // Switch active user while firstCall is in flight.
      container.read(selectedUserIdProvider.notifier).selectUser(2);
      await Future<void>.delayed(Duration.zero);

      final outFile = File('${tempDir.path}/u1.csv')..writeAsStringSync('ok');
      csvCompleter.complete(outFile);
      expect(await firstCall, isNull);
      expect(container.read(exportProvider).lastExportedFile, isNull);
    });

    test('FlutterBluePlusDataSource cancels _adapterSub on startScan failure and handles dispose during permissionChecker', () async {
      var adapterCancelled = false;
      final adapterController = StreamController<BluetoothAdapterState>.broadcast(
        onCancel: () {
          adapterCancelled = true;
        },
      );
      final scanController = StreamController<List<ScanResult>>.broadcast();

      final failingDs = FlutterBluePlusDataSource(
        checkPermissions: false,
        adapterStateStream: Stream<BluetoothAdapterState>.multi((listener) {
          listener.add(BluetoothAdapterState.on);
          final sub = adapterController.stream.listen(
            listener.add,
            onError: listener.addError,
          );
          listener.onCancel = sub.cancel;
        }),
        scanResultsStream: scanController.stream,
        onStartScan: () async {
          throw StateError('Native scan failed');
        },
      );

      await expectLater(
        failingDs.startScan(),
        throwsA(isA<BleException>()),
      );
      expect(adapterCancelled, isTrue);
      await failingDs.dispose();
      await adapterController.close();
      await scanController.close();

      // Test dispose() while permissionChecker is pending.
      final permCompleter = Completer<bool>();
      var startScanCalled = false;
      final pendingDs = FlutterBluePlusDataSource(
        checkPermissions: true,
        permissionChecker: () => permCompleter.future,
        adapterStateStream: Stream.value(BluetoothAdapterState.on),
        scanResultsStream: const Stream.empty(),
        onStartScan: () async {
          startScanCalled = true;
        },
      );

      final scanFuture = pendingDs.startScan();
      await Future<void>.delayed(Duration.zero);
      await pendingDs.dispose();
      permCompleter.complete(true);
      await scanFuture;
      expect(startScanCalled, isFalse);
    });

    testWidgets('LiveCaptureScreen serializes concurrent completed readings without lost-update race', (tester) async {
      final db = AppDatabase.inMemory();
      final userRepo = DriftUserRepository(db);
      final measurementRepo = DriftMeasurementRepository(db);
      final bleDs = _ControllableBleDataSource();

      final userId = await tester.runAsync(
        () => userRepo.upsertUser(
          UserProfile(
            name: 'Serial User',
            gender: Gender.male,
            birthdate: DateTime.utc(1990, 1, 1),
            heightCm: 175,
            targetWeightKg: 70,
          ),
        ),
      );
      expect(userId, isNotNull);

      final container = ProviderContainer(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          userRepositoryProvider.overrideWithValue(userRepo),
          measurementRepositoryProvider.overrideWithValue(measurementRepo),
          bleScaleDataSourceProvider.overrideWithValue(bleDs),
        ],
      );

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(home: LiveCaptureScreen()),
        ),
      );
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      await tester.pump();

      // Emit two distinct completed readings back-to-back.
      bleDs.emitReading(
        BleScaleReading(
          weightKg: 72.0,
          unit: WeightUnit.kg,
          timestamp: DateTime.utc(2026, 10, 5, 8, 0),
          isStabilized: true,
          isImpedanceCompleted: true,
          weightRemoved: false,
          impedanceOhm: 500,
          rawHex: '02A60000000000000000000000',
        ),
      );
      bleDs.emitReading(
        BleScaleReading(
          weightKg: 72.0,
          unit: WeightUnit.kg,
          timestamp: DateTime.utc(2026, 10, 5, 8, 1),
          isStabilized: true,
          isImpedanceCompleted: false,
          weightRemoved: true,
          rawHex: '02A60000000000000000000000',
        ),
      );
      bleDs.emitReading(
        BleScaleReading(
          weightKg: 73.0,
          unit: WeightUnit.kg,
          timestamp: DateTime.utc(2026, 10, 5, 8, 2),
          isStabilized: true,
          isImpedanceCompleted: true,
          weightRemoved: false,
          impedanceOhm: 510,
          rawHex: '02A60000000000000000000000',
        ),
      );

      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)),
      );
      await tester.pump();

      final saved = await tester.runAsync(
        () => measurementRepo.getInRange(
          userId!,
          DateTime.utc(2026, 10, 5),
          DateTime.utc(2026, 10, 6),
        ),
      );
      expect(saved, hasLength(2));

      final weekly = await tester.runAsync(
        () => measurementRepo.getWeeklyStats(userId!),
      );
      expect(weekly, hasLength(1));
      expect(weekly!.first.measurementCount, 2);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      await tester.runAsync(() async {
        await bleDs.dispose();
        await measurementRepo.dispose();
        container.dispose();
        await db.close();
      });
    });
  });
}
