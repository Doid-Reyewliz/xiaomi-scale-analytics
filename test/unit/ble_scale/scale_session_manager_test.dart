import 'package:flutter_test/flutter_test.dart';
import 'package:xiaomi_scale_analytics/core/domain/entities/ble_scale_reading.dart';
import 'package:xiaomi_scale_analytics/core/domain/entities/enums.dart';
import 'package:xiaomi_scale_analytics/features/ble_scale/domain/scale_session_manager.dart';

void main() {
  final t0 = DateTime.utc(2026, 11, 17, 10, 0, 0);
  const rawHex181B = '0222EA070B110A0000FDFFB036'; // 26 chars (13 bytes)
  const rawHex181D = '20B036EA070B110A0000'; // 20 chars (10 bytes)

  BleScaleReading makeReading({
    double weightKg = 70.0,
    bool isStabilized = false,
    bool isImpedanceCompleted = false,
    bool weightRemoved = false,
    int? impedanceOhm,
    String rawHex = rawHex181B,
    DateTime? timestamp,
    String? deviceId = 'SCALE-1',
  }) {
    return BleScaleReading(
      weightKg: weightKg,
      unit: WeightUnit.kg,
      timestamp: timestamp ?? t0,
      isStabilized: isStabilized,
      isImpedanceCompleted: isImpedanceCompleted,
      weightRemoved: weightRemoved,
      impedanceOhm: impedanceOhm,
      rawHex: rawHex,
      deviceId: deviceId,
      deviceName: 'MIBCS',
    );
  }

  group('ScaleSessionManager', () {
    test(
      'transitions scanning -> weighing -> measuringImpedance -> completed -> weightRemoved',
      () async {
        final manager = ScaleSessionManager();
        final states = <ScaleSessionState>[];
        final completed = <BleScaleReading>[];

        final stateSub = manager.stateStream.listen(states.add);
        final completedSub = manager.completedReadings.listen(completed.add);

        expect(manager.currentState, ScaleSessionState.scanning);

        // 1. Unstabilized weight updates -> weighing (no completed emission)
        manager.processReading(makeReading(weightKg: 68.5, isStabilized: false));
        manager.processReading(makeReading(weightKg: 70.0, isStabilized: false));
        await pumpEventQueue();
        expect(completed, isEmpty);

        // 2. Stabilized without impedance on 0x181B -> measuringImpedance
        manager.processReading(
          makeReading(
            weightKg: 70.0,
            isStabilized: true,
            isImpedanceCompleted: false,
          ),
        );
        await pumpEventQueue();
        expect(completed, isEmpty);

        // 3. Stabilized with impedance -> completed
        final finalReading = makeReading(
          weightKg: 70.0,
          isStabilized: true,
          isImpedanceCompleted: true,
          impedanceOhm: 485,
        );
        manager.processReading(finalReading);
        await pumpEventQueue();
        expect(completed, <BleScaleReading>[finalReading]);

        // 4. User steps off -> weightRemoved
        manager.processReading(
          makeReading(
            weightKg: 70.0,
            isStabilized: true,
            weightRemoved: true,
          ),
        );
        await pumpEventQueue();

        expect(states, <ScaleSessionState>[
          ScaleSessionState.weighing,
          ScaleSessionState.measuringImpedance,
          ScaleSessionState.completed,
          ScaleSessionState.weightRemoved,
        ]);

        await stateSub.cancel();
        await completedSub.cancel();
        await manager.dispose();
      },
    );

    test('completes immediately for 0x181D 10-byte stabilized packets', () async {
      final manager = ScaleSessionManager();
      final completed = <BleScaleReading>[];
      final sub = manager.completedReadings.listen(completed.add);

      final reading181d = makeReading(
        weightKg: 72.5,
        isStabilized: true,
        isImpedanceCompleted: false,
        rawHex: rawHex181D,
      );
      manager.processReading(reading181d);
      await pumpEventQueue();

      expect(manager.currentState, ScaleSessionState.completed);
      expect(completed, <BleScaleReading>[reading181d]);

      await sub.cancel();
      await manager.dispose();
    });

    test(
      'falls back to completed with null impedance after impedanceTimeout',
      () async {
        final manager = ScaleSessionManager(
          impedanceTimeout: const Duration(milliseconds: 60),
        );
        final completed = <BleScaleReading>[];
        final sub = manager.completedReadings.listen(completed.add);

        manager.processReading(
          makeReading(
            weightKg: 70.0,
            isStabilized: true,
            isImpedanceCompleted: false,
          ),
        );
        expect(manager.currentState, ScaleSessionState.measuringImpedance);
        expect(completed, isEmpty);

        await Future<void>.delayed(const Duration(milliseconds: 100));

        expect(manager.currentState, ScaleSessionState.completed);
        expect(completed.length, 1);
        expect(completed.single.impedanceOhm, isNull);
        expect(completed.single.isImpedanceCompleted, isFalse);

        await sub.cancel();
        await manager.dispose();
      },
    );

    test(
      'deduplicates identical readings within cooldown and resets after weightRemoved',
      () async {
        var now = DateTime.utc(2026, 11, 17, 10, 0, 0);
        final manager = ScaleSessionManager(
          deduplicationCooldown: const Duration(seconds: 10),
          clock: () => now,
        );
        final completed = <BleScaleReading>[];
        final sub = manager.completedReadings.listen(completed.add);

        final first = makeReading(
          weightKg: 70.00,
          isStabilized: true,
          isImpedanceCompleted: true,
          impedanceOhm: 500,
        );
        manager.processReading(first);

        // Duplicate within 10s (weight within ±0.05 kg) -> ignored
        now = now.add(const Duration(seconds: 3));
        manager.processReading(
          makeReading(
            weightKg: 70.04,
            isStabilized: true,
            isImpedanceCompleted: true,
            impedanceOhm: 500,
          ),
        );
        await pumpEventQueue();
        expect(completed.length, 1);

        // weightRemoved resets cooldown -> next weigh-in is accepted immediately
        now = now.add(const Duration(seconds: 1));
        manager.processReading(makeReading(weightRemoved: true));
        manager.processReading(first);
        await pumpEventQueue();
        expect(completed.length, 2);

        // After cooldown expires -> accepted even without weightRemoved
        now = now.add(const Duration(seconds: 11));
        manager.processReading(first);
        await pumpEventQueue();
        expect(completed.length, 3);

        await sub.cancel();
        await manager.dispose();
      },
    );

    test('dispose cancels pending timers and ignores subsequent readings', () async {
      final manager = ScaleSessionManager(
        impedanceTimeout: const Duration(milliseconds: 40),
      );
      final completed = <BleScaleReading>[];
      final sub = manager.completedReadings.listen(completed.add);

      manager.processReading(
        makeReading(
          weightKg: 70.0,
          isStabilized: true,
          isImpedanceCompleted: false,
        ),
      );
      await manager.dispose();

      // Should not throw or emit after dispose
      manager.processReading(
        makeReading(
          weightKg: 70.0,
          isStabilized: true,
          isImpedanceCompleted: true,
          impedanceOhm: 480,
        ),
      );
      await Future<void>.delayed(const Duration(milliseconds: 80));

      expect(completed, isEmpty);
      await sub.cancel();
    });

    test(
      'emits weight-only completed reading when weightRemoved arrives before impedanceTimeout',
      () async {
        final manager = ScaleSessionManager(
          impedanceTimeout: const Duration(seconds: 5),
        );
        final states = <ScaleSessionState>[];
        final completed = <BleScaleReading>[];
        final stateSub = manager.stateStream.listen(states.add);
        final completedSub = manager.completedReadings.listen(completed.add);

        manager.processReading(
          makeReading(
            weightKg: 71.2,
            isStabilized: true,
            isImpedanceCompleted: false,
          ),
        );
        await pumpEventQueue();
        expect(manager.currentState, ScaleSessionState.measuringImpedance);
        expect(completed, isEmpty);

        // User steps off early -> cancels 5s timer, emits weight-only reading,
        // then transitions to weightRemoved.
        manager.processReading(
          makeReading(
            weightKg: 71.2,
            isStabilized: true,
            isImpedanceCompleted: false,
            weightRemoved: true,
          ),
        );
        await pumpEventQueue();

        expect(completed, hasLength(1));
        expect(completed.single.weightKg, closeTo(71.2, 0.001));
        expect(completed.single.isImpedanceCompleted, isFalse);
        expect(completed.single.impedanceOhm, isNull);
        expect(states, <ScaleSessionState>[
          ScaleSessionState.measuringImpedance,
          ScaleSessionState.completed,
          ScaleSessionState.weightRemoved,
        ]);

        await stateSub.cancel();
        await completedSub.cancel();
        await manager.dispose();
      },
    );

    test(
      'deduplicates readings within cooldown when packet timestamp ticks by +1s or +200ms',
      () async {
        var now = DateTime.utc(2026, 11, 17, 10, 0, 0);
        final manager = ScaleSessionManager(
          deduplicationCooldown: const Duration(seconds: 10),
          clock: () => now,
        );
        final completed = <BleScaleReading>[];
        final sub = manager.completedReadings.listen(completed.add);

        manager.processReading(
          makeReading(
            weightKg: 70.0,
            isStabilized: true,
            isImpedanceCompleted: true,
            impedanceOhm: 500,
            timestamp: t0,
          ),
        );

        // +200ms (e.g., fallbackNow drift) within cooldown -> deduplicated
        now = now.add(const Duration(milliseconds: 200));
        manager.processReading(
          makeReading(
            weightKg: 70.0,
            isStabilized: true,
            isImpedanceCompleted: true,
            impedanceOhm: 500,
            timestamp: t0.add(const Duration(milliseconds: 200)),
          ),
        );

        // +1s scale RTC tick within cooldown -> deduplicated
        now = now.add(const Duration(seconds: 1));
        manager.processReading(
          makeReading(
            weightKg: 70.0,
            isStabilized: true,
            isImpedanceCompleted: true,
            impedanceOhm: 500,
            timestamp: t0.add(const Duration(seconds: 1)),
          ),
        );

        await pumpEventQueue();
        expect(completed, hasLength(1));

        await sub.cancel();
        await manager.dispose();
      },
    );
  });
}
