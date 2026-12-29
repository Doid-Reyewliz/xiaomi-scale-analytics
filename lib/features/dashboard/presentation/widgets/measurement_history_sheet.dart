// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/domain/entities/app_settings.dart';
import '../../../../core/domain/entities/measurement.dart';
import '../../../../core/domain/entities/user_profile.dart';
import '../../../../core/domain/providers/core_providers.dart';
import '../../../../core/l10n/app_localizations.dart';
import '../../../../core/theme/horizon_widgets.dart';
import '../../../../core/utils/date_locale_utils.dart';
import '../../../analytics/presentation/providers/analytics_providers.dart';
import '../../../profile/presentation/providers/user_providers.dart';
import '../../../reporting/presentation/providers/export_providers.dart';
import '../providers/dashboard_providers.dart';

/// Opens a modal bottom sheet displaying the active user's measurement history
/// with Delete, Reassign Profile, and Manual Entry actions.
Future<void> showMeasurementHistorySheet(
  BuildContext context,
  WidgetRef ref,
) async {
  await showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => const _MeasurementHistorySheet(),
  );
}

/// Opens a dialog to manually log a weigh-in (weight, optional impedance, date/time).
Future<bool> showManualWeighInDialog(
  BuildContext context,
  WidgetRef ref, {
  required UserProfile user,
}) async {
  final saved = await showDialog<bool>(
    context: context,
    builder: (_) => _ManualWeighInDialog(user: user),
  );
  if (saved == true) {
    _invalidateMeasurementProviders(ref);
    return true;
  }
  return false;
}

void _invalidateMeasurementProviders(WidgetRef ref) {
  ref.invalidate(latestMeasurementProvider);
  ref.invalidate(sevenDayDeltaProvider);
  ref.invalidate(analyticsDataProvider);
  ref.invalidate(exportPreviewProvider);
}

class _MeasurementHistorySheet extends ConsumerStatefulWidget {
  const _MeasurementHistorySheet();

  @override
  ConsumerState<_MeasurementHistorySheet> createState() =>
      _MeasurementHistorySheetState();
}

