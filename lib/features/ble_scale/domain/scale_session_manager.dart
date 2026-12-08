import 'dart:async';

import '../../../core/constants/ble_constants.dart';
import '../../../core/domain/entities/ble_scale_reading.dart';

/// Weigh-in session lifecycle states for passive Xiaomi BLE scale advertisements.
enum ScaleSessionState {
  scanning,
  weighing,
  stabilized,
  measuringImpedance,
  completed,
  weightRemoved,
}

/// Manages weigh-in state transitions, BIA impedance timeout fallback, and
/// cooldown-based deduplication for live [BleScaleReading] packets.
class ScaleSessionManager {
  ScaleSessionManager({
    this.impedanceTimeout = const Duration(seconds: 5),
    this.deduplicationCooldown = const Duration(seconds: 10),
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final Duration impedanceTimeout;
  final Duration deduplicationCooldown;
  final DateTime Function() _clock;

  final StreamController<ScaleSessionState> _stateController =
      StreamController<ScaleSessionState>.broadcast();
  final StreamController<BleScaleReading> _liveReadingsController =
      StreamController<BleScaleReading>.broadcast();
  final StreamController<BleScaleReading> _completedReadingsController =
      StreamController<BleScaleReading>.broadcast();

  ScaleSessionState _currentState = ScaleSessionState.scanning;
  Timer? _impedanceTimer;
  BleScaleReading? _pendingStabilizedReading;
  BleScaleReading? _lastCompletedReading;
  DateTime? _lastCompletedAt;
  bool _isDisposed = false;

  /// Current state of the weigh-in session.
  ScaleSessionState get currentState => _currentState;

  /// Broadcast stream of session state transitions.
  Stream<ScaleSessionState> get stateStream => _stateController.stream;

  /// Broadcast stream of all live readings (stabilized and unstabilized).
  Stream<BleScaleReading> get liveReadings => _liveReadingsController.stream;

  /// Broadcast stream of deduplicated, finalized readings ready for persistence.
  Stream<BleScaleReading> get completedReadings =>
      _completedReadingsController.stream;

  /// Processes an incoming [reading] from a [BleScaleDataSource].
  void processReading(BleScaleReading reading) {
    if (_isDisposed) return;

    if (!_isDisposed && !_liveReadingsController.isClosed) {
      _liveReadingsController.add(reading);
    }

    if (reading.weightRemoved) {
      _cancelImpedanceTimer();
      final pending = _pendingStabilizedReading;
      _pendingStabilizedReading = null;
      if (pending != null) {
        final fallbackReading = BleScaleReading(
          weightKg: pending.weightKg,
          unit: pending.unit,
          timestamp: pending.timestamp,
          isStabilized: pending.isStabilized,
          isImpedanceCompleted: false,
          weightRemoved: pending.weightRemoved,
          impedanceOhm: null,
          rawHex: pending.rawHex,
          deviceId: pending.deviceId,
          deviceName: pending.deviceName,
        );
        _emitCompletedIfNotDuplicate(fallbackReading);
      }
      _lastCompletedReading = null;
      _lastCompletedAt = null;
      _setState(ScaleSessionState.weightRemoved);
      return;
    }

    if (!reading.isStabilized) {
      _cancelImpedanceTimer();
      _pendingStabilizedReading = null;
      _setState(ScaleSessionState.weighing);
      return;
    }

    // Stabilized and foot still on scale (isStabilized && !weightRemoved).
    if (reading.isImpedanceCompleted) {
      _cancelImpedanceTimer();
      _pendingStabilizedReading = null;
      _emitCompletedIfNotDuplicate(reading);
      return;
    }

    // Stabilized without impedance: distinguish 0x181B (13+ bytes) vs 0x181D (10 bytes).
    if (_isBodyCompositionPacket(reading)) {
      final now = _clock();
      if (_isDuplicateOfLastCompleted(reading, now, ignoreImpedance: true)) {
        return;
      }

      _pendingStabilizedReading = reading;
      if (_currentState != ScaleSessionState.measuringImpedance) {
        _setState(ScaleSessionState.measuringImpedance);
      }

      _impedanceTimer ??= Timer(impedanceTimeout, _onImpedanceTimeout);
    } else {
      _cancelImpedanceTimer();
      _pendingStabilizedReading = null;
      _emitCompletedIfNotDuplicate(reading);
    }
  }

  /// Resets the session state back to [ScaleSessionState.scanning] and clears
  /// any pending timers or deduplication history.
  void reset() {
    if (_isDisposed) return;
    _cancelImpedanceTimer();
    _pendingStabilizedReading = null;
    _lastCompletedReading = null;
    _lastCompletedAt = null;
    _setState(ScaleSessionState.scanning);
  }

  /// Cancels active timers and closes all internal stream controllers.
  Future<void> dispose() async {
    if (_isDisposed) return;
    _isDisposed = true;
    _cancelImpedanceTimer();
    _pendingStabilizedReading = null;

    if (!_stateController.isClosed) {
      await _stateController.close();
    }
    if (!_liveReadingsController.isClosed) {
      await _liveReadingsController.close();
    }
    if (!_completedReadingsController.isClosed) {
      await _completedReadingsController.close();
    }
  }

  void _onImpedanceTimeout() {
    _impedanceTimer = null;
    if (_isDisposed) return;
    final pending = _pendingStabilizedReading;
    _pendingStabilizedReading = null;
    if (pending == null) return;

    final fallbackReading = BleScaleReading(
      weightKg: pending.weightKg,
      unit: pending.unit,
      timestamp: pending.timestamp,
      isStabilized: pending.isStabilized,
      isImpedanceCompleted: false,
      weightRemoved: pending.weightRemoved,
      impedanceOhm: null,
      rawHex: pending.rawHex,
      deviceId: pending.deviceId,
      deviceName: pending.deviceName,
    );

    _emitCompletedIfNotDuplicate(fallbackReading);
  }

  void _emitCompletedIfNotDuplicate(BleScaleReading reading) {
    if (_isDisposed) return;
    final now = _clock();
    if (_isDuplicateOfLastCompleted(reading, now)) {
      return;
    }

    _lastCompletedReading = reading;
    _lastCompletedAt = now;
    _setState(ScaleSessionState.completed);

    if (!_isDisposed && !_completedReadingsController.isClosed) {
      _completedReadingsController.add(reading);
    }
  }

  bool _isDuplicateOfLastCompleted(
    BleScaleReading candidate,
    DateTime now, {
    bool ignoreImpedance = false,
  }) {
    final last = _lastCompletedReading;
    final lastAt = _lastCompletedAt;
    if (last == null || lastAt == null) return false;

    if (now.difference(lastAt) >= deduplicationCooldown) {
      return false;
    }

    final sameDevice = candidate.deviceId == last.deviceId;
    final sameTimestamp =
        candidate.timestamp.difference(last.timestamp).abs() <
            deduplicationCooldown;
    final sameWeight = (candidate.weightKg - last.weightKg).abs() <= 0.05;
    final sameImpedance =
        ignoreImpedance || candidate.impedanceOhm == last.impedanceOhm;

    return sameDevice && sameTimestamp && sameWeight && sameImpedance;
  }

  static bool _isBodyCompositionPacket(BleScaleReading reading) {
    final expectsImpedance = reading.expectsImpedance;
    if (expectsImpedance != null) {
      return expectsImpedance;
    }
    final hexLength = reading.rawHex.replaceAll(RegExp(r'\s+'), '').length;
    return hexLength >= BleConstants.bodyCompositionPacketLength * 2;
  }

  void _cancelImpedanceTimer() {
    _impedanceTimer?.cancel();
    _impedanceTimer = null;
  }

  void _setState(ScaleSessionState next) {
    if (_isDisposed || _currentState == next) return;
    _currentState = next;
    if (!_stateController.isClosed) {
      _stateController.add(next);
    }
  }
}
