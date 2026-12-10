// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/domain/entities/app_settings.dart';
import '../../../../core/domain/entities/enums.dart';
import '../../../../core/domain/entities/measurement.dart';
import '../../../../core/domain/entities/user_profile.dart';
import '../../../../core/domain/providers/core_providers.dart';
import '../../../../core/l10n/app_localizations.dart';
import '../../../profile/presentation/providers/user_providers.dart';
import '../providers/dashboard_providers.dart';
import '../widgets/measurement_history_sheet.dart';
import '../widgets/metric_gauge_card.dart';

/// Screen 2: Latest weight, 7-day delta, and all 7 BIA body composition gauges.
class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final usersAsync = ref.watch(usersStreamProvider);
    final activeUserAsync = ref.watch(activeUserProvider);
    final latestAsync = ref.watch(latestMeasurementProvider);
    final deltaAsync = ref.watch(sevenDayDeltaProvider);

    final users = usersAsync.asData?.value ?? const <UserProfile>[];
    final activeUser = activeUserAsync.asData?.value;

    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.navDashboard),
        actions: <Widget>[
          if (activeUser != null) ...<Widget>[
            IconButton(
              key: const ValueKey<String>('dashboard_history_btn'),
              tooltip: l10n.historyTitle,
              icon: const Icon(Icons.history_rounded),
              onPressed: () => showMeasurementHistorySheet(context, ref),
            ),
            IconButton(
              key: const ValueKey<String>('dashboard_manual_add_btn'),
              tooltip: l10n.addManualWeighIn,
              icon: const Icon(Icons.add_circle_outline_rounded),
              onPressed: () => showManualWeighInDialog(
                context,
                ref,
                user: activeUser,
              ),
            ),
          ],
          if (users.isNotEmpty && activeUser != null)
            PopupMenuButton<int>(
              tooltip: 'Switch Profile',
              onSelected: (userId) {
                ref.read(selectedUserIdProvider.notifier).selectUser(userId);
              },
              itemBuilder: (context) => <PopupMenuEntry<int>>[
                for (final user in users)
                  PopupMenuItem<int>(
                    value: user.id,
                    child: Row(
                      children: <Widget>[
                        Icon(
                          user.id == activeUser.id
                              ? Icons.check
                              : Icons.person_outline,
                          size: 18,
                        ),
                        const SizedBox(width: 8),
                        Text(user.name),
                      ],
                    ),
                  ),
              ],
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Chip(
                  avatar: const Icon(Icons.person, size: 16),
                  label: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 110),
                    child: Text(
                      activeUser.name,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              ),
            )
          else
            IconButton(
              tooltip: 'Profile',
              icon: const Icon(Icons.person_outline),
              onPressed: () => context.go('/profile'),
            ),
        ],
      ),
      body: activeUserAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => Center(child: Text('Error loading user: $error')),
        data: (user) {
          if (user == null) {
            return _NoUserEmptyState(
              onCreateProfile: () => context.go('/profile'),
            );
          }

          return latestAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (error, _) =>
                Center(child: Text('Error loading measurements: $error')),
            data: (latest) {
              if (latest == null) {
                return _NoMeasurementsEmptyState(
                  userName: user.name,
                  onStartWeighIn: () => context.go('/live-capture'),
                );
              }

              return _DashboardContent(
                user: user,
                latest: latest,
                delta7d: deltaAsync.asData?.value,
              );
            },
          );
        },
      ),
    );
  }
}

class _NoUserEmptyState extends StatelessWidget {
  const _NoUserEmptyState({required this.onCreateProfile});

  final VoidCallback onCreateProfile;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(
              Icons.person_add_outlined,
              size: 64,
              color: Theme.of(context).colorScheme.primary,
            ),
            const SizedBox(height: 16),
            Text(
              'Welcome to Xiaomi Scale Analytics',
              style: Theme.of(context).textTheme.headlineSmall,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            const Text(
              'Create a user profile to start tracking weight and body composition.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: onCreateProfile,
              icon: const Icon(Icons.person_add),
              label: const Text('Create Profile'),
            ),
          ],
        ),
      ),
    );
  }
}

class _NoMeasurementsEmptyState extends StatelessWidget {
  const _NoMeasurementsEmptyState({
    required this.userName,
    required this.onStartWeighIn,
  });

