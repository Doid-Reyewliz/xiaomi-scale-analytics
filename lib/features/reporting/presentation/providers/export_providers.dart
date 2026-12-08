import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/domain/entities/enums.dart';
import '../../../../core/domain/providers/core_providers.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../dashboard/presentation/providers/dashboard_providers.dart';
import '../../../health_connect/data/health_connect_service.dart';
import '../../../profile/presentation/providers/user_providers.dart';

/// Immutable UI state for [ExportScreen].
class ExportState {
  const ExportState({
    required this.start,
    required this.end,
    required this.period,
    this.isLoading = false,
    this.lastExportedFile,
    this.statusMessage,
    this.errorMessage,
  });

  final DateTime start;
  final DateTime end;
  final ReportPeriod period;
  final bool isLoading;
  final File? lastExportedFile;
  final String? statusMessage;
  final String? errorMessage;

  ExportState copyWith({
    DateTime? start,
    DateTime? end,
    ReportPeriod? period,
    bool? isLoading,
    File? lastExportedFile,
    bool clearFile = false,
    String? statusMessage,
    bool clearStatus = false,
    String? errorMessage,
    bool clearError = false,
  }) {
    return ExportState(
      start: start ?? this.start,
      end: end ?? this.end,
      period: period ?? this.period,
      isLoading: isLoading ?? this.isLoading,
      lastExportedFile:
          clearFile ? null : (lastExportedFile ?? this.lastExportedFile),
      statusMessage:
          clearStatus ? null : (statusMessage ?? this.statusMessage),
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

/// Manages date range presets, report preview, and CSV/PDF export actions.
class ExportNotifier extends Notifier<ExportState> {
  @override
  ExportState build() {
    ref.watch(activeUserProvider.select((async) => async.asData?.value?.id));
    final now = DateTime.now().toUtc();
    final end = DateTime.utc(now.year, now.month, now.day, 23, 59, 59);
    final start = end.subtract(const Duration(days: 6));
    return ExportState(
      start: DateTime.utc(start.year, start.month, start.day),
      end: end,
      period: ReportPeriod.weekly,
    );
  }

  void applyPreset(ReportPeriod period) {
    final now = DateTime.now().toUtc();
    final end = DateTime.utc(now.year, now.month, now.day, 23, 59, 59);
    final daysBack = period == ReportPeriod.weekly ? 6 : 29;
    final rawStart = end.subtract(Duration(days: daysBack));
    final start = DateTime.utc(rawStart.year, rawStart.month, rawStart.day);
    state = state.copyWith(
      start: start,
      end: end,
      period: period,
      clearFile: true,
      clearError: true,
      clearStatus: true,
    );
  }

  void setDateRange(DateTime start, DateTime end) {
    final normalizedStart = DateTime.utc(start.year, start.month, start.day);
    final normalizedEnd = DateTime.utc(
      end.year,
      end.month,
      end.day,
      23,
      59,
      59,
    );
    final safeStart = normalizedStart.isAfter(normalizedEnd)
        ? normalizedEnd
        : normalizedStart;
    final safeEnd =
        normalizedEnd.isBefore(safeStart) ? safeStart : normalizedEnd;

    state = state.copyWith(
      start: safeStart,
      end: safeEnd,
      clearFile: true,
      clearError: true,
      clearStatus: true,
    );
  }

  Future<File?> exportCsv({
    required int userId,
    required String locale,
  }) async {
    if (state.isLoading) return null;
    state = state.copyWith(
      isLoading: true,
      clearError: true,
      clearStatus: true,
    );
    try {
      final service = ref.read(reportExportServiceProvider);
      final file = await service.exportCsv(
        userId: userId,
        start: state.start,
        end: state.end,
        locale: locale,
      );
      if (!ref.mounted || _didActiveUserChange(userId)) {
        return null;
      }
      state = state.copyWith(
        isLoading: false,
        lastExportedFile: file,
        statusMessage: 'CSV exported: ${file.path.split('/').last}',
      );
      return file;
    } catch (e) {
      if (!ref.mounted || _didActiveUserChange(userId)) {
        return null;
      }
      state = state.copyWith(
        isLoading: false,
        errorMessage: _formatError(e),
      );
      return null;
    }
  }

  Future<File?> exportPdf({required int userId}) async {
    if (state.isLoading) return null;
    state = state.copyWith(
      isLoading: true,
      clearError: true,
      clearStatus: true,
    );
    try {
      final service = ref.read(reportExportServiceProvider);
      final file = await service.generatePdfDashboard(
        userId: userId,
        start: state.start,
        end: state.end,
        period: state.period,
      );
      if (!ref.mounted || _didActiveUserChange(userId)) {
        return null;
      }
      state = state.copyWith(
        isLoading: false,
        lastExportedFile: file,
        statusMessage: 'PDF exported: ${file.path.split('/').last}',
      );
      return file;
    } catch (e) {
      if (!ref.mounted || _didActiveUserChange(userId)) {
        return null;
      }
      state = state.copyWith(
        isLoading: false,
        errorMessage: _formatError(e),
      );
      return null;
    }
  }

  Future<void> share({required int userId, String? subject}) async {
    if (state.isLoading) return;
    state = state.copyWith(
      isLoading: true,
      clearError: true,
      clearStatus: true,
    );
    try {
      final service = ref.read(reportExportServiceProvider);
      final file = state.lastExportedFile ??
          await service.generatePdfDashboard(
            userId: userId,
            start: state.start,
            end: state.end,
            period: state.period,
          );
      await service.shareFile(file, subject: subject);
      if (!ref.mounted || _didActiveUserChange(userId)) {
        return;
      }
      state = state.copyWith(
        isLoading: false,
        lastExportedFile: file,
        statusMessage: 'Share sheet opened',
      );
    } catch (e) {
      if (!ref.mounted || _didActiveUserChange(userId)) {
        return;
      }
      state = state.copyWith(
        isLoading: false,
        errorMessage: _formatError(e),
      );
    }
  }

  Future<void> saveToFiles({required int userId}) async {
    if (state.isLoading) return;
    state = state.copyWith(
      isLoading: true,
      clearError: true,
      clearStatus: true,
    );
    try {
      final service = ref.read(reportExportServiceProvider);
      final file = state.lastExportedFile ??
          await service.generatePdfDashboard(
            userId: userId,
            start: state.start,
            end: state.end,
            period: state.period,
          );
      final savedPath = await service.saveToFiles(file);
      if (!ref.mounted || _didActiveUserChange(userId)) {
        return;
      }
      state = state.copyWith(
        isLoading: false,
        lastExportedFile: file,
        statusMessage:
            savedPath == null ? 'Save canceled' : 'Saved to $savedPath',
      );
    } catch (e) {
      if (!ref.mounted || _didActiveUserChange(userId)) {
        return;
      }
      state = state.copyWith(
        isLoading: false,
        errorMessage: _formatError(e),
      );
    }
  }

  Future<void> syncToHealthConnect({required int userId}) async {
    if (state.isLoading) return;
    state = state.copyWith(
      isLoading: true,
      clearError: true,
      clearStatus: true,
    );
    try {
      final hc = ref.read(healthConnectServiceProvider);
      var status = await hc.getStatus();
      if (!status.available) {
        if (!ref.mounted || _didActiveUserChange(userId)) return;
        state = state.copyWith(
          isLoading: false,
          errorMessage: 'Health Connect is not available on this device.',
        );
        return;
      }
      if (!status.hasAllPermissions) {
        status = await hc.requestPermissions();
        ref.invalidate(healthConnectStatusProvider);
        ref.invalidate(exportPreviewProvider);
        if (!status.canSync) {
          if (!ref.mounted || _didActiveUserChange(userId)) return;
          state = state.copyWith(
            isLoading: false,
            errorMessage:
                'Grant Health Connect permissions to sync measurements, steps & sleep.',
          );
          return;
        }
      }

      final items = await ref
          .read(measurementRepositoryProvider)
          .getInRange(userId, state.start, state.end);
      if (items.isEmpty) {
        if (!ref.mounted || _didActiveUserChange(userId)) return;
        state = state.copyWith(
          isLoading: false,
          statusMessage: 'No measurements in the selected range to sync.',
        );
        return;
      }

      final syncResult = await hc.syncMeasurements(items);
      ref.invalidate(healthConnectStatusProvider);
      if (!ref.mounted || _didActiveUserChange(userId)) return;
      state = state.copyWith(
        isLoading: false,
        statusMessage:
            'Synced ${syncResult.syncedMeasurements} measurement(s) '
            '(${syncResult.syncedRecords} Health Connect records)',
      );
    } catch (e) {
      if (!ref.mounted || _didActiveUserChange(userId)) return;
      state = state.copyWith(
        isLoading: false,
        errorMessage: _formatError(e),
      );
    }
  }

  Future<void> openHealthConnectSettings() async {
    await ref.read(healthConnectServiceProvider).openSettings();
    ref.invalidate(healthConnectStatusProvider);
  }

  bool _didActiveUserChange(int expectedUserId) {
    final currentUserId = ref.read(activeUserProvider).asData?.value?.id;
    return currentUserId != null && currentUserId != expectedUserId;
  }

  String _formatError(Object error) {
    if (error is ExportException) return error.message;
    if (error is UnimplementedError) {
      return error.message ?? 'Export service is not available yet.';
    }
    return error.toString();
  }
}

final healthConnectStatusProvider = FutureProvider<HealthConnectStatus>((ref) {
  return ref.watch(healthConnectServiceProvider).getStatus();
});

/// Background catch-up sync on app launch / profile switch: re-uploads the last
/// 30 days to Health Connect when permission is granted. Idempotent thanks to
/// deterministic `clientRecordId`s, so it never creates duplicates.
final healthConnectAutoSyncProvider = FutureProvider<int>((ref) async {
  final userId =
      ref.watch(activeUserProvider.select((a) => a.asData?.value?.id));
  if (userId == null) return 0;
  try {
    final hc = ref.read(healthConnectServiceProvider);
    final status = await hc.getStatus();
    if (!status.canSync) return 0;
    final now = DateTime.now().toUtc();
    final items = await ref
        .read(measurementRepositoryProvider)
        .getInRange(userId, now.subtract(const Duration(days: 30)), now);
    if (items.isEmpty) return 0;
    final result = await hc.syncMeasurements(items);
    return result.syncedMeasurements;
  } catch (_) {
    return 0;
  }
});

final exportProvider =
    NotifierProvider<ExportNotifier, ExportState>(ExportNotifier.new);

/// In-memory preview summary for the selected export date range.
class ExportPreviewSummary {
  const ExportPreviewSummary({
    required this.measurementCount,
    this.avgWeightKg,
    this.avgStepsPerDay,
    this.avgSleepHours,
  });

  final int measurementCount;
  final double? avgWeightKg;
  final double? avgStepsPerDay;
  final double? avgSleepHours;
}

final exportPreviewProvider = FutureProvider<ExportPreviewSummary>((ref) async {
  final user = ref.watch(activeUserProvider).asData?.value;
  if (user == null || user.id == null) {
    return const ExportPreviewSummary(measurementCount: 0);
  }
  ref.watch(latestMeasurementProvider);
  final (start, end) = ref.watch(
    exportProvider.select((s) => (s.start, s.end)),
  );

  final items = await ref
      .watch(measurementRepositoryProvider)
      .getInRange(user.id!, start, end);

  double? avgSteps;
  double? avgSleep;
  try {
    final hc = ref.watch(healthConnectServiceProvider);
    final activity = await hc.readActivitySummary(start: start, end: end);
    if (activity.hasData) {
      avgSteps = activity.avgStepsPerDay;
      avgSleep = activity.avgSleepHours;
    }
  } catch (_) {
    // Health Connect activity read is best-effort.
  }

  if (items.isEmpty) {
    return ExportPreviewSummary(
      measurementCount: 0,
      avgStepsPerDay: avgSteps,
      avgSleepHours: avgSleep,
    );
  }

  final total = items.fold<double>(
    0.0,
    (sum, item) => sum + item.raw.weightKg,
  );
  return ExportPreviewSummary(
    measurementCount: items.length,
    avgWeightKg: total / items.length,
    avgStepsPerDay: avgSteps,
    avgSleepHours: avgSleep,
  );
});
