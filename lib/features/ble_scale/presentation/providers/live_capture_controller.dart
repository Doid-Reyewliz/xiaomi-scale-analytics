import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/domain/entities/app_settings.dart';
import '../../../../core/domain/entities/ble_scale_reading.dart';
import '../../../../core/domain/entities/enums.dart';
import '../../../../core/domain/entities/measurement.dart';
import '../../../../core/domain/entities/user_profile.dart';
import '../../../../core/domain/providers/core_providers.dart';
import '../../../../core/domain/repositories/ble_scale_data_source.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/router/app_router.dart';
import '../../../profile/presentation/providers/user_providers.dart';
import '../../domain/multi_user_matcher.dart';
import '../../domain/scale_session_manager.dart';

/// Immutable presentation state for [LiveCaptureScreen].
class LiveCaptureState {
  const LiveCaptureState({
    this.connectionState = BleConnectionState.disconnected,
    this.sessionState = ScaleSessionState.scanning,
    this.latestReading,
    this.savedMeasurement,
    this.bleError,
    this.saveNotice,
    this.isSaving = false,
    this.isScanRequested = false,
    this.pendingAmbiguousCandidates = const <UserProfile>[],
    this.pendingAmbiguousWeights = const <int, double>{},
  });

  final BleConnectionState connectionState;
  final ScaleSessionState sessionState;
  final BleScaleReading? latestReading;
  final MeasurementWithMetrics? savedMeasurement;
  final String? bleError;
  final String? saveNotice;
  final bool isSaving;
  final bool isScanRequested;
  final List<UserProfile> pendingAmbiguousCandidates;
  final Map<int, double> pendingAmbiguousWeights;

  bool get isScanning =>
      connectionState == BleConnectionState.scanning ||
      connectionState == BleConnectionState.connected;

  LiveCaptureState copyWith({
    BleConnectionState? connectionState,
    ScaleSessionState? sessionState,
    BleScaleReading? latestReading,
    bool clearLatestReading = false,
    MeasurementWithMetrics? savedMeasurement,
    bool clearSavedMeasurement = false,
    String? bleError,
    bool clearBleError = false,
    String? saveNotice,
    bool clearSaveNotice = false,
    bool? isSaving,
    bool? isScanRequested,
    List<UserProfile>? pendingAmbiguousCandidates,
    Map<int, double>? pendingAmbiguousWeights,
  }) {
    return LiveCaptureState(
      connectionState: connectionState ?? this.connectionState,
      sessionState: sessionState ?? this.sessionState,
      latestReading:
          clearLatestReading ? null : (latestReading ?? this.latestReading),
      savedMeasurement: clearSavedMeasurement
          ? null
          : (savedMeasurement ?? this.savedMeasurement),
      bleError: clearBleError ? null : (bleError ?? this.bleError),
      saveNotice: clearSaveNotice ? null : (saveNotice ?? this.saveNotice),
      isSaving: isSaving ?? this.isSaving,
      isScanRequested: isScanRequested ?? this.isScanRequested,
      pendingAmbiguousCandidates:
          pendingAmbiguousCandidates ?? this.pendingAmbiguousCandidates,
      pendingAmbiguousWeights:
          pendingAmbiguousWeights ?? this.pendingAmbiguousWeights,
    );
  }
}

/// Manages BLE scale scanning lifecycle, deduplicated [ScaleSessionManager]
/// streams, serialized persistence queue, multi-user auto-matching, completion
/// sound cues, and automatic Health Connect upload.
class LiveCaptureController extends Notifier<LiveCaptureState> {
  late ScaleSessionManager _sessionManager;
  BleScaleDataSource? _dataSource;

  StreamSubscription<BleConnectionState>? _connSub;
  StreamSubscription<BleScaleReading>? _readingsSub;
  StreamSubscription<ScaleSessionState>? _sessionStateSub;
  StreamSubscription<BleScaleReading>? _liveSub;
  StreamSubscription<BleScaleReading>? _completedSub;

  Future<void> _saveQueue = Future<void>.value();
  int _scanEpoch = 0;
  Completer<UserProfile?>? _ambiguousChoiceCompleter;
  bool _disposed = false;

  @override
  LiveCaptureState build() {
    _disposed = false;
    _saveQueue = Future<void>.value();
    _scanEpoch = 0;
    _sessionManager = ScaleSessionManager();
    _attachSessionStreams();

    final dataSource = ref.watch(bleScaleDataSourceProvider);
    _bindDataSource(dataSource);

    ref.listen<String>(activeRouteProvider, (previous, next) {
      if (previous != '/live-capture' && next == '/live-capture') {
        _sessionManager.reset();
        unawaited(startScan());
      } else if (previous == '/live-capture' && next != '/live-capture') {
        unawaited(stopScan());
      }
    });

    if (ref.read(activeRouteProvider) == '/live-capture') {
      Future<void>.microtask(() {
        if (!_disposed && ref.mounted) {
          unawaited(startScan());
        }
      });
    }

    ref.onDispose(_disposeResources);
    return const LiveCaptureState();
  }

