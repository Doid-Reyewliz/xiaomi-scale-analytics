import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/domain/entities/measurement.dart';
import '../../../../core/domain/providers/core_providers.dart';
import '../../../profile/presentation/providers/user_providers.dart';

/// Streams the most recent measurement + calculated metrics for the active user.
final latestMeasurementProvider =
    StreamProvider<MeasurementWithMetrics?>((ref) {
  final activeUser = ref.watch(activeUserProvider).asData?.value;
  if (activeUser == null || activeUser.id == null) {
    return Stream<MeasurementWithMetrics?>.value(null);
  }
  return ref.watch(measurementRepositoryProvider).watchLatest(activeUser.id!);
});

/// Computes the 7-day weight delta (in kg) ending at the latest measurement,
/// or `null` if fewer than 2 measurements exist in that 7-day window.
final sevenDayDeltaProvider = FutureProvider<double?>((ref) async {
  final activeUser = ref.watch(activeUserProvider).asData?.value;
  final latest = ref.watch(latestMeasurementProvider).asData?.value;
  if (activeUser == null || activeUser.id == null || latest == null) {
    return null;
  }

  final end = latest.raw.timestamp.add(const Duration(milliseconds: 1));
  final start = latest.raw.timestamp.subtract(const Duration(days: 7));
  final items = await ref
      .watch(measurementRepositoryProvider)
      .getInRange(activeUser.id!, start, end);

  if (items.length < 2) {
    return null;
  }

  final sorted = List<MeasurementWithMetrics>.from(items)
    ..sort((a, b) => a.raw.timestamp.compareTo(b.raw.timestamp));
  return sorted.last.raw.weightKg - sorted.first.raw.weightKg;
});
