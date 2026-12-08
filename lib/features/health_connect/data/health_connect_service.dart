import 'package:flutter/services.dart';

import '../../../core/domain/entities/measurement.dart';

/// Current availability and permission state of Android Health Connect.
class HealthConnectStatus {
  const HealthConnectStatus({
    required this.available,
    required this.status,
    required this.grantedCount,
    required this.requiredCount,
    required this.hasAllPermissions,
    required this.hasWeightPermission,
    this.hasActivityReadPermission = false,
  });

  static const HealthConnectStatus unavailable = HealthConnectStatus(
    available: false,
    status: 'unavailable',
    grantedCount: 0,
    requiredCount: 8,
    hasAllPermissions: false,
    hasWeightPermission: false,
    hasActivityReadPermission: false,
  );

  final bool available;
  final String status;
  final int grantedCount;
  final int requiredCount;
  final bool hasAllPermissions;
  final bool hasWeightPermission;
  final bool hasActivityReadPermission;

  bool get canSync => available && hasWeightPermission;
  bool get canReadActivity => available && hasActivityReadPermission;
}

/// Summary returned after uploading measurements to Health Connect.
class HealthConnectSyncResult {
  const HealthConnectSyncResult({
    required this.syncedMeasurements,
    required this.syncedRecords,
  });

  final int syncedMeasurements;
  final int syncedRecords;
}

/// Aggregated daily steps and sleep duration pulled from Health Connect.
class DailyActivityData {
  const DailyActivityData({
    required this.date,
    required this.steps,
    required this.sleepMinutes,
  });

  /// ISO local date key (`YYYY-MM-DD`).
  final String date;
  final int steps;
  final int sleepMinutes;

  double get sleepHours => sleepMinutes / 60.0;
}

/// Range summary of Health Connect steps and sleep data.
class HealthConnectActivitySummary {
  const HealthConnectActivitySummary({required this.byDay});

  static const HealthConnectActivitySummary empty =
      HealthConnectActivitySummary(byDay: <String, DailyActivityData>{});

  final Map<String, DailyActivityData> byDay;

  bool get hasData => byDay.values.any((d) => d.steps > 0 || d.sleepMinutes > 0);

  int get totalSteps =>
      byDay.values.fold<int>(0, (sum, d) => sum + d.steps);

  double? get avgStepsPerDay {
    final stepDays = byDay.values.where((d) => d.steps > 0).toList();
    if (stepDays.isEmpty) return null;
    final total = stepDays.fold<int>(0, (sum, d) => sum + d.steps);
    return total / stepDays.length;
  }

  double? get avgSleepHours {
    final sleepDays = byDay.values.where((d) => d.sleepMinutes > 0).toList();
    if (sleepDays.isEmpty) return null;
    final totalMin = sleepDays.fold<int>(0, (sum, d) => sum + d.sleepMinutes);
    return (totalMin / sleepDays.length) / 60.0;
  }

  /// Formats a [DateTime] into the `YYYY-MM-DD` lookup key used by [byDay].
  static String dayKey(DateTime dt) {
    final local = dt.toLocal();
    final y = local.year.toString().padLeft(4, '0');
    final m = local.month.toString().padLeft(2, '0');
    final d = local.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }
}

/// Contract for syncing body composition and reading sleep/steps from Health Connect.
abstract interface class HealthConnectService {
  Future<HealthConnectStatus> getStatus();
  Future<HealthConnectStatus> requestPermissions();
  Future<HealthConnectSyncResult> syncMeasurements(
    List<MeasurementWithMetrics> items, {
    String scaleModel = 'Xiaomi Scale S400',
  });
  Future<HealthConnectActivitySummary> readActivitySummary({
    required DateTime start,
    required DateTime end,
  });
  Future<bool> openSettings();
}

/// Android Health Connect implementation over a native Kotlin [MethodChannel].
class MethodChannelHealthConnectService implements HealthConnectService {
  const MethodChannelHealthConnectService({
    this.channel = const MethodChannel(
      'com.example.xiaomi_scale_analytics/health_connect',
    ),
  });

  final MethodChannel channel;

  @override
  Future<HealthConnectStatus> getStatus() async {
    try {
      final raw = await channel.invokeMapMethod<String, dynamic>('getStatus');
      if (raw == null) return HealthConnectStatus.unavailable;
      return _parseStatus(raw);
    } on MissingPluginException {
      return HealthConnectStatus.unavailable;
    } on PlatformException {
      return HealthConnectStatus.unavailable;
    }
  }

