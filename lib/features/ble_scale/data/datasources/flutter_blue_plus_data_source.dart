import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart' show MissingPluginException;
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../../../core/constants/ble_constants.dart';
import '../../../../core/domain/entities/ble_scale_reading.dart';
import '../../../../core/domain/entities/enums.dart';
import '../../../../core/domain/entities/scale_config.dart';
import '../../../../core/domain/repositories/ble_scale_data_source.dart';
import '../../../../core/errors/app_exception.dart';
import '../parsers/mibeacon_scale_parser.dart';
import '../parsers/xiaomi_scale_packet_parser.dart';

/// Passive BLE advertisement scanner backed by `flutter_blue_plus`.
///
/// Scans for Xiaomi Weight Scale (`0x181D`), Body Composition (`0x181B`),
/// and MiBeacon v5 (`0xFE95`, e.g. S400 / S200) service data advertisements
/// with `continuousUpdates: true` so live weigh-in frames stream continuously
/// without holding a GATT connection.
class FlutterBluePlusDataSource implements BleScaleDataSource {
  FlutterBluePlusDataSource({
    this.parser = const XiaomiScalePacketParser(),
    MiBeaconScaleParser? miBeaconParser,
    List<ScaleConfig> initialScaleConfigs = const <ScaleConfig>[],
    this.scaleConfigsLoader,
    this.onUnconfiguredMiBeaconScaleDetected,
    this.continuousUpdates = true,
    this.backgroundScan = false,
    this.scanTimeout,
    this.androidScanMode = AndroidScanMode.lowLatency,
    this.checkPermissions = true,
    this.permissionChecker,
    this.permissionRequester,
    this.isAndroidOverride,
    Stream<BluetoothAdapterState>? adapterStateStream,
    Stream<List<ScanResult>>? scanResultsStream,
    Stream<BluetoothAdapterState> Function()? adapterStateStreamProvider,
    Stream<List<ScanResult>> Function()? scanResultsStreamProvider,
    this.onStartScan,
    this.onStopScan,
  })  : _miBeaconParser = miBeaconParser ?? MiBeaconScaleParser(),
        _scaleConfigs = List<ScaleConfig>.unmodifiable(initialScaleConfigs),
        _adapterStateStreamProvider = adapterStateStreamProvider ??
            (adapterStateStream != null
                ? () => adapterStateStream
                : () => FlutterBluePlus.adapterState),
        _scanResultsStreamProvider = scanResultsStreamProvider ??
            (scanResultsStream != null
                ? () => scanResultsStream
                : () => FlutterBluePlus.onScanResults);

  final XiaomiScalePacketParser parser;
  final MiBeaconScaleParser _miBeaconParser;
  final Future<List<ScaleConfig>> Function()? scaleConfigsLoader;
  final void Function(String? macAddress, int productId)?
      onUnconfiguredMiBeaconScaleDetected;
  final bool continuousUpdates;
  final bool backgroundScan;
  final Duration? scanTimeout;
  final AndroidScanMode androidScanMode;
  final bool checkPermissions;
  final Future<bool> Function()? permissionChecker;
  final Future<Map<Permission, PermissionStatus>> Function(
    List<Permission> permissions,
  )? permissionRequester;
  final bool? isAndroidOverride;
  final Stream<BluetoothAdapterState> Function() _adapterStateStreamProvider;
  final Stream<List<ScanResult>> Function() _scanResultsStreamProvider;
  final Future<void> Function()? onStartScan;
  final Future<void> Function()? onStopScan;

  final StreamController<BleConnectionState> _connectionStateController =
      StreamController<BleConnectionState>.broadcast();
  final StreamController<BleScaleReading> _readingsController =
      StreamController<BleScaleReading>.broadcast();
  final StreamController<String?> _unconfiguredScaleMacController =
      StreamController<String?>.broadcast();

  List<ScaleConfig> _scaleConfigs;
  String? _lastUnconfiguredMac;
  StreamSubscription<List<ScanResult>>? _scanSub;
  StreamSubscription<BluetoothAdapterState>? _adapterSub;
  Completer<BluetoothAdapterState>? _pendingAdapterCompleter;
  BleConnectionState _currentConnectionState = BleConnectionState.disconnected;
  bool _isScanning = false;
  bool _isDisposed = false;
  Future<void>? _inFlightStartScan;
  int _inFlightStartScanGeneration = 0;
  Future<void>? _inFlightStopScan;
  int _scanGeneration = 0;

  @override
  Stream<BleConnectionState> get connectionState =>
      _connectionStateController.stream;

  @override
  Stream<BleScaleReading> get readings => _readingsController.stream;

  /// Broadcasts the MAC address (or `null` once resolved) of an encrypted
  /// `0xFE95` Xiaomi S400/S200 scale detected nearby without a valid bindkey.
  Stream<String?> get unconfiguredScaleMacs =>
      _unconfiguredScaleMacController.stream;

  /// Current unconfigured S400/S200 MAC snapshot, if any.
  String? get lastUnconfiguredMac => _lastUnconfiguredMac;

