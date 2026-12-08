// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/domain/entities/app_settings.dart';
import '../../../../core/domain/entities/enums.dart';
import '../../../../core/domain/entities/user_profile.dart';
import '../../../../core/domain/providers/core_providers.dart';
import '../../../../core/l10n/app_localizations.dart';
import '../../../../core/utils/date_locale_utils.dart';
import '../../../analytics/presentation/providers/analytics_providers.dart';
import '../../../ble_scale/presentation/widgets/scale_config_dialog.dart';
import '../../../dashboard/presentation/providers/dashboard_providers.dart';
import '../../../reporting/presentation/providers/export_providers.dart';
import '../providers/user_providers.dart';

/// User profile management and active user switcher screen.
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final usersAsync = ref.watch(usersStreamProvider);
    final activeUserAsync = ref.watch(activeUserProvider);
    final activeUser = activeUserAsync.asData?.value;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.navProfile),
        actions: <Widget>[
          IconButton(
            key: const ValueKey<String>('profile_scale_setup_btn'),
            tooltip: 'Scale Setup / Bindkey',
            icon: const Icon(Icons.vpn_key_outlined),
            onPressed: () => showScaleConfigDialog(context, ref),
          ),
          IconButton(
            tooltip: 'Add Profile',
            icon: const Icon(Icons.person_add_alt_1),
            onPressed: () => _showProfileFormDialog(context, ref),
          ),
        ],
      ),
      body: usersAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              'Failed to load profiles: $error',
              textAlign: TextAlign.center,
            ),
          ),
        ),
        data: (users) {
          if (users.isEmpty) {
            return _EmptyProfilesView(
              onAddProfile: () => _showProfileFormDialog(context, ref),
            );
          }

          return ListView(
            padding: EdgeInsets.fromLTRB(
              16,
              16,
              16,
              MediaQuery.paddingOf(context).bottom + 24,
            ),
            children: <Widget>[
              if (activeUser != null) ...<Widget>[
                _ActiveProfileBanner(
                  user: activeUser,
                  onEdit: () => _showProfileFormDialog(
                    context,
                    ref,
                    existing: activeUser,
                  ),
                ),
                const SizedBox(height: 20),
              ],
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 12,
                runSpacing: 8,
                children: <Widget>[
                  Text(
                    l10n.allProfilesCount(users.length),
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  FilledButton.tonalIcon(
                    onPressed: () => _showProfileFormDialog(context, ref),
                    icon: const Icon(Icons.add),
                    label: Text(l10n.addProfile),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              for (final user in users)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _ProfileTile(
                    user: user,
                    isSelected: activeUser?.id == user.id,
                    onSelect: () {
                      ref
                          .read(selectedUserIdProvider.notifier)
                          .selectUser(user.id);
                    },
                    onEdit: () => _showProfileFormDialog(
                      context,
                      ref,
                      existing: user,
                    ),
                  ),
                ),
              const SizedBox(height: 12),
              const _AppSettingsCard(),
            ],
          );
        },
      ),
    );
  }

  Future<void> _showProfileFormDialog(
    BuildContext context,
    WidgetRef ref, {
    UserProfile? existing,
  }) async {
    final result = await showDialog<UserProfile>(
      context: context,
      builder: (dialogContext) => _ProfileFormDialog(existing: existing),
    );
    if (result == null || !context.mounted) return;

    try {
      final savedId = await ref.read(userRepositoryProvider).upsertUser(result);
      if (!context.mounted) return;
      ref.read(selectedUserIdProvider.notifier).selectUser(savedId);

      final biometricsChanged = existing != null &&
          (existing.heightCm != result.heightCm ||
              existing.gender != result.gender ||
              existing.birthdate != result.birthdate);

      if (biometricsChanged && context.mounted) {
        final l10n = AppLocalizations.of(context);
        final recalc = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: Text(l10n.recalculatePromptTitle),
            content: Text(l10n.recalculatePromptBody),
            actions: <Widget>[
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(false),
                child: Text(l10n.cancel),
              ),
              FilledButton(
                onPressed: () => Navigator.of(ctx).pop(true),
                child: Text(l10n.recalculateHistory),
              ),
            ],
          ),
        );
        if (recalc == true && context.mounted) {
          final count = await ref
              .read(processMeasurementUseCaseProvider)
              .recalculateUserHistory(savedId);
          ref.invalidate(latestMeasurementProvider);
          ref.invalidate(sevenDayDeltaProvider);
          ref.invalidate(analyticsDataProvider);
          ref.invalidate(exportPreviewProvider);
          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Recalculated $count measurement(s) for "${result.name}"'),
              ),
            );
          }
          return;
        }
      }

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              existing == null
                  ? 'Profile "${result.name}" created'
                  : 'Profile "${result.name}" updated',
            ),
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to save profile: $e')),
        );
      }
    }
  }
}

class _AppSettingsCard extends ConsumerWidget {
  const _AppSettingsCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings =
        ref.watch(appSettingsProvider).asData?.value ?? AppSettingsData.defaults;
    final repo = ref.read(appSettingsRepositoryProvider);
    final l10n = AppLocalizations.of(context);

