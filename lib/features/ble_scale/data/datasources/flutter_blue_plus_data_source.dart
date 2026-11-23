import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart' show MissingPluginException;
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../../../core/constants/ble_constants.dart';
import '../../../../core/domain/entities/ble_scale_reading.dart';
import '../../../../core/domain/entities/enums.dart';
import '../../../../core/domain/repositories/ble_scale_data_source.dart';
import '../../../../core/errors/app_exception.dart';
import '../parsers/xiaomi_scale_packet_parser.dart';

/// Passive BLE advertisement scanner backed by `flutter_blue_plus`.
///
/// Scans for Xiaomi Weight Scale (`0x181D`) and Body Composition (`0x181B`)
/// service data advertisements with `continuousUpdates: true` so live weigh-in
/// frames stream continuously without holding a GATT connection.
class FlutterBluePlusDataSource implements BleScaleDataSource {
  FlutterBluePlusDataSource({
    this.parser = const XiaomiScalePacketParser(),
    this.continuousUpdates = true,
    this.backgroundScan = false,
    this.scanTimeout,
    this.androidScanMode = AndroidScanMode.lowLatency,
    this.checkPermissions = true,
    this.permissionChecker,
    Stream<BluetoothAdapterState>? adapterStateStream,
    Stream<List<ScanResult>>? scanResultsStream,
    this.onStartScan,
    this.onStopScan,
  })  : _adapterStateStream = adapterStateStream ?? FlutterBluePlus.adapterState,
        _scanResultsStream = scanResultsStream ?? FlutterBluePlus.scanResults;

  final XiaomiScalePacketParser parser;
  final bool continuousUpdates;
  final bool backgroundScan;
  final Duration? scanTimeout;
  final AndroidScanMode androidScanMode;
  final bool checkPermissions;
  final Future<bool> Function()? permissionChecker;
  final Stream<BluetoothAdapterState> _adapterStateStream;
  final Stream<List<ScanResult>> _scanResultsStream;
  final Future<void> Function()? onStartScan;
  final Future<void> Function()? onStopScan;

  final StreamController<BleConnectionState> _connectionStateController =
      StreamController<BleConnectionState>.broadcast();
  final StreamController<BleScaleReading> _readingsController =
      StreamController<BleScaleReading>.broadcast();

  StreamSubscription<List<ScanResult>>? _scanSub;
  StreamSubscription<BluetoothAdapterState>? _adapterSub;
  BleConnectionState _currentConnectionState = BleConnectionState.disconnected;
  bool _isScanning = false;
  bool _isDisposed = false;
  Future<void>? _inFlightStartScan;
  int _scanGeneration = 0;

  @override
  Stream<BleConnectionState> get connectionState =>
      _connectionStateController.stream;

  @override
  Stream<BleScaleReading> get readings => _readingsController.stream;

  /// Current connection/scanning state snapshot.
  BleConnectionState get currentConnectionState => _currentConnectionState;

  @override
  Future<void> startScan() async {
    if (_isDisposed) {
      throw const BleException(
        'Cannot start scan on a disposed FlutterBluePlusDataSource.',
      );
    }

    final existingStart = _inFlightStartScan;
    if (existingStart != null) {
      return existingStart;
    }

    final future = _performStartScan();
    _inFlightStartScan = future;
    try {
      await future;
    } finally {
      if (identical(_inFlightStartScan, future)) {
        _inFlightStartScan = null;
      }
    }
  }

