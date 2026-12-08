import '../entities/scale_config.dart';

/// Persistence contract for Xiaomi MiBeacon scale bindkey configurations.
abstract interface class ScaleConfigRepository {
  Future<int> upsertConfig(ScaleConfig config);
  Future<void> deleteConfig(int id);
  Future<List<ScaleConfig>> getAllConfigs();
  Stream<List<ScaleConfig>> watchConfigs();
}
