import 'dart:async';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:xiaomi_scale_analytics/core/domain/entities/ble_scale_reading.dart';
import 'package:xiaomi_scale_analytics/core/domain/entities/enums.dart';
import 'package:xiaomi_scale_analytics/core/domain/providers/core_providers.dart';
import 'package:xiaomi_scale_analytics/core/domain/repositories/ble_scale_data_source.dart';
import 'package:xiaomi_scale_analytics/core/errors/app_exception.dart';
import 'package:xiaomi_scale_analytics/core/theme/app_icons.dart';

import 'widget_test_helpers.dart';

class _ErrorInjectingBleDataSource implements BleScaleDataSource {
  final StreamController<BleConnectionState> _connController =
      StreamController<BleConnectionState>.broadcast();
  final StreamController<BleScaleReading> _readingController =
      StreamController<BleScaleReading>.broadcast();

  @override
  Stream<BleConnectionState> get connectionState => _connController.stream;

  @override
  Stream<BleScaleReading> get readings => _readingController.stream;

  void emitError(Object error) => _readingController.addError(error);
  void emitReading(BleScaleReading reading) => _readingController.add(reading);

  int startScanCount = 0;
  int stopScanCount = 0;
  bool failNextStartScan = false;
  Object nextStartScanError = const BleException('Bluetooth adapter is not ready.');

  void emitConnectionState(BleConnectionState state) =>
      _connController.add(state);

  @override
  Future<void> startScan() async {
    startScanCount += 1;
    if (failNextStartScan) {
      _connController.add(BleConnectionState.error);
      throw nextStartScanError;
    }
    _connController.add(BleConnectionState.scanning);
  }

  @override
  Future<void> stopScan() async {
    stopScanCount += 1;
    _connController.add(BleConnectionState.disconnected);
  }

  @override
  Future<void> dispose() async {
    await _connController.close();
    await _readingController.close();
  }
}