  final String userName;
  final VoidCallback onStartWeighIn;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(
              Icons.monitor_weight_outlined,
              size: 64,
              color: Theme.of(context).colorScheme.primary,
            ),
            const SizedBox(height: 16),
            Text(
              'No Measurements for $userName',
              style: Theme.of(context).textTheme.headlineSmall,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            const Text(
              'Step on your Xiaomi scale in Live Capture to record your first weigh-in.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: onStartWeighIn,
              icon: const Icon(Icons.bluetooth_searching),
              label: const Text('Start Weigh-In'),
            ),
          ],
        ),
      ),
    );
  }
}

class _DashboardContent extends ConsumerWidget {
  const _DashboardContent({
    required this.user,
    required this.latest,
    required this.delta7d,
  });

  final UserProfile user;
  final MeasurementWithMetrics latest;
  final double? delta7d;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final calculator = ref.watch(biometricsCalculatorProvider);
    final settings =
        ref.watch(appSettingsProvider).asData?.value ?? AppSettingsData.defaults;
    final todayActivity = ref.watch(todayActivityProvider).asData?.value;
    final metrics = latest.metrics ??
        calculator.calculate(raw: latest.raw, user: user);

    final isWeightOnly = latest.raw.impedanceOhm == null;
    final deltaDisplay = delta7d == null ? null : settings.displayWeight(delta7d!);
    final deltaText = deltaDisplay == null
        ? '--'
        : '${deltaDisplay >= 0 ? '+' : ''}${deltaDisplay.toStringAsFixed(1)} ${settings.weightUnitLabel}';

