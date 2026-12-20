import 'package:flutter_test/flutter_test.dart';
import 'package:monolith/src/platform/game_haptics.dart';
import 'package:monolith/src/platform/game_platform.dart';
import 'package:monolith/src/rust/api/core.dart';

void main() {
  test('maps only the original haptic moments', () {
    expect(hapticCueFor(GameEventKind.dash), HapticCue.dash);
    expect(hapticCueFor(GameEventKind.swordHit), HapticCue.hit);
    expect(hapticCueFor(GameEventKind.playerDamaged), HapticCue.hurt);
    expect(hapticCueFor(GameEventKind.coinCollected), isNull);
    expect(hapticCueFor(GameEventKind.gateOpened), isNull);
  });

  test('silent platform and haptics are safe no-ops', () async {
    const platform = SilentGamePlatform();
    var focused = false;
    await platform.enterGameMode(onAudioFocus: (_) => focused = true);
    await platform.setKeepScreenOn(false);
    await platform.exitGameMode();
    expect(focused, isFalse);

    const haptics = SilentGameHaptics();
    haptics.play(HapticCue.dash);
    haptics.play(HapticCue.hit);
    haptics.play(HapticCue.hurt);
  });

  test('Android platform is a no-op off Android', () async {
    final platform = AndroidGamePlatform();
    await platform.enterGameMode(onAudioFocus: (_) {});
    await platform.setKeepScreenOn(true);
    await platform.exitGameMode();
  });
}