class _MeasurementHistorySheetState
    extends ConsumerState<_MeasurementHistorySheet> {
  List<MeasurementWithMetrics>? _items;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final user = ref.read(activeUserProvider).asData?.value;
    if (user == null || user.id == null) {
      if (mounted) {
        setState(() {
          _items = const <MeasurementWithMetrics>[];
          _loading = false;
        });
      }
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final list = await ref
          .read(measurementRepositoryProvider)
          .getAllForUser(user.id!);
      if (!mounted) return;
      setState(() {
        _items = list;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = '$e';
        _loading = false;
      });
    }
  }

  Future<void> _deleteItem(MeasurementWithMetrics item, int userId) async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.deleteMeasurement),
        content: Text(l10n.deleteConfirmBody),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(l10n.delete),
          ),
        ],
      ),
    );
    if (confirmed != true || item.raw.id == null) return;
    await ref
        .read(processMeasurementUseCaseProvider)
        .deleteMeasurementAndRecalculate(
          measurementId: item.raw.id!,
          userId: userId,
        );
    _invalidateMeasurementProviders(ref);
    await _load();
  }

  Future<void> _reassignItem(
    MeasurementWithMetrics item,
    UserProfile currentUser,
    List<UserProfile> allUsers,
  ) async {
    final l10n = AppLocalizations.of(context);
    final others = allUsers.where((u) => u.id != currentUser.id).toList();
    if (others.isEmpty || item.raw.id == null) return;

    final target = await showDialog<UserProfile>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: Text(l10n.reassignProfile),
        children: <Widget>[
          for (final u in others)
            SimpleDialogOption(
              onPressed: () => Navigator.of(ctx).pop(u),
              child: ListTile(
                contentPadding: EdgeInsets.zero,
                leading: CircleAvatar(
                  child: Text(
                    u.name.isNotEmpty ? u.name[0].toUpperCase() : '?',
                  ),
                ),
                title: Text(u.name),
                subtitle: Text('${u.heightCm.toStringAsFixed(0)} cm'),
              ),
            ),
        ],
      ),
    );
    if (target == null || target.id == null) return;
    await ref
        .read(processMeasurementUseCaseProvider)
        .reassignMeasurementAndRecalculate(
          measurementId: item.raw.id!,
          fromUserId: currentUser.id!,
          toUserId: target.id!,
        );
    _invalidateMeasurementProviders(ref);
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final activeUser = ref.watch(activeUserProvider).asData?.value;
    final allUsers =
        ref.watch(usersStreamProvider).asData?.value ?? const <UserProfile>[];
    final settings =
        ref.watch(appSettingsProvider).asData?.value ?? AppSettingsData.defaults;
    final localeTag = Localizations.localeOf(context).toLanguageTag();

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.72,
      minChildSize: 0.45,
      maxChildSize: 0.94,
      builder: (context, scrollController) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      l10n.historyTitle,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                  if (activeUser != null)
                    FilledButton.tonalIcon(
                      key: const ValueKey<String>('history_add_manual_btn'),
                      onPressed: () async {
                        final saved = await showManualWeighInDialog(
                          context,
                          ref,
                          user: activeUser,
                        );
                        if (saved) {
                          await _load();
                        }
                      },
                      icon: const Icon(Icons.add, size: 18),
                      label: Text(l10n.manualWeighIn),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              if (_loading)
                const Expanded(
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (_error != null)
                Expanded(child: Center(child: Text(_error!)))
              else if (_items == null || _items!.isEmpty)
                Expanded(
                  child: Center(
                    child: Text(
                      l10n.noHistoryYet,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ),
                )
              else
                Expanded(
                  child: ListView.separated(
                    controller: scrollController,
                    itemCount: _items!.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final item = _items![index];
                      final metrics = item.metrics;
                      final ts = DateLocaleUtils.formatDateTimeForLocale(
                        item.raw.timestamp,
                        localeTag,
                      );
                      final detailParts = <String>[
                        ts,
                        if (metrics != null)
                          'BMI ${metrics.bmi.toStringAsFixed(1)} · Fat ${metrics.bodyFatPct.toStringAsFixed(1)}%',
                        if (item.raw.rawHex == 'MANUAL') 'Manual',
                      ];

                      return HorizonPanel(
                        borderRadius: 18,
                        padding: EdgeInsets.zero,
                        child: ListTile(
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 4,
                          ),
                          title: Text(
                            settings.formatWeight(item.raw.weightKg),
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(
                                  fontWeight: FontWeight.w700,
                                  fontFeatures: const <FontFeature>[
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                          ),
                          subtitle: Text(
                            detailParts.join('\n'),
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                          isThreeLine: metrics != null,
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              if (activeUser != null && allUsers.length > 1)
                                IconButton(
                                  tooltip: l10n.reassignProfile,
                                  icon: const Icon(
                                    Icons.swap_horiz_rounded,
                                    size: 20,
                                  ),
                                  onPressed: () => _reassignItem(
                                    item,
                                    activeUser,
                                    allUsers,
                                  ),
                                ),
                              if (activeUser?.id != null)
                                IconButton(
                                  tooltip: l10n.delete,
                                  icon: Icon(
                                    Icons.delete_outline_rounded,
                                    size: 20,
                                    color: Theme.of(context).colorScheme.error,
                                  ),
                                  onPressed: () =>
                                      _deleteItem(item, activeUser!.id!),
                                ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _ManualWeighInDialog extends ConsumerStatefulWidget {
  const _ManualWeighInDialog({required this.user});

  final UserProfile user;

  @override
  ConsumerState<_ManualWeighInDialog> createState() =>
      _ManualWeighInDialogState();
}

class _ManualWeighInDialogState extends ConsumerState<_ManualWeighInDialog> {
  final _formKey = GlobalKey<FormState>();
  final _weightController = TextEditingController();
  final _impedanceController = TextEditingController();
  DateTime _selectedDateTime = DateTime.now();
  bool _saving = false;

  @override
  void dispose() {
    _weightController.dispose();
    _impedanceController.dispose();
    super.dispose();
  }

  Future<void> _pickDateTime() async {
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: _selectedDateTime,
      firstDate: DateTime(2020, 1, 1),
      lastDate: DateTime.now().add(const Duration(days: 1)),
    );
    if (pickedDate == null || !mounted) return;
    final pickedTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_selectedDateTime),
    );
    if (!mounted) return;
    setState(() {
      _selectedDateTime = DateTime(
        pickedDate.year,
        pickedDate.month,
        pickedDate.day,
        pickedTime?.hour ?? _selectedDateTime.hour,
        pickedTime?.minute ?? _selectedDateTime.minute,
      );
    });
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate() || _saving) return;
    final settings =
        ref.read(appSettingsProvider).asData?.value ?? AppSettingsData.defaults;
    final rawVal = double.parse(
      _weightController.text.trim().replaceAll(',', '.'),
    );
    final weightKg = settings.usePounds ? rawVal / 2.2046226218 : rawVal;
    final impText = _impedanceController.text.trim();
    final impedance = impText.isEmpty ? null : int.tryParse(impText);

    setState(() => _saving = true);
    try {
      await ref.read(processMeasurementUseCaseProvider).execute(
        RawMeasurementData(
          userId: widget.user.id!,
          timestamp: _selectedDateTime.toUtc(),
          weightKg: weightKg,
          impedanceOhm: impedance,
          rawHex: 'MANUAL',
        ),
      );
      if (mounted) {
        Navigator.of(context).pop(true);
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to save: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final settings =
        ref.watch(appSettingsProvider).asData?.value ?? AppSettingsData.defaults;
    final localeTag = Localizations.localeOf(context).toLanguageTag();

    return AlertDialog(
      title: Text(l10n.addManualWeighIn),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              TextFormField(
                key: const ValueKey<String>('manual_weight_field'),
                controller: _weightController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: InputDecoration(
                  labelText: 'Weight (${settings.weightUnitLabel})',
                ),
                validator: (val) {
                  final parsed = double.tryParse(
                    (val ?? '').trim().replaceAll(',', '.'),
                  );
                  if (parsed == null || !parsed.isFinite || parsed <= 0) {
                    return 'Enter a valid positive weight';
                  }
                  final kg =
                      settings.usePounds ? parsed / 2.2046226218 : parsed;
                  if (kg < 5 || kg > 350) {
                    return 'Weight out of range (5–350 kg)';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const ValueKey<String>('manual_impedance_field'),
                controller: _impedanceController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Impedance Ω (Optional)',
                ),
                validator: (val) {
                  final trimmed = (val ?? '').trim();
                  if (trimmed.isEmpty) return null;
                  final parsed = int.tryParse(trimmed);
                  if (parsed == null || parsed < 100 || parsed > 1500) {
                    return 'Enter 100–1500 Ω or leave blank';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: _pickDateTime,
                icon: const Icon(Icons.schedule),
                label: Text(
                  DateLocaleUtils.formatDateTimeForLocale(
                    _selectedDateTime,
                    localeTag,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: _saving ? null : () => Navigator.of(context).pop(false),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          key: const ValueKey<String>('manual_save_button'),
          onPressed: _saving ? null : _save,
          child: Text(l10n.save),
        ),
      ],
    );
  }
}
