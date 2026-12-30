// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:xiaomi_scale_analytics/core/theme/app_theme.dart';
import 'package:xiaomi_scale_analytics/core/theme/horizon_widgets.dart';

void main() {
  group('HorizonBackdrop', () {
    testWidgets(
      'stays fixed to the viewport while scrolling content down',
      (tester) async {
        final scrollController = ScrollController();
        addTearDown(scrollController.dispose);

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.dark,
            home: Scaffold(
              body: HorizonBackdrop(
                accentColor: AppTheme.dark.colorScheme.primary,
                secondaryAccentColor: AppTheme.dark.colorScheme.tertiary,
                child: SingleChildScrollView(
                  controller: scrollController,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      HorizonStageHeader(
                        accentColor: AppTheme.dark.colorScheme.primary,
                        secondaryAccentColor:
                            AppTheme.dark.colorScheme.tertiary,
                        child: const Text(
                          'Header Title',
                          key: ValueKey<String>('test_header_title'),
                        ),
                      ),
                      const SizedBox(height: 1600),
                      const Text(
                        'Bottom Marker',
                        key: ValueKey<String>('test_bottom_marker'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );

        await tester.pumpAndSettle();

        final backdropFinder = find.byKey(
          const ValueKey<String>('horizon_fixed_backdrop'),
        );
        expect(backdropFinder, findsOneWidget);

        // Descendant HorizonStageHeader should not draw a duplicate AnimatedContainer
        // gradient when wrapped inside HorizonBackdrop.
        expect(
          find.descendant(
            of: find.byType(HorizonStageHeader),
            matching: find.byType(AnimatedContainer),
          ),
          findsNothing,
        );

        final initialBackdropRect = tester.getRect(backdropFinder);
        final initialTitleTop =
            tester.getTopLeft(find.byKey(const ValueKey<String>('test_header_title'))).dy;

        // Scroll down significantly
        scrollController.jumpTo(450);
        await tester.pump();

        final scrolledBackdropRect = tester.getRect(backdropFinder);
        final scrolledTitleTop =
            tester.getTopLeft(find.byKey(const ValueKey<String>('test_header_title'))).dy;

        // Content moved up by 450px, while the backdrop stayed completely fixed
        expect(scrolledTitleTop, closeTo(initialTitleTop - 450, 0.5));
        expect(scrolledBackdropRect, equals(initialBackdropRect));
        expect(scrolledBackdropRect.topLeft, equals(Offset.zero));
      },
    );

    testWidgets(
      'animates smoothly when ambient animation is enabled and stops under reducedMotion',
      (tester) async {
        Widget buildSubject({required bool reducedMotion}) {
          return MaterialApp(
            theme: AppTheme.dark,
            home: Scaffold(
              body: HorizonBackdrop(
                accentColor: AppTheme.dark.colorScheme.primary,
                secondaryAccentColor: AppTheme.dark.colorScheme.secondary,
                reducedMotion: reducedMotion,
                enableAmbientAnimation: true,
                child: const Center(child: Text('Body')),
              ),
            ),
          );
        }

        await tester.pumpWidget(buildSubject(reducedMotion: false));
        expect(find.byType(HorizonAnimatedBackdrop), findsOneWidget);

        // Advance ambient aurora animation across multiple frames without error
        await tester.pump(const Duration(seconds: 2));
        await tester.pump(const Duration(seconds: 5));
        await tester.pump(const Duration(seconds: 7));

        // Switching to reducedMotion cleanly stops the loop so pumpAndSettle finishes
        await tester.pumpWidget(buildSubject(reducedMotion: true));
        await tester.pumpAndSettle();
        expect(find.text('Body'), findsOneWidget);
      },
    );
  });
}
