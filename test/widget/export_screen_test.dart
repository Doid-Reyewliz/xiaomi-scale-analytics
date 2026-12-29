import 'dart:io';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:xiaomi_scale_analytics/core/domain/entities/enums.dart';
import 'package:xiaomi_scale_analytics/core/domain/providers/core_providers.dart';
import 'package:xiaomi_scale_analytics/core/domain/repositories/report_export_service.dart';
import 'package:xiaomi_scale_analytics/core/errors/app_exception.dart';

import 'widget_test_helpers.dart';

class MockReportExportService extends Mock implements ReportExportService {}

void main() {
  setUpAll(() {
    registerFallbackValue(DateTime.utc(2026, 1, 1));
    registerFallbackValue(ReportPeriod.weekly);
    registerFallbackValue(File('/tmp/fallback.pdf'));
  });

  testWidgets('ExportScreen handles CSV, PDF, Share, Save canceled, and ExportException',
      (tester) async {
    final mockExport = MockReportExportService();
    final tempFile = File('/tmp/test_report.csv');

    when(
      () => mockExport.exportCsv(
        userId: any(named: 'userId'),
        start: any(named: 'start'),
        end: any(named: 'end'),
        locale: any(named: 'locale'),
      ),
    ).thenAnswer((_) async => tempFile);

    when(
      () => mockExport.generatePdfDashboard(
        userId: any(named: 'userId'),
        start: any(named: 'start'),
        end: any(named: 'end'),
        period: any(named: 'period'),
      ),
    ).thenAnswer((_) async => File('/tmp/test_report.pdf'));

    when(
      () => mockExport.shareFile(any(), subject: any(named: 'subject')),
    ).thenAnswer((_) async {});

    when(() => mockExport.saveToFiles(any())).thenAnswer((_) async => null);

    final env = await WidgetTestEnv.create(
      extraOverrides: [
        reportExportServiceProvider.overrideWithValue(mockExport),
      ],
    );
    await env.container
        .read(userRepositoryProvider)
        .upsertUser(WidgetTestEnv.sampleUser());

    await env.pumpApp(tester, viewportSize: const Size(320, 568));
    await tester.tap(find.byTooltip('Export').last);
    await tester.pumpAndSettle();

    expect(find.text('Report Preview (Alex)'), findsOneWidget);

    final csvBtn = find.byKey(const ValueKey<String>('export_csv_btn'));
    final saveBtn = find.byKey(const ValueKey<String>('export_save_btn'));

    await tester.ensureVisible(csvBtn);
    await tester.pumpAndSettle();
    await tester.tap(csvBtn);
    await tester.pumpAndSettle();
    expect(find.text('CSV exported: test_report.csv'), findsOneWidget);
    expect(find.byType(SnackBar), findsNothing);
    expect(
      tester.getTopLeft(
        find.byKey(const ValueKey<String>('export_status_card')),
      ).dy,
      greaterThanOrEqualTo(tester.getBottomLeft(saveBtn).dy),
    );

    ScaffoldMessenger.of(tester.element(csvBtn)).clearSnackBars();
    await tester.pumpAndSettle();

    await tester.ensureVisible(saveBtn);
    await tester.pumpAndSettle();
    await tester.tap(saveBtn);
    await tester.pumpAndSettle();
    expect(find.text('Save canceled'), findsOneWidget);
    expect(find.byType(SnackBar), findsNothing);

    ScaffoldMessenger.of(tester.element(saveBtn)).clearSnackBars();
    await tester.pumpAndSettle();

    when(
      () => mockExport.generatePdfDashboard(
        userId: any(named: 'userId'),
        start: any(named: 'start'),
        end: any(named: 'end'),
        period: any(named: 'period'),
      ),
    ).thenThrow(const ExportException('Disk full'));

    final pdfBtn = find.byKey(const ValueKey<String>('export_pdf_btn'));
    await tester.ensureVisible(pdfBtn);
    await tester.pumpAndSettle();
    await tester.tap(pdfBtn);
    await tester.pumpAndSettle();
    expect(find.text('Disk full'), findsOneWidget);
    expect(find.byType(SnackBar), findsNothing);
    expect(
      tester.getTopLeft(
        find.byKey(const ValueKey<String>('export_error_card')),
      ).dy,
      greaterThanOrEqualTo(tester.getBottomLeft(saveBtn).dy),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'ExportScreen keeps Share and Save to Files stationary and unoccluded on status updates',
      (tester) async {
    final mockExport = MockReportExportService();
    when(
      () => mockExport.generatePdfDashboard(
        userId: any(named: 'userId'),
        start: any(named: 'start'),
        end: any(named: 'end'),
        period: any(named: 'period'),
      ),
    ).thenAnswer((_) async => File('/tmp/test_report.pdf'));
    when(() => mockExport.saveToFiles(any())).thenAnswer(
      (_) async => '/data/user/0/com.example.xiaomi_scale_analytics/app_flutter/exports/test_report.pdf',
    );

    final env = await WidgetTestEnv.create(
      extraOverrides: [
        reportExportServiceProvider.overrideWithValue(mockExport),
      ],
    );
    await env.container
        .read(userRepositoryProvider)
        .upsertUser(WidgetTestEnv.sampleUser());

    await env.pumpApp(tester, viewportSize: const Size(412, 915));
    await tester.tap(find.byTooltip('Export').last);
    await tester.pumpAndSettle();

    final shareBtn = find.byKey(const ValueKey<String>('export_share_btn'));
    final saveBtn = find.byKey(const ValueKey<String>('export_save_btn'));
    final initialShareTopLeft = tester.getTopLeft(shareBtn);
    final initialSaveTopLeft = tester.getTopLeft(saveBtn);

    await tester.tap(saveBtn);
    await tester.pumpAndSettle();

    expect(find.byType(SnackBar), findsNothing);
    expect(tester.getTopLeft(shareBtn), initialShareTopLeft);
    expect(tester.getTopLeft(saveBtn), initialSaveTopLeft);
    expect(
      tester.getTopLeft(
        find.byKey(const ValueKey<String>('export_status_card')),
      ).dy,
      greaterThanOrEqualTo(tester.getBottomLeft(saveBtn).dy),
    );
    expect(tester.takeException(), isNull);
  });
}
