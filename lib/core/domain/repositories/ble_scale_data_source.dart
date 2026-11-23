import '../entities/ble_scale_reading.dart';
import '../entities/enums.dart';

/// Abstraction over BLE scale scanning and packet streaming.
abstract interface class BleScaleDataSource {
  Stream<BleConnectionState> get connectionState;
  Stream<BleScaleReading> get readings;
  Future<void> startScan();
  Future<void> stopScan();
  Future<void> dispose();
}
