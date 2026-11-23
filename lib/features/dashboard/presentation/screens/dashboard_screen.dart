// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/domain/entities/enums.dart';
import '../../../../core/domain/entities/measurement.dart';
import '../../../../core/domain/entities/user_profile.dart';
import '../../../../core/domain/providers/core_providers.dart';
import '../../../profile/presentation/providers/user_providers.dart';
import '../providers/dashboard_providers.dart';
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

    return Scaffold(
      appBar: AppBar(
        title: const Text('Dashboard'),
        actions: <Widget>[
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
    final calculator = ref.watch(biometricsCalculatorProvider);
    final metrics = latest.metrics ??
        calculator.calculate(raw: latest.raw, user: user);

    final isWeightOnly = latest.raw.impedanceOhm == null;
    final deltaText = delta7d == null
        ? '--'
        : '${delta7d! >= 0 ? '+' : ''}${delta7d!.toStringAsFixed(1)} kg';

    final cards = <Widget>[
      MetricGaugeCard(
        label: 'BMI',
        valueText: metrics.bmi.toStringAsFixed(1),
        status: calculator.evaluateNorm(MetricType.bmi, metrics.bmi, user),
        normalizedProgress: (metrics.bmi - 12.0) / 28.0,
      ),
      MetricGaugeCard(
        label: 'Body Fat',
        valueText: '${metrics.bodyFatPct.toStringAsFixed(1)}%',
        status: calculator.evaluateNorm(
          MetricType.bodyFatPct,
          metrics.bodyFatPct,
          user,
        ),
        normalizedProgress: metrics.bodyFatPct / 50.0,
      ),
      MetricGaugeCard(
        label: 'Muscle Mass',
        valueText: '${metrics.muscleMassKg.toStringAsFixed(1)} kg',
        status: calculator.evaluateNorm(
          MetricType.muscleMassKg,
          metrics.muscleMassKg,
          user,
        ),
        normalizedProgress:
            latest.raw.weightKg > 0 ? metrics.muscleMassKg / latest.raw.weightKg : 0.5,
      ),
      MetricGaugeCard(
        label: 'Water %',
        valueText: '${metrics.waterPct.toStringAsFixed(1)}%',
        status: calculator.evaluateNorm(
          MetricType.waterPct,
          metrics.waterPct,
          user,
        ),
        normalizedProgress: metrics.waterPct / 80.0,
      ),
      MetricGaugeCard(
        label: 'Visceral Fat',
        valueText: metrics.visceralFat.toStringAsFixed(0),
        status: calculator.evaluateNorm(
          MetricType.visceralFat,
          metrics.visceralFat,
          user,
        ),
        normalizedProgress: metrics.visceralFat / 30.0,
      ),
      MetricGaugeCard(
        label: 'Bone Mass',
        valueText: '${metrics.boneMassKg.toStringAsFixed(1)} kg',
        status: calculator.evaluateNorm(
          MetricType.boneMassKg,
          metrics.boneMassKg,
          user,
        ),
        normalizedProgress: metrics.boneMassKg / 5.0,
      ),
      MetricGaugeCard(
        label: 'BMR',
        valueText: '${metrics.bmrKcal.toStringAsFixed(0)} kcal',
        status: calculator.evaluateNorm(
          MetricType.bmrKcal,
          metrics.bmrKcal,
          user,
        ),
        normalizedProgress: (metrics.bmrKcal - 800.0) / 2200.0,
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final columns = width >= 720
            ? 3
            : (width >= 480 ? 2 : 1);
        final cardWidth =
            (width - 32 - (columns - 1) * 12) / columns;

        return SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              _HeroWeightCard(
                weightKg: latest.raw.weightKg,
                targetWeightKg: user.targetWeightKg,
                deltaText: deltaText,
                isWeightOnly: isWeightOnly,
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: <Widget>[
                  for (final card in cards)
                    SizedBox(
                      width: cardWidth > 120 ? cardWidth : width - 32,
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
  });

  final double weightKg;
  final double targetWeightKg;
  final String deltaText;
  final bool isWeightOnly;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final diffToGoal = weightKg - targetWeightKg;
    final diffText =
        '${diffToGoal >= 0 ? '+' : ''}${diffToGoal.toStringAsFixed(1)} kg vs goal';

    return Card(
      color: colorScheme.primaryContainer.withValues(alpha: 0.45),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 12,
              runSpacing: 8,
              children: <Widget>[
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'Latest Weight',
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${weightKg.toStringAsFixed(1)} kg',
                      style: Theme.of(context).textTheme.displaySmall?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                    ),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      '7-Day Delta',
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                    ),
                    Text(
                      deltaText,
                      key: const ValueKey<String>('dashboard_7d_delta'),
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                    Text(
                      diffText,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                    ),
                  ],
                ),
              ],
            ),
            if (isWeightOnly) ...<Widget>[
              const SizedBox(height: 10),
              const Chip(
                avatar: Icon(Icons.info_outline, size: 16),
                label: Text('Weight-only (estimated BIA)'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