  @override
  Future<HealthConnectStatus> requestPermissions() async {
    try {
      final raw = await channel.invokeMapMethod<String, dynamic>(
        'requestPermissions',
      );
      if (raw == null) return HealthConnectStatus.unavailable;
      final hasWeight =
          raw['hasWeightPermission'] == true || raw['granted'] == true;
      final hasActivity = raw['hasActivityReadPermission'] == true;
      final hasAll = raw['hasAllPermissions'] == true;
      final grantedCount = (raw['grantedCount'] as num?)?.toInt() ?? 0;
      final requiredCount = (raw['requiredCount'] as num?)?.toInt() ?? 8;
      return HealthConnectStatus(
        available: true,
        status: 'available',
        grantedCount: grantedCount,
        requiredCount: requiredCount,
        hasAllPermissions: hasAll,
        hasWeightPermission: hasWeight,
        hasActivityReadPermission: hasActivity,
      );
    } on MissingPluginException {
      return HealthConnectStatus.unavailable;
    }
  }

  @override
  Future<HealthConnectSyncResult> syncMeasurements(
    List<MeasurementWithMetrics> items, {
    String scaleModel = 'Xiaomi Scale S400',
  }) async {
    final payload = items.map((item) {
      final raw = item.raw;
      final m = item.metrics;
      return <String, Object?>{
        'id': raw.id,
        'userId': raw.userId,
        'timestampMs': raw.timestamp.toUtc().millisecondsSinceEpoch,
        'weightKg': raw.weightKg,
        'bodyFatPct': m?.bodyFatPct,
        'muscleMassKg': m?.muscleMassKg,
        'boneMassKg': m?.boneMassKg,
        'waterPct': m?.waterPct,
        'bmr': m?.bmrKcal,
        'model': scaleModel,
      };
    }).toList(growable: false);

    final result = await channel.invokeMapMethod<String, dynamic>(
      'syncMeasurements',
      <String, Object?>{'measurements': payload},
    );
    return HealthConnectSyncResult(
      syncedMeasurements: (result?['syncedMeasurements'] as num?)?.toInt() ?? 0,
      syncedRecords: (result?['syncedRecords'] as num?)?.toInt() ?? 0,
    );
  }

  @override
  Future<HealthConnectActivitySummary> readActivitySummary({
    required DateTime start,
    required DateTime end,
  }) async {
    try {
      final raw = await channel.invokeMapMethod<String, dynamic>(
        'readActivitySummary',
        <String, Object?>{
          'startMs': start.toUtc().millisecondsSinceEpoch,
          'endMs': end.toUtc().millisecondsSinceEpoch,
        },
      );
      final rawDays = raw?['days'] as List<dynamic>?;
      if (rawDays == null || rawDays.isEmpty) {
        return HealthConnectActivitySummary.empty;
      }
      final byDay = <String, DailyActivityData>{};
      for (final entry in rawDays) {
        if (entry is! Map<dynamic, dynamic>) continue;
        final date = entry['date'] as String?;
        if (date == null || date.isEmpty) continue;
        byDay[date] = DailyActivityData(
          date: date,
          steps: (entry['steps'] as num?)?.toInt() ?? 0,
          sleepMinutes: (entry['sleepMinutes'] as num?)?.toInt() ?? 0,
        );
      }
      return HealthConnectActivitySummary(byDay: byDay);
    } on MissingPluginException {
      return HealthConnectActivitySummary.empty;
    } on PlatformException {
      return HealthConnectActivitySummary.empty;
    }
  }

  @override
  Future<bool> openSettings() async {
    try {
      return await channel.invokeMethod<bool>('openSettings') ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  HealthConnectStatus _parseStatus(Map<String, dynamic> raw) {
    return HealthConnectStatus(
      available: raw['available'] == true,
      status: (raw['status'] as String?) ?? 'unavailable',
      grantedCount: (raw['grantedCount'] as num?)?.toInt() ?? 0,
      requiredCount: (raw['requiredCount'] as num?)?.toInt() ?? 8,
      hasAllPermissions: raw['hasAllPermissions'] == true,
      hasWeightPermission: raw['hasWeightPermission'] == true,
      hasActivityReadPermission: raw['hasActivityReadPermission'] == true,
    );
  }
}
