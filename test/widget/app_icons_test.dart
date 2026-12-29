// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:xiaomi_scale_analytics/core/theme/app_icons.dart';
import 'package:xiaomi_scale_analytics/core/theme/app_theme.dart';

void main() {
  testWidgets('All custom AppIconGlyph variants paint cleanly in dark and light themes',
      (tester) async {
    for (final theme in <ThemeData>[AppTheme.dark, AppTheme.light]) {
      await tester.pumpWidget(
        MaterialApp(
          theme: theme,
          home: Scaffold(
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Wrap(
                spacing: 12,
                runSpacing: 12,
                children: <Widget>[
                  for (final glyph in AppIconGlyph.values) ...<Widget>[
                    AppIcon(glyph, size: 28),
                    AppIcon(glyph, size: 28, filled: true),
                  ],
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(AppIcon), findsNWidgets(AppIconGlyph.values.length * 2));
      expect(tester.takeException(), isNull);
    }
  });
}
