// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

/// Bounded pump and navigation utilities for opaque-box E2E tests.
///
/// Uses bounded frame stepping instead of unbounded `pumpAndSettle` so
/// continuous animations (such as BLE scanning pulses) never time out tests.
abstract final class PumpUtils {
  /// Pumps a fixed number of frames with [step] intervals.
  static Future<void> pumpBounded(
    WidgetTester tester, {
    int frames = 10,
    Duration step = const Duration(milliseconds: 50),
  }) async {
    for (var i = 0; i < frames; i++) {
      await tester.pump(step);
    }
  }

  /// Attempts `pumpAndSettle` with a hard [timeout] and falls back to
  /// bounded frame pumping if an ongoing animation is active.
  static Future<void> settleBounded(
    WidgetTester tester, {
    Duration step = const Duration(milliseconds: 50),
    Duration timeout = const Duration(seconds: 2),
  }) async {
    try {
      await tester.pumpAndSettle(step, EnginePhase.sendSemanticsUpdate, timeout);
    } catch (_) {
      await pumpBounded(tester, frames: 6, step: step);
    }
  }

  /// Navigates via [GoRouter] if present in the widget tree, or taps a
  /// matching navigation destination label/tooltip.
  static Future<void> navigateToRoute(
    WidgetTester tester, {
    required String routePath,
    required List<String> fallbackLabels,
  }) async {
    final scaffoldFinder = find.byType(Scaffold);
    if (scaffoldFinder.evaluate().isNotEmpty) {
      final context = tester.element(scaffoldFinder.first);
      final router = GoRouter.maybeOf(context);
      if (router != null) {
        router.go(routePath);
        await settleBounded(tester);
        return;
      }
    }

    for (final label in fallbackLabels) {
      final textFinder = find.text(label);
      if (textFinder.evaluate().isNotEmpty) {
        await tester.tap(textFinder.first);
        await settleBounded(tester);
        return;
      }
      final tooltipFinder = find.byTooltip(label);
      if (tooltipFinder.evaluate().isNotEmpty) {
        await tester.tap(tooltipFinder.first);
        await settleBounded(tester);
        return;
      }
    }
  }

  static Future<void> goToLiveCapture(WidgetTester tester) => navigateToRoute(
    tester,
    routePath: '/live-capture',
    fallbackLabels: const <String>['Live Capture', 'Weigh', 'Scale'],
  );

  static Future<void> goToDashboard(WidgetTester tester) => navigateToRoute(
    tester,
    routePath: '/dashboard',
    fallbackLabels: const <String>['Dashboard', 'Home', 'Overview'],
  );

  static Future<void> goToAnalytics(WidgetTester tester) => navigateToRoute(
    tester,
    routePath: '/analytics',
    fallbackLabels: const <String>['Analytics', 'Trends', 'Charts'],
  );

  static Future<void> goToExport(WidgetTester tester) => navigateToRoute(
    tester,
    routePath: '/export',
    fallbackLabels: const <String>['Export', 'Reports'],
  );

  static Future<void> goToProfile(WidgetTester tester) => navigateToRoute(
    tester,
    routePath: '/profile',
    fallbackLabels: const <String>['Profile', 'Users', 'Settings'],
  );

  /// Finds widgets whose [ValueKey<String>] equals [keyName].
  static Finder byKeyName(String keyName) => find.byKey(ValueKey<String>(keyName));

  /// Finds text widgets containing [substring] (case-insensitive).
  static Finder textContaining(String substring) {
    final lower = substring.toLowerCase();
    return find.byWidgetPredicate((widget) {
      if (widget is Text && widget.data != null) {
        return widget.data!.toLowerCase().contains(lower);
      }
      if (widget is RichText) {
        return widget.text.toPlainText().toLowerCase().contains(lower);
      }
      return false;
    });
  }

  /// Finds a widget by semantics label containing [label].
  static Finder semanticsContaining(String label) {
    final lower = label.toLowerCase();
    return find.byWidgetPredicate((widget) {
      if (widget is Semantics && widget.properties.label != null) {
        return widget.properties.label!.toLowerCase().contains(lower);
      }
      return false;
    });
  }
}
