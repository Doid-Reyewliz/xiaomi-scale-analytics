import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/domain/entities/enums.dart';
import '../../../../core/domain/providers/core_providers.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../dashboard/presentation/providers/dashboard_providers.dart';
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

final exportProvider =
    NotifierProvider<ExportNotifier, ExportState>(ExportNotifier.new);

/// In-memory preview summary for the selected export date range.
class ExportPreviewSummary {
  const ExportPreviewSummary({
    required this.measurementCount,
    this.avgWeightKg,
  });

  final int measurementCount;
  final double? avgWeightKg;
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

  if (items.isEmpty) {
    return const ExportPreviewSummary(measurementCount: 0);
  }

  final total = items.fold<double>(
    0.0,
    (sum, item) => sum + item.raw.weightKg,
  );
  return ExportPreviewSummary(
    measurementCount: items.length,
    avgWeightKg: total / items.length,
  );
});
