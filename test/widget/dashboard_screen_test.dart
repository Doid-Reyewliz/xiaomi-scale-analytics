// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:xiaomi_scale_analytics/core/domain/entities/measurement.dart';
import 'package:xiaomi_scale_analytics/core/domain/providers/core_providers.dart';

import 'widget_test_helpers.dart';

void main() {
  testWidgets('DashboardScreen handles 0 users and 0 measurements states',
      (tester) async {
    final env = await WidgetTestEnv.create();
    await env.pumpApp(tester);
    await tester.tap(find.byTooltip('Dashboard').last);
    await tester.pumpAndSettle();

    expect(find.text('Welcome to Xiaomi Scale Analytics'), findsOneWidget);
    expect(find.text('Create Profile'), findsOneWidget);

    await env.container
        .read(userRepositoryProvider)
        .upsertUser(WidgetTestEnv.sampleUser());
    await tester.pumpAndSettle();

    expect(find.text('No Measurements for Alex'), findsOneWidget);
    expect(find.text('Start Weigh-In'), findsOneWidget);
  });

  testWidgets('DashboardScreen displays all 7 metrics, 7d delta, and fits 320x568 without overflow',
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
        weightKg: 78.0,
        impedanceOhm: 500,
        rawHex: '0226',
      ),
    );
    await useCase.execute(
      RawMeasurementData(
        userId: userId,
        timestamp: DateTime.utc(2026, 11, 5, 8, 0),
        weightKg: 76.5,
        impedanceOhm: null,
        rawHex: '0226',
      ),
    );

    await env.pumpApp(tester, viewportSize: const Size(320, 568));
    await tester.tap(find.byTooltip('Dashboard').last);
    await tester.pumpAndSettle();

    expect(find.text('76.5 kg'), findsOneWidget);
    expect(find.text('-1.5 kg'), findsOneWidget);
    expect(find.text('Weight-only (estimated BIA)'), findsOneWidget);

    for (final label in const <String>[
      'BMI',
      'Body Fat',
      'Muscle Mass',
      'Water %',
      'Visceral Fat',
      'Bone Mass',
      'BMR',
    ]) {
      expect(find.text(label), findsOneWidget);
    }

    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'DashboardScreen expands and collapses metric details including weight-only note',
      (tester) async {
    final env = await WidgetTestEnv.create();
    final userId = await env.container
        .read(userRepositoryProvider)
        .upsertUser(WidgetTestEnv.sampleUser());

    await env.container.read(processMeasurementUseCaseProvider).execute(
          RawMeasurementData(
            userId: userId,
            timestamp: DateTime.utc(2026, 11, 5, 8, 0),
            weightKg: 76.5,
            impedanceOhm: null,
            rawHex: '0226',
          ),
        );

    await env.pumpApp(
      tester,
      mediaQueryData: const MediaQueryData(disableAnimations: true),
    );
    await tester.tap(find.byTooltip('Dashboard').last);
    await tester.pumpAndSettle();

    expect(
      find.textContaining('Estimated without impedance'),
      findsNothing,
    );

    final bodyFatCard = find.byKey(const ValueKey<String>('metric_card_body_fat'));
    await tester.ensureVisible(bodyFatCard);
    await tester.tap(bodyFatCard);
    await tester.pumpAndSettle();

    expect(find.textContaining('Target Range: 10–20%'), findsOneWidget);
    expect(
      find.textContaining('Estimated without impedance'),
      findsOneWidget,
    );

    // Tap again to collapse
    await tester.tap(bodyFatCard);
    await tester.pumpAndSettle();
    expect(find.textContaining('Target Range: 10–20%'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