  /// Updates the active list of configured MiBeacon scale bindkeys.
  void updateScaleConfigs(List<ScaleConfig> configs) {
    _scaleConfigs = List<ScaleConfig>.unmodifiable(configs);
    if (configs.isNotEmpty && _lastUnconfiguredMac != null) {
      final macMatch = configs.any((c) {
        final cfgMac = ScaleConfig.normalizeMacAddress(c.macAddress);
        return cfgMac == null || cfgMac == _lastUnconfiguredMac;
      });
      if (macMatch) {
        _lastUnconfiguredMac = null;
        if (!_isDisposed && !_unconfiguredScaleMacController.isClosed) {
          _unconfiguredScaleMacController.add(null);
        }
      }
    }
  }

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
    if (existingStart != null &&
        _inFlightStartScanGeneration == _scanGeneration) {
      return existingStart;
    }

    final generation = ++_scanGeneration;
    final future = _performStartScan(generation);
    _inFlightStartScan = future;
    _inFlightStartScanGeneration = generation;
    try {
      await future;
    } finally {
      if (identical(_inFlightStartScan, future)) {
        _inFlightStartScan = null;
      }
    }
  }

  Future<void> _performStartScan(int generation) async {
    final pendingStop = _inFlightStopScan;
    if (pendingStop != null) {
      await pendingStop;
      if (_isDisposed || generation != _scanGeneration) return;
    }

    final oldScanSub = _scanSub;
    _scanSub = null;
    await oldScanSub?.cancel();
    if (_isDisposed || generation != _scanGeneration) return;

    final oldAdapterSub = _adapterSub;
    _adapterSub = null;
    await oldAdapterSub?.cancel();
    if (_isDisposed || generation != _scanGeneration) return;

    final loader = scaleConfigsLoader;
    if (loader != null) {
      try {
        final loaded = await loader();
        if (_isDisposed || generation != _scanGeneration) return;
        updateScaleConfigs(loaded);
      } catch (_) {
        if (_isDisposed || generation != _scanGeneration) return;
        // Proceed with cached scale configs if repository read fails.
      }
    }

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

    final adapterStream = _adapterStateStreamProvider();
    final initialAdapterCompleter = Completer<BluetoothAdapterState>();
    _pendingAdapterCompleter = initialAdapterCompleter;

    late final StreamSubscription<BluetoothAdapterState> adapterSub;
    adapterSub = adapterStream.listen(
      (state) {
        if (!initialAdapterCompleter.isCompleted) {
          initialAdapterCompleter.complete(state);
          return;
        }
        if (_isDisposed || generation != _scanGeneration) return;
        if (state != BluetoothAdapterState.on && _isScanning) {
          _isScanning = false;
          final scanSub = _scanSub;
          _scanSub = null;
          final currentAdapterSub = _adapterSub;
          _adapterSub = null;
          _emitConnectionState(BleConnectionState.error);
          unawaited(_cleanupAfterAdapterOff(scanSub, currentAdapterSub));
        }
      },
      onError: (Object error, StackTrace stackTrace) {
        if (!initialAdapterCompleter.isCompleted) {
          initialAdapterCompleter.complete(BluetoothAdapterState.unknown);
          return;
        }
        if (_isDisposed || generation != _scanGeneration) return;
        if (_isScanning) {
          _isScanning = false;
          final scanSub = _scanSub;
          _scanSub = null;
          final currentAdapterSub = _adapterSub;
          _adapterSub = null;
          _emitConnectionState(BleConnectionState.error);
          unawaited(_cleanupAfterAdapterOff(scanSub, currentAdapterSub));
        } else {
          _emitConnectionState(BleConnectionState.error);
        }
      },
      onDone: () {
        if (!initialAdapterCompleter.isCompleted) {
          initialAdapterCompleter.complete(BluetoothAdapterState.unknown);
        }
      },
    );
    _adapterSub = adapterSub;

    final adapterState = await initialAdapterCompleter.future.timeout(
      const Duration(seconds: 2),
      onTimeout: () => BluetoothAdapterState.unknown,
    );
    if (identical(_pendingAdapterCompleter, initialAdapterCompleter)) {
      _pendingAdapterCompleter = null;
    }

    if (_isDisposed || generation != _scanGeneration) {
      if (identical(_adapterSub, adapterSub)) {
        _adapterSub = null;
      }
      await adapterSub.cancel();
      return;
    }
    if (adapterState != BluetoothAdapterState.on) {
      if (identical(_adapterSub, adapterSub)) {
        _adapterSub = null;
      }
      await adapterSub.cancel();
      _emitConnectionState(BleConnectionState.error);
      throw BleException(
        'Bluetooth adapter is not ready (state: ${adapterState.name}).',
      );
    }

    final scanSub = _scanResultsStreamProvider().listen(
      _handleScanResults,
      onError: (Object error, StackTrace stackTrace) {
        if (_isDisposed || generation != _scanGeneration) return;
        _isScanning = false;
        _emitConnectionState(BleConnectionState.error);
      },
    );
    _scanSub = scanSub;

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
          continuousUpdates: continuousUpdates,
          oneByOne: true,
          timeout: scanTimeout,
          androidScanMode: effectiveScanMode,
          androidCheckLocationServices: false,
        );
      }

      if (_isDisposed || generation != _scanGeneration || !_isScanning) {
        if (generation == _scanGeneration) {
          _isScanning = false;
        }
        if (identical(_scanSub, scanSub)) {
          _scanSub = null;
        }
        await scanSub.cancel();
        if (identical(_adapterSub, adapterSub)) {
          _adapterSub = null;
        }
        await adapterSub.cancel();
        return;
      }
    } catch (error, stackTrace) {
      if (generation == _scanGeneration) {
        _isScanning = false;
      }
      if (identical(_scanSub, scanSub)) {
        _scanSub = null;
      }
      await scanSub.cancel();
      if (identical(_adapterSub, adapterSub)) {
        _adapterSub = null;
      }
      await adapterSub.cancel();
      if (_isDisposed || generation != _scanGeneration) {
        return;
      }
      _emitConnectionState(BleConnectionState.error);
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
    final stopGeneration = ++_scanGeneration;
    _inFlightStartScan = null;
    final pendingCompleter = _pendingAdapterCompleter;
    if (pendingCompleter != null && !pendingCompleter.isCompleted) {
      pendingCompleter.complete(BluetoothAdapterState.unknown);
    }
    _pendingAdapterCompleter = null;
    final scanSub = _scanSub;
    _scanSub = null;
    final adapterSub = _adapterSub;
    _adapterSub = null;
    final wasScanning = _isScanning;
    _isScanning = false;

    final previousStop = _inFlightStopScan;
    final stopFuture = () async {
      if (previousStop != null) {
        await previousStop;
      }
      await scanSub?.cancel();
      await adapterSub?.cancel();
      if (wasScanning) {
        await _invokeStopScanSafely();
      }
      if (!_isDisposed && stopGeneration == _scanGeneration) {
        _emitConnectionState(BleConnectionState.disconnected);
      }
    }();
    _inFlightStopScan = stopFuture;
    try {
      await stopFuture;
    } finally {
      if (identical(_inFlightStopScan, stopFuture)) {
        _inFlightStopScan = null;
      }
    }
  }

  Future<void> _cleanupAfterAdapterOff(
    StreamSubscription<List<ScanResult>>? scanSub,
    StreamSubscription<BluetoothAdapterState>? adapterSub,
  ) async {
    try {
      await scanSub?.cancel();
    } catch (_) {}
    try {
      await adapterSub?.cancel();
    } catch (_) {}
    await _invokeStopScanSafely();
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
    if (!_unconfiguredScaleMacController.isClosed) {
      await _unconfiguredScaleMacController.close();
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
      final deviceId = result.device.remoteId.str;

      final miBeaconBytes = mappedServiceData[BleConstants.miBeaconServiceUuid16] ??
          mappedServiceData[BleConstants.miBeaconServiceUuid];
      if (miBeaconBytes != null) {
        final miResult = _miBeaconParser.parsePacket(
          miBeaconBytes,
          configs: _scaleConfigs,
          deviceId: deviceId,
          deviceName: deviceName,
        );
        if (miResult != null) {
          if (miResult.needsBindkey) {
            final detectedMac = miResult.macAddress ??
                ScaleConfig.normalizeMacAddress(deviceId);
            if (detectedMac != _lastUnconfiguredMac) {
              _lastUnconfiguredMac = detectedMac;
              if (!_isDisposed && !_unconfiguredScaleMacController.isClosed) {
                _unconfiguredScaleMacController.add(detectedMac);
              }
            }
            onUnconfiguredMiBeaconScaleDetected?.call(
              detectedMac,
              miResult.productId,
            );
          } else if (miResult.reading != null) {
            if (_lastUnconfiguredMac != null) {
              _lastUnconfiguredMac = null;
              if (!_isDisposed && !_unconfiguredScaleMacController.isClosed) {
                _unconfiguredScaleMacController.add(null);
              }
            }
            if (!_isDisposed && !_readingsController.isClosed) {
              _readingsController.add(miResult.reading!);
            }
            continue;
          }
          if (mappedServiceData.length == 1) {
            continue;
          }
        }
      }

      final reading = parser.tryParseServiceData(
        mappedServiceData,
        deviceId: deviceId,
        deviceName: deviceName,
      );

      if (reading != null && !_isDisposed && !_readingsController.isClosed) {
        _readingsController.add(reading);
      }
    }
  }

  Future<bool> _ensurePermissions() async {
    final checker = permissionChecker;
    if (checker != null) {
      return checker();
    }
    final isAndroid = isAndroidOverride ?? (!kIsWeb && Platform.isAndroid);
    final isIos = !kIsWeb && Platform.isIOS;
    if (!isAndroid && !isIos) {
      return true;
    }

    try {
      final permissionsToRequest = <Permission>[
        Permission.bluetoothScan,
        Permission.bluetoothConnect,
      ];
      final statuses = permissionRequester != null
          ? await permissionRequester!(permissionsToRequest)
          : await permissionsToRequest.request();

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
