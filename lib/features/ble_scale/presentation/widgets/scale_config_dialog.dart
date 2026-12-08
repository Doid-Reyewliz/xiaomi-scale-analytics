// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/domain/entities/scale_config.dart';
import '../../../../core/domain/providers/core_providers.dart';

/// Opens the Xiaomi S400 / S200 scale bindkey configuration dialog.
Future<bool?> showScaleConfigDialog(
  BuildContext context,
  WidgetRef ref, {
  String? suggestedMac,
}) {
  return showDialog<bool>(
    context: context,
    builder: (_) => _ScaleConfigDialog(suggestedMac: suggestedMac),
  );
}

class _ScaleConfigDialog extends ConsumerStatefulWidget {
  const _ScaleConfigDialog({this.suggestedMac});

  final String? suggestedMac;

  @override
  ConsumerState<_ScaleConfigDialog> createState() => _ScaleConfigDialogState();
}

class _ScaleConfigDialogState extends ConsumerState<_ScaleConfigDialog> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _labelController;
  late final TextEditingController _macController;
  late final TextEditingController _bindkeyController;

  int? _editingId;
  bool _isSaving = false;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    _labelController = TextEditingController(text: 'Xiaomi Scale S400');
    _macController = TextEditingController(
      text: ScaleConfig.normalizeMacAddress(widget.suggestedMac) ?? '',
    );
    _bindkeyController = TextEditingController();

    final existing = ref.read(scaleConfigsProvider).asData?.value;
    if (existing != null && existing.isNotEmpty) {
      if (widget.suggestedMac != null) {
        final normSuggested =
            ScaleConfig.normalizeMacAddress(widget.suggestedMac);
        ScaleConfig? match;
        for (final c in existing) {
          if (ScaleConfig.normalizeMacAddress(c.macAddress) == normSuggested) {
            match = c;
            break;
          }
        }
        if (match != null) {
          _loadIntoForm(match);
        }
      } else {
        _loadIntoForm(existing.first);
      }
    }
  }

  void _loadIntoForm(ScaleConfig config) {
    _editingId = config.id;
    _labelController.text = config.label;
    _macController.text = config.macAddress ?? '';
    _bindkeyController.text = config.bindkeyHex;
    _errorText = null;
  }

  void _resetForNew() {
    setState(() {
      _editingId = null;
      _labelController.text = 'Xiaomi Scale S400';
      _macController.text =
          ScaleConfig.normalizeMacAddress(widget.suggestedMac) ?? '';
      _bindkeyController.clear();
      _errorText = null;
    });
  }

  @override
  void dispose() {
    _labelController.dispose();
    _macController.dispose();
    _bindkeyController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    setState(() {
      _isSaving = true;
      _errorText = null;
    });

    try {
      final config = ScaleConfig(
        id: _editingId,
        label: _labelController.text.trim().isEmpty
            ? 'Xiaomi Scale S400'
            : _labelController.text.trim(),
        macAddress: ScaleConfig.normalizeMacAddress(_macController.text),
        bindkeyHex: ScaleConfig.normalizeBindkeyHex(_bindkeyController.text),
        updatedAt: DateTime.now().toUtc(),
      );

      await ref.read(scaleConfigRepositoryProvider).upsertConfig(config);
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorText = 'Failed to save bindkey: $e';
        _isSaving = false;
      });
    }
  }

  Future<void> _deleteConfig(ScaleConfig config) async {
    final id = config.id;
    if (id == null) return;
    try {
      await ref.read(scaleConfigRepositoryProvider).deleteConfig(id);
      if (!mounted) return;
      if (_editingId == id) {
        _resetForNew();
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorText = 'Failed to delete scale config: $e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final configs =
        ref.watch(scaleConfigsProvider).asData?.value ?? const <ScaleConfig>[];
    final colorScheme = Theme.of(context).colorScheme;

    return AlertDialog(
      title: const Text('Scale Setup & BLE Bindkey'),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Text(
                'Xiaomi S400 / S200 scales broadcast encrypted MiBeacon packets (0xFE95). Enter your 32-character hex BLE bindkey to decrypt readings.',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
              ),
              if (configs.isNotEmpty) ...<Widget>[
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: <Widget>[
                    Text(
                      'Saved Scales (${configs.length})',
                      style: Theme.of(context).textTheme.labelLarge,
                    ),
                    TextButton.icon(
                      key: const ValueKey<String>('scale_add_new_btn'),
                      onPressed: _isSaving ? null : _resetForNew,
                      icon: const Icon(Icons.add, size: 18),
                      label: const Text('New'),
                    ),
                  ],
                ),
                for (final cfg in configs)
                  Card(
                    margin: const EdgeInsets.only(bottom: 6),
                    child: ListTile(
                      dense: true,
                      title: Text(cfg.label),
                      subtitle: Text(
                        '${cfg.macAddress ?? 'Any MAC'} • ${_maskBindkey(cfg.bindkeyHex)}',
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          IconButton(
                            tooltip: 'Edit ${cfg.label}',
                            icon: const Icon(Icons.edit_outlined, size: 20),
                            onPressed: _isSaving
                                ? null
                                : () => setState(() => _loadIntoForm(cfg)),
                          ),
                          IconButton(
                            tooltip: 'Delete ${cfg.label}',
                            icon: const Icon(Icons.delete_outline, size: 20),
                            onPressed:
                                _isSaving ? null : () => _deleteConfig(cfg),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
              const SizedBox(height: 12),
              Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    TextFormField(
                      key: const ValueKey<String>('scale_label_field'),
                      controller: _labelController,
                      decoration: const InputDecoration(
                        labelText: 'Scale Label',
                        hintText: 'Xiaomi Scale S400',
                      ),
                      textInputAction: TextInputAction.next,
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Scale label is required';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 10),
                    TextFormField(
                      key: const ValueKey<String>('scale_mac_field'),
                      controller: _macController,
                      decoration: const InputDecoration(
                        labelText: 'MAC Address (Optional)',
                        hintText: 'XX:XX:XX:XX:XX:XX',
                      ),
                      textCapitalization: TextCapitalization.characters,
                      textInputAction: TextInputAction.next,
                      validator: (value) {
                        if (!ScaleConfig.isValidOptionalMacAddress(value)) {
                          return 'Enter valid MAC (XX:XX:XX:XX:XX:XX) or leave blank';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 10),
                    TextFormField(
                      key: const ValueKey<String>('scale_bindkey_field'),
                      controller: _bindkeyController,
                      decoration: const InputDecoration(
                        labelText: 'BLE Bindkey (32 hex chars)',
                        hintText: 'e.g. 0728974d657a4b60964c1b1677f35f7c',
                      ),
                      autocorrect: false,
                      enableSuggestions: false,
                      validator: (value) {
                        if (value == null ||
                            !ScaleConfig.isValidBindkeyHex(value)) {
                          return 'Bindkey must be 32 hexadecimal characters';
                        }
                        return null;
                      },
                    ),
                  ],
                ),
              ),
              if (_errorText != null) ...<Widget>[
                const SizedBox(height: 8),
                Text(
                  _errorText!,
                  style: TextStyle(color: colorScheme.error),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: <Widget>[
        TextButton(
          key: const ValueKey<String>('scale_close_button'),
          onPressed: _isSaving ? null : () => Navigator.of(context).pop(false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          key: const ValueKey<String>('scale_save_button'),
          onPressed: _isSaving ? null : _save,
          child: Text(_editingId == null ? 'Save Bindkey' : 'Update Bindkey'),
        ),
      ],
    );
  }

  static String _maskBindkey(String key) {
    if (key.length < 8) return '****';
    return '${key.substring(0, 4)}…${key.substring(key.length - 4)}';
  }
}
