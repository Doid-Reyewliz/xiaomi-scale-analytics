import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:xiaomi_scale_analytics/core/domain/entities/measurement.dart';
import 'package:xiaomi_scale_analytics/core/domain/providers/core_providers.dart';

import 'widget_test_helpers.dart';

void main() {
  testWidgets('AnalyticsScreen shows empty state when 0 measurements exist',
      (tester) async {
    final env = await WidgetTestEnv.create();
    await env.container
        .read(userRepositoryProvider)
        .upsertUser(WidgetTestEnv.sampleUser());

    await env.pumpApp(tester);
    await tester.tap(find.text('Analytics').last);
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pumpAndSettle();

    expect(find.text('No Measurements Yet'), findsOneWidget);
    expect(find.byType(LineChart), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('AnalyticsScreen safely renders fl_chart with 1 point and flat identical weights',
      (tester) async {
    final env = await WidgetTestEnv.create();
    final userId = await env.container
        .read(userRepositoryProvider)
        .upsertUser(WidgetTestEnv.sampleUser());

    final useCase = env.container.read(processMeasurementUseCaseProvider);
    await useCase.execute(
      RawMeasurementData(
        userId: userId,
        timestamp: DateTime.utc(2026, 11, 1, 8, 0),
        weightKg: 75.0,
        impedanceOhm: 500,
        rawHex: '0226',
      ),
    );

    await env.pumpApp(tester);
    await tester.tap(find.text('Analytics').last);
    await tester.pumpAndSettle();

    expect(find.byType(LineChart), findsNWidgets(2));
    expect(find.text('Weekly Summary'), findsOneWidget);
    expect(tester.takeException(), isNull);

    // Add second identical weight (flat line) and toggle to Monthly
    await useCase.execute(
      RawMeasurementData(
        userId: userId,
        timestamp: DateTime.utc(2026, 11, 2, 8, 0),
        weightKg: 75.0,
        impedanceOhm: 500,
        rawHex: '0226',
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Monthly'));
    await tester.pumpAndSettle();

    expect(find.text('Monthly Summary (30-Day Dynamics)'), findsOneWidget);
    expect(find.byType(LineChart), findsNWidgets(2));
    expect(tester.takeException(), isNull);
  });

  testWidgets('AnalyticsScreen handles UTC Monday 01:00Z without timezone boundary crash',
      (tester) async {
    final env = await WidgetTestEnv.create();
    final userId = await env.container
        .read(userRepositoryProvider)
        .upsertUser(WidgetTestEnv.sampleUser());

    final useCase = env.container.read(processMeasurementUseCaseProvider);
    await useCase.execute(
      RawMeasurementData(
        userId: userId,
        timestamp: DateTime.utc(2026, 11, 9, 1, 0), // Monday 01:00 UTC
        weightKg: 74.2,
        impedanceOhm: 495,
        rawHex: '0226',
      ),
    );

    await env.pumpApp(tester);
    await tester.tap(find.text('Analytics').last);
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pumpAndSettle();

    expect(find.text('Weekly Summary'), findsOneWidget);
    expect(find.textContaining('Error loading analytics'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
