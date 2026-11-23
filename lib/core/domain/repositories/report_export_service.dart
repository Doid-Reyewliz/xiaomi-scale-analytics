import 'dart:io';

import '../entities/enums.dart';

/// Contract for CSV/PDF report generation and OS sharing/saving.
abstract interface class ReportExportService {
  Future<File> exportCsv({
    required int userId,
    required DateTime start,
    required DateTime end,
    required String locale,
  });

  Future<File> generatePdfDashboard({
    required int userId,
    required DateTime start,
    required DateTime end,
    required ReportPeriod period,
  });

  Future<void> shareFile(File file, {String? subject});

  Future<String?> saveToFiles(File file);
}
