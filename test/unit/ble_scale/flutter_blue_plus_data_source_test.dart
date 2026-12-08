import 'dart:async';

import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:xiaomi_scale_analytics/core/domain/entities/ble_scale_reading.dart';
import 'package:xiaomi_scale_analytics/core/domain/entities/enums.dart';
import 'package:xiaomi_scale_analytics/core/errors/app_exception.dart';
import 'package:xiaomi_scale_analytics/features/ble_scale/data/datasources/flutter_blue_plus_data_source.dart';
import 'package:xiaomi_scale_analytics/features/ble_scale/data/parsers/xiaomi_scale_packet_parser.dart';

void main() {
  ScanResult makeScanResult({
    required Map<Guid, List<int>> serviceData,
    List<Guid> serviceUuids = const <Guid>[],
    String advName = 'MIBFS',
    String remoteId = 'AA:BB:CC:DD:EE:FF',
  }) {
    return ScanResult(
      device: BluetoothDevice.fromId(remoteId),
      advertisementData: AdvertisementData(
        advName: advName,
        txPowerLevel: null,
        appearance: null,
        connectable: false,
        manufacturerData: const <int, List<int>>{},
        serviceData: serviceData,
        serviceUuids: serviceUuids,
      ),
      rssi: -58,
      timeStamp: DateTime.utc(2026, 11, 24, 10, 0, 0),
    );
  }

  group('FlutterBluePlusDataSource', () {
    test(
      'supports single-subscription async* adapterState across multiple startScan/stopScan cycles',
      () async {
        var adapterFactoryCalls = 0;
        var startCount = 0;
        var stopCount = 0;

        final ds = FlutterBluePlusDataSource(
          checkPermissions: false,
          adapterStateStreamProvider: () async* {
            adapterFactoryCalls++;
            yield BluetoothAdapterState.on;
          },
          scanResultsStreamProvider: () => const Stream<List<ScanResult>>.empty(),
          onStartScan: () async {
            startCount++;
          },
          onStopScan: () async {
            stopCount++;
          },
        );

        final states = <BleConnectionState>[];
        final sub = ds.connectionState.listen(states.add);

        await ds.startScan();
        await ds.stopScan();
        await ds.startScan();
        await ds.stopScan();
        await ds.startScan();
        await ds.stopScan();
        await pumpEventQueue();

        expect(adapterFactoryCalls, 3);
        expect(startCount, 3);
        expect(stopCount, 3);
        expect(states, <BleConnectionState>[
          BleConnectionState.scanning,
          BleConnectionState.disconnected,
          BleConnectionState.scanning,
          BleConnectionState.disconnected,
          BleConnectionState.scanning,
          BleConnectionState.disconnected,
        ]);

        await sub.cancel();
        await ds.dispose();
      },
    );

    test(
      'obtains fresh scanResults stream on second scan cycle when first closes on cancel',
      () async {
        var scanStreamIndex = 0;
        late StreamController<List<ScanResult>> firstController;
        late StreamController<List<ScanResult>> secondController;

        final ds = FlutterBluePlusDataSource(
          checkPermissions: false,
          adapterStateStreamProvider: () async* {
            yield BluetoothAdapterState.on;
          },
          scanResultsStreamProvider: () {
            scanStreamIndex++;
            if (scanStreamIndex == 1) {
              firstController = StreamController<List<ScanResult>>(
                onCancel: () async {
                  await firstController.close();
                },
              );
              return firstController.stream;
            }
            secondController = StreamController<List<ScanResult>>(
              onCancel: () async {
                await secondController.close();
              },
            );
            return secondController.stream;
          },
          onStartScan: () async {},
          onStopScan: () async {},
        );

        final readings = <BleScaleReading>[];
        final sub = ds.readings.listen(readings.add);

        await ds.startScan();
        firstController.add(<ScanResult>[
          makeScanResult(
            serviceData: <Guid, List<int>>{
              Guid('181d'): XiaomiScalePacketParser.hexToBytes(
                '20 B0 36 EA 07 0B 18 0A 00 00',
              ),
            },
          ),
        ]);
        await pumpEventQueue();
        expect(readings, hasLength(1));

        await ds.stopScan();
        expect(firstController.isClosed, isTrue);

        // Second cycle must receive from a fresh scanResults stream.
        await ds.startScan();
        secondController.add(<ScanResult>[
          makeScanResult(
            serviceData: <Guid, List<int>>{
              Guid('181b'): XiaomiScalePacketParser.hexToBytes(
                '02 26 EA 07 0B 18 0A 00 05 D3 01 B0 36',
              ),
            },
          ),
        ]);
        await pumpEventQueue();
        expect(readings, hasLength(2));
        expect(readings.last.impedanceOhm, 467);

        await sub.cancel();
        await ds.dispose();
      },
    );

    test(
      'parses 0x181B and 0x181D serviceData packets even when serviceUuids is empty',
      () async {
        final scanController = StreamController<List<ScanResult>>.broadcast();
        final ds = FlutterBluePlusDataSource(
          checkPermissions: false,
          adapterStateStreamProvider: () async* {
            yield BluetoothAdapterState.on;
          },
          scanResultsStreamProvider: () => scanController.stream,
          onStartScan: () async {},
          onStopScan: () async {},
        );

        final readings = <BleScaleReading>[];
        final sub = ds.readings.listen(readings.add);

        await ds.startScan();

        // 0x181D 10-byte packet with empty serviceUuids
        scanController.add(<ScanResult>[
          makeScanResult(
            advName: 'XMTZC04HM',
            serviceUuids: const <Guid>[],
            serviceData: <Guid, List<int>>{
              Guid('181d'): XiaomiScalePacketParser.hexToBytes(
                '20 B0 36 EA 07 0B 18 0A 00 00',
              ),
            },
          ),
        ]);

        // 0x181B 13-byte packet with malformed entry first + valid 0x181B entry
        scanController.add(<ScanResult>[
          makeScanResult(
            advName: 'MIBFS',
            serviceUuids: const <Guid>[],
            serviceData: <Guid, List<int>>{
              Guid('181d'): <int>[0x01, 0x02], // too short -> BleException
              Guid('181b'): XiaomiScalePacketParser.hexToBytes(
                '02 26 EA 07 0B 18 0A 00 05 D3 01 B0 36',
              ),
            },
          ),
        ]);
        await pumpEventQueue();

        expect(readings, hasLength(2));
        expect(readings[0].deviceName, 'XMTZC04HM');
        expect(readings[0].weightKg, closeTo(70.0, 0.01));
        expect(readings[0].isStabilized, isTrue);

        expect(readings[1].deviceName, 'MIBFS');
        expect(readings[1].weightKg, closeTo(70.0, 0.01));
        expect(readings[1].impedanceOhm, 467);
        expect(readings[1].isImpedanceCompleted, isTrue);

        await sub.cancel();
        await ds.dispose();
        await scanController.close();
      },
    );

    test(
      'handles initial BluetoothAdapterState.off and mid-scan adapter off with cleanup',
      () async {
        var initialSubCancelled = false;
        final initialController =
            StreamController<BluetoothAdapterState>.broadcast(
          onCancel: () {
            initialSubCancelled = true;
          },
        );

        final offDs = FlutterBluePlusDataSource(
          checkPermissions: false,
          adapterStateStreamProvider: () {
            return (() async* {
              yield BluetoothAdapterState.off;
              await Future<void>.delayed(const Duration(milliseconds: 50));
              yield* initialController.stream;
            })();
          },
          scanResultsStreamProvider: () => const Stream<List<ScanResult>>.empty(),
          onStartScan: () async {},
        );

        await expectLater(
          offDs.startScan(),
          throwsA(
            isA<BleException>().having(
              (e) => e.message,
              'message',
              contains('off'),
            ),
          ),
        );
        expect(offDs.currentConnectionState, BleConnectionState.error);
        expect(initialSubCancelled, isFalse);
        await offDs.dispose();
        await initialController.close();

        // Mid-scan adapter off
        var adapterSubCancelled = false;
        var scanSubCancelled = false;
        var stopScanCalled = false;
        final midScanAdapterController =
            StreamController<BluetoothAdapterState>.broadcast(
          onCancel: () {
            adapterSubCancelled = true;
          },
        );
        final midScanResultsController =
            StreamController<List<ScanResult>>.broadcast(
          onCancel: () {
            scanSubCancelled = true;
          },
        );

        final midOffDs = FlutterBluePlusDataSource(
          checkPermissions: false,
          adapterStateStreamProvider: () => Stream<BluetoothAdapterState>.multi((l) {
            l.add(BluetoothAdapterState.on);
            final s = midScanAdapterController.stream.listen(l.add);
            l.onCancel = s.cancel;
          }),
          scanResultsStreamProvider: () => midScanResultsController.stream,
          onStartScan: () async {},
          onStopScan: () async {
            stopScanCalled = true;
          },
        );

        final states = <BleConnectionState>[];
        final stateSub = midOffDs.connectionState.listen(states.add);

        await midOffDs.startScan();
        expect(midOffDs.currentConnectionState, BleConnectionState.scanning);

        midScanAdapterController.add(BluetoothAdapterState.off);
        await pumpEventQueue();

        expect(states, <BleConnectionState>[
          BleConnectionState.scanning,
          BleConnectionState.error,
        ]);
        expect(scanSubCancelled, isTrue);
        expect(adapterSubCancelled, isTrue);
        expect(stopScanCalled, isTrue);

        await stateSub.cancel();
        await midOffDs.dispose();
        await midScanAdapterController.close();
        await midScanResultsController.close();
      },
    );

    test(
      'Android permission check requests only bluetoothScan and bluetoothConnect (not locationWhenInUse)',
      () async {
        List<Permission>? capturedPermissions;
        var startScanCalled = false;

        final grantedDs = FlutterBluePlusDataSource(
          checkPermissions: true,
          isAndroidOverride: true,
          permissionRequester: (permissions) async {
            capturedPermissions = permissions;
            return <Permission, PermissionStatus>{
              for (final p in permissions) p: PermissionStatus.granted,
            };
          },
          adapterStateStreamProvider: () async* {
            yield BluetoothAdapterState.on;
          },
          scanResultsStreamProvider: () => const Stream<List<ScanResult>>.empty(),
          onStartScan: () async {
            startScanCalled = true;
          },
          onStopScan: () async {},
        );

        await grantedDs.startScan();
        expect(startScanCalled, isTrue);
        expect(capturedPermissions, <Permission>[
          Permission.bluetoothScan,
          Permission.bluetoothConnect,
        ]);
        expect(
          capturedPermissions,
          isNot(contains(Permission.locationWhenInUse)),
        );
        await grantedDs.dispose();

        // Denied bluetoothScan throws BleException and emits error state
        var deniedStartScanCalled = false;
        final deniedDs = FlutterBluePlusDataSource(
          checkPermissions: true,
          isAndroidOverride: true,
          permissionRequester: (permissions) async {
            return <Permission, PermissionStatus>{
              Permission.bluetoothScan: PermissionStatus.denied,
              Permission.bluetoothConnect: PermissionStatus.granted,
            };
          },
          adapterStateStreamProvider: () async* {
            yield BluetoothAdapterState.on;
          },
          scanResultsStreamProvider: () => const Stream<List<ScanResult>>.empty(),
          onStartScan: () async {
            deniedStartScanCalled = true;
          },
        );

        await expectLater(
          deniedDs.startScan(),
          throwsA(isA<BleException>()),
        );
        expect(deniedStartScanCalled, isFalse);
        expect(deniedDs.currentConnectionState, BleConnectionState.error);
        await deniedDs.dispose();
      },
    );

    test(
      'RACE_A: overlapping startScan -> stopScan -> startScan while onStartScan is in-flight ends in scanning without clobbering new scan',
      () async {
        final firstStartCompleter = Completer<void>();
        var startCalls = 0;
        var stopCalls = 0;
        var scanStreamCreations = 0;
        final scanControllers = <StreamController<List<ScanResult>>>[];
        final adapterSubsCancelled = <bool>[];
        final scanSubsCancelled = <bool>[];

        final ds = FlutterBluePlusDataSource(
          checkPermissions: false,
          adapterStateStreamProvider: () {
            final idx = adapterSubsCancelled.length;
            adapterSubsCancelled.add(false);
            late final StreamController<BluetoothAdapterState> ctrl;
            ctrl = StreamController<BluetoothAdapterState>(
              onCancel: () {
                adapterSubsCancelled[idx] = true;
                ctrl.close();
              },
            );
            ctrl.add(BluetoothAdapterState.on);
            return ctrl.stream;
          },
          scanResultsStreamProvider: () {
            final idx = scanStreamCreations++;
            scanSubsCancelled.add(false);
            late final StreamController<List<ScanResult>> ctrl;
            ctrl = StreamController<List<ScanResult>>(
              onCancel: () {
                scanSubsCancelled[idx] = true;
                ctrl.close();
              },
            );
            scanControllers.add(ctrl);
            return ctrl.stream;
          },
          onStartScan: () async {
            startCalls++;
            if (startCalls == 1) {
              await firstStartCompleter.future;
            }
          },
          onStopScan: () async {
            stopCalls++;
          },
        );

        final readings = <BleScaleReading>[];
        final readingsSub = ds.readings.listen(readings.add);

        final firstStart = ds.startScan();
        await pumpEventQueue();
        expect(startCalls, 1);
        expect(ds.currentConnectionState, BleConnectionState.scanning);

        // Stop and immediately restart while first onStartScan is still suspended.
        final stopFuture = ds.stopScan();
        final secondStart = ds.startScan();

        await stopFuture;
        await secondStart;

        expect(startCalls, 2);
        expect(stopCalls, 1);
        expect(ds.currentConnectionState, BleConnectionState.scanning);
        expect(scanSubsCancelled, <bool>[true, false]);
        expect(adapterSubsCancelled, <bool>[true, false]);

        // Completing the stale first onStartScan must NOT cancel the new scan or call onStopScan.
        firstStartCompleter.complete();
        await firstStart;
        await pumpEventQueue();

        expect(stopCalls, 1);
        expect(ds.currentConnectionState, BleConnectionState.scanning);
        expect(scanSubsCancelled, <bool>[true, false]);
        expect(adapterSubsCancelled, <bool>[true, false]);

        // Verify the second scan's active subscription still delivers readings.
        scanControllers[1].add(<ScanResult>[
          makeScanResult(
            serviceData: <Guid, List<int>>{
              Guid('181d'): XiaomiScalePacketParser.hexToBytes(
                '20 B0 36 EA 07 0B 18 0A 00 00',
              ),
            },
          ),
        ]);
        await pumpEventQueue();
        expect(readings, hasLength(1));
        expect(readings.single.weightKg, closeTo(70.0, 0.01));

        await readingsSub.cancel();
        await ds.dispose();
      },
    );

    test(
      'RACE_A2: overlapping startScan -> stopScan -> startScan while scaleConfigsLoader is in-flight ends in scanning',
      () async {
        final firstLoaderCompleter = Completer<void>();
        var loaderCalls = 0;
        var startCalls = 0;
        var stopCalls = 0;

        final ds = FlutterBluePlusDataSource(
          checkPermissions: false,
          scaleConfigsLoader: () async {
            loaderCalls++;
            if (loaderCalls == 1) {
              await firstLoaderCompleter.future;
            }
            return const [];
          },
          adapterStateStreamProvider: () async* {
            yield BluetoothAdapterState.on;
          },
          scanResultsStreamProvider: () =>
              const Stream<List<ScanResult>>.empty(),
          onStartScan: () async {
            startCalls++;
          },
          onStopScan: () async {
            stopCalls++;
          },
        );

        final firstStart = ds.startScan();
        await pumpEventQueue();
        expect(loaderCalls, 1);
        expect(startCalls, 0);

        final stopFuture = ds.stopScan();
        final secondStart = ds.startScan();

        await stopFuture;
        await secondStart;

        expect(loaderCalls, 2);
        expect(startCalls, 1);
        expect(stopCalls, 0);
        expect(ds.currentConnectionState, BleConnectionState.scanning);

        // Resolving the stale loader later must not affect the active scan.
        firstLoaderCompleter.complete();
        await firstStart;
        await pumpEventQueue();

        expect(startCalls, 1);
        expect(stopCalls, 0);
        expect(ds.currentConnectionState, BleConnectionState.scanning);

        await ds.dispose();
      },
    );

    test(
      'coalesces concurrent startScan calls within the same active generation',
      () async {
        final loaderCompleter = Completer<void>();
        var loaderCalls = 0;
        var startCalls = 0;

        final ds = FlutterBluePlusDataSource(
          checkPermissions: false,
          scaleConfigsLoader: () async {
            loaderCalls++;
            await loaderCompleter.future;
            return const [];
          },
          adapterStateStreamProvider: () async* {
            yield BluetoothAdapterState.on;
          },
          scanResultsStreamProvider: () =>
              const Stream<List<ScanResult>>.empty(),
          onStartScan: () async {
            startCalls++;
          },
          onStopScan: () async {},
        );

        final f1 = ds.startScan();
        final f2 = ds.startScan();
        await pumpEventQueue();

        expect(loaderCalls, 1);
        loaderCompleter.complete();
        await Future.wait(<Future<void>>[f1, f2]);

        expect(loaderCalls, 1);
        expect(startCalls, 1);
        expect(ds.currentConnectionState, BleConnectionState.scanning);

        await ds.dispose();
      },
    );

    test(
      'RACE_B: immediate [on, off] adapter burst settles in BleConnectionState.error',
      () async {
        final ds = FlutterBluePlusDataSource(
          checkPermissions: false,
          adapterStateStreamProvider: () async* {
            yield BluetoothAdapterState.on;
            yield BluetoothAdapterState.off;
          },
          scanResultsStreamProvider: () =>
              const Stream<List<ScanResult>>.empty(),
          onStartScan: () async {},
          onStopScan: () async {},
        );

        final states = <BleConnectionState>[];
        final sub = ds.connectionState.listen(states.add);

        await ds.startScan();
        await pumpEventQueue();

        expect(ds.currentConnectionState, BleConnectionState.error);
        expect(states.last, BleConnectionState.error);

        await sub.cancel();
        await ds.dispose();
      },
    );

    test(
      'rapid unawaited startScan -> stopScan -> startScan with async onStopScan settles in scanning without clobbering',
      () async {
        final firstStartCompleter = Completer<void>();
        final stopCompleter = Completer<void>();
        var startCalls = 0;
        var stopCalls = 0;

        final ds = FlutterBluePlusDataSource(
          checkPermissions: false,
          adapterStateStreamProvider: () async* {
            yield BluetoothAdapterState.on;
          },
          scanResultsStreamProvider: () =>
              const Stream<List<ScanResult>>.empty(),
          onStartScan: () async {
            startCalls++;
            if (startCalls == 1) {
              await firstStartCompleter.future;
            }
          },
          onStopScan: () async {
            stopCalls++;
            await stopCompleter.future;
          },
        );

        final states = <BleConnectionState>[];
        final sub = ds.connectionState.listen(states.add);

        unawaited(ds.startScan());
        await pumpEventQueue();
        expect(startCalls, 1);

        // Simulate LiveCaptureScreen rapid tab switch: unawaited(stopScan) + unawaited(startScan)
        unawaited(ds.stopScan());
        final secondStart = ds.startScan();
        await pumpEventQueue();

        // Second startScan must wait for stopScan's onStopScan before invoking onStartScan #2
        expect(stopCalls, 1);
        expect(startCalls, 1);

        stopCompleter.complete();
        await secondStart;
        firstStartCompleter.complete();
        await pumpEventQueue();

        expect(startCalls, 2);
        expect(stopCalls, 1);
        expect(ds.currentConnectionState, BleConnectionState.scanning);
        expect(states.last, BleConnectionState.scanning);

        await sub.cancel();
        await ds.dispose();
      },
    );
  });
}
