// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:xiaomi_scale_analytics/core/domain/entities/measurement.dart';
import 'package:xiaomi_scale_analytics/core/theme/app_theme.dart';
import 'package:xiaomi_scale_analytics/features/health_connect/data/health_connect_service.dart';
import 'package:xiaomi_scale_analytics/features/reporting/data/csv_exporter.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel(
    'com.example.xiaomi_scale_analytics/health_connect',
  );

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  test('MethodChannelHealthConnectService returns unavailable on MissingPluginException', () async {
    const service = MethodChannelHealthConnectService();
    final status = await service.getStatus();
    expect(status.available, isFalse);
    expect(status.canSync, isFalse);
  });

  test('MethodChannelHealthConnectService parses status and serializes measurements', () async {
    List<dynamic>? capturedMeasurements;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
      switch (call.method) {
        case 'getStatus':
          return <String, Object?>{
            'available': true,
            'status': 'available',
            'grantedCount': 6,
            'requiredCount': 6,
            'hasAllPermissions': true,
            'hasWeightPermission': true,
          };
        case 'syncMeasurements':
          final args = call.arguments as Map<dynamic, dynamic>;
          capturedMeasurements = args['measurements'] as List<dynamic>;
          return <String, Object?>{
            'syncedMeasurements': 1,
            'syncedRecords': 6,
          };
      }
      return null;
    });

    const service = MethodChannelHealthConnectService();
    final status = await service.getStatus();
    expect(status.available, isTrue);
    expect(status.hasAllPermissions, isTrue);
    expect(status.canSync, isTrue);

    final result = await service.syncMeasurements(<MeasurementWithMetrics>[
      MeasurementWithMetrics(
        raw: RawMeasurementData(
          id: 42,
          userId: 1,
          timestamp: DateTime.utc(2026, 11, 25, 10, 0),
          weightKg: 64.6,
          impedanceOhm: 492,
          rawHex: 'fe95',
        ),
        metrics: const CalculatedMetricsData(
          bmi: 21.6,
          bodyFatPct: 14.7,
          muscleMassKg: 52.4,
          waterPct: 58.5,
          visceralFat: 4.0,
          boneMassKg: 2.8,
          bmrKcal: 1580,
        ),
      ),
    ]);

    expect(result.syncedMeasurements, 1);
    expect(result.syncedRecords, 6);
    expect(capturedMeasurements, hasLength(1));
    final first = capturedMeasurements!.first as Map<dynamic, dynamic>;
    expect(first['weightKg'], 64.6);
    expect(first['bodyFatPct'], 14.7);
    expect(first['muscleMassKg'], 52.4);
    expect(first['boneMassKg'], 2.8);
    expect(first['waterPct'], 58.5);
    expect(first['bmr'], 1580.0);
  });

  test('AppTheme.buildExpressive produces Material 3 expressive light and dark themes', () {
    final light = AppTheme.buildExpressive(
      Brightness.light,
      dynamicSeedColor: const Color(0xFF4285F4),
    );
    final dark = AppTheme.buildExpressive(
      Brightness.dark,
      dynamicSeedColor: const Color(0xFF4285F4),
    );

    expect(light.useMaterial3, isTrue);
    expect(dark.useMaterial3, isTrue);
    expect(light.colorScheme.brightness, Brightness.light);
    expect(dark.colorScheme.brightness, Brightness.dark);
    expect(light.cardTheme.shape, isA<RoundedRectangleBorder>());
  });

  test('MethodChannelHealthConnectService reads sleep & steps and CsvExporter appends columns', () async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'readActivitySummary') {
        return <String, Object?>{
          'days': <Map<String, Object?>>[
            <String, Object?>{
              'date': HealthConnectActivitySummary.dayKey(
                DateTime.utc(2026, 12, 6, 8, 0),
              ),
              'steps': 9450,
              'sleepMinutes': 450,
            },
          ],
        };
      }
      return null;
    });

    const service = MethodChannelHealthConnectService();
    final summary = await service.readActivitySummary(
      start: DateTime.utc(2026, 12, 1),
      end: DateTime.utc(2026, 12, 6),
    );
    expect(summary.hasData, isTrue);
    expect(summary.totalSteps, 9450);
    expect(summary.avgStepsPerDay, 9450.0);
    expect(summary.avgSleepHours, closeTo(7.5, 0.01));

    final csv = await CsvExporter().buildCsvContent(
      <MeasurementWithMetrics>[
        MeasurementWithMetrics(
          raw: RawMeasurementData(
            id: 1,
            userId: 1,
            timestamp: DateTime.utc(2026, 12, 6, 8, 0),
            weightKg: 64.5,
            impedanceOhm: 490,
            rawHex: 'fe95',
          ),
          metrics: const CalculatedMetricsData(
            bmi: 21.5,
            bodyFatPct: 14.5,
            muscleMassKg: 52.5,
            waterPct: 58.6,
            visceralFat: 4.0,
            boneMassKg: 2.8,
            bmrKcal: 1580,
          ),
        ),
      ],
      locale: 'en_US',
      activityByDay: summary.byDay,
    );
    expect(csv, contains('Steps,Sleep (hrs)'));
    expect(csv, contains('9450,7.50'));
  });
}
