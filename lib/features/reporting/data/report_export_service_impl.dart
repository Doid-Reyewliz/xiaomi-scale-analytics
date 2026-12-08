import 'dart:io';

import '../../../core/domain/entities/enums.dart';
import '../../../core/domain/entities/stats.dart';
import '../../../core/domain/repositories/measurement_repository.dart';
import '../../../core/domain/repositories/report_export_service.dart';
import '../../../core/domain/repositories/stats_aggregator.dart';
import '../../../core/domain/repositories/user_repository.dart';
import '../../../core/errors/app_exception.dart';
import '../../health_connect/data/health_connect_service.dart';
import 'csv_exporter.dart';
import 'pdf_dashboard_generator.dart';
import 'share_service.dart';

/// Concrete implementation of [ReportExportService] coordinating repository
/// queries, CSV/PDF generation, and OS sharing/saving.
class ReportExportServiceImpl implements ReportExportService {
  ReportExportServiceImpl({
    required this._measurementRepository,
    required this._userRepository,
    StatsAggregator? statsAggregator,
    CsvExporter? csvExporter,
    PdfDashboardGenerator? pdfDashboardGenerator,
    ShareService? shareService,
    this._healthConnectService,
  }) : _csvExporter = csvExporter ?? CsvExporter(),
       _pdfDashboardGenerator =
           pdfDashboardGenerator ??
           (statsAggregator != null
               ? PdfDashboardGenerator(statsAggregator: statsAggregator)
               : throw ArgumentError(
                   'Either statsAggregator or pdfDashboardGenerator must be provided.',
                 )),
       _shareService = shareService ?? ShareService();

  final MeasurementRepository _measurementRepository;
  final UserRepository _userRepository;
  final CsvExporter _csvExporter;
  final PdfDashboardGenerator _pdfDashboardGenerator;
  final ShareService _shareService;
  final HealthConnectService? _healthConnectService;

  Future<HealthConnectActivitySummary?> _readActivityBestEffort(
    DateTime start,
    DateTime end,
  ) async {
    final hc = _healthConnectService;
    if (hc == null) return null;
    try {
      final summary = await hc.readActivitySummary(start: start, end: end);
      return summary.hasData ? summary : null;
    } catch (_) {
      return null;
    }
  }

  @override
  Future<File> exportCsv({
    required int userId,
    required DateTime start,
    required DateTime end,
    required String locale,
  }) async {
    if (end.isBefore(start)) {
      throw const ExportException(
        'Invalid date range: end date must not be before start date.',
      );
    }

    try {
      final items = await _measurementRepository.getInRange(userId, start, end);
      final activity = await _readActivityBestEffort(start, end);
      return await _csvExporter.exportToFile(
        items: items,
        userId: userId,
        start: start,
        end: end,
        locale: locale,
        activityByDay: activity?.byDay,
      );
    } on ExportException {
      rethrow;
    } catch (e, st) {
      throw ExportException(
        'Failed to export CSV report',
        cause: e,
        stackTrace: st,
      );
    }
  }

  @override
  Future<File> generatePdfDashboard({
    required int userId,
    required DateTime start,
    required DateTime end,
    required ReportPeriod period,
  }) async {
    if (end.isBefore(start)) {
      throw const ExportException(
        'Invalid date range: end date must not be before start date.',
      );
    }

    try {
      final user = await _userRepository.getUser(userId);
      if (user == null) {
        throw ExportException('User not found for id $userId.');
      }

      final items = await _measurementRepository.getInRange(userId, start, end);
      final utcStart = start.toUtc();
      WeeklyStatData? previousWeek;
      MonthlyStatData? previousMonth;

      if (period == ReportPeriod.weekly) {
        final weeklyStats = await _measurementRepository.getWeeklyStats(
          userId,
          limit: 12,
        );
        for (final stat in weeklyStats) {
          if (stat.periodStart.toUtc().isBefore(utcStart)) {
            previousWeek = stat;
            break;
          }
        }
      } else {
        final monthlyStats = await _measurementRepository.getMonthlyStats(
          userId,
          limit: 12,
        );
        for (final stat in monthlyStats) {
          if (stat.periodStart.toUtc().isBefore(utcStart)) {
            previousMonth = stat;
            break;
          }
        }
      }

      final activity = await _readActivityBestEffort(start, end);
      return await _pdfDashboardGenerator.generateDashboard(
        user: user,
        items: items,
        start: start,
        end: end,
        period: period,
        previousWeek: previousWeek,
        previousMonth: previousMonth,
        activitySummary: activity,
      );
    } on ExportException {
      rethrow;
    } catch (e, st) {
      throw ExportException(
        'Failed to generate PDF dashboard',
        cause: e,
        stackTrace: st,
      );
    }
  }

  @override
  Future<void> shareFile(File file, {String? subject}) {
    return _shareService.shareFile(file, subject: subject);
  }

  @override
  Future<String?> saveToFiles(File file) {
    return _shareService.saveToFiles(file);
  }
}
