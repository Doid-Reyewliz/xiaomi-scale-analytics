import 'dart:convert';
import 'dart:io';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:xiaomi_scale_analytics/core/domain/providers/core_providers.dart';
import 'package:xiaomi_scale_analytics/features/profile/presentation/providers/user_providers.dart';

import 'widget_test_helpers.dart';

void main() {
  testWidgets('App uses Material 3, navigates all 5 tabs, handles redirects & unknown route',
      (tester) async {
    final env = await WidgetTestEnv.create();
    await env.pumpApp(tester);

    final materialApp = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(materialApp.theme?.useMaterial3, isTrue);

    // Tap each NavigationDestination
    for (final label in const <String>[
      'Live Capture',
      'Analytics',
      'Export',
      'Profile',
      'Dashboard',
    ]) {
      await tester.tap(find.byTooltip(label).last);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }

    // Redirect /capture -> /live-capture and unknown route -> safe Scaffold
    final context = tester.element(find.byType(Scaffold).first);
    final router = GoRouter.of(context);
    router.go('/capture');
    await tester.pumpAndSettle();
    expect(find.text('Live Capture'), findsWidgets);

    router.go('/non-existent-route-xyz');
    await tester.pumpAndSettle();
    expect(find.text('Page Not Found'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Tab navigation handles rapid switches and reduced motion cleanly',
      (tester) async {
    final env = await WidgetTestEnv.create();
    await env.pumpApp(
      tester,
      mediaQueryData: const MediaQueryData(disableAnimations: true),
    );

    for (final label in const <String>[
      'Dashboard',
      'Analytics',
      'Export',
      'Profile',
      'Live Capture',
    ]) {
      await tester.tap(find.byTooltip(label).last);
      await tester.pump();
    }
    await tester.pumpAndSettle();
    expect(find.text('Live Capture'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('ProfileScreen validates form, creates, edits, and switches profiles',
      (tester) async {
    final env = await WidgetTestEnv.create();
    await env.pumpApp(tester);

    await tester.tap(find.byTooltip('Profile').last);
    await tester.pumpAndSettle();

    expect(find.text('No Profiles Yet'), findsOneWidget);

    // Open Add Profile dialog
    await tester.tap(find.text('Add Profile'));
    await tester.pumpAndSettle();

    // Submit empty form -> validation errors
    await tester.tap(find.byKey(const ValueKey<String>('profile_save_button')));
    await tester.pumpAndSettle();
    expect(find.text('Name is required'), findsOneWidget);
    expect(find.text('Enter valid height (50–250 cm)'), findsOneWidget);

    // Fill NaN -> rejected by isFinite check
    await tester.enterText(
      find.byKey(const ValueKey<String>('profile_name_field')),
      'Alex',
    );
    await tester.enterText(
      find.byKey(const ValueKey<String>('profile_height_field')),
      'NaN',
    );
    await tester.enterText(
      find.byKey(const ValueKey<String>('profile_target_weight_field')),
      'Infinity',
    );
    await tester.tap(find.byKey(const ValueKey<String>('profile_save_button')));
    await tester.pumpAndSettle();
    expect(find.text('Enter valid height (50–250 cm)'), findsOneWidget);
    expect(find.text('Enter valid weight (20–300 kg)'), findsOneWidget);

    // Fill valid data
    await tester.enterText(
      find.byKey(const ValueKey<String>('profile_height_field')),
      '180',
    );
    await tester.enterText(
      find.byKey(const ValueKey<String>('profile_target_weight_field')),
      '75.0',
    );
    await tester.tap(find.byKey(const ValueKey<String>('profile_save_button')));
    await tester.pumpAndSettle();

    expect(find.text('Alex'), findsWidgets);

    // Add second profile and verify switcher
    await env.container
        .read(userRepositoryProvider)
        .upsertUser(WidgetTestEnv.sampleUser(name: 'Sam'));
    await tester.pumpAndSettle();

    expect(find.text('Sam'), findsOneWidget);
    await tester.tap(find.text('Sam'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Active Profile'), findsOneWidget);

    // Comma decimal input normalization in Profile form
    await tester.tap(find.text('Add Profile'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey<String>('profile_name_field')),
      'CommaUser',
    );
    await tester.enterText(
      find.byKey(const ValueKey<String>('profile_height_field')),
      '173,5',
    );
    await tester.enterText(
      find.byKey(const ValueKey<String>('profile_target_weight_field')),
      '63,5',
    );
    await tester.tap(find.byKey(const ValueKey<String>('profile_save_button')));
    await tester.pumpAndSettle();

    final users = await tester.runAsync(
      () => env.container.read(userRepositoryProvider).watchUsers().first,
    );
    final commaUser = users!.firstWhere((u) => u.name == 'CommaUser');
    expect(commaUser.heightCm, closeTo(173.5, 0.01));
    expect(commaUser.targetWeightKg, closeTo(63.5, 0.01));
  });

  testWidgets('ProfileScreen uploads, persists, renders, and removes user avatar',
      (tester) async {
    // 1x1 valid transparent PNG written synchronously (safe inside FakeAsync).
    final tmpDir = Directory.systemTemp.createTempSync('avatar_test_');
    addTearDown(() {
      if (tmpDir.existsSync()) {
        tmpDir.deleteSync(recursive: true);
      }
    });
    final avatarFile = File('${tmpDir.path}/picked_avatar.png');
    final pngBytes = base64Decode(
      'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==',
    );
    avatarFile.writeAsBytesSync(pngBytes, flush: true);

    final env = await WidgetTestEnv.create(
      extraOverrides: [
        avatarPickerProvider.overrideWithValue(() async => avatarFile.path),
      ],
    );
    await env.container
        .read(userRepositoryProvider)
        .upsertUser(WidgetTestEnv.sampleUser(name: 'Alex'));

    await env.pumpApp(tester);
    await tester.tap(find.byTooltip('Profile').last);
    await tester.pumpAndSettle();

    // Tap hero avatar -> picks and persists avatar path
    await tester.tap(find.byKey(const ValueKey<String>('profile_hero_avatar_btn')));
    await tester.pumpAndSettle();

    var users = await tester.runAsync(
      () => env.container.read(userRepositoryProvider).watchUsers().first,
    );
    expect(users!.first.avatarPath, avatarFile.path);
    expect(find.byType(Image), findsWidgets);

    // Tap hero avatar again -> opens bottom sheet with Change / Remove options
    await tester.tap(find.byKey(const ValueKey<String>('profile_hero_avatar_btn')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey<String>('avatar_sheet_remove_btn')));
    await tester.pumpAndSettle();

    users = await tester.runAsync(
      () => env.container.read(userRepositoryProvider).watchUsers().first,
    );
    expect(users!.first.avatarPath, isNull);
    expect(tester.takeException(), isNull);
  });
}
