import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:xiaomi_scale_analytics/core/domain/entities/ble_scale_reading.dart';
import 'package:xiaomi_scale_analytics/core/domain/entities/enums.dart';
import 'package:xiaomi_scale_analytics/features/ble_scale/data/datasources/mock_ble_data_source.dart';
import 'package:xiaomi_scale_analytics/features/ble_scale/domain/scale_session_manager.dart';
import 'package:xiaomi_scale_analytics/features/ble_scale/presentation/providers/ble_providers.dart';

void main() {
  group('BLE Riverpod Providers & MockBleDataSource', () {
    test('streams connection state, live readings, session states, and completed readings', () async {
      // Sequence of real 0x181B packets:
      // 1. Unstabilized (70.0 kg)
      // 2. Stabilized, 0xFFFD impedance (70.0 kg)
      // 3. Stabilized, 467 Ohm (0x01D3) impedance (openScale #477: 207.50 lbs)
      // 4. Weight removed
      final mockSource = MockBleDataSource(
        hexSequence: const <String>[
          '02 00 EA 07 05 0A 08 0F 00 FD FF B0 36',
          '02 20 EA 07 05 0A 08 0F 00 FD FF B0 36',
          '03 26 E3 07 04 1E 0B 32 21 D3 01 0E 51',
          '03 A6 E3 07 04 1E 0B 32 21 D3 01 0E 51',
        ],
        emitInterval: const Duration(milliseconds: 20),
      );

      final container = ProviderContainer(
        overrides: [
          bleDataSourceProvider.overrideWithValue(mockSource),
        ],
      );

      final connectionStates = <BleConnectionState>[];
      final liveReadings = <BleScaleReading>[];
      final completedReadings = <BleScaleReading>[];
      final sessionStates = <ScaleSessionState>[];

      final sub1 = container.listen<AsyncValue<BleConnectionState>>(
        bleConnectionStateProvider,
        (_, AsyncValue<BleConnectionState> next) {
          if (next case AsyncData(:final value)) {
            connectionStates.add(value);
          }
        },
        fireImmediately: true,
      );
      final sub2 = container.listen<AsyncValue<BleScaleReading>>(
        liveBleReadingsProvider,
        (_, AsyncValue<BleScaleReading> next) {
          if (next case AsyncData(:final value)) {
            liveReadings.add(value);
          }
        },
        fireImmediately: true,
      );
      final sub3 = container.listen<AsyncValue<BleScaleReading>>(
        completedScaleReadingsProvider,
        (_, AsyncValue<BleScaleReading> next) {
          if (next case AsyncData(:final value)) {
            completedReadings.add(value);
          }
        },
        fireImmediately: true,
      );
      final sub4 = container.listen<AsyncValue<ScaleSessionState>>(
        scaleSessionStateProvider,
        (_, AsyncValue<ScaleSessionState> next) {
          if (next case AsyncData(:final value)) {
            sessionStates.add(value);
          }
        },
        fireImmediately: true,
      );

      await mockSource.startScan();
      await Future<void>.delayed(const Duration(milliseconds: 140));
      await mockSource.stopScan();
      await pumpEventQueue();

      expect(
        connectionStates,
        <BleConnectionState>[
          BleConnectionState.scanning,
          BleConnectionState.disconnected,
        ],
      );
      expect(liveReadings.length, 4);
      expect(completedReadings.length, 1);
      expect(completedReadings.single.impedanceOhm, 467);
      expect(completedReadings.single.unit, WeightUnit.lbs);
      expect(
        sessionStates,
        <ScaleSessionState>[
          ScaleSessionState.weighing,
          ScaleSessionState.measuringImpedance,
          ScaleSessionState.completed,
          ScaleSessionState.weightRemoved,
        ],
      );

      sub1.close();
      sub2.close();
      sub3.close();
      sub4.close();
      container.dispose();
    });

    test('container.dispose() cleans up resources with no post-dispose add errors', () async {
      final externalController = StreamController<BleScaleReading>.broadcast();
      final mockSource = MockBleDataSource(
        customReadingsStream: externalController.stream,
        emitInterval: const Duration(milliseconds: 10),
      );

      final container = ProviderContainer(
        overrides: [
          bleDataSourceProvider.overrideWith((Ref ref) {
            ref.onDispose(mockSource.dispose);
            return mockSource;
          }),
        ],
      );

      // Activate providers
      final manager = container.read(scaleSessionManagerProvider);
      expect(manager.currentState, ScaleSessionState.scanning);

      await mockSource.startScan();
      container.dispose();
      await pumpEventQueue();

      expect(mockSource.isDisposed, isTrue);

      // Emitting after dispose must not throw StateError ("Cannot add new events after calling close")
      expect(
        () => mockSource.emitRawHex('03 26 E3 07 04 1E 0B 32 21 D3 01 0E 51'),
        returnsNormally,
      );
      externalController.add(
        BleScaleReading(
          weightKg: 70.0,
          unit: WeightUnit.kg,
          timestamp: DateTime.utc(2026, 11, 17),
          isStabilized: true,
          isImpedanceCompleted: false,
          weightRemoved: false,
          rawHex: '20B036EA070B11000000',
        ),
      );
      await pumpEventQueue();
      await externalController.close();
    });
  });
}
