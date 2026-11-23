import 'dart:async';

import 'package:xiaomi_scale_analytics/core/domain/entities/ble_scale_reading.dart';
import 'package:xiaomi_scale_analytics/core/domain/entities/enums.dart';
import 'package:xiaomi_scale_analytics/core/domain/repositories/ble_scale_data_source.dart';

/// Deterministic, hardware-free [BleScaleDataSource] test double for E2E tests.
///
/// Uses broadcast [StreamController]s so multiple listeners (UI + test
/// assertions) can subscribe concurrently without `Stream has already been
/// listened to` errors.
class FakeBleScaleDataSource implements BleScaleDataSource {
  final StreamController<BleConnectionState> _connectionController =
      StreamController<BleConnectionState>.broadcast();
  final StreamController<BleScaleReading> _readingsController =
      StreamController<BleScaleReading>.broadcast();

  BleConnectionState _currentState = BleConnectionState.disconnected;
  int _scanStartCount = 0;
  int _scanStopCount = 0;
  bool _isDisposed = false;

  /// Total number of times [startScan] has been invoked.
  int get scanStartCount => _scanStartCount;

  /// Total number of times [stopScan] has been invoked.
  int get scanStopCount => _scanStopCount;

  /// Whether [dispose] has been called and stream controllers closed.
  bool get isDisposed => _isDisposed;

  /// Latest emitted [BleConnectionState].
  BleConnectionState get currentState => _currentState;

  @override
  Stream<BleConnectionState> get connectionState => _connectionController.stream;

  @override
  Stream<BleScaleReading> get readings => _readingsController.stream;

  @override
  Future<void> startScan() async {
    if (_isDisposed) return;
    _scanStartCount++;
    emitConnectionState(BleConnectionState.scanning);
  }

  @override
  Future<void> stopScan() async {
    if (_isDisposed) return;
    _scanStopCount++;
    emitConnectionState(BleConnectionState.disconnected);
  }

  @override
  Future<void> dispose() async {
    if (_isDisposed) return;
    _isDisposed = true;
    await _readingsController.close();
    await _connectionController.close();
  }

  /// Emits a connection state transition if not disposed.
  void emitConnectionState(BleConnectionState state) {
    if (_isDisposed || _connectionController.isClosed) return;
    _currentState = state;
    _connectionController.add(state);
  }

  /// Emits a single [BleScaleReading] packet if not disposed.
  void emitReading(BleScaleReading reading) {
    if (_isDisposed || _readingsController.isClosed) return;
    _readingsController.add(reading);
  }

  /// Emits a realistic multi-step weighing sequence:
  /// `connecting -> connected -> unstabilized readings -> stabilized -> (optional) impedance completed`.
  Future<void> emitWeighingSequence({
    required double finalWeightKg,
    int? impedanceOhm = 505,
    WeightUnit unit = WeightUnit.kg,
    DateTime? timestamp,
    Duration stepDelay = const Duration(milliseconds: 20),
    int unstabilizedSteps = 2,
  }) async {
    if (_isDisposed) return;
    final ts = timestamp ?? DateTime.utc(2026, 11, 17, 8, 0, 0);

    emitConnectionState(BleConnectionState.connecting);
    await Future<void>.delayed(stepDelay);
    if (_isDisposed) return;

    emitConnectionState(BleConnectionState.connected);
    await Future<void>.delayed(stepDelay);
    if (_isDisposed) return;

    for (var i = 0; i < unstabilizedSteps; i++) {
      final jitter = (i.isEven ? 0.35 : -0.25);
      emitReading(
        BleScaleReading(
          weightKg: double.parse((finalWeightKg + jitter).toStringAsFixed(2)),
          unit: unit,
          timestamp: ts,
          isStabilized: false,
          isImpedanceCompleted: false,
          weightRemoved: false,
          impedanceOhm: null,
          rawHex: '0200E2070B1108000000000000',
          deviceId: 'MI_SCALE_FAKE_01',
          deviceName: 'MIBFS',
        ),
      );
      await Future<void>.delayed(stepDelay);
      if (_isDisposed) return;
    }

    if (impedanceOhm != null) {
      // Stabilized weight first, BIA impedance still measuring.
      emitReading(
        BleScaleReading(
          weightKg: finalWeightKg,
          unit: unit,
          timestamp: ts,
          isStabilized: true,
          isImpedanceCompleted: false,
          weightRemoved: false,
          impedanceOhm: null,
          rawHex: '0220E2070B1108000000000000',
          deviceId: 'MI_SCALE_FAKE_01',
          deviceName: 'MIBFS',
        ),
      );
      await Future<void>.delayed(stepDelay);
      if (_isDisposed) return;

      // Final stabilized + impedance-completed reading.
      emitReading(
        BleScaleReading(
          weightKg: finalWeightKg,
          unit: unit,
          timestamp: ts,
          isStabilized: true,
          isImpedanceCompleted: true,
          weightRemoved: false,
          impedanceOhm: impedanceOhm,
          rawHex: '0222E2070B11080000F9010000',
          deviceId: 'MI_SCALE_FAKE_01',
          deviceName: 'MIBFS',
        ),
      );
    } else {
      // Weight-only (0x181D) stabilized reading.
      emitReading(
        BleScaleReading(
          weightKg: finalWeightKg,
          unit: unit,
          timestamp: ts,
          isStabilized: true,
          isImpedanceCompleted: false,
          weightRemoved: false,
          impedanceOhm: null,
          rawHex: '22EA070B110800000000',
          deviceId: 'MI_SCALE_FAKE_01',
          deviceName: 'MI_SCALE',
        ),
      );
    }
  }

  /// Emits an error on both [connectionState] (transitions to [BleConnectionState.error])
  /// and [readings] stream so error-handling listeners are exercised.
  void emitError(Object error, [StackTrace? stackTrace]) {
    if (_isDisposed) return;
    emitConnectionState(BleConnectionState.error);
    if (!_readingsController.isClosed) {
      _readingsController.addError(error, stackTrace);
    }
  }
}