    final cards = <Widget>[
      MetricGaugeCard(
        label: l10n.metricBmi,
        valueText: metrics.bmi.toStringAsFixed(1),
        status: calculator.evaluateNorm(MetricType.bmi, metrics.bmi, user),
        normalizedProgress: (metrics.bmi - 12.0) / 28.0,
      ),
      MetricGaugeCard(
        label: l10n.metricBodyFat,
        valueText: '${metrics.bodyFatPct.toStringAsFixed(1)}%',
        status: calculator.evaluateNorm(
          MetricType.bodyFatPct,
          metrics.bodyFatPct,
          user,
        ),
        normalizedProgress: metrics.bodyFatPct / 50.0,
      ),
      MetricGaugeCard(
        label: l10n.metricMuscleMass,
        valueText: settings.formatWeight(metrics.muscleMassKg),
        status: calculator.evaluateNorm(
          MetricType.muscleMassKg,
          metrics.muscleMassKg,
          user,
        ),
        normalizedProgress:
            latest.raw.weightKg > 0 ? metrics.muscleMassKg / latest.raw.weightKg : 0.5,
      ),
      MetricGaugeCard(
        label: l10n.metricWater,
        valueText: '${metrics.waterPct.toStringAsFixed(1)}%',
        status: calculator.evaluateNorm(
          MetricType.waterPct,
          metrics.waterPct,
          user,
        ),
        normalizedProgress: metrics.waterPct / 80.0,
      ),
      MetricGaugeCard(
        label: l10n.metricVisceralFat,
        valueText: metrics.visceralFat.toStringAsFixed(0),
        status: calculator.evaluateNorm(
          MetricType.visceralFat,
          metrics.visceralFat,
          user,
        ),
        normalizedProgress: metrics.visceralFat / 30.0,
      ),
      MetricGaugeCard(
        label: l10n.metricBoneMass,
        valueText: settings.formatWeight(metrics.boneMassKg),
        status: calculator.evaluateNorm(
          MetricType.boneMassKg,
          metrics.boneMassKg,
          user,
        ),
        normalizedProgress: metrics.boneMassKg / 5.0,
      ),
      MetricGaugeCard(
        label: l10n.metricBmr,
        valueText: '${metrics.bmrKcal.toStringAsFixed(0)} kcal',
        status: calculator.evaluateNorm(
          MetricType.bmrKcal,
          metrics.bmrKcal,
          user,
        ),
        normalizedProgress: (metrics.bmrKcal - 800.0) / 2200.0,
      ),
      _TodayActivityCard(
        steps: todayActivity?.steps,
        sleepHours: todayActivity != null && todayActivity.sleepMinutes > 0
            ? todayActivity.sleepHours
            : null,
        onTap: () => context.go('/export'),
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final columns = width >= 900
            ? 4
            : (width >= 600 ? 3 : (width >= 300 ? 2 : 1));
        const horizontalPadding = 16.0;
        const gap = 12.0;
        final cardWidth =
            (width - horizontalPadding * 2 - (columns - 1) * gap) / columns;

        return SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            horizontalPadding,
            12,
            horizontalPadding,
            MediaQuery.paddingOf(context).bottom + 28,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              _HeroWeightCard(
                weightKg: latest.raw.weightKg,
                targetWeightKg: user.targetWeightKg,
                deltaText: deltaText,
                isWeightOnly: isWeightOnly,
                settings: settings,
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: gap,
                runSpacing: gap,
                children: <Widget>[
                  for (final card in cards)
                    SizedBox(
                      width: cardWidth > 120 ? cardWidth : width - horizontalPadding * 2,
                      child: card,
                    ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

class _HeroWeightCard extends StatelessWidget {
  const _HeroWeightCard({
    required this.weightKg,
    required this.targetWeightKg,
    required this.deltaText,
    required this.isWeightOnly,
    required this.settings,
  });

  final double weightKg;
  final double targetWeightKg;
  final String deltaText;
  final bool isWeightOnly;
  final AppSettingsData settings;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colorScheme = Theme.of(context).colorScheme;
    final diffToGoal = settings.displayWeight(weightKg - targetWeightKg);
    final diffText =
        '${diffToGoal >= 0 ? '+' : ''}${diffToGoal.toStringAsFixed(1)} ${settings.weightUnitLabel} ${l10n.vsGoal}';

    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
      ),
      color: colorScheme.primaryContainer.withValues(alpha: 0.45),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: <Widget>[
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        l10n.latestWeight,
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                      ),
                      const SizedBox(height: 4),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          settings.formatWeight(weightKg),
                          style: Theme.of(context)
                              .textTheme
                              .displaySmall
                              ?.copyWith(
                                fontWeight: FontWeight.w800,
                                fontFeatures: const <FontFeature>[
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Flexible(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: <Widget>[
                      Text(
                        l10n.sevenDayDelta,
                        style: Theme.of(context).textTheme.labelMedium?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        deltaText,
                        key: const ValueKey<String>('dashboard_7d_delta'),
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w700,
                              fontFeatures: const <FontFeature>[
                                FontFeature.tabularFigures(),
                              ],
                            ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        diffText,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              fontSize: 12.5,
                              color: colorScheme.onSurfaceVariant,
                            ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (isWeightOnly) ...<Widget>[
              const SizedBox(height: 12),
              Chip(
                visualDensity: VisualDensity.compact,
                avatar: const Icon(Icons.info_outline, size: 16),
                label: Text(l10n.weightOnlyEstimated),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _TodayActivityCard extends StatelessWidget {
  const _TodayActivityCard({
    required this.steps,
    required this.sleepHours,
    required this.onTap,
  });

  final int? steps;
  final double? sleepHours;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colorScheme = Theme.of(context).colorScheme;
    final hasAny = (steps ?? 0) > 0 || sleepHours != null;
    final progress = steps != null && steps! > 0
        ? (steps! / 10000.0).clamp(0.08, 1.0)
        : 0.08;

    final valueText = hasAny
        ? '${steps != null && steps! > 0 ? '$steps' : '--'} · ${sleepHours != null ? '${sleepHours!.toStringAsFixed(1)}h' : '--'}'
        : l10n.connectHcHint;

    return Card(
      key: const ValueKey<String>('dashboard_today_activity_card'),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: BorderSide(
          color: colorScheme.outlineVariant.withValues(alpha: 0.55),
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 132),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        l10n.metricTodayActivity,
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                              fontWeight: FontWeight.w600,
                            ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: colorScheme.tertiary.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        l10n.todayTag,
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                              fontSize: 11.5,
                              color: colorScheme.tertiary,
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    valueText,
                    style: (hasAny
                            ? Theme.of(context).textTheme.headlineMedium
                            : Theme.of(context).textTheme.titleMedium)
                        ?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: hasAny ? null : colorScheme.primary,
                          fontFeatures: const <FontFeature>[
                            FontFeature.tabularFigures(),
                          ],
                        ),
                    maxLines: 1,
                  ),
                ),
                const SizedBox(height: 14),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 7,
                    backgroundColor: colorScheme.surfaceContainerHighest,
                    valueColor: AlwaysStoppedAnimation<Color>(
                      colorScheme.tertiary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
