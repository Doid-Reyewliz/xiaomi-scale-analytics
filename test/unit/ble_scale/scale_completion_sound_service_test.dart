import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:xiaomi_scale_analytics/features/ble_scale/domain/scale_completion_sound_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const soundChannel = MethodChannel(
    MethodChannelScaleCompletionSoundService.channelName,
  );

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(soundChannel, null);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, null);
  });

  test('invokes playCompletionSound on Android platform channel', () async {
    final calls = <MethodCall>[];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(soundChannel, (call) async {
      calls.add(call);
      return true;
    });

    const service = MethodChannelScaleCompletionSoundService(
      isAndroidOverride: true,
    );
    await service.playCompletionSound();

    expect(calls, hasLength(1));
    expect(
      calls.single.method,
      MethodChannelScaleCompletionSoundService.methodPlayCompletionSound,
    );
  });

  test('skips platform channel invocation on non-Android platforms', () async {
    final calls = <MethodCall>[];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(soundChannel, (call) async {
      calls.add(call);
      return true;
    });

    const service = MethodChannelScaleCompletionSoundService(
      isAndroidOverride: false,
    );
    await service.playCompletionSound();

    expect(calls, isEmpty);
  });

  test('swallows MissingPluginException cleanly when channel is unregistered',
      () async {
    const service = MethodChannelScaleCompletionSoundService(
      isAndroidOverride: true,
    );
    await expectLater(service.playCompletionSound(), completes);
  });

  test('swallows PlatformException cleanly when audio hardware fails', () async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(soundChannel, (call) async {
      throw PlatformException(code: 'AUDIO_UNAVAILABLE', message: 'Busy');
    });

    const service = MethodChannelScaleCompletionSoundService(
      isAndroidOverride: true,
    );
    await expectLater(service.playCompletionSound(), completes);
  });

  test('falls back to HapticFeedback when native returns false (muted device)',
      () async {
    final hapticCalls = <MethodCall>[];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(soundChannel, (call) async => false);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
      hapticCalls.add(call);
      return null;
    });

    const service = MethodChannelScaleCompletionSoundService(
      isAndroidOverride: true,
    );
    await service.playCompletionSound();

    expect(
      hapticCalls.any((c) => c.method == 'HapticFeedback.vibrate'),
      isTrue,
    );
  });
}
