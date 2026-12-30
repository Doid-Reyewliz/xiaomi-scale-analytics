// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/bia_constants.dart';
import '../../../../core/domain/entities/app_settings.dart';
import '../../../../core/domain/entities/enums.dart';
import '../../../../core/domain/entities/measurement.dart';
import '../../../../core/domain/entities/user_profile.dart';
import '../../../../core/domain/providers/core_providers.dart';
import '../../../../core/l10n/app_localizations.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/horizon_widgets.dart';
import '../../../../core/utils/date_locale_utils.dart';
import '../../../profile/presentation/providers/user_providers.dart';
import '../../../profile/presentation/widgets/user_avatar.dart';
import '../providers/dashboard_providers.dart';
import '../widgets/measurement_history_sheet.dart';
import '../widgets/metric_gauge_card.dart';

/// Screen 2: Ground-up atmospheric Dashboard inspired by The Outsiders
/// (OpenUI `APP-00001426`, Tiles 1, 2 & 6):
/// - Full-bleed edge-to-edge horizon hero with unboxed tabular weight & delta
/// - Proportional horizontal Body Composition stage bars with `[Optimal]` markers
/// - 2-column editorial Key Vitals grid (BMI, Visceral Fat, BMR, Activity)
class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final usersAsync = ref.watch(usersStreamProvider);
    final activeUserAsync = ref.watch(activeUserProvider);
    final latestAsync = ref.watch(latestMeasurementProvider);
    final deltaAsync = ref.watch(sevenDayDeltaProvider);

    final users = usersAsync.asData?.value ?? const <UserProfile>[];
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      body: HorizonBackdrop(
        accentColor: colorScheme.primary,
        secondaryAccentColor: colorScheme.tertiary,
        glowAlignment: const Alignment(0.8, -0.55),
        child: activeUserAsync.when(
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
                  users: users,
                  user: user,
                  latest: latest,
                  delta7d: deltaAsync.asData?.value,
                );
              },
            );
          },
        ),
      ),
    );
  }
}

class _NoUserEmptyState extends StatelessWidget {
  const _NoUserEmptyState({required this.onCreateProfile});

