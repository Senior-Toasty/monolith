import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';

enum AudioFocusEvent { gained, lost, paused, ducked }

abstract interface class GamePlatform {
  Future<void> enterGameMode({
    required void Function(AudioFocusEvent event) onAudioFocus,
  });

  Future<void> exitGameMode();

  Future<void> setKeepScreenOn(bool enabled);
}

class SilentGamePlatform implements GamePlatform {
  const SilentGamePlatform();

  @override
  Future<void> enterGameMode({
    required void Function(AudioFocusEvent event) onAudioFocus,
  }) async {}

  @override
  Future<void> exitGameMode() async {}

  @override
  Future<void> setKeepScreenOn(bool enabled) async {}
}

/// Android audio focus, keep-awake and lifecycle bridge.
///
/// The Flutter-only tests run on Linux, where every call is a no-op.
class AndroidGamePlatform implements GamePlatform {
  AndroidGamePlatform({MethodChannel? channel})
    : _channel = channel ?? const MethodChannel('monolith/platform');

  final MethodChannel _channel;
  void Function(AudioFocusEvent event)? _onAudioFocus;
  bool _handlerInstalled = false;

  @override
  Future<void> enterGameMode({
    required void Function(AudioFocusEvent event) onAudioFocus,
  }) async {
    if (!Platform.isAndroid) {
      return;
    }
    _onAudioFocus = onAudioFocus;
    if (!_handlerInstalled) {
      _channel.setMethodCallHandler(_handleCall);
      _handlerInstalled = true;
    }
    await _channel.invokeMethod<void>('enterGameMode');
  }

  @override
  Future<void> exitGameMode() async {
    if (!Platform.isAndroid) {
      return;
    }
    _onAudioFocus = null;
    await _channel.invokeMethod<void>('exitGameMode');
  }

  @override
  Future<void> setKeepScreenOn(bool enabled) async {
    if (!Platform.isAndroid) {
      return;
    }
    await _channel.invokeMethod<void>('setKeepScreenOn', {'enabled': enabled});
  }

  Future<void> _handleCall(MethodCall call) async {
    if (call.method != 'audioFocus') {
      return;
    }
    final event = switch (call.arguments) {
      'gained' => AudioFocusEvent.gained,
      'lost' => AudioFocusEvent.lost,
      'paused' => AudioFocusEvent.paused,
      'ducked' => AudioFocusEvent.ducked,
      _ => null,
    };
    if (event != null) {
      _onAudioFocus?.call(event);
    }
  }
}
