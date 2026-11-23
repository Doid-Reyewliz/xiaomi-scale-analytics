import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:xiaomi_scale_analytics/core/domain/entities/ble_scale_reading.dart';
import 'package:xiaomi_scale_analytics/core/domain/entities/enums.dart';
import 'package:xiaomi_scale_analytics/core/domain/providers/core_providers.dart';
import 'package:xiaomi_scale_analytics/core/domain/repositories/ble_scale_data_source.dart';

import 'widget_test_helpers.dart';

class _ErrorInjectingBleDataSource implements BleScaleDataSource {
  final StreamController<BleConnectionState> _connController =
      StreamController<BleConnectionState>.broadcast();
  final StreamController<BleScaleReading> _readingController =
      StreamController<BleScaleReading>.broadcast();

  @override
  Stream<BleConnectionState> get connectionState => _connController.stream;

  @override
  Stream<BleScaleReading> get readings => _readingController.stream;

  void emitError(Object error) => _readingController.addError(error);
  void emitReading(BleScaleReading reading) => _readingController.add(reading);

  int startScanCount = 0;
  int stopScanCount = 0;

  @override
  Future<void> startScan() async {
    startScanCount += 1;
    _connController.add(BleConnectionState.scanning);
  }

  @override
  Future<void> stopScan() async {
    stopScanCount += 1;
    _connController.add(BleConnectionState.disconnected);
  }

  @override
  Future<void> dispose() async {
    await _connController.close();
    await _readingController.close();
  }
}

void main() {
  testWidgets(
      'LiveCaptureScreen streams weight, stabilization, impedance, and auto-saves',
      (tester) async {
    final env = await WidgetTestEnv.create();
    final userId = await env.container
        .read(userRepositoryProvider)
        .upsertUser(WidgetTestEnv.sampleUser());

    await env.pumpApp(tester);
    await tester.tap(find.text('Live Capture').last);
    await tester.pumpAndSettle();

    // Unstabilized reading
    env.bleDataSource.emitReading(
      BleScaleReading(
        weightKg: 75.4,
        unit: WeightUnit.kg,
        timestamp: DateTime.utc(2026, 11, 10, 8, 0),
        isStabilized: false,
        isImpedanceCompleted: false,
        weightRemoved: false,
        rawHex: '0222EA070B0A0800008C1D0000',
        deviceName: 'MIBFS',
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('75.4'), findsOneWidget);
    expect(find.text('Unstabilized'), findsOneWidget);

    // Stabilized reading awaiting impedance
    env.bleDataSource.emitReading(
      BleScaleReading(
        weightKg: 75.9,
        unit: WeightUnit.kg,
        timestamp: DateTime.utc(2026, 11, 10, 8, 0),
        isStabilized: true,
        isImpedanceCompleted: false,
        weightRemoved: false,
        rawHex: '0226EA070B0A0800004E1D0000',
        deviceName: 'MIBFS',
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('75.9'), findsOneWidget);
    expect(find.text('Stabilized'), findsOneWidget);
    expect(find.text('Measuring Impedance'), findsOneWidget);

    // Completed reading with impedance
    env.bleDataSource.emitReading(
      BleScaleReading(
        weightKg: 75.9,
        unit: WeightUnit.kg,
        timestamp: DateTime.utc(2026, 11, 10, 8, 0),
        isStabilized: true,
        isImpedanceCompleted: true,
        weightRemoved: false,
        impedanceOhm: 500,
        rawHex: '0226EA070B0A080000F4014E1D',
        deviceName: 'MIBFS',
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Impedance: 500 Ω'), findsOneWidget);
    expect(find.text('Saved for Alex'), findsOneWidget);

    final saved = await env.container
        .read(measurementRepositoryProvider)
        .getInRange(
          userId,
          DateTime.utc(2026, 11, 9),
          DateTime.utc(2026, 11, 11),
        );
    expect(saved, hasLength(1));
    expect(saved.first.raw.weightKg, closeTo(75.9, 0.01));
  });

  testWidgets(
      'LiveCaptureScreen handles 0 profiles and BLE stream errors cleanly',
      (tester) async {
    final errorBle = _ErrorInjectingBleDataSource();
    addTearDown(errorBle.dispose);

    final env = await WidgetTestEnv.create(
      bleOverride: errorBle,
    );
    await env.pumpApp(tester);

    await tester.tap(find.text('Live Capture').last);
    await tester.pumpAndSettle();

    expect(
      find.text('No active profile. Measurements will not be saved.'),
      findsOneWidget,
    );

    // Emit BLE error
    errorBle.emitError(Exception('Adapter off'));
    await tester.pumpAndSettle();
    expect(find.textContaining('BLE Error:'), findsOneWidget);

    // Recover on next valid reading
    errorBle.emitReading(
      BleScaleReading(
        weightKg: 70.0,
        unit: WeightUnit.kg,
        timestamp: DateTime.utc(2026, 11, 10, 8, 5),
        isStabilized: true,
        isImpedanceCompleted: false,
        weightRemoved: false,
        rawHex: '0220EA070B0A080500B036',
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('70.0'), findsOneWidget);
    expect(find.textContaining('BLE Error:'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'LiveCaptureScreen stops/restarts scan on tab switch and sanitizes 0xFFFD, <2020 timestamp, and <=0 weight',
      (tester) async {
    final ble = _ErrorInjectingBleDataSource();
    addTearDown(ble.dispose);

    final env = await WidgetTestEnv.create(bleOverride: ble);
    final userId = await env.container
        .read(userRepositoryProvider)
        .upsertUser(WidgetTestEnv.sampleUser());

    await env.pumpApp(tester);
    expect(ble.startScanCount, 0);

    // Enter Live Capture -> starts scan
    await tester.tap(find.text('Live Capture').last);
    await tester.pumpAndSettle();
    expect(ble.startScanCount, 1);

    // Leave Live Capture -> stops scan
    await tester.tap(find.text('Dashboard').last);
    await tester.pumpAndSettle();
    expect(ble.stopScanCount, 1);

    // Return to Live Capture -> restarts scan
    await tester.tap(find.text('Live Capture').last);
    await tester.pumpAndSettle();
    expect(ble.startScanCount, 2);

    // Invalid <= 0 weight is ignored
    ble.emitReading(
      BleScaleReading(
        weightKg: 0.0,
        unit: WeightUnit.kg,
        timestamp: DateTime.utc(2026, 11, 10, 9, 0),
        isStabilized: true,
        isImpedanceCompleted: false,
        weightRemoved: false,
        rawHex: '0220EA070B0A0900000000',
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('0.0'), findsNothing);

    // 0xFFFD impedance + < 2020 timestamp are sanitized before saving
    ble.emitReading(
      BleScaleReading(
        weightKg: 72.5,
        unit: WeightUnit.kg,
        timestamp: DateTime.utc(2015, 1, 1, 0, 0),
        isStabilized: true,
        isImpedanceCompleted: true,
        weightRemoved: false,
        impedanceOhm: 0xFFFD,
        rawHex: '0226EA070B0A090000FDFF4E1D',
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Saved for Alex'), findsOneWidget);

    final saved = await env.container
        .read(measurementRepositoryProvider)
        .getInRange(
          userId,
          DateTime.utc(2020, 1, 1),
          DateTime.now().toUtc().add(const Duration(days: 1)),
        );
    expect(saved, hasLength(1));
    expect(saved.first.raw.impedanceOhm, isNull);
    expect(saved.first.raw.timestamp.year, greaterThanOrEqualTo(2020));
  });
}