    return Card(
      key: const ValueKey<String>('profile_app_settings_card'),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              l10n.appSettings,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 12),
            Text(
              l10n.themeLabel,
              style: Theme.of(context).textTheme.labelMedium,
            ),
            const SizedBox(height: 6),
            SegmentedButton<ThemeMode>(
              showSelectedIcon: false,
              segments: <ButtonSegment<ThemeMode>>[
                ButtonSegment<ThemeMode>(
                  value: ThemeMode.system,
                  label: Text(l10n.themeSystem, maxLines: 1, softWrap: false),
                ),
                ButtonSegment<ThemeMode>(
                  value: ThemeMode.light,
                  label: Text(l10n.themeLight, maxLines: 1, softWrap: false),
                ),
                ButtonSegment<ThemeMode>(
                  value: ThemeMode.dark,
                  label: Text(l10n.themeDark, maxLines: 1, softWrap: false),
                ),
              ],
              selected: <ThemeMode>{settings.themeMode},
              onSelectionChanged: (sel) {
                if (sel.isNotEmpty) {
                  repo.setThemeMode(sel.first);
                }
              },
            ),
            const SizedBox(height: 12),
            Row(
              children: <Widget>[
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        l10n.unitsLabel,
                        style: Theme.of(context).textTheme.labelMedium,
                      ),
                      const SizedBox(height: 6),
                      SegmentedButton<String>(
                        showSelectedIcon: false,
                        segments: const <ButtonSegment<String>>[
                          ButtonSegment<String>(value: 'kg', label: Text('kg')),
                          ButtonSegment<String>(value: 'lb', label: Text('lb')),
                        ],
                        selected: <String>{settings.weightUnit},
                        onSelectionChanged: (sel) {
                          if (sel.isNotEmpty) {
                            repo.setWeightUnit(sel.first);
                          }
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        l10n.languageLabel,
                        style: Theme.of(context).textTheme.labelMedium,
                      ),
                      const SizedBox(height: 6),
                      SegmentedButton<String>(
                        showSelectedIcon: false,
                        segments: const <ButtonSegment<String>>[
                          ButtonSegment<String>(
                            value: 'system',
                            label: Text('Auto'),
                          ),
                          ButtonSegment<String>(value: 'en', label: Text('EN')),
                          ButtonSegment<String>(value: 'ru', label: Text('RU')),
                        ],
                        selected: <String>{settings.localeCode},
                        onSelectionChanged: (sel) {
                          if (sel.isNotEmpty) {
                            repo.setLocaleCode(sel.first);
                          }
                        },
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(l10n.completionSound),
              value: settings.soundEnabled,
              onChanged: repo.setSoundEnabled,
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyProfilesView extends StatelessWidget {
  const _EmptyProfilesView({required this.onAddProfile});

  final VoidCallback onAddProfile;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(
              Icons.person_outline,
              size: 64,
              color: colorScheme.primary,
            ),
            const SizedBox(height: 16),
            Text(
              'No Profiles Yet',
              style: Theme.of(context).textTheme.headlineSmall,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              'Create a profile with your height, birthdate, and target weight to enable BIA body composition analytics.',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: onAddProfile,
              icon: const Icon(Icons.person_add),
              label: const Text('Add Profile'),
            ),
          ],
        ),
      ),
    );
  }
}

class _ActiveProfileBanner extends StatelessWidget {
  const _ActiveProfileBanner({
    required this.user,
    required this.onEdit,
  });

  final UserProfile user;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final age = DateLocaleUtils.calculateAgeYears(user.birthdate);

