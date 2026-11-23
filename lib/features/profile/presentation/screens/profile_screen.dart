// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/domain/entities/enums.dart';
import '../../../../core/domain/entities/user_profile.dart';
import '../../../../core/domain/providers/core_providers.dart';
import '../../../../core/utils/date_locale_utils.dart';
import '../providers/user_providers.dart';

/// User profile management and active user switcher screen.
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final usersAsync = ref.watch(usersStreamProvider);
    final activeUserAsync = ref.watch(activeUserProvider);
    final activeUser = activeUserAsync.asData?.value;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile'),
        actions: <Widget>[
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
            padding: const EdgeInsets.all(16),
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
                    'All Profiles (${users.length})',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  FilledButton.tonalIcon(
                    onPressed: () => _showProfileFormDialog(context, ref),
                    icon: const Icon(Icons.add),
                    label: const Text('Add Profile'),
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
    final heightCm = double.parse(_heightController.text.trim());
    final targetWeightKg = double.parse(_targetWeightController.text.trim());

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
                segments: const <ButtonSegment<Gender>>[
                  ButtonSegment<Gender>(
                    value: Gender.male,
                    label: Text('Male'),
                    icon: Icon(Icons.male),
                  ),
                  ButtonSegment<Gender>(
                    value: Gender.female,
                    label: Text('Female'),
                    icon: Icon(Icons.female),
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
                  final parsed = double.tryParse(value?.trim() ?? '');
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
                  final parsed = double.tryParse(value?.trim() ?? '');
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
