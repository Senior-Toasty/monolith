import 'dart:async';

import 'package:flutter/services.dart';

import '../rust/api/core.dart';

enum HapticCue { dash, hit, hurt }

HapticCue? hapticCueFor(GameEventKind kind) {
  return switch (kind) {
    GameEventKind.dash => HapticCue.dash,
    GameEventKind.swordHit => HapticCue.hit,
    GameEventKind.playerDamaged => HapticCue.hurt,
    _ => null,
  };
}

abstract interface class GameHaptics {
  void play(HapticCue cue);
}

class SilentGameHaptics implements GameHaptics {
  const SilentGameHaptics();

  @override
  void play(HapticCue cue) {}
}

class SystemGameHaptics implements GameHaptics {
  const SystemGameHaptics();

  @override
  void play(HapticCue cue) {
    final feedback = switch (cue) {
      HapticCue.dash => HapticFeedback.selectionClick(),
      HapticCue.hit => HapticFeedback.lightImpact(),
      HapticCue.hurt => HapticFeedback.mediumImpact(),
    };
    unawaited(feedback.catchError((_) {}));
  }
}
