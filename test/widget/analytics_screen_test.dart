import 'package:fl_chart/fl_chart.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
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
    await tester.tap(find.byTooltip('Analytics').last);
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
    await tester.tap(find.byTooltip('Analytics').last);
    await tester.pumpAndSettle();

    expect(find.byType(LineChart), findsNWidgets(2));
    expect(find.text('Weekly Summary'), findsOneWidget);
    final charts = tester.widgetList<LineChart>(find.byType(LineChart)).toList();
    expect(charts, hasLength(2));
    for (final chart in charts) {
      final leftSideTitles = chart.data.titlesData.leftTitles.sideTitles;
      expect(leftSideTitles.showTitles, isTrue);
      expect(leftSideTitles.minIncluded, isFalse);
      expect(leftSideTitles.maxIncluded, isFalse);
    }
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
    await tester.tap(find.byTooltip('Analytics').last);
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pumpAndSettle();

    expect(find.text('Weekly Summary'), findsOneWidget);
    expect(find.textContaining('Error loading analytics'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('AnalyticsScreen formats narrow-range Y-axis labels on a single line',
      (tester) async {
    final env = await WidgetTestEnv.create();
    final userId = await env.container
        .read(userRepositoryProvider)
        .upsertUser(WidgetTestEnv.sampleUser());

    final useCase = env.container.read(processMeasurementUseCaseProvider);
    for (final (day, weight) in <(int, double)>[
      (1, 64.9),
      (2, 64.9),
      (3, 64.7),
    ]) {
      await useCase.execute(
        RawMeasurementData(
          userId: userId,
          timestamp: DateTime.utc(2026, 11, day, 8, 0),
          weightKg: weight,
          impedanceOhm: 495,
          rawHex: '0226',
        ),
      );
    }

    await env.pumpApp(tester);
    await tester.tap(find.byTooltip('Analytics').last);
    await tester.pumpAndSettle();

    final charts = tester.widgetList<LineChart>(find.byType(LineChart)).toList();
    expect(charts, hasLength(2));
    for (final chart in charts) {
      final leftSideTitles = chart.data.titlesData.leftTitles.sideTitles;
      expect(leftSideTitles.reservedSize, greaterThanOrEqualTo(52));
    }
    final sideTitles = tester.widgetList<SideTitleWidget>(
      find.byType(SideTitleWidget),
    );
    expect(sideTitles, isNotEmpty);
    for (final title in sideTitles) {
      final text = title.child as dynamic;
      expect(text.maxLines, 1);
      expect(text.softWrap, isFalse);
    }

    // Verify rounded values + Legend labels in LineChart touch tooltips
    final weightChart = charts[0].data;
    final weightTooltipItems = weightChart
        .lineTouchData
        .touchTooltipData
        .getTooltipItems(<LineBarSpot>[
      LineBarSpot(
        weightChart.lineBarsData[0],
        0,
        const FlSpot(0, 64.866666),
      ),
      LineBarSpot(
        weightChart.lineBarsData[1],
        1,
        const FlSpot(0, 64.933333),
      ),
    ]);
    expect(weightTooltipItems[0]?.text, contains('Weight: 64.9 kg'));
    expect(weightTooltipItems[1]?.text, contains('Moving Avg: 64.9 kg'));

    final compChart = charts[1].data;
    final compTooltipItems = compChart
        .lineTouchData
        .touchTooltipData
        .getTooltipItems(<LineBarSpot>[
      LineBarSpot(
        compChart.lineBarsData[0],
        0,
        const FlSpot(0, 14.6789),
      ),
      LineBarSpot(
        compChart.lineBarsData[1],
        1,
        const FlSpot(0, 52.4444),
      ),
    ]);
    expect(compTooltipItems[0]?.text, contains('Body Fat: 14.7%'));
    expect(compTooltipItems[1]?.text, contains('Muscle Mass: 52.4 kg'));
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'AnalyticsScreen shows single-point hint and supports accessible point inspector stepping',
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
    await tester.tap(find.byTooltip('Analytics').last);
    await tester.pumpAndSettle();

    // Single-point guidance shown
    expect(
      find.textContaining('Add another weigh-in'),
      findsOneWidget,
    );

    // Add two more measurements to enable stepping
    await useCase.execute(
      RawMeasurementData(
        userId: userId,
        timestamp: DateTime.utc(2026, 11, 2, 8, 0),
        weightKg: 74.5,
        impedanceOhm: 498,
        rawHex: '0226',
      ),
    );
    await useCase.execute(
      RawMeasurementData(
        userId: userId,
        timestamp: DateTime.utc(2026, 11, 3, 8, 0),
        weightKg: 74.2,
        impedanceOhm: 495,
        rawHex: '0226',
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('Add another weigh-in'), findsNothing);

    final nextBtn = find.byKey(const ValueKey<String>('analytics_next_point_btn'));
    await tester.ensureVisible(nextBtn);
    await tester.tap(nextBtn);
    await tester.pumpAndSettle();

    expect(find.textContaining('75.0 kg'), findsOneWidget);
    final chart = tester.widgetList<LineChart>(find.byType(LineChart)).first;
    expect(chart.data.extraLinesData.verticalLines, hasLength(1));

    await tester.tap(nextBtn);
    await tester.pumpAndSettle();
    expect(find.textContaining('74.5 kg (-0.5 kg)'), findsOneWidget);

    final prevBtn = find.byKey(const ValueKey<String>('analytics_prev_point_btn'));
    await tester.tap(prevBtn);
    await tester.pumpAndSettle();
    expect(find.textContaining('75.0 kg'), findsOneWidget);

    final clearBtn =
        find.byKey(const ValueKey<String>('analytics_clear_inspect_btn'));
    await tester.tap(clearBtn);
    await tester.pumpAndSettle();
    final clearedChart =
        tester.widgetList<LineChart>(find.byType(LineChart)).first;
    expect(clearedChart.data.extraLinesData.verticalLines, isEmpty);
    expect(tester.takeException(), isNull);
  });
}
