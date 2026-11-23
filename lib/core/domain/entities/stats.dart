/// Cached weekly aggregated statistics for a user.
class WeeklyStatData {
  const WeeklyStatData({
    this.id,
    required this.userId,
    required this.periodStart,
    required this.avgWeightKg,
    required this.minWeightKg,
    required this.maxWeightKg,
    required this.medianWeightKg,
    this.deltaFromPrevWeekKg,
    this.avgBodyFatPct,
    this.avgMuscleMassKg,
    required this.measurementCount,
  });

  final int? id;
  final int userId;
  final DateTime periodStart;
  final double avgWeightKg;
  final double minWeightKg;
  final double maxWeightKg;
  final double medianWeightKg;
  final double? deltaFromPrevWeekKg;
  final double? avgBodyFatPct;
  final double? avgMuscleMassKg;
  final int measurementCount;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is WeeklyStatData &&
        other.id == id &&
        other.userId == userId &&
        other.periodStart == periodStart &&
        other.avgWeightKg == avgWeightKg &&
        other.minWeightKg == minWeightKg &&
        other.maxWeightKg == maxWeightKg &&
        other.medianWeightKg == medianWeightKg &&
        other.deltaFromPrevWeekKg == deltaFromPrevWeekKg &&
        other.avgBodyFatPct == avgBodyFatPct &&
        other.avgMuscleMassKg == avgMuscleMassKg &&
        other.measurementCount == measurementCount;
  }

  @override
  int get hashCode => Object.hash(
    id,
    userId,
    periodStart,
    avgWeightKg,
    minWeightKg,
    maxWeightKg,
    medianWeightKg,
    deltaFromPrevWeekKg,
    avgBodyFatPct,
    avgMuscleMassKg,
    measurementCount,
  );
}

/// Cached monthly aggregated statistics for a user.
class MonthlyStatData {
  const MonthlyStatData({
    this.id,
    required this.userId,
    required this.periodStart,
    required this.avgWeightKg,
    required this.minWeightKg,
    required this.maxWeightKg,
    required this.medianWeightKg,
    this.deltaFromPrevMonthKg,
    this.fatChangeKg,
    this.muscleChangeKg,
    this.goalAchievementPct,
    required this.measurementCount,
  });

  final int? id;
  final int userId;
  final DateTime periodStart;
  final double avgWeightKg;
  final double minWeightKg;
  final double maxWeightKg;
  final double medianWeightKg;
  final double? deltaFromPrevMonthKg;
  final double? fatChangeKg;
  final double? muscleChangeKg;
  final double? goalAchievementPct;
  final int measurementCount;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is MonthlyStatData &&
        other.id == id &&
        other.userId == userId &&
        other.periodStart == periodStart &&
        other.avgWeightKg == avgWeightKg &&
        other.minWeightKg == minWeightKg &&
        other.maxWeightKg == maxWeightKg &&
        other.medianWeightKg == medianWeightKg &&
        other.deltaFromPrevMonthKg == deltaFromPrevMonthKg &&
        other.fatChangeKg == fatChangeKg &&
        other.muscleChangeKg == muscleChangeKg &&
        other.goalAchievementPct == goalAchievementPct &&
        other.measurementCount == measurementCount;
  }

  @override
  int get hashCode => Object.hash(
    id,
    userId,
    periodStart,
    avgWeightKg,
    minWeightKg,
    maxWeightKg,
    medianWeightKg,
    deltaFromPrevMonthKg,
    fatChangeKg,
    muscleChangeKg,
    goalAchievementPct,
    measurementCount,
  );
}

/// Point on a calendar-windowed moving average weight series.
class MovingAveragePoint {
  const MovingAveragePoint({
    required this.timestamp,
    required this.rawWeightKg,
    required this.movingAvgKg,
  });

  final DateTime timestamp;
  final double rawWeightKg;
  final double movingAvgKg;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is MovingAveragePoint &&
        other.timestamp == timestamp &&
        other.rawWeightKg == rawWeightKg &&
        other.movingAvgKg == movingAvgKg;
  }

  @override
  int get hashCode => Object.hash(timestamp, rawWeightKg, movingAvgKg);
}

/// Point on an exponentially weighted moving average (EWMA) trend series.
class TrendPoint {
  const TrendPoint({
    required this.timestamp,
    required this.rawWeightKg,
    required this.ewmaWeightKg,
  });

  final DateTime timestamp;
  final double rawWeightKg;
  final double ewmaWeightKg;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is TrendPoint &&
        other.timestamp == timestamp &&
        other.rawWeightKg == rawWeightKg &&
        other.ewmaWeightKg == ewmaWeightKg;
  }

  @override
  int get hashCode => Object.hash(timestamp, rawWeightKg, ewmaWeightKg);
}