  final VoidCallback onCreateProfile;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colorScheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        HorizonStageHeader(
          accentColor: colorScheme.primary,
          secondaryAccentColor: colorScheme.tertiary,
          child: Text(
            l10n.navDashboard,
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                ),
          ),
        ),
        Expanded(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 92),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 400),
                child: HorizonPanel(
                  borderRadius: 28,
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Icon(
                        Icons.person_add_outlined,
                        size: 46,
                        color: colorScheme.primary,
                      ),
                      const SizedBox(height: 14),
                      Text(
                        'Welcome to Xiaomi Scale Analytics',
                        style: Theme.of(context).textTheme.headlineSmall,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Create a user profile to start tracking weight and body composition.',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 20),
                      FilledButton.icon(
                        onPressed: onCreateProfile,
                        icon: const Icon(Icons.person_add_rounded),
                        label: const Text('Create Profile'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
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
    final l10n = AppLocalizations.of(context);
    final colorScheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        HorizonStageHeader(
          accentColor: colorScheme.primary,
          secondaryAccentColor: colorScheme.tertiary,
          child: Text(
            l10n.navDashboard,
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                ),
          ),
        ),
        Expanded(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 92),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 400),
                child: HorizonPanel(
                  borderRadius: 28,
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Icon(
                        Icons.monitor_weight_outlined,
                        size: 46,
                        color: colorScheme.primary,
                      ),
                      const SizedBox(height: 14),
                      Text(
                        'No Measurements for $userName',
                        style: Theme.of(context).textTheme.headlineSmall,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Step on your Xiaomi scale in Live Capture to record your first weigh-in.',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 20),
                      FilledButton.icon(
                        onPressed: onStartWeighIn,
                        icon: const Icon(Icons.bluetooth_searching_rounded),
                        label: const Text('Start Weigh-In'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _DashboardContent extends ConsumerWidget {
  const _DashboardContent({
    required this.users,
    required this.user,
    required this.latest,
    required this.delta7d,
  });

  final List<UserProfile> users;
  final UserProfile user;
  final MeasurementWithMetrics latest;
  final double? delta7d;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final brightness = Theme.of(context).brightness;
    final isDark = brightness == Brightness.dark;
    final colorScheme = Theme.of(context).colorScheme;
    final reducedMotion = MediaQuery.disableAnimationsOf(context);
    final calculator = ref.watch(biometricsCalculatorProvider);
    final settings =
        ref.watch(appSettingsProvider).asData?.value ?? AppSettingsData.defaults;
    final todayActivity = ref.watch(todayActivityProvider).asData?.value;
    final metrics =
        latest.metrics ?? calculator.calculate(raw: latest.raw, user: user);

    final isWeightOnly = latest.raw.impedanceOhm == null;
    final deltaDisplay =
        delta7d == null ? null : settings.displayWeight(delta7d!);
    final deltaText = deltaDisplay == null
        ? '--'
        : '${deltaDisplay >= 0 ? '+' : ''}${deltaDisplay.toStringAsFixed(1)} ${settings.weightUnitLabel}';

    final isMale = user.gender == Gender.male;
    final bodyFatRange = isMale
        ? '${BiaConstants.maleBodyFatLowMax.toStringAsFixed(0)}–${BiaConstants.maleBodyFatNormalMax.toStringAsFixed(0)}%'
        : '${BiaConstants.femaleBodyFatLowMax.toStringAsFixed(0)}–${BiaConstants.femaleBodyFatNormalMax.toStringAsFixed(0)}%';
    final waterRange = isMale
        ? '${BiaConstants.maleWaterLowMax.toStringAsFixed(0)}–${BiaConstants.maleWaterNormalMax.toStringAsFixed(0)}%'
        : '${BiaConstants.femaleWaterLowMax.toStringAsFixed(0)}–${BiaConstants.femaleWaterNormalMax.toStringAsFixed(0)}%';

    final bmiStatus = calculator.evaluateNorm(MetricType.bmi, metrics.bmi, user);
    final fatStatus = calculator.evaluateNorm(
      MetricType.bodyFatPct,
      metrics.bodyFatPct,
      user,
    );
    final muscleStatus = calculator.evaluateNorm(
      MetricType.muscleMassKg,
      metrics.muscleMassKg,
      user,
    );
    final waterStatus = calculator.evaluateNorm(
      MetricType.waterPct,
      metrics.waterPct,
      user,
    );
    final visceralStatus = calculator.evaluateNorm(
      MetricType.visceralFat,
      metrics.visceralFat,
      user,
    );
    final boneStatus = calculator.evaluateNorm(
      MetricType.boneMassKg,
      metrics.boneMassKg,
      user,
    );
    final bmrStatus = calculator.evaluateNorm(
      MetricType.bmrKcal,
      metrics.bmrKcal,
      user,
    );

    final localeTag = Localizations.localeOf(context).toLanguageTag();
    final localTime = latest.raw.timestamp.toLocal();
    final hh = localTime.hour.toString().padLeft(2, '0');
    final mm = localTime.minute.toString().padLeft(2, '0');
    final now = DateTime.now();
    final isToday = localTime.year == now.year &&
        localTime.month == now.month &&
        localTime.day == now.day;
    final timestampLabel = isToday
        ? '${l10n.todayTag}, $hh:$mm'
        : DateLocaleUtils.formatDateForLocale(localTime, localeTag);

    final diffToGoal =
        settings.displayWeight(latest.raw.weightKg - user.targetWeightKg);
    final diffText =
        '${diffToGoal >= 0 ? '+' : ''}${diffToGoal.toStringAsFixed(1)} ${settings.weightUnitLabel} ${l10n.vsGoal} (${settings.formatWeight(user.targetWeightKg)})';

    final hasDelta = delta7d != null;
    final deltaStatus = delta7d != null && delta7d! <= 0
        ? NormStatus.normal
        : NormStatus.high;
    final deltaBg = hasDelta
        ? AppTheme.containerColorForNormScheme(deltaStatus, colorScheme)
        : colorScheme.surfaceContainerHigh;
    final deltaFg = hasDelta
        ? AppTheme.onContainerColorForNormScheme(deltaStatus, colorScheme)
        : colorScheme.onSurfaceVariant;

    final spectrumPos = (0.5 +
            ((latest.raw.weightKg - user.targetWeightKg).clamp(-20.0, 20.0) /
                44.0))
        .clamp(0.06, 0.94);

    final vitalTiles = <Widget>[
      MetricGaugeCard(
        key: const ValueKey<String>('metric_card_bmi'),
        variant: MetricCardVariant.vitalTile,
        customIcon: AppIconGlyph.bmi,
        label: l10n.metricBmi,
        valueText: metrics.bmi.toStringAsFixed(1),
        status: bmiStatus,
        normalizedProgress: (metrics.bmi - 12.0) / 28.0,
        normRangeText:
            '${BiaConstants.bmiUnderweightMax.toStringAsFixed(1)}–${BiaConstants.bmiNormalMax.toStringAsFixed(1)}',
        detailText: l10n.isRu
            ? 'Индекс массы тела относительно роста (WHO).'
            : 'Weight-to-height ratio (WHO range).',
      ),
      MetricGaugeCard(
        key: const ValueKey<String>('metric_card_visceral_fat'),
        variant: MetricCardVariant.vitalTile,
        customIcon: AppIconGlyph.visceralFat,
        label: l10n.metricVisceralFat,
        valueText: metrics.visceralFat.toStringAsFixed(0),
        status: visceralStatus,
        normalizedProgress: metrics.visceralFat / 30.0,
        normRangeText:
            '1–${BiaConstants.visceralFatNormalMax.toStringAsFixed(0)}',
        detailText: l10n.isRu
            ? 'Индекс жира вокруг внутренних органов (1–50).'
            : 'Abdominal fat index surrounding organs (1–50).',
        isEstimated: isWeightOnly,
      ),
      MetricGaugeCard(
        key: const ValueKey<String>('metric_card_bmr'),
        variant: MetricCardVariant.vitalTile,
        customIcon: AppIconGlyph.bmr,
        label: l10n.metricBmr,
        valueText: '${metrics.bmrKcal.toStringAsFixed(0)} kcal',
        status: bmrStatus,
        normalizedProgress: (metrics.bmrKcal - 800.0) / 2200.0,
        normRangeText: 'Mifflin–St Jeor',
        detailText: l10n.isRu
            ? 'Базовый расход энергии в покое за сутки.'
            : 'Resting daily calorie expenditure.',
        isEstimated: isWeightOnly,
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
        final columns = width >= 900 ? 4 : (width >= 300 ? 2 : 1);
        const horizontalPadding = 16.0;
        const gap = 12.0;
        final tileWidth =
            (width - horizontalPadding * 2 - (columns - 1) * gap) / columns;

        return SingleChildScrollView(
          padding: EdgeInsets.only(
            bottom: MediaQuery.paddingOf(context).bottom + 94,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              // FULL-BLEED ATMOSPHERIC HORIZON HERO (M3 Expressive gradient)
              HorizonStageHeader(
                accentColor: colorScheme.primary,
                secondaryAccentColor: colorScheme.tertiary,
                glowAlignment: const Alignment(0.85, 0.3),
                reducedMotion: reducedMotion,
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    // Top floating editorial header + glass controls
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              Text(
                                l10n.navDashboard,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context)
                                    .textTheme
                                    .headlineMedium
                                    ?.copyWith(
                                      fontSize: 27,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: -0.7,
                                      color: colorScheme.onSurface,
                                    ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                timestampLabel,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context)
                                    .textTheme
                                    .labelMedium
                                    ?.copyWith(
                                      color: colorScheme.onSurface
                                          .withValues(alpha: 0.65),
                                    ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 6),
                        HorizonGlassButton(
                          key: const ValueKey<String>('dashboard_history_btn'),
                          tooltip: l10n.historyTitle,
                          customIcon: AppIconGlyph.history,
                          onPressed: () =>
                              showMeasurementHistorySheet(context, ref),
                        ),
                        const SizedBox(width: 6),
                        HorizonGlassButton(
                          key: const ValueKey<String>(
                            'dashboard_manual_add_btn',
                          ),
                          tooltip: l10n.addManualWeighIn,
                          customIcon: AppIconGlyph.add,
                          onPressed: () => showManualWeighInDialog(
                            context,
                            ref,
                            user: user,
                          ),
                        ),
                        if (users.isNotEmpty) ...<Widget>[
                          const SizedBox(width: 6),
                          PopupMenuButton<int>(
                            tooltip: 'Switch Profile',
                            onSelected: (userId) {
                              ref
                                  .read(selectedUserIdProvider.notifier)
                                  .selectUser(userId);
                            },
                            itemBuilder: (context) => <PopupMenuEntry<int>>[
                              for (final u in users)
                                PopupMenuItem<int>(
                                  value: u.id,
                                  child: Row(
                                    children: <Widget>[
                                      UserAvatar(
                                        name: u.name,
                                        avatarPath: u.avatarPath,
                                        size: 26,
                                        isSelected: u.id == user.id,
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(child: Text(u.name)),
                                      if (u.id == user.id)
                                        Icon(
                                          Icons.check_rounded,
                                          size: 16,
                                          color: colorScheme.primary,
                                        ),
                                    ],
                                  ),
                                ),
                            ],
                            child: UserAvatar(
                              name: user.name,
                              avatarPath: user.avatarPath,
                              size: 38,
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 22),
                    // Giant unboxed weight + 7-day delta pill
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: <Widget>[
                        Expanded(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Text(
                              settings.formatWeight(latest.raw.weightKg),
                              style: Theme.of(context)
                                  .textTheme
                                  .displayLarge
                                  ?.copyWith(
                                    fontSize: 60,
                                    height: 1.0,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: -2.0,
                                    color: colorScheme.onSurface,
                                    fontFeatures: const <FontFeature>[
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                              maxLines: 1,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: deltaBg,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            deltaText,
                            key: const ValueKey<String>('dashboard_7d_delta'),
                            style: Theme.of(context)
                                .textTheme
                                .labelMedium
                                ?.copyWith(
                                  color: deltaFg,
                                  fontWeight: FontWeight.w800,
                                  fontFeatures: const <FontFeature>[
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      diffText,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: colorScheme.onSurface
                                .withValues(alpha: isDark ? 0.8 : 0.72),
                            fontWeight: FontWeight.w600,
                            fontFeatures: const <FontFeature>[
                              FontFeature.tabularFigures(),
                            ],
                          ),
                    ),
                    const SizedBox(height: 14),
                    HorizonSpectrumBar(
                      value: spectrumPos,
                      activeColor: colorScheme.primary,
                      reducedMotion: reducedMotion,
                    ),
                    if (isWeightOnly) ...<Widget>[
                      const SizedBox(height: 10),
                      Chip(
                        visualDensity: VisualDensity.compact,
                        avatar: Icon(
                          Icons.info_outline_rounded,
                          size: 16,
                          color: colorScheme.onSurface,
                        ),
                        label: Text(l10n.weightOnlyEstimated),
                      ),
                    ],
                  ],
                ),
              ),

              // PROPORTIONAL BODY COMPOSITION STAGE BARS (The Outsiders Tile 1)
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: horizontalPadding,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    HorizonSectionLabel(
                      title: l10n.isRu ? 'Состав тела' : 'Body Composition',
                      subtitle: l10n.isRu
                          ? 'Нажмите на показатель для нормы'
                          : 'Tap any stage for target range',
                    ),
                    const SizedBox(height: 10),
                    HorizonPanel(
                      borderRadius: 24,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      child: Column(
                        children: <Widget>[
                          MetricGaugeCard(
                            key: const ValueKey<String>('metric_card_body_fat'),
                            variant: MetricCardVariant.stageRow,
                            customIcon: AppIconGlyph.bodyFat,
                            label: l10n.metricBodyFat,
                            valueText:
                                '${metrics.bodyFatPct.toStringAsFixed(1)}%',
                            status: fatStatus,
                            normalizedProgress: metrics.bodyFatPct / 45.0,
                            normRangeText: bodyFatRange,
                            detailText: l10n.isRu
                                ? 'Доля жировой ткани в общем весе тела.'
                                : 'Share of body weight from fat tissue.',
                            isEstimated: isWeightOnly,
                          ),
                          Divider(
                            color: colorScheme.outlineVariant
                                .withValues(alpha: 0.45),
                          ),
                          MetricGaugeCard(
                            key: const ValueKey<String>('metric_card_muscle'),
                            variant: MetricCardVariant.stageRow,
                            customIcon: AppIconGlyph.muscle,
                            label: l10n.metricMuscleMass,
                            valueText:
                                settings.formatWeight(metrics.muscleMassKg),
                            status: muscleStatus,
                            normalizedProgress: latest.raw.weightKg > 0
                                ? metrics.muscleMassKg / latest.raw.weightKg
                                : 0.5,
                            normRangeText: isMale ? '40–50%+' : '31–42%+',
                            detailText: l10n.isRu
                                ? 'Ориентировочная масса скелетных мышц.'
                                : 'Estimated skeletal muscle mass.',
                            isEstimated: isWeightOnly,
                          ),
                          Divider(
                            color: colorScheme.outlineVariant
                                .withValues(alpha: 0.45),
                          ),
                          MetricGaugeCard(
                            key: const ValueKey<String>('metric_card_water'),
                            variant: MetricCardVariant.stageRow,
                            customIcon: AppIconGlyph.water,
                            label: l10n.metricWater,
                            valueText:
                                '${metrics.waterPct.toStringAsFixed(1)}%',
                            status: waterStatus,
                            normalizedProgress: metrics.waterPct / 80.0,
                            normRangeText: waterRange,
                            detailText: l10n.isRu
                                ? 'Общее содержание воды в организме.'
                                : 'Total body water percentage.',
                            isEstimated: isWeightOnly,
                          ),
                          Divider(
                            color: colorScheme.outlineVariant
                                .withValues(alpha: 0.45),
                          ),
                          MetricGaugeCard(
                            key: const ValueKey<String>(
                              'metric_card_bone_mass',
                            ),
                            variant: MetricCardVariant.stageRow,
                            customIcon: AppIconGlyph.bone,
                            label: l10n.metricBoneMass,
                            valueText:
                                settings.formatWeight(metrics.boneMassKg),
                            status: boneStatus,
                            normalizedProgress: metrics.boneMassKg / 5.0,
                            normRangeText: isMale ? '2.5–3.7 kg' : '1.8–2.8 kg',
                            detailText: l10n.isRu
                                ? 'Расчётная масса минеральной ткани костей.'
                                : 'Estimated bone mineral mass.',
                            isEstimated: isWeightOnly,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),

                    // EDITORIAL KEY VITALS 2-COLUMN GRID (The Outsiders Tile 6)
                    HorizonSectionLabel(
                      title: l10n.isRu ? 'Ключевые показатели' : 'Key Vitals',
                      subtitle: l10n.isRu
                          ? 'Метаболизм и активность'
                          : 'Metabolic & Daily Activity',
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: gap,
                      runSpacing: gap,
                      children: <Widget>[
                        for (final tile in vitalTiles)
                          SizedBox(
                            width: tileWidth > 120
                                ? tileWidth
                                : width - horizontalPadding * 2,
                            child: tile,
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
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

    final badgeText = sleepHours != null
        ? '${sleepHours!.toStringAsFixed(1)}${l10n.isRu ? 'ч' : 'h'}'
        : l10n.todayTag;
    final valueText = hasAny
        ? (steps != null && steps! > 0 ? '$steps' : '--')
        : l10n.connectHcHint;
    final accentColor = AppTheme.colorForNormScheme(NormStatus.low, colorScheme);

    return HorizonPanel(
      key: const ValueKey<String>('dashboard_today_activity_card'),
      borderRadius: 20,
      padding: const EdgeInsets.all(15),
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 102),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Row(
              children: <Widget>[
                AppIcon(
                  AppIconGlyph.activity,
                  size: 16,
                  color: colorScheme.onSurfaceVariant,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    l10n.metricTodayActivity,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                valueText,
                style: (hasAny
                        ? Theme.of(context).textTheme.headlineSmall
                        : Theme.of(context).textTheme.titleMedium)
                    ?.copyWith(
                      fontSize: hasAny ? 24 : 16,
                      fontWeight: FontWeight.w800,
                      color: hasAny
                          ? colorScheme.onSurface
                          : colorScheme.onSurfaceVariant,
                      fontFeatures: const <FontFeature>[
                        FontFeature.tabularFigures(),
                      ],
                    ),
                maxLines: 1,
              ),
            ),
            const SizedBox(height: 10),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Container(
                  width: 7,
                  height: 7,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: accentColor,
                  ),
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    badgeText.toUpperCase(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          fontSize: 10.5,
                          letterSpacing: 0.5,
                          color: accentColor,
                          fontWeight: FontWeight.w800,
                          fontFeatures: const <FontFeature>[
                            FontFeature.tabularFigures(),
                          ],
                        ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
