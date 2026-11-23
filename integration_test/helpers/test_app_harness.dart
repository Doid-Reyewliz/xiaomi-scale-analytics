import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
// ignore: depend_on_referenced_packages
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
// ignore: depend_on_referenced_packages
import 'package:share_plus_platform_interface/share_plus_platform_interface.dart';
import 'package:xiaomi_scale_analytics/app.dart';
import 'package:xiaomi_scale_analytics/core/database/app_database.dart';
import 'package:xiaomi_scale_analytics/core/database/drift_measurement_repository.dart';
import 'package:xiaomi_scale_analytics/core/domain/providers/core_providers.dart';
import 'package:xiaomi_scale_analytics/core/domain/repositories/backup_service.dart';
import 'package:xiaomi_scale_analytics/core/domain/repositories/biometrics_calculator.dart';
import 'package:xiaomi_scale_analytics/core/domain/repositories/ble_scale_data_source.dart';
import 'package:xiaomi_scale_analytics/core/domain/repositories/measurement_repository.dart';
import 'package:xiaomi_scale_analytics/core/domain/repositories/report_export_service.dart';
import 'package:xiaomi_scale_analytics/core/domain/repositories/stats_aggregator.dart';
import 'package:xiaomi_scale_analytics/core/domain/repositories/user_repository.dart';

import 'fake_ble_scale_data_source.dart';
import 'pump_utils.dart';

/// Recorded invocation to the OS `share_plus` platform channel.
class RecordedShareCall {
  const RecordedShareCall({
    required this.method,
    required this.arguments,
  });

  final String method;
  final Object? arguments;
}

/// Isolated E2E test harness booting the app with:
/// - `AppDatabase(NativeDatabase.memory())`
/// - [FakeBleScaleDataSource]
/// - Isolated `Directory.systemTemp` workspace for CSV/PDF/JSON artifacts
/// - Platform-channel stubs for `share_plus` and `path_provider`
class TestAppHarness {
  TestAppHarness._({
    required this.database,
    required this.bleDataSource,
    required this.tempDir,
    required this.container,
  });

  final AppDatabase database;
  final FakeBleScaleDataSource bleDataSource;
  final Directory tempDir;
  final ProviderContainer container;

  final List<RecordedShareCall> recordedShareCalls = <RecordedShareCall>[];
  bool simulateSharePlatformException = false;
  bool simulateSaveCanceled = false;
  PathProviderPlatform? _previousPathProvider;
  SharePlatform? _previousSharePlatform;

  static const MethodChannel _pathProviderChannel = MethodChannel(
    'plugins.flutter.io/path_provider',
  );
  static const MethodChannel _sharePlusChannel = MethodChannel(
    'dev.fluttercommunity.plus/share',
  );

  /// Creates an isolated [TestAppHarness] and registers `addTearDown` cleanup.
  static Future<TestAppHarness> create({
    List<Override> extraOverrides = const <Override>[],
  }) async {
    TestWidgetsFlutterBinding.ensureInitialized();

    final tempDir = Directory.systemTemp.createTempSync('xiaomi_scale_e2e_');
    final database = AppDatabase(NativeDatabase.memory());
    final bleDataSource = FakeBleScaleDataSource();

    final container = ProviderContainer(
      overrides: <Override>[
        appDatabaseProvider.overrideWithValue(database),
        bleScaleDataSourceProvider.overrideWithValue(bleDataSource),
        ...extraOverrides,
      ],
    );

    final harness = TestAppHarness._(
      database: database,
      bleDataSource: bleDataSource,
      tempDir: tempDir,
      container: container,
    );

    harness._installPlatformChannelStubs();

    addTearDown(() async {
      await harness.dispose();
    });

    return harness;
  }

  void _installPlatformChannelStubs() {
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

    messenger.setMockMethodCallHandler(_pathProviderChannel, (call) async {
      switch (call.method) {
        case 'getTemporaryDirectory':
        case 'getApplicationDocumentsDirectory':
        case 'getApplicationSupportDirectory':
        case 'getDownloadsDirectory':
          return tempDir.path;
        default:
          return tempDir.path;
      }
    });

    messenger.setMockMethodCallHandler(_sharePlusChannel, (call) async {
      recordedShareCalls.add(
        RecordedShareCall(method: call.method, arguments: call.arguments),
      );
      if (simulateSharePlatformException) {
        throw PlatformException(
          code: 'SHARE_FAILED',
          message: 'Simulated OS share failure',
        );
      }
      if (simulateSaveCanceled) {
        return 'dev.fluttercommunity.plus/share/unavailable';
      }
      return 'dev.fluttercommunity.plus/share/success';
    });

    _activeHarness = this;
    _previousPathProvider = PathProviderPlatform.instance;
    PathProviderPlatform.instance = _FakePathProviderPlatform(tempDir.path);
    if (SharePlatform.instance is! _FakeSharePlatform) {
      _previousSharePlatform = SharePlatform.instance;
      SharePlatform.instance = _FakeSharePlatform();
    }
  }