    return Card(
      color: colorScheme.primaryContainer.withValues(alpha: 0.45),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                CircleAvatar(
                  backgroundColor: colorScheme.primary,
                  foregroundColor: colorScheme.onPrimary,
                  child: Text(
                    user.name.isNotEmpty ? user.name[0].toUpperCase() : '?',
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        user.name,
                        style: Theme.of(context).textTheme.titleLarge,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        'Active Profile • ${user.gender == Gender.male ? 'Male' : 'Female'}, $age yrs',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Edit Profile',
                  onPressed: onEdit,
                  icon: const Icon(Icons.edit_outlined),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 12,
              runSpacing: 8,
              children: <Widget>[
                Chip(
                  avatar: const Icon(Icons.height, size: 16),
                  label: Text('${user.heightCm.toStringAsFixed(0)} cm'),
                ),
                Chip(
                  avatar: const Icon(Icons.flag_outlined, size: 16),
                  label: Text(
                    'Goal: ${user.targetWeightKg.toStringAsFixed(1)} kg',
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

class _ProfileTile extends StatelessWidget {
  const _ProfileTile({
    required this.user,
    required this.isSelected,
    required this.onSelect,
    required this.onEdit,
  });

  final UserProfile user;
  final bool isSelected;
  final VoidCallback onSelect;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final age = DateLocaleUtils.calculateAgeYears(user.birthdate);

    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: isSelected
              ? colorScheme.primary
              : colorScheme.outlineVariant.withValues(alpha: 0.6),
          width: isSelected ? 2 : 1,
        ),
      ),
      child: ListTile(
        onTap: onSelect,
        leading: Icon(
          isSelected ? Icons.radio_button_checked : Icons.radio_button_off,
          color: isSelected ? colorScheme.primary : colorScheme.outline,
        ),
        title: Text(user.name),
        subtitle: Text(
          '${user.gender == Gender.male ? 'Male' : 'Female'} • $age yrs • ${user.heightCm.toStringAsFixed(0)} cm • Goal ${user.targetWeightKg.toStringAsFixed(1)} kg',
        ),
        trailing: IconButton(
          tooltip: 'Edit ${user.name}',
          icon: const Icon(Icons.edit_outlined),
          onPressed: onEdit,
        ),
      ),
    );
  }
}

class _ProfileFormDialog extends StatefulWidget {
  const _ProfileFormDialog({this.existing});

  final UserProfile? existing;

  @override
  State<_ProfileFormDialog> createState() => _ProfileFormDialogState();
}

class _ProfileFormDialogState extends State<_ProfileFormDialog> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _heightController;
  late final TextEditingController _targetWeightController;
  late Gender _gender;
  late DateTime _birthdate;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    _nameController = TextEditingController(text: existing?.name ?? '');
    _heightController = TextEditingController(
      text: existing != null ? existing.heightCm.toStringAsFixed(0) : '',
    );
    _targetWeightController = TextEditingController(
      text: existing != null ? existing.targetWeightKg.toStringAsFixed(1) : '',
    );
    _gender = existing?.gender ?? Gender.male;
    _birthdate = existing?.birthdate ?? DateTime.utc(1995, 1, 1);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _heightController.dispose();
    _targetWeightController.dispose();
    super.dispose();
  }

  Future<void> _pickBirthdate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _birthdate.isAfter(now) ? DateTime(1995, 1, 1) : _birthdate,
      firstDate: DateTime(1920, 1, 1),
      lastDate: now,
    );
    if (!mounted) return;
    if (picked != null) {
      setState(() {
        _birthdate = DateTime.utc(picked.year, picked.month, picked.day);
      });
    }
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }
    final name = _nameController.text.trim();
    final heightCm = double.parse(
      _heightController.text.trim().replaceAll(',', '.'),
    );
    final targetWeightKg = double.parse(
      _targetWeightController.text.trim().replaceAll(',', '.'),
    );

    final profile = UserProfile(
      id: widget.existing?.id,
      name: name,
      gender: _gender,
      birthdate: _birthdate,
      heightCm: heightCm,
      targetWeightKg: targetWeightKg,
    );
    Navigator.of(context).pop(profile);
  }

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context).toLanguageTag();
    final formattedDob = DateLocaleUtils.formatDateForLocale(_birthdate, locale);

    return AlertDialog(
      title: Text(widget.existing == null ? 'Create Profile' : 'Edit Profile'),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              TextFormField(
                key: const ValueKey<String>('profile_name_field'),
                controller: _nameController,
                decoration: const InputDecoration(labelText: 'Name'),
                textInputAction: TextInputAction.next,
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Name is required';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              SegmentedButton<Gender>(
                showSelectedIcon: false,
                segments: const <ButtonSegment<Gender>>[
                  ButtonSegment<Gender>(
                    value: Gender.male,
                    label: Text('Male', maxLines: 1, softWrap: false),
                    icon: Icon(Icons.male, size: 18),
                  ),
                  ButtonSegment<Gender>(
                    value: Gender.female,
                    label: Text('Female', maxLines: 1, softWrap: false),
                    icon: Icon(Icons.female, size: 18),
                  ),
                ],
                selected: <Gender>{_gender},
                onSelectionChanged: (selection) {
                  if (selection.isNotEmpty) {
                    setState(() => _gender = selection.first);
                  }
                },
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: _pickBirthdate,
                icon: const Icon(Icons.cake_outlined),
                label: Text('Birthdate: $formattedDob'),
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const ValueKey<String>('profile_height_field'),
                controller: _heightController,
                decoration: const InputDecoration(
                  labelText: 'Height (cm)',
                  suffixText: 'cm',
                ),
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                validator: (value) {
                  final normalized = value?.trim().replaceAll(',', '.') ?? '';
                  final parsed = double.tryParse(normalized);
                  if (parsed == null ||
                      !parsed.isFinite ||
                      parsed < 50 ||
                      parsed > 250) {
                    return 'Enter valid height (50–250 cm)';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const ValueKey<String>('profile_target_weight_field'),
                controller: _targetWeightController,
                decoration: const InputDecoration(
                  labelText: 'Target Weight (kg)',
                  suffixText: 'kg',
                ),
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                validator: (value) {
                  final normalized = value?.trim().replaceAll(',', '.') ?? '';
                  final parsed = double.tryParse(normalized);
                  if (parsed == null ||
                      !parsed.isFinite ||
                      parsed < 20 ||
                      parsed > 300) {
                    return 'Enter valid weight (20–300 kg)';
                  }
                  return null;
                },
              ),
            ],
          ),
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          key: const ValueKey<String>('profile_save_button'),
          onPressed: _submit,
          child: const Text('Save'),
        ),
      ],
    );
  }
}
