import 'package:flutter_test/flutter_test.dart';
import 'package:xiaomi_scale_analytics/core/database/app_database.dart';
import 'package:xiaomi_scale_analytics/core/database/drift_measurement_repository.dart';
import 'package:xiaomi_scale_analytics/core/domain/entities/enums.dart';
import 'package:xiaomi_scale_analytics/core/domain/entities/measurement.dart';
import 'package:xiaomi_scale_analytics/core/domain/entities/user_profile.dart';
import 'package:xiaomi_scale_analytics/core/errors/app_exception.dart';
import 'package:xiaomi_scale_analytics/features/biometrics/data/dart_stats_aggregator.dart';
import 'package:xiaomi_scale_analytics/features/biometrics/data/xiaomi_bia_calculator.dart';
import 'package:xiaomi_scale_analytics/features/biometrics/domain/process_measurement_use_case.dart';
import 'package:xiaomi_scale_analytics/features/profile/data/drift_user_repository.dart';

void main() {
  late AppDatabase db;
  late DriftUserRepository userRepo;
  late DriftMeasurementRepository measurementRepo;
  late ProcessMeasurementUseCase useCase;

  setUp(() {
    db = AppDatabase.inMemory();
    userRepo = DriftUserRepository(db);
    measurementRepo = DriftMeasurementRepository(db);
    useCase = ProcessMeasurementUseCase(
      userRepository: userRepo,
      measurementRepository: measurementRepo,
      calculator: const XiaomiBiaCalculator(),
      statsAggregator: const DartStatsAggregator(),
    );
  });

  tearDown(() async {
    measurementRepo.dispose();
    await db.close();
  });

  test(
    'Phase 2 E2E: processes measurements across days, weeks, and months including missing impedance',
    () async {
      final userId = await userRepo.upsertUser(
        UserProfile(
          name: 'Alex',
          gender: Gender.male,
          birthdate: DateTime(1990, 5, 15),
          heightCm: 178.0,
          targetWeightKg: 75.0,
        ),
      );

      // Week 1 (Month 1: Oct 2026) - Oct 5 (Mon) and Oct 7 (Wed)
      final m1 = await useCase.execute(
        RawMeasurementData(
          userId: userId,
          timestamp: DateTime.utc(2026, 10, 5, 8, 0),
          weightKg: 80.0,
          impedanceOhm: 480,
          rawHex: '0226EA070A05080000E001803E',
        ),
      );
      final m2 = await useCase.execute(
        RawMeasurementData(
          userId: userId,
          timestamp: DateTime.utc(2026, 10, 7, 8, 0),
          weightKg: 79.4,
          impedanceOhm: 485,
          rawHex: '0226EA070A07080000E501083E',
        ),
      );

      // Week 2 (Month 1: Oct 2026) - Oct 12 (Mon), missing impedance (0xFFFD -> null)
      final m3 = await useCase.execute(
        RawMeasurementData(
          userId: userId,
          timestamp: DateTime.utc(2026, 10, 12, 8, 0),
          weightKg: 78.6,
          impedanceOhm: null,
          rawHex: '0220EA070A0C080000FDFF683D',
        ),
      );

      // Week 3 (Month 2: Nov 2026) - Nov 2 (Mon)
      final m4 = await useCase.execute(
        RawMeasurementData(
          userId: userId,
          timestamp: DateTime.utc(2026, 11, 2, 8, 0),
          weightKg: 77.2,
          impedanceOhm: 490,
          rawHex: '0226EA070B02080000EA01503C',
        ),
      );

      expect(m1.raw.id, isNotNull);
      expect(m1.metrics?.measurementId, m1.raw.id);
      expect(m2.raw.id, isNotNull);
      expect(m3.metrics?.bodyFatPct, greaterThan(0));
      expect(m4.raw.id, isNotNull);

      final persisted = await measurementRepo.getInRange(
        userId,
        DateTime.utc(2026, 10, 1),
        DateTime.utc(2026, 11, 30),
      );
      expect(persisted.length, 4);
      expect(persisted.every((e) => e.metrics != null), isTrue);

      final weeklyStats = await measurementRepo.getWeeklyStats(userId);
      expect(weeklyStats.length, 3);
      // Ordered descending by periodStart: Nov 2 week, Oct 12 week, Oct 5 week
      expect(weeklyStats[0].avgWeightKg, closeTo(77.2, 1e-6));
      expect(weeklyStats[0].deltaFromPrevWeekKg, closeTo(77.2 - 78.6, 1e-6));
      expect(weeklyStats[1].avgWeightKg, closeTo(78.6, 1e-6));
      expect(weeklyStats[1].deltaFromPrevWeekKg, closeTo(78.6 - 79.7, 1e-6));
      expect(weeklyStats[2].measurementCount, 2);
      expect(weeklyStats[2].avgWeightKg, closeTo(79.7, 1e-6));
      expect(weeklyStats[2].deltaFromPrevWeekKg, isNull);

      final monthlyStats = await measurementRepo.getMonthlyStats(userId);
      expect(monthlyStats.length, 2);
      // Nov 2026 vs Oct 2026
      expect(monthlyStats[0].measurementCount, 1);
      expect(monthlyStats[0].avgWeightKg, closeTo(77.2, 1e-6));
      expect(
        monthlyStats[0].deltaFromPrevMonthKg,
        closeTo(77.2 - ((80.0 + 79.4 + 78.6) / 3.0), 1e-6),
      );
      expect(monthlyStats[0].goalAchievementPct, inInclusiveRange(0.0, 100.0));

      expect(monthlyStats[1].measurementCount, 3);
      expect(monthlyStats[1].fatChangeKg, isNotNull);
      expect(monthlyStats[1].muscleChangeKg, isNotNull);
    },
  );

  test('throws ValidationException when user does not exist', () async {
    expect(
      () => useCase.execute(
        RawMeasurementData(
          userId: 999,
          timestamp: DateTime.utc(2026, 10, 5),
          weightKg: 75.0,
          rawHex: '00',
        ),
      ),
      throwsA(isA<ValidationException>()),
    );
  });

  test(
    'DST fall-back Sunday late-night and Monday early-morning use exact UTC week boundaries',
    () async {
      final userId = await userRepo.upsertUser(
        UserProfile(
          name: 'DstUser',
          gender: Gender.female,
          birthdate: DateTime(1992, 6, 1),
          heightCm: 165.0,
          targetWeightKg: 60.0,
        ),
      );

      // Sunday 2026-11-01 23:30:00Z -> ISO week starting Monday 2026-10-26 00:00:00Z
      await useCase.execute(
        RawMeasurementData(
          userId: userId,
          timestamp: DateTime.utc(2026, 11, 1, 23, 30),
          weightKg: 62.0,
          impedanceOhm: 520,
          rawHex: '0226EA070B01171E0008027030',
        ),
      );

      // Monday 2026-11-02 00:30:00Z -> ISO week starting Monday 2026-11-02 00:00:00Z
      await useCase.execute(
        RawMeasurementData(
          userId: userId,
          timestamp: DateTime.utc(2026, 11, 2, 0, 30),
          weightKg: 61.5,
          impedanceOhm: 515,
          rawHex: '0226EA070B02001E0003020E30',
        ),
      );

      final weeklyStats = await measurementRepo.getWeeklyStats(userId);
      expect(weeklyStats.length, 2);
      expect(weeklyStats[0].periodStart.toUtc(), DateTime.utc(2026, 11, 2));
      expect(weeklyStats[0].avgWeightKg, closeTo(61.5, 1e-6));
      expect(weeklyStats[0].deltaFromPrevWeekKg, closeTo(-0.5, 1e-6));
      expect(weeklyStats[1].periodStart.toUtc(), DateTime.utc(2026, 10, 26));
      expect(weeklyStats[1].avgWeightKg, closeTo(62.0, 1e-6));
      expect(weeklyStats[1].deltaFromPrevWeekKg, isNull);
    },
  );
}