  /// Pumps the root [XiaomiScaleApp] inside an [UncontrolledProviderScope]
  /// backed by [container].
  Future<void> pumpApp(
    WidgetTester tester, {
    Size viewportSize = const Size(412, 915),
  }) async {
    tester.view.physicalSize = viewportSize;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const XiaomiScaleApp(),
      ),
    );
    await PumpUtils.settleBounded(tester);
  }

  // ---------------------------------------------------------------------------
  // Domain contract accessors (opaque-box boundary)
  // ---------------------------------------------------------------------------

  BleScaleDataSource get ble => container.read(bleScaleDataSourceProvider);
  UserRepository get users => container.read(userRepositoryProvider);
  MeasurementRepository get measurements =>
      container.read(measurementRepositoryProvider);
  BiometricsCalculator get biometrics =>
      container.read(biometricsCalculatorProvider);
  StatsAggregator get stats => container.read(statsAggregatorProvider);
  BackupService get backup => container.read(backupServiceProvider);
  ReportExportService get reporting =>
      container.read(reportExportServiceProvider);

  /// Disposes all resources and removes platform channel mocks.
  Future<void> dispose() async {
    await bleDataSource.dispose();
    try {
      // ignore: deprecated_member_use
      if (container.exists(measurementRepositoryProvider)) {
        final repo = container.read(measurementRepositoryProvider);
        if (repo is DriftMeasurementRepository) {
          await repo.dispose();
        }
      }
      container.dispose();
    } on StateError {
      // Container was already disposed explicitly by the test.
    }
    await database.close();

    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(_pathProviderChannel, null);
    messenger.setMockMethodCallHandler(_sharePlusChannel, null);

    if (identical(_activeHarness, this)) {
      _activeHarness = null;
    }
    if (_previousPathProvider != null) {
      PathProviderPlatform.instance = _previousPathProvider!;
      _previousPathProvider = null;
    }
    if (_previousSharePlatform != null) {
      SharePlatform.instance = _previousSharePlatform!;
      _previousSharePlatform = null;
    }

    if (tempDir.existsSync()) {
      tempDir.deleteSync(recursive: true);
    }
  }
}

class _FakePathProviderPlatform extends PathProviderPlatform {
  _FakePathProviderPlatform(this._basePath);

  final String _basePath;

  @override
  Future<String?> getTemporaryPath() async => _basePath;

  @override
  Future<String?> getApplicationSupportPath() async => _basePath;

  @override
  Future<String?> getLibraryPath() async => _basePath;

  @override
  Future<String?> getApplicationDocumentsPath() async => _basePath;

  @override
  Future<String?> getApplicationCachePath() async => _basePath;

  @override
  Future<String?> getExternalStoragePath() async => _basePath;

  @override
  Future<List<String>?> getExternalCachePaths() async => <String>[_basePath];

  @override
  Future<List<String>?> getExternalStoragePaths({
    StorageDirectory? type,
  }) async => <String>[_basePath];

  @override
  Future<String?> getDownloadsPath() async => _basePath;
}

TestAppHarness? _activeHarness;

class _FakeSharePlatform extends SharePlatform {
  @override
  Future<ShareResult> share(ShareParams params) async {
    final harness = _activeHarness;
    if (harness == null) {
      return const ShareResult('', ShareResultStatus.success);
    }
    harness.recordedShareCalls.add(
      RecordedShareCall(
        method: 'share',
        arguments: <String, Object?>{
          'paths': params.files?.map((f) => f.path).toList(),
          'subject': params.subject,
          'text': params.text,
        },
      ),
    );
    if (harness.simulateSharePlatformException) {
      throw PlatformException(
        code: 'SHARE_FAILED',
        message: 'Simulated OS share failure',
      );
    }
    if (harness.simulateSaveCanceled) {
      return ShareResult.unavailable;
    }
    return const ShareResult('', ShareResultStatus.success);
  }
}
