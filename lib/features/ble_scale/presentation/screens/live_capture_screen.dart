import 'dart:async';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/domain/entities/ble_scale_reading.dart';
import '../../../../core/domain/entities/enums.dart';
import '../../../../core/domain/entities/measurement.dart';
import '../../../../core/domain/providers/core_providers.dart';
import '../../../../core/domain/repositories/ble_scale_data_source.dart';
import '../../../../core/router/app_router.dart';
import '../../../profile/presentation/providers/user_providers.dart';
import '../../domain/scale_session_manager.dart';

/// Screen 1: Live BLE weigh-in capture, stabilization & BIA impedance status,
/// and automatic measurement persistence for the active user.
class LiveCaptureScreen extends ConsumerStatefulWidget {
  const LiveCaptureScreen({super.key});

  @override
  ConsumerState<LiveCaptureScreen> createState() => _LiveCaptureScreenState();
}

class _LiveCaptureScreenState extends ConsumerState<LiveCaptureScreen> {
  late final ScaleSessionManager _sessionManager;
  BleScaleDataSource? _dataSource;

  StreamSubscription<BleConnectionState>? _connectionSub;
  StreamSubscription<BleScaleReading>? _readingsSub;
  StreamSubscription<ScaleSessionState>? _sessionStateSub;
  StreamSubscription<BleScaleReading>? _liveSub;
  StreamSubscription<BleScaleReading>? _completedSub;

  BleConnectionState _connectionState = BleConnectionState.disconnected;
  ScaleSessionState _sessionState = ScaleSessionState.scanning;
  BleScaleReading? _latestReading;
  MeasurementWithMetrics? _savedMeasurement;
  String? _bleError;
  String? _saveNotice;
  bool _isSaving = false;
  Future<void> _saveQueue = Future<void>.value();
  bool _isScanRequested = false;
  int _scanEpoch = 0;

