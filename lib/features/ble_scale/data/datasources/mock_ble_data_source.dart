import 'dart:async';

import '../../../../core/constants/ble_constants.dart';
import '../../../../core/domain/entities/ble_scale_reading.dart';
import '../../../../core/domain/entities/enums.dart';
import '../../../../core/domain/repositories/ble_scale_data_source.dart';
import '../parsers/xiaomi_scale_packet_parser.dart';

/// Hardware-free [BleScaleDataSource] for unit, integration, and widget tests.
///
/// Supports replaying raw hexadecimal Xiaomi BLE packets through
/// [XiaomiScalePacketParser] on a configurable interval, forwarding a custom
/// [BleScaleReading] stream, or manually injecting packets via [emitRawHex] and
/// [emitReading].
class MockBleDataSource implements BleScaleDataSource {
  MockBleDataSource({
    this.parser = const XiaomiScalePacketParser(),
    List<String> hexSequence = const <String>[],
    this.emitInterval = const Duration(milliseconds: 250),
    this.customReadingsStream,
    this.defaultDeviceId = 'MOCK-MIBCS-01',
    this.defaultDeviceName = 'MIBCS',
  }) : _hexSequence = List<String>.unmodifiable(hexSequence);

  final XiaomiScalePacketParser parser;
  final List<String> _hexSequence;
  final Duration emitInterval;
  final Stream<BleScaleReading>? customReadingsStream;
  final String defaultDeviceId;
  final String defaultDeviceName;

  final StreamController<BleConnectionState> _connectionStateController =
      StreamController<BleConnectionState>.broadcast();
  final StreamController<BleScaleReading> _readingsController =
      StreamController<BleScaleReading>.broadcast();

  Timer? _sequenceTimer;
  StreamSubscription<BleScaleReading>? _customStreamSub;
  BleConnectionState _currentConnectionState = BleConnectionState.disconnected;
  int _sequenceIndex = 0;
  bool _isDisposed = false;

  @override
  Stream<BleConnectionState> get connectionState =>
      _connectionStateController.stream;

  @override
  Stream<BleScaleReading> get readings => _readingsController.stream;

  /// Current connection/scanning state snapshot.
  BleConnectionState get currentConnectionState => _currentConnectionState;

  /// Whether [dispose] has been called.
  bool get isDisposed => _isDisposed;

  @override
  Future<void> startScan() async {
    if (_isDisposed) return;

    await _cancelActiveStreams();
    _sequenceIndex = 0;
    _emitConnectionState(BleConnectionState.scanning);

    final customStream = customReadingsStream;
    if (customStream != null) {
      _customStreamSub = customStream.listen(
        emitReading,
        onError: (Object error, StackTrace stackTrace) {
          if (!_isDisposed) {
            _emitConnectionState(BleConnectionState.error);
          }
        },
      );
    }

    if (_hexSequence.isNotEmpty) {
      _sequenceTimer = Timer.periodic(emitInterval, (timer) {
        if (_isDisposed || _sequenceIndex >= _hexSequence.length) {
          timer.cancel();
          if (identical(_sequenceTimer, timer)) {
            _sequenceTimer = null;
          }
          return;
        }
        final hex = _hexSequence[_sequenceIndex++];
        emitRawHex(hex);
      });
    }
  }

  @override
  Future<void> stopScan() async {
    await _cancelActiveStreams();
    if (!_isDisposed) {
      _emitConnectionState(BleConnectionState.disconnected);
    }
  }

  /// Parses [hex] via [XiaomiScalePacketParser] and emits the resulting reading.
  ///
  /// If [serviceUuid] is omitted, packets with >= 13 bytes are parsed as
  /// `0x181B` and 10..12 byte packets are parsed as `0x181D`.
  BleScaleReading? emitRawHex(
    String hex, {
    String? serviceUuid,
    String? deviceId,
    String? deviceName,
    DateTime? fallbackNow,
  }) {
    if (_isDisposed || _readingsController.isClosed) return null;

    final bytes = XiaomiScalePacketParser.hexToBytes(hex);
    final resolvedUuid = serviceUuid ??
        (bytes.length >= BleConstants.bodyCompositionPacketLength
            ? BleConstants.bodyCompositionServiceUuid16
            : BleConstants.weightScaleServiceUuid16);

    final reading = parser.tryParseServiceData(
      <String, List<int>>{resolvedUuid: bytes},
      deviceId: deviceId ?? defaultDeviceId,
      deviceName: deviceName ?? defaultDeviceName,
      fallbackNow: fallbackNow,
    );

    if (reading != null && !_isDisposed && !_readingsController.isClosed) {
      _readingsController.add(reading);
    }
    return reading;
  }

  /// Directly emits a [reading] to [readings] if not disposed.
  void emitReading(BleScaleReading reading) {
    if (_isDisposed || _readingsController.isClosed) return;
    _readingsController.add(reading);
  }

  @override
  Future<void> dispose() async {
    if (_isDisposed) return;
    _isDisposed = true;
    await _cancelActiveStreams();

    if (!_connectionStateController.isClosed) {
      await _connectionStateController.close();
    }
    if (!_readingsController.isClosed) {
      await _readingsController.close();
    }
  }

  Future<void> _cancelActiveStreams() async {
    _sequenceTimer?.cancel();
    _sequenceTimer = null;
    await _customStreamSub?.cancel();
    _customStreamSub = null;
  }

  void _emitConnectionState(BleConnectionState next) {
    if (_isDisposed) return;
    _currentConnectionState = next;
    if (!_connectionStateController.isClosed) {
      _connectionStateController.add(next);
    }
  }
}