void main() {
  testWidgets(
      'LiveCaptureScreen streams weight, stabilization, impedance, and auto-saves',
      (tester) async {
    final env = await WidgetTestEnv.create();
    final userId = await env.container
        .read(userRepositoryProvider)
        .upsertUser(WidgetTestEnv.sampleUser());

    await env.pumpApp(tester);
    await tester.tap(find.byTooltip('Live Capture').last);
    await tester.pumpAndSettle();

    // Unstabilized reading
    env.bleDataSource.emitReading(
      BleScaleReading(
        weightKg: 75.4,
        unit: WeightUnit.kg,
        timestamp: DateTime.utc(2026, 11, 10, 8, 0),
        isStabilized: false,
        isImpedanceCompleted: false,
        weightRemoved: false,
        rawHex: '0222EA070B0A0800008C1D0000',
        deviceName: 'MIBFS',
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('75.4'), findsOneWidget);
    expect(find.text('Unstabilized'), findsOneWidget);
    expect(env.soundService.playCount, 0);

    // Stabilized reading awaiting impedance
    env.bleDataSource.emitReading(
      BleScaleReading(
        weightKg: 75.9,
        unit: WeightUnit.kg,
        timestamp: DateTime.utc(2026, 11, 10, 8, 0),
        isStabilized: true,
        isImpedanceCompleted: false,
        weightRemoved: false,
        rawHex: '0226EA070B0A0800004E1D0000',
        deviceName: 'MIBFS',
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('75.9'), findsOneWidget);
    expect(find.text('Stabilized'), findsOneWidget);
    expect(find.text('Measuring Impedance'), findsOneWidget);
    expect(env.soundService.playCount, 0);

    // Completed reading with impedance
    env.bleDataSource.emitReading(
      BleScaleReading(
        weightKg: 75.9,
        unit: WeightUnit.kg,
        timestamp: DateTime.utc(2026, 11, 10, 8, 0),
        isStabilized: true,
        isImpedanceCompleted: true,
        weightRemoved: false,
        impedanceOhm: 500,
        rawHex: '0226EA070B0A080000F4014E1D',
        deviceName: 'MIBFS',
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Impedance: 500 Ω'), findsOneWidget);
    expect(find.text('Saved for Alex'), findsOneWidget);
    expect(env.soundService.playCount, 1);

    // Duplicate completed reading within cooldown & weightRemoved must NOT replay sound
    env.bleDataSource.emitReading(
      BleScaleReading(
        weightKg: 75.9,
        unit: WeightUnit.kg,
        timestamp: DateTime.utc(2026, 11, 10, 8, 0, 2),
        isStabilized: true,
        isImpedanceCompleted: true,
        weightRemoved: false,
        impedanceOhm: 500,
        rawHex: '0226EA070B0A080002F4014E1D',
        deviceName: 'MIBFS',
      ),
    );
    env.bleDataSource.emitReading(
      BleScaleReading(
        weightKg: 0.0,
        unit: WeightUnit.kg,
        timestamp: DateTime.utc(2026, 11, 10, 8, 0, 3),
        isStabilized: true,
        isImpedanceCompleted: false,
        weightRemoved: true,
        rawHex: '02A0EA070B0A080003FDFF0000',
        deviceName: 'MIBFS',
      ),
    );
    await tester.pumpAndSettle();
    expect(env.soundService.playCount, 1);

    final saved = await env.container
        .read(measurementRepositoryProvider)
        .getInRange(
          userId,
          DateTime.utc(2026, 11, 9),
          DateTime.utc(2026, 11, 11),
        );
    expect(saved, hasLength(1));
    expect(saved.first.raw.weightKg, closeTo(75.9, 0.01));
  });

  testWidgets(
      'LiveCaptureScreen handles 0 profiles and BLE stream errors cleanly',
      (tester) async {
    final errorBle = _ErrorInjectingBleDataSource();
    addTearDown(errorBle.dispose);

    final env = await WidgetTestEnv.create(
      bleOverride: errorBle,
    );
    await env.pumpApp(tester);

    await tester.tap(find.byTooltip('Live Capture').last);
    await tester.pumpAndSettle();

    expect(
      find.text('No active profile. Measurements will not be saved.'),
      findsOneWidget,
    );

    // Emit BLE error
    errorBle.emitError(Exception('Adapter off'));
    await tester.pumpAndSettle();
    expect(find.textContaining('BLE Error:'), findsOneWidget);

    // Recover on next valid reading
    errorBle.emitReading(
      BleScaleReading(
        weightKg: 70.0,
        unit: WeightUnit.kg,
        timestamp: DateTime.utc(2026, 11, 10, 8, 5),
        isStabilized: true,
        isImpedanceCompleted: false,
        weightRemoved: false,
        rawHex: '0220EA070B0A080500B036',
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('70.0'), findsOneWidget);
    expect(find.textContaining('BLE Error:'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'LiveCaptureScreen stops/restarts scan on tab switch and sanitizes 0xFFFD, <2020 timestamp, and <=0 weight',
      (tester) async {
    final ble = _ErrorInjectingBleDataSource();
    addTearDown(ble.dispose);

    final env = await WidgetTestEnv.create(bleOverride: ble);
    final userId = await env.container
        .read(userRepositoryProvider)
        .upsertUser(WidgetTestEnv.sampleUser());

    // App starts on Live Capture -> starts scan immediately
    await env.pumpApp(tester);
    expect(ble.startScanCount, 1);

    // Leave Live Capture -> stops scan
    await tester.tap(find.byTooltip('Dashboard').last);
    await tester.pumpAndSettle();
    expect(ble.stopScanCount, 1);

    // Return to Live Capture -> restarts scan
    await tester.tap(find.byTooltip('Live Capture').last);
    await tester.pumpAndSettle();
    expect(ble.startScanCount, 2);

    // Invalid <= 0 weight is ignored
    ble.emitReading(
      BleScaleReading(
        weightKg: 0.0,
        unit: WeightUnit.kg,
        timestamp: DateTime.utc(2026, 11, 10, 9, 0),
        isStabilized: true,
        isImpedanceCompleted: false,
        weightRemoved: false,
        rawHex: '0220EA070B0A0900000000',
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('0.0'), findsNothing);

    // 0xFFFD impedance + < 2020 timestamp are sanitized before saving
    ble.emitReading(
      BleScaleReading(
        weightKg: 72.5,
        unit: WeightUnit.kg,
        timestamp: DateTime.utc(2015, 1, 1, 0, 0),
        isStabilized: true,
        isImpedanceCompleted: true,
        weightRemoved: false,
        impedanceOhm: 0xFFFD,
        rawHex: '0226EA070B0A090000FDFF4E1D',
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Saved for Alex'), findsOneWidget);

    final saved = await env.container
        .read(measurementRepositoryProvider)
        .getInRange(
          userId,
          DateTime.utc(2020, 1, 1),
          DateTime.now().toUtc().add(const Duration(days: 1)),
        );
    expect(saved, hasLength(1));
    expect(saved.first.raw.impedanceOhm, isNull);
    expect(saved.first.raw.timestamp.year, greaterThanOrEqualTo(2020));
  });

  testWidgets(
      'LiveCaptureScreen recovers from startScan BleException via Start Scan retry and tab re-entry',
      (tester) async {
    final ble = _ErrorInjectingBleDataSource()..failNextStartScan = true;
    addTearDown(ble.dispose);

    final env = await WidgetTestEnv.create(bleOverride: ble);
    await env.container
        .read(userRepositoryProvider)
        .upsertUser(WidgetTestEnv.sampleUser());
    await env.pumpApp(tester);

    // 1. Initial entry fails startScan() -> shows BLE Error banner and keeps Start Scan enabled
    await tester.tap(find.byTooltip('Live Capture').last);
    await tester.pumpAndSettle();

    expect(ble.startScanCount, 1);
    expect(find.textContaining('BLE Error:'), findsOneWidget);
    final startBtn = tester.widget<FilledButton>(
      find.byKey(const ValueKey<String>('live_start_scan_btn')),
    );
    expect(startBtn.onPressed, isNotNull);

    // 2. Tap Start Scan after clearing failure -> retries and clears BLE Error
    ble.failNextStartScan = false;
    final startBtnFinder = find.byKey(const ValueKey<String>('live_start_scan_btn'));
    await tester.ensureVisible(startBtnFinder);
    await tester.pumpAndSettle();
    await tester.tap(startBtnFinder);
    await tester.pumpAndSettle();

    expect(ble.startScanCount, 2);
    expect(find.textContaining('BLE Error:'), findsNothing);
    expect(find.text('Scanning for Xiaomi Scale...'), findsOneWidget);

    // 3. Mid-scan adapter error -> shows fallback BLE Error banner
    ble.emitConnectionState(BleConnectionState.error);
    await tester.pumpAndSettle();
    expect(
      find.text('BLE Error: Bluetooth adapter is off or scan failed.'),
      findsOneWidget,
    );

    // 4. Switch to Dashboard and back -> re-entry clears stale error
    await tester.tap(find.byTooltip('Dashboard').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Live Capture').last);
    await tester.pumpAndSettle();

    expect(ble.startScanCount, 3);
    expect(find.textContaining('BLE Error:'), findsNothing);
    expect(find.text('Scanning for Xiaomi Scale...'), findsOneWidget);
  });

  testWidgets(
      'LiveCaptureScreen preserves stabilized weight and impedance when weightRemoved frame arrives',
      (tester) async {
    final ble = _ErrorInjectingBleDataSource();
    addTearDown(ble.dispose);

    final env = await WidgetTestEnv.create(bleOverride: ble);
    await env.container
        .read(userRepositoryProvider)
        .upsertUser(WidgetTestEnv.sampleUser());
    await env.pumpApp(tester);

    await tester.tap(find.byTooltip('Live Capture').last);
    await tester.pumpAndSettle();

    // Stabilized reading with impedance
    ble.emitReading(
      BleScaleReading(
        weightKg: 75.9,
        unit: WeightUnit.kg,
        timestamp: DateTime.utc(2026, 11, 10, 8, 0),
        isStabilized: true,
        isImpedanceCompleted: true,
        weightRemoved: false,
        impedanceOhm: 500,
        rawHex: '0226EA070B0A080000F4014E1D',
        deviceName: 'MIBFS',
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('75.9'), findsOneWidget);
    expect(find.text('Impedance: 500 Ω'), findsOneWidget);

    // Step off -> weightRemoved with 0.0 kg and null impedance must NOT overwrite dial/chips
    ble.emitReading(
      BleScaleReading(
        weightKg: 0.0,
        unit: WeightUnit.kg,
        timestamp: DateTime.utc(2026, 11, 10, 8, 0, 2),
        isStabilized: true,
        isImpedanceCompleted: false,
        weightRemoved: true,
        impedanceOhm: null,
        rawHex: '02A0EA070B0A080002FDFF0000',
        deviceName: 'MIBFS',
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('75.9'), findsOneWidget);
    expect(find.text('Impedance: 500 Ω'), findsOneWidget);
    expect(find.text('0.0'), findsNothing);
  });

  testWidgets(
      'LiveCaptureScreen opens Scale Bindkey dialog, validates input, and saves normalized ScaleConfig',
      (tester) async {
    final env = await WidgetTestEnv.create();
    await env.pumpApp(tester);

    await tester.tap(find.byTooltip('Live Capture').last);
    await tester.pumpAndSettle();

    // Open Scale Setup dialog from AppBar action button
    await tester.tap(find.byKey(const ValueKey<String>('live_scale_setup_btn')));
    await tester.pumpAndSettle();

    expect(find.text('Scale Setup & BLE Bindkey'), findsOneWidget);

    // Invalid short bindkey & invalid MAC should fail validation
    await tester.enterText(
      find.byKey(const ValueKey<String>('scale_mac_field')),
      'BAD-MAC',
    );
    await tester.enterText(
      find.byKey(const ValueKey<String>('scale_bindkey_field')),
      '1234',
    );
    await tester.tap(find.byKey(const ValueKey<String>('scale_save_button')));
    await tester.pumpAndSettle();

    expect(
      find.text('Enter valid MAC (XX:XX:XX:XX:XX:XX) or leave blank'),
      findsOneWidget,
    );
    expect(
      find.text('Bindkey must be 32 hexadecimal characters'),
      findsOneWidget,
    );

    // Enter valid public test vector MAC + bindkey with mixed case/spaces
    await tester.enterText(
      find.byKey(const ValueKey<String>('scale_mac_field')),
      '8c-d0-b2-f6-be-ef',
    );
    await tester.enterText(
      find.byKey(const ValueKey<String>('scale_bindkey_field')),
      '0728 974D 657A 4B60 964C 1B16 77F3 5F7C',
    );
    await tester.tap(find.byKey(const ValueKey<String>('scale_save_button')));
    await tester.pumpAndSettle();

    expect(find.text('Scale bindkey saved'), findsOneWidget);

    final configs =
        await env.container.read(scaleConfigRepositoryProvider).getAllConfigs();
    expect(configs, hasLength(1));
    expect(configs.single.macAddress, '8C:D0:B2:F6:BE:EF');
    expect(configs.single.bindkeyHex, '0728974d657a4b60964c1b1677f35f7c');
    expect(find.textContaining('8C:D0:B2:F6:BE:EF'), findsOneWidget);
  });

  testWidgets(
      'LiveCaptureScreen suppresses completion sound on no-profile, BLE error, <=0 weight, and muted toggle',
      (tester) async {
    final ble = _ErrorInjectingBleDataSource();
    addTearDown(ble.dispose);

    final env = await WidgetTestEnv.create(bleOverride: ble);
    await env.pumpApp(tester);

    await tester.tap(find.byTooltip('Live Capture').last);
    await tester.pumpAndSettle();

    // 1. No active profile -> completed reading does not save or play sound
    ble.emitReading(
      BleScaleReading(
        weightKg: 70.0,
        unit: WeightUnit.kg,
        timestamp: DateTime.utc(2026, 11, 10, 8, 0),
        isStabilized: true,
        isImpedanceCompleted: true,
        weightRemoved: false,
        impedanceOhm: 480,
        rawHex: '0226',
      ),
    );
    await tester.pumpAndSettle();
    expect(env.soundService.playCount, 0);

    // 2. BLE error and <=0 weight -> no sound
    ble.emitError(Exception('Adapter off'));
    ble.emitReading(
      BleScaleReading(
        weightKg: 0.0,
        unit: WeightUnit.kg,
        timestamp: DateTime.utc(2026, 11, 10, 8, 1),
        isStabilized: true,
        isImpedanceCompleted: true,
        weightRemoved: false,
        rawHex: '0226',
      ),
    );
    await tester.pumpAndSettle();
    expect(env.soundService.playCount, 0);

    // 3. Create profile, mute sound via AppBar toggle, then complete weigh-in -> playCount stays 0
    await env.container
        .read(userRepositoryProvider)
        .upsertUser(WidgetTestEnv.sampleUser());
    await tester.pumpAndSettle();

    final toggleBtn = find.byKey(const ValueKey<String>('live_sound_toggle_btn'));
    expect(toggleBtn, findsOneWidget);
    expect(
      find.byWidgetPredicate(
        (w) => w is AppIcon && w.glyph == AppIconGlyph.soundOn,
      ),
      findsOneWidget,
    );
    await tester.tap(toggleBtn);
    await tester.pumpAndSettle();
    expect(
      find.byWidgetPredicate(
        (w) => w is AppIcon && w.glyph == AppIconGlyph.soundOff,
      ),
      findsOneWidget,
    );

    ble.emitReading(
      BleScaleReading(
        weightKg: 71.2,
        unit: WeightUnit.kg,
        timestamp: DateTime.utc(2026, 11, 10, 8, 5),
        isStabilized: true,
        isImpedanceCompleted: true,
        weightRemoved: false,
        impedanceOhm: 490,
        rawHex: '0226',
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Saved for Alex'), findsOneWidget);
    expect(env.soundService.playCount, 0);

    // 4. Unmute sound via AppBar toggle -> plays confirmation chime
    await tester.tap(toggleBtn);
    await tester.pumpAndSettle();
    expect(
      find.byWidgetPredicate(
        (w) => w is AppIcon && w.glyph == AppIconGlyph.soundOn,
      ),
      findsOneWidget,
    );
    expect(env.soundService.playCount, 1);
  });

  testWidgets(
      'LiveCaptureScreen shows slow-scan hint, retry button, impedance progress, and committed breakdown reset',
      (tester) async {
    final ble = _ErrorInjectingBleDataSource();
    addTearDown(ble.dispose);

    final env = await WidgetTestEnv.create(bleOverride: ble);
    await env.container
        .read(userRepositoryProvider)
        .upsertUser(WidgetTestEnv.sampleUser());
    await env.pumpApp(tester);

    // Slow-scan hint appears after 12s without readings
    await tester.pump(const Duration(seconds: 13));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey<String>('live_slow_scan_hint')), findsOneWidget);

    // Mid-scan BLE error shows permission hint and Retry Scan button
    ble.emitConnectionState(BleConnectionState.error);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey<String>('live_retry_scan_btn')), findsOneWidget);
    expect(find.byKey(const ValueKey<String>('live_slow_scan_hint')), findsNothing);
    expect(
      find.textContaining('nearby-device permissions'),
      findsOneWidget,
    );

    // Tap Retry Scan clears error and restarts scanning
    await tester.tap(find.byKey(const ValueKey<String>('live_retry_scan_btn')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey<String>('live_ble_error_card')), findsNothing);

    // Stabilized reading awaiting BIA displays determinate progress bar
    ble.emitReading(
      BleScaleReading(
        weightKg: 74.0,
        unit: WeightUnit.kg,
        timestamp: DateTime.utc(2026, 11, 10, 9, 0),
        isStabilized: true,
        isImpedanceCompleted: false,
        weightRemoved: false,
        rawHex: '0226EA070B0A0900004E1D0000',
        deviceName: 'MIBFS',
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));
    expect(
      find.byKey(const ValueKey<String>('live_impedance_progress')),
      findsOneWidget,
    );

    // Complete reading reveals committed breakdown card
    ble.emitReading(
      BleScaleReading(
        weightKg: 74.0,
        unit: WeightUnit.kg,
        timestamp: DateTime.utc(2026, 11, 10, 9, 0),
        isStabilized: true,
        isImpedanceCompleted: true,
        weightRemoved: false,
        impedanceOhm: 480,
        rawHex: '0226EA070B0A090000E0014E1D',
        deviceName: 'MIBFS',
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey<String>('live_committed_breakdown_card')),
      findsOneWidget,
    );

    // New Weigh-In resets session & clears committed breakdown card
    final newBtn = find.byKey(const ValueKey<String>('live_new_weigh_in_btn'));
    await tester.ensureVisible(newBtn);
    await tester.pumpAndSettle();
    await tester.tap(newBtn);
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey<String>('live_committed_breakdown_card')),
      findsNothing,
    );
    expect(find.text('--.-'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('LiveCaptureScreen renders impedance state safely with reduced motion',
      (tester) async {
    final ble = _ErrorInjectingBleDataSource();
    addTearDown(ble.dispose);

    final env = await WidgetTestEnv.create(bleOverride: ble);
    await env.container
        .read(userRepositoryProvider)
        .upsertUser(WidgetTestEnv.sampleUser());
    await env.pumpApp(
      tester,
      mediaQueryData: const MediaQueryData(disableAnimations: true),
    );

    ble.emitReading(
      BleScaleReading(
        weightKg: 73.5,
        unit: WeightUnit.kg,
        timestamp: DateTime.utc(2026, 11, 10, 9, 10),
        isStabilized: true,
        isImpedanceCompleted: false,
        weightRemoved: false,
        rawHex: '0226EA070B0A090A004E1D0000',
        deviceName: 'MIBFS',
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey<String>('live_impedance_progress')),
      findsOneWidget,
    );
    final bar = tester.widget<LinearProgressIndicator>(
      find.descendant(
        of: find.byKey(const ValueKey<String>('live_impedance_progress')),
        matching: find.byType(LinearProgressIndicator),
      ),
    );
    expect(bar.value, isNotNull);
    expect(tester.takeException(), isNull);
  });
}