  @override
  void initState() {
    super.initState();
    _sessionManager = ScaleSessionManager();
    _attachSessionStreams();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _bindDataSource(ref.read(bleScaleDataSourceProvider));
      if (ref.read(activeRouteProvider) == '/live-capture') {
        unawaited(_startScan());
      }
    });
  }

  void _attachSessionStreams() {
    _sessionStateSub = _sessionManager.stateStream.listen((state) {
      if (!mounted) return;
      setState(() {
        _sessionState = state;
      });
    });

    _liveSub = _sessionManager.liveReadings.listen((reading) {
      if (!mounted) return;
      setState(() {
        _latestReading = reading;
        _bleError = null;
      });
    });

    _completedSub = _sessionManager.completedReadings.listen((reading) {
      if (!mounted) return;
      _saveQueue = _saveQueue
          .then((_) => _handleCompletedReading(reading))
          .catchError((Object _) {});
    });
  }

  void _bindDataSource(BleScaleDataSource dataSource) {
    if (identical(_dataSource, dataSource)) return;
    unawaited(_connectionSub?.cancel());
    unawaited(_readingsSub?.cancel());
    _dataSource = dataSource;

    _connectionSub = dataSource.connectionState.listen(
      (state) {
        if (!mounted) return;
        setState(() {
          _connectionState = state;
        });
      },
      onError: (Object error, StackTrace _) {
        if (!mounted) return;
        setState(() {
          _bleError = error.toString();
        });
      },
    );

    _readingsSub = dataSource.readings.listen(
      (reading) {
        if (!mounted) return;
        if (!reading.weightRemoved &&
            (!reading.weightKg.isFinite || reading.weightKg <= 0)) {
          return;
        }
        if (_bleError != null) {
          setState(() {
            _bleError = null;
          });
        }
        _sessionManager.processReading(reading);
      },
      onError: (Object error, StackTrace _) {
        if (!mounted) return;
        setState(() {
          _bleError = error.toString();
        });
      },
    );
  }

  Future<void> _startScan() async {
    final ds = _dataSource;
    if (ds == null) return;
    _isScanRequested = true;
    final epoch = ++_scanEpoch;
    try {
      await ds.startScan();
      if (!mounted || !_isScanRequested || epoch != _scanEpoch) {
        await ds.stopScan();
        return;
      }
      setState(() {
        _bleError = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _bleError = e.toString();
      });
    }
  }

  Future<void> _stopScan() async {
    _isScanRequested = false;
    _scanEpoch++;
    final ds = _dataSource;
    if (ds == null) return;
    try {
      await ds.stopScan();
    } catch (_) {
      // Ignore stop errors during teardown or idle state.
    }
  }

  Future<void> _handleCompletedReading(BleScaleReading reading) async {
    if (!reading.weightKg.isFinite || reading.weightKg <= 0) {
      return;
    }

    if (!mounted) return;
    final activeUserResult = () {
      try {
        return (
          disposed: false,
          user: ref.read(activeUserProvider).asData?.value,
        );
      } on StateError {
        return (disposed: true, user: null);
      }
    }();
    if (activeUserResult.disposed) return;
    final activeUser = activeUserResult.user;
    if (activeUser == null || activeUser.id == null) {
      if (!mounted) return;
      setState(() {
        _saveNotice =
            'Measurement captured, but no active profile exists. Create a profile to save.';
      });
      return;
    }

    setState(() {
      _isSaving = true;
      _saveNotice = null;
    });

    try {
      final rawImp = reading.impedanceOhm;
      final sanitizedImpedance = (rawImp == null ||
              rawImp == 0xFFFD ||
              rawImp < 100 ||
              rawImp > 1500)
          ? null
          : rawImp;

      final utcTs = reading.timestamp.toUtc();
      final sanitizedTimestamp =
          utcTs.year < 2020 ? DateTime.now().toUtc() : utcTs;

      final raw = RawMeasurementData(
        userId: activeUser.id!,
        timestamp: sanitizedTimestamp,
        weightKg: reading.weightKg,
        impedanceOhm: sanitizedImpedance,
        rawHex: reading.rawHex,
      );
      final useCaseResult = () {
        try {
          return (
            disposed: false,
            useCase: ref.read(processMeasurementUseCaseProvider),
          );
        } on StateError {
          return (disposed: true, useCase: null);
        }
      }();
      if (useCaseResult.disposed || useCaseResult.useCase == null) {
        return;
      }
      final saved = await useCaseResult.useCase!.execute(raw);
      if (!mounted) return;
      setState(() {
        _savedMeasurement = saved;
        _saveNotice = 'Saved for ${activeUser.name}';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _saveNotice = 'Could not save measurement: $e';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  @override
  void dispose() {
    unawaited(_connectionSub?.cancel());
    unawaited(_readingsSub?.cancel());
    unawaited(_sessionStateSub?.cancel());
    unawaited(_liveSub?.cancel());
    unawaited(_completedSub?.cancel());
    unawaited(_stopScan());
    unawaited(_sessionManager.dispose());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<String>(activeRouteProvider, (previous, next) {
      if (previous != '/live-capture' && next == '/live-capture') {
        _sessionManager.reset();
        unawaited(_startScan());
      } else if (previous == '/live-capture' && next != '/live-capture') {
        unawaited(_stopScan());
      }
    });

    final dataSource = ref.watch(bleScaleDataSourceProvider);
    if (!identical(_dataSource, dataSource)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _bindDataSource(dataSource);
        }
      });
    }

    final activeUser = ref.watch(activeUserProvider).asData?.value;
    final colorScheme = Theme.of(context).colorScheme;
    final reading = _latestReading;
    final isScanning = _connectionState == BleConnectionState.scanning ||
        _connectionState == BleConnectionState.connected;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Live Capture'),
        actions: <Widget>[
          if (activeUser != null)
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: Chip(
                avatar: const Icon(Icons.person, size: 16),
                label: Text(activeUser.name),
              ),
            ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                if (_bleError != null) ...<Widget>[
                  _ErrorBanner(message: _bleError!),
                  const SizedBox(height: 12),
                ],
                if (activeUser == null) ...<Widget>[
                  Card(
                    color: colorScheme.secondaryContainer.withValues(
                      alpha: 0.5,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 12,
                        runSpacing: 8,
                        children: <Widget>[
                          const Text(
                            'No active profile. Measurements will not be saved.',
                          ),
                          TextButton(
                            onPressed: () => context.go('/profile'),
                            child: const Text('Create Profile'),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
                _WeighingDialCard(
                  reading: reading,
                  sessionState: _sessionState,
                  connectionState: _connectionState,
                ),
                const SizedBox(height: 16),
                _StatusIndicatorsRow(
                  reading: reading,
                  sessionState: _sessionState,
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 12,
                  runSpacing: 8,
                  alignment: WrapAlignment.center,
                  children: <Widget>[
                    FilledButton.icon(
                      key: const ValueKey<String>('live_start_scan_btn'),
                      onPressed: isScanning ? null : _startScan,
                      icon: const Icon(Icons.bluetooth_searching),
                      label: const Text('Start Scan'),
                    ),
                    OutlinedButton.icon(
                      key: const ValueKey<String>('live_stop_scan_btn'),
                      onPressed: isScanning ? _stopScan : null,
                      icon: const Icon(Icons.stop_circle_outlined),
                      label: const Text('Stop Scan'),
                    ),
                  ],
                ),
                if (_isSaving || _saveNotice != null || _savedMeasurement != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 16),
                    child: _SavedSummaryCard(
                      isSaving: _isSaving,
                      notice: _saveNotice,
                      saved: _savedMeasurement,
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

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Card(
      color: colorScheme.errorContainer,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: <Widget>[
            Icon(Icons.error_outline, color: colorScheme.onErrorContainer),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'BLE Error: $message',
                style: TextStyle(color: colorScheme.onErrorContainer),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _WeighingDialCard extends StatelessWidget {
  const _WeighingDialCard({
    required this.reading,
    required this.sessionState,
    required this.connectionState,
  });

  final BleScaleReading? reading;
  final ScaleSessionState sessionState;
  final BleConnectionState connectionState;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final weightText =
        reading != null ? reading!.weightKg.toStringAsFixed(1) : '--.-';

    final isStabilized = reading?.isStabilized == true ||
        sessionState == ScaleSessionState.stabilized ||
        sessionState == ScaleSessionState.measuringImpedance ||
        sessionState == ScaleSessionState.completed;

    final ringColor = switch (sessionState) {
      ScaleSessionState.completed => Colors.green,
      ScaleSessionState.measuringImpedance => colorScheme.tertiary,
      ScaleSessionState.stabilized => colorScheme.primary,
      ScaleSessionState.weighing => colorScheme.primary.withValues(alpha: 0.7),
      ScaleSessionState.weightRemoved => colorScheme.outline,
      ScaleSessionState.scanning => colorScheme.outlineVariant,
    };

    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 16),
        child: Column(
          children: <Widget>[
            Text(
              _sessionLabel(sessionState, connectionState),
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
            ),
            const SizedBox(height: 20),
            AnimatedScale(
              scale: sessionState == ScaleSessionState.weighing ? 1.03 : 1.0,
              duration: const Duration(milliseconds: 220),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                width: 184,
                height: 184,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: ringColor,
                    width: isStabilized ? 8 : 5,
                  ),
                  color: colorScheme.surfaceContainerLow,
                ),
                alignment: Alignment.center,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text(
                      weightText,
                      key: const ValueKey<String>('live_weight_value'),
                      style: Theme.of(context).textTheme.displayMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: colorScheme.onSurface,
                          ),
                    ),
                    Text(
                      'kg',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                    ),
                  ],
                ),
              ),
            ),
            if (reading?.deviceName != null) ...<Widget>[
              const SizedBox(height: 12),
              Text(
                reading!.deviceName!,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  String _sessionLabel(
    ScaleSessionState session,
    BleConnectionState connection,
  ) {
    return switch (session) {
      ScaleSessionState.scanning =>
        connection == BleConnectionState.scanning
            ? 'Scanning for Xiaomi Scale...'
            : 'Ready to Scan',
      ScaleSessionState.weighing => 'Weighing...',
      ScaleSessionState.stabilized => 'Weight Stabilized',
      ScaleSessionState.measuringImpedance => 'Measuring BIA Impedance...',
      ScaleSessionState.completed => 'Measurement Complete',
      ScaleSessionState.weightRemoved => 'Step back on scale to weigh',
    };
  }
}

class _StatusIndicatorsRow extends StatelessWidget {
  const _StatusIndicatorsRow({
    required this.reading,
    required this.sessionState,
  });

  final BleScaleReading? reading;
  final ScaleSessionState sessionState;

  @override
  Widget build(BuildContext context) {
    final isStabilized = reading?.isStabilized == true ||
        sessionState == ScaleSessionState.stabilized ||
        sessionState == ScaleSessionState.measuringImpedance ||
        sessionState == ScaleSessionState.completed;

    final isMeasuringImpedance =
        sessionState == ScaleSessionState.measuringImpedance;
    final impedanceOhm = reading?.impedanceOhm;
    final hasImpedance =
        reading?.isImpedanceCompleted == true || impedanceOhm != null;

    return Wrap(
      spacing: 12,
      runSpacing: 8,
      alignment: WrapAlignment.center,
      children: <Widget>[
        Chip(
          avatar: Icon(
            isStabilized ? Icons.check_circle : Icons.hourglass_bottom,
            size: 18,
            color: isStabilized ? Colors.green : null,
          ),
          label: Text(isStabilized ? 'Stabilized' : 'Unstabilized'),
        ),
        Chip(
          avatar: Icon(
            hasImpedance
                ? Icons.bolt
                : (isMeasuringImpedance ? Icons.sensors : Icons.sensors_off),
            size: 18,
            color: hasImpedance ? Colors.teal : null,
          ),
          label: Text(
            hasImpedance
                ? 'Impedance: ${impedanceOhm ?? '--'} Ω'
                : (isMeasuringImpedance
                    ? 'Measuring Impedance'
                    : 'No Impedance'),
          ),
        ),
      ],
    );
  }
}

class _SavedSummaryCard extends StatelessWidget {
  const _SavedSummaryCard({
    required this.isSaving,
    required this.notice,
    required this.saved,
  });

  final bool isSaving;
  final String? notice;
  final MeasurementWithMetrics? saved;

  @override
  Widget build(BuildContext context) {
    final metrics = saved?.metrics;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            if (isSaving)
              const Text('Saving measurement...')
            else if (notice != null)
              Text(
                notice!,
                style: Theme.of(context).textTheme.titleSmall,
              ),
            if (metrics != null) ...<Widget>[
              const SizedBox(height: 8),
              Wrap(
                spacing: 16,
                runSpacing: 8,
                children: <Widget>[
                  Text('BMI: ${metrics.bmi.toStringAsFixed(1)}'),
                  Text('Body Fat: ${metrics.bodyFatPct.toStringAsFixed(1)}%'),
                  Text(
                    'Muscle Mass: ${metrics.muscleMassKg.toStringAsFixed(1)} kg',
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
