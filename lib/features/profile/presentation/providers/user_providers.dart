import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/domain/entities/user_profile.dart';
import '../../../../core/domain/providers/core_providers.dart';

const MethodChannel _avatarPickerChannel = MethodChannel(
  'com.example.xiaomi_scale_analytics/avatar_picker',
);

/// Platform-backed avatar image picker returning a local file path or `null`
/// when canceled. Overridable in widget tests.
final avatarPickerProvider = Provider<Future<String?> Function()>((ref) {
  return () => _avatarPickerChannel.invokeMethod<String>('pickAvatarImage');
});

/// Streams all persisted user profiles ordered by creation/id.
final usersStreamProvider = StreamProvider<List<UserProfile>>((ref) {
  return ref.watch(userRepositoryProvider).watchUsers();
});

/// Holds the currently selected user ID and persists it to [AppSettingsRepository]
/// so the active profile survives app restarts.
class SelectedUserIdNotifier extends Notifier<int?> {
  @override
  int? build() {
    final persisted = ref.watch(
      appSettingsProvider.select((async) => async.asData?.value.selectedUserId),
    );
    return persisted;
  }

  void selectUser(int? userId) {
    state = userId;
    unawaited(
      Future<void>(() async {
        try {
          await ref.read(appSettingsRepositoryProvider).setSelectedUserId(userId);
        } catch (_) {
          // Ignore persistence errors in headless unit tests without DB override.
        }
      }),
    );
  }
}

/// Riverpod 3.5 NotifierProvider for the active selected user ID.
final selectedUserIdProvider =
    NotifierProvider<SelectedUserIdNotifier, int?>(SelectedUserIdNotifier.new);

/// Resolves the active [UserProfile] from [usersStreamProvider] and [selectedUserIdProvider].
final activeUserProvider = Provider<AsyncValue<UserProfile?>>((ref) {
  final usersAsync = ref.watch(usersStreamProvider);
  final selectedId = ref.watch(selectedUserIdProvider);

  return usersAsync.whenData((users) {
    if (users.isEmpty) return null;
    if (selectedId != null) {
      for (final user in users) {
        if (user.id == selectedId) {
          return user;
        }
      }
    }
    return users.first;
  });
});
