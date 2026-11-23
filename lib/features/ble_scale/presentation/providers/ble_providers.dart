import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/domain/entities/ble_scale_reading.dart';
import '../../../../core/domain/entities/enums.dart';
import '../../../../core/domain/repositories/ble_scale_data_source.dart';
import '../../data/datasources/flutter_blue_plus_data_source.dart';
import '../../data/parsers/xiaomi_scale_packet_parser.dart';
import '../../domain/scale_session_manager.dart';

/// Provides the stateless Xiaomi BLE packet parser.
final xiaomiScalePacketParserProvider =
    Provider.autoDispose<XiaomiScalePacketParser>(
  (Ref ref) => const XiaomiScalePacketParser(),
);

/// Provides the active [BleScaleDataSource] and disposes it when no longer
/// watched. Override this in tests with a [MockBleDataSource].
final bleDataSourceProvider = Provider.autoDispose<BleScaleDataSource>(
  (Ref ref) {
    final parser = ref.watch(xiaomiScalePacketParserProvider);
    final dataSource = FlutterBluePlusDataSource(parser: parser);
    ref.onDispose(() {
      unawaited(dataSource.dispose());
    });
    return dataSource;
  },
);

/// Provides a [ScaleSessionManager] wired to [bleDataSourceProvider.readings]
/// with automatic subscription and controller teardown on dispose.
final scaleSessionManagerProvider = Provider.autoDispose<ScaleSessionManager>(
  (Ref ref) {
    final dataSource = ref.watch(bleDataSourceProvider);
    final manager = ScaleSessionManager();
    final sub = dataSource.readings.listen(manager.processReading);

    ref.onDispose(() {
      unawaited(sub.cancel());
      unawaited(manager.dispose());
    });

    return manager;
  },
);

/// Streams [BleConnectionState] updates from [bleDataSourceProvider].
final bleConnectionStateProvider =
    StreamProvider.autoDispose<BleConnectionState>(
  (Ref ref) {
    final dataSource = ref.watch(bleDataSourceProvider);
    return dataSource.connectionState;
  },
);

/// Streams all live [BleScaleReading] packets (including unstabilized updates).
final liveBleReadingsProvider = StreamProvider.autoDispose<BleScaleReading>(
  (Ref ref) {
    final manager = ref.watch(scaleSessionManagerProvider);
    return manager.liveReadings;
  },
);

/// Streams deduplicated, finalized [BleScaleReading] packets ready to save.
final completedScaleReadingsProvider =
    StreamProvider.autoDispose<BleScaleReading>(
  (Ref ref) {
    final manager = ref.watch(scaleSessionManagerProvider);
    return manager.completedReadings;
  },
);

/// Streams [ScaleSessionState] transitions from [scaleSessionManagerProvider].
final scaleSessionStateProvider =
    StreamProvider.autoDispose<ScaleSessionState>(
  (Ref ref) {
    final manager = ref.watch(scaleSessionManagerProvider);
    return manager.stateStream;
  },
);