  void _attachSessionStreams() {
    _sessionStateSub = _sessionManager.stateStream.listen((sessionState) {
      if (_disposed || !ref.mounted) return;
      state = state.copyWith(sessionState: sessionState);
    });

    _liveSub = _sessionManager.liveReadings.listen((reading) {
      if (_disposed || !ref.mounted) return;
      final current = state.latestReading;
      final shouldPreserveCurrent = reading.weightRemoved &&
          (!reading.weightKg.isFinite ||
              reading.weightKg <= 0 ||
              (current != null &&
                  (current.isStabilized ||
                      current.isImpedanceCompleted ||
                      current.impedanceOhm != null)));
      state = state.copyWith(
        latestReading: shouldPreserveCurrent ? current : reading,
        clearBleError: true,
      );
    });

    _completedSub = _sessionManager.completedReadings.listen((reading) {
      _saveQueue = _saveQueue.then((_) => _saveReading(reading)).catchError((
        Object _,
      ) {
        // Errors are surfaced through LiveCaptureState.saveNotice.
      });
    });
  }

  void _bindDataSource(BleScaleDataSource dataSource) {
    if (identical(_dataSource, dataSource)) return;
    _dataSource = dataSource;
    unawaited(_connSub?.cancel());
    unawaited(_readingsSub?.cancel());

    _connSub = dataSource.connectionState.listen(
      (connState) {
        if (_disposed || !ref.mounted) return;
        state = state.copyWith(
          connectionState: connState,
          bleError: connState == BleConnectionState.error
              ? 'Bluetooth adapter is off or scan failed.'
              : state.bleError,
          clearBleError: connState == BleConnectionState.scanning ||
              connState == BleConnectionState.connected,
        );
      },
      onError: (Object error) {
        if (_disposed || !ref.mounted) return;
        state = state.copyWith(
          bleError: _formatBleError(error),
          connectionState: BleConnectionState.error,
        );
      },
    );

    _readingsSub = dataSource.readings.listen(
      (reading) {
        if (!reading.weightKg.isFinite ||
            (reading.weightKg <= 0 && !reading.weightRemoved)) {
          return;
        }
        _sessionManager.processReading(reading);
      },
      onError: (Object error) {
        if (_disposed || !ref.mounted) return;
        state = state.copyWith(
          bleError: _formatBleError(error),
          connectionState: BleConnectionState.error,
        );
      },
    );
  }

  Future<void> startScan() async {
    final ds = _dataSource;
    if (ds == null || _disposed || !ref.mounted) return;
    final epoch = ++_scanEpoch;
    state = state.copyWith(
      clearBleError: true,
      clearSaveNotice: true,
      isScanRequested: true,
    );
    try {
      await ds.startScan();
    } catch (e) {
      if (_disposed || !ref.mounted || epoch != _scanEpoch) return;
      state = state.copyWith(
        bleError: _formatBleError(e),
        connectionState: BleConnectionState.error,
        isScanRequested: false,
      );
    }
  }

  Future<void> stopScan() async {
    final ds = _dataSource;
    if (ds == null || _disposed || !ref.mounted) return;
    final epoch = ++_scanEpoch;
    state = state.copyWith(isScanRequested: false);
    try {
      await ds.stopScan();
    } catch (e) {
      if (_disposed || !ref.mounted || epoch != _scanEpoch) return;
      state = state.copyWith(bleError: _formatBleError(e));
    }
  }

  /// Clears the previous committed weigh-in and starts a fresh BLE scan.
  Future<void> resetSessionAndScan() async {
    if (_disposed || !ref.mounted) return;
    _sessionManager.reset();
    state = state.copyWith(
      sessionState: ScaleSessionState.scanning,
      clearLatestReading: true,
      clearSavedMeasurement: true,
      clearSaveNotice: true,
      clearBleError: true,
    );
    await startScan();
  }

  /// Resolves a pending ambiguous multi-user profile selection dialog.
  void resolveAmbiguousProfile(UserProfile? chosen) {
    final completer = _ambiguousChoiceCompleter;
    _ambiguousChoiceCompleter = null;
    if (!_disposed && ref.mounted) {
      state = state.copyWith(
        pendingAmbiguousCandidates: const <UserProfile>[],
        pendingAmbiguousWeights: const <int, double>{},
      );
    }
    if (completer != null && !completer.isCompleted) {
      completer.complete(chosen);
    }
  }

  Future<void> toggleSound() async {
    final current =
        ref.read(appSettingsProvider).asData?.value ?? AppSettingsData.defaults;
    final nextEnabled = !current.soundEnabled;
    await ref
        .read(appSettingsRepositoryProvider)
        .setSoundEnabled(nextEnabled);
    if (nextEnabled && !_disposed && ref.mounted) {
      unawaited(
        ref.read(scaleCompletionSoundServiceProvider).playCompletionSound(),
      );
    }
  }