  Future<void> _performStartScan() async {
    final generation = ++_scanGeneration;

    await _scanSub?.cancel();
    _scanSub = null;
    if (_isDisposed || generation != _scanGeneration) return;

    await _adapterSub?.cancel();
    _adapterSub = null;
    if (_isDisposed || generation != _scanGeneration) return;

    if (checkPermissions) {
      final granted = await _ensurePermissions();
      if (_isDisposed || generation != _scanGeneration) return;
      if (!granted) {
        _emitConnectionState(BleConnectionState.error);
        throw const BleException(
          'Bluetooth scan permissions were denied.',
        );
      }
    }

    final adapterState = await _readCurrentAdapterState();
    if (_isDisposed || generation != _scanGeneration) return;
    if (adapterState != BluetoothAdapterState.on) {
      _emitConnectionState(BleConnectionState.error);
      throw BleException(
        'Bluetooth adapter is not ready (state: ${adapterState.name}).',
      );
    }

    _adapterSub = _adapterStateStream.listen(
      (state) {
        if (_isDisposed) return;
        if (state != BluetoothAdapterState.on && _isScanning) {
          _isScanning = false;
          _emitConnectionState(BleConnectionState.error);
        }
      },
      onError: (Object error, StackTrace stackTrace) {
        if (_isDisposed) return;
        _emitConnectionState(BleConnectionState.error);
      },
    );

    _scanSub = _scanResultsStream.listen(
      _handleScanResults,
      onError: (Object error, StackTrace stackTrace) {
        if (_isDisposed) return;
        _isScanning = false;
        _emitConnectionState(BleConnectionState.error);
      },
    );

    _isScanning = true;
    _emitConnectionState(BleConnectionState.scanning);

    try {
      final startScanCallback = onStartScan;
      if (startScanCallback != null) {
        await startScanCallback();
      } else {
        final effectiveScanMode = backgroundScan
            ? AndroidScanMode.lowPower
            : androidScanMode;
        await FlutterBluePlus.startScan(
          withServices: <Guid>[
            Guid(BleConstants.weightScaleServiceUuid),
            Guid(BleConstants.bodyCompositionServiceUuid),
          ],
          continuousUpdates: continuousUpdates,
          timeout: scanTimeout,
          androidScanMode: effectiveScanMode,
        );
      }

      if (_isDisposed || generation != _scanGeneration) {
        _isScanning = false;
        await _scanSub?.cancel();
        _scanSub = null;
        await _adapterSub?.cancel();
        _adapterSub = null;
        await _invokeStopScanSafely();
        return;
      }
    } catch (error, stackTrace) {
      _isScanning = false;
      await _scanSub?.cancel();
      _scanSub = null;
      await _adapterSub?.cancel();
      _adapterSub = null;
      if (!_isDisposed && generation == _scanGeneration) {
        _emitConnectionState(BleConnectionState.error);
      }
      if (error is BleException) rethrow;
      throw BleException(
        'Failed to start BLE scan: $error',
        cause: error,
        stackTrace: stackTrace,
      );
    }
  }

  @override
  Future<void> stopScan() async {
    _scanGeneration++;
    await _scanSub?.cancel();
    _scanSub = null;
    await _adapterSub?.cancel();
    _adapterSub = null;

    if (_isScanning) {
      _isScanning = false;
      await _invokeStopScanSafely();
    }

    if (!_isDisposed) {
      _emitConnectionState(BleConnectionState.disconnected);
    }
  }

  Future<void> _invokeStopScanSafely() async {
    try {
      final stopScanCallback = onStopScan;
      if (stopScanCallback != null) {
        await stopScanCallback();
      } else {
        await FlutterBluePlus.stopScan();
      }
    } catch (_) {
      // Ignore platform errors when stopping scan during teardown.
    }
  }

  @override
  Future<void> dispose() async {
    if (_isDisposed) return;
    _isDisposed = true;
    await stopScan();

    if (!_connectionStateController.isClosed) {
      await _connectionStateController.close();
    }
    if (!_readingsController.isClosed) {
      await _readingsController.close();
    }
  }

  void _handleScanResults(List<ScanResult> results) {
    if (_isDisposed || _readingsController.isClosed) return;

    for (final result in results) {
      final rawServiceData = result.advertisementData.serviceData;
      if (rawServiceData.isEmpty) continue;

      final mappedServiceData = <String, List<int>>{
        for (final entry in rawServiceData.entries)
          entry.key.str.toLowerCase(): entry.value,
      };

      final advName = result.advertisementData.advName;
      final platformName = result.device.platformName;
      final deviceName = advName.isNotEmpty
          ? advName
          : (platformName.isNotEmpty ? platformName : null);

      final reading = parser.tryParseServiceData(
        mappedServiceData,
        deviceId: result.device.remoteId.str,
        deviceName: deviceName,
      );

      if (reading != null && !_isDisposed && !_readingsController.isClosed) {
        _readingsController.add(reading);
      }
    }
  }

  Future<BluetoothAdapterState> _readCurrentAdapterState() async {
    try {
      return await _adapterStateStream.first.timeout(
        const Duration(seconds: 2),
        onTimeout: () => BluetoothAdapterState.unknown,
      );
    } catch (_) {
      return BluetoothAdapterState.unknown;
    }
  }

  Future<bool> _ensurePermissions() async {
    final checker = permissionChecker;
    if (checker != null) {
      return checker();
    }
    if (kIsWeb || !(Platform.isAndroid || Platform.isIOS)) {
      return true;
    }

    try {
      final statuses = await <Permission>[
        Permission.bluetoothScan,
        Permission.bluetoothConnect,
        if (Platform.isAndroid) Permission.locationWhenInUse,
      ].request();

      return statuses.values.every(
        (status) => status.isGranted || status.isLimited,
      );
    } on MissingPluginException {
      return true;
    } on UnsupportedError {
      return true;
    }
  }

  void _emitConnectionState(BleConnectionState next) {
    if (_isDisposed) return;
    _currentConnectionState = next;
    if (!_connectionStateController.isClosed) {
      _connectionStateController.add(next);
    }
  }
}
