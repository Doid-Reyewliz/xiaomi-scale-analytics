import 'dart:io' show Platform;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart';

/// Plays a short audible completion signal once a scale weigh-in is saved.
abstract interface class ScaleCompletionSoundService {
  Future<void> playCompletionSound();
}

/// Platform-channel implementation invoking Android's native `ToneGenerator`
/// with a haptic fallback if the device is muted/silent.
class MethodChannelScaleCompletionSoundService
    implements ScaleCompletionSoundService {
  const MethodChannelScaleCompletionSoundService({
    this.isAndroidOverride,
  });

  static const String channelName = 'com.example.xiaomi_scale_analytics/sound';
  static const String methodPlayCompletionSound = 'playCompletionSound';

  static const MethodChannel _channel = MethodChannel(channelName);

  /// Optional test override to exercise platform-channel behavior on non-Android hosts.
  final bool? isAndroidOverride;

  @override
  Future<void> playCompletionSound() async {
    final isAndroid = isAndroidOverride ?? (!kIsWeb && Platform.isAndroid);
    if (!isAndroid) {
      return;
    }

    try {
      final played = await _channel.invokeMethod<bool>(
        methodPlayCompletionSound,
      );
      if (played == false) {
        try {
          await HapticFeedback.mediumImpact();
        } on MissingPluginException {
          // Safe no-op on host VM tests without platform plugins.
        } on PlatformException {
          // Never fail measurement capture on haptic issues.
        }
      }
    } on MissingPluginException {
      // Safe no-op in host unit/widget/integration tests.
    } on PlatformException {
      // Never fail measurement capture if audio hardware is unavailable.
    }
  }
}