  Future<void> _saveReading(BleScaleReading reading) async {
    if (_disposed || !ref.mounted) return;
    if (!reading.weightKg.isFinite || reading.weightKg <= 0) return;

    final activeUser = ref.read(activeUserProvider).asData?.value;
    if (activeUser == null || activeUser.id == null) {
      if (_disposed || !ref.mounted) return;
      state = state.copyWith(
        saveNotice:
            'Measurement captured, but no active profile exists. Create a profile to save.',
      );
      return;
    }

    state = state.copyWith(isSaving: true, clearSaveNotice: true);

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

      final targetUser = await _resolveTargetUser(
        reading.weightKg,
        activeUser,
      );
      if (targetUser == null || targetUser.id == null || _disposed || !ref.mounted) {
        return;
      }

      final raw = RawMeasurementData(
        userId: targetUser.id!,
        timestamp: sanitizedTimestamp,
        weightKg: reading.weightKg,
        impedanceOhm: sanitizedImpedance,
        rawHex: reading.rawHex,
      );
      final saved = await ref.read(processMeasurementUseCaseProvider).execute(raw);
      if (_disposed || !ref.mounted) return;
      if (targetUser.id != activeUser.id) {
        ref.read(selectedUserIdProvider.notifier).selectUser(targetUser.id);
      }

      final baseNotice = 'Saved for ${targetUser.name}';
      state = state.copyWith(
        savedMeasurement: saved,
        saveNotice: baseNotice,
      );

      var soundEnabled =
          ref.read(appSettingsProvider).asData?.value.soundEnabled;
      if (soundEnabled == null) {
        try {
          soundEnabled =
              (await ref.read(appSettingsRepositoryProvider).getSettings())
                  .soundEnabled;
        } catch (_) {
          soundEnabled = true;
        }
      }
      if (soundEnabled) {
        unawaited(
          ref.read(scaleCompletionSoundServiceProvider).playCompletionSound(),
        );
      }
      unawaited(_autoSyncToHealthConnect(saved, baseNotice));
    } catch (e) {
      if (_disposed || !ref.mounted) return;
      state = state.copyWith(saveNotice: 'Could not save measurement: $e');
    } finally {
      if (!_disposed && ref.mounted) {
        state = state.copyWith(isSaving: false);
      }
    }
  }

  Future<UserProfile?> _resolveTargetUser(
    double weightKg,
    UserProfile activeUser,
  ) async {
    final users =
        ref.read(usersStreamProvider).asData?.value ?? <UserProfile>[activeUser];
    if (users.length <= 1) return activeUser;

    final latestWeights = <int, double>{};
    try {
      final repo = ref.read(measurementRepositoryProvider);
      for (final u in users) {
        if (u.id == null) continue;
        final history = await repo.getAllForUser(u.id!);
        if (history.isNotEmpty) {
          latestWeights[u.id!] = history.first.raw.weightKg;
        }
      }
    } catch (_) {
      return activeUser;
    }

    final match = MultiUserMatcher.match(
      weightKg: weightKg,
      users: users,
      latestWeightByUserId: latestWeights,
      fallbackUser: activeUser,
    );
    if (!match.isAmbiguous || _disposed || !ref.mounted) {
      return match.matchedUser ?? activeUser;
    }

    final completer = Completer<UserProfile?>();
    _ambiguousChoiceCompleter = completer;
    state = state.copyWith(
      pendingAmbiguousCandidates: match.candidates,
      pendingAmbiguousWeights: latestWeights,
    );
    final chosen = await completer.future;
    return chosen ?? activeUser;
  }

  Future<void> _autoSyncToHealthConnect(
    MeasurementWithMetrics saved,
    String baseNotice,
  ) async {
    try {
      final hc = ref.read(healthConnectServiceProvider);
      final status = await hc.getStatus();
      if (!status.canSync) return;
      final result = await hc.syncMeasurements(<MeasurementWithMetrics>[saved]);
      if (_disposed || !ref.mounted || result.syncedMeasurements == 0) return;
      state = state.copyWith(
        saveNotice: '$baseNotice · Synced to Health Connect',
      );
    } catch (_) {
      // Auto-sync is best-effort; manual sync remains available on Export.
    }
  }

  String _formatBleError(Object error) {
    if (error is BleException) return error.message;
    return error.toString();
  }

  void _disposeResources() {
    _disposed = true;
    _scanEpoch++;
    if (_ambiguousChoiceCompleter != null &&
        !_ambiguousChoiceCompleter!.isCompleted) {
      _ambiguousChoiceCompleter!.complete(null);
    }
    unawaited(_connSub?.cancel());
    unawaited(_readingsSub?.cancel());
    unawaited(_sessionStateSub?.cancel());
    unawaited(_liveSub?.cancel());
    unawaited(_completedSub?.cancel());
    unawaited(_dataSource?.stopScan());
    unawaited(_sessionManager.dispose());
  }
}

final liveCaptureControllerProvider =
    NotifierProvider<LiveCaptureController, LiveCaptureState>(
      LiveCaptureController.new,
    );
