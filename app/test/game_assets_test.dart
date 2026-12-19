import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:monolith/src/game/game_assets.dart';
import 'package:monolith/src/game/game_view.dart';
import 'package:monolith/src/rust/api/core.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'the migrated manifest preserves the original animation order',
    () async {
      final manifest = jsonDecode(
        await rootBundle.loadString('assets/game/player_manifest.json'),
      ) as Map<String, dynamic>;
      final animations = manifest['animations'] as Map<String, dynamic>;

      expect((animations['idle']['frames'] as List).length, 16);
      expect((animations['walk']['frames'] as List).length, 10);
      expect((animations['dash']['frames'] as List).length, 10);
      expect(animations['idle']['fps'], 14);
      expect(animations['dash']['fps'], 20);
      expect(animations['idle']['loop'], isTrue);
      expect(animations['dash']['loop'], isFalse);
      expect(
        (animations['idle']['frames'] as List).first,
        'assets/game/player/idle/main_player_idle_1.png',
      );
    },
  );

  test('animation frame selection follows fps and loop flags', () async {
    final assets = await GameAssets.load();
    final idle = assets.animations[PlayerAnimation.idle]!;
    final dash = assets.animations[PlayerAnimation.dash]!;

    expect(idle.frameIndex(0), 0);
    expect(idle.frameIndex(1 / 14), 1);
    expect(idle.frameIndex(100), (100 * 14).floor() % 16);
    expect(dash.frameIndex(0.5), 9);
    expect(dash.frameIndex(10), 9);
  });

  testWidgets('the renderer paints a real snapshot', (tester) async {
    final assets = (await tester.runAsync(GameAssets.load))!;
    final snapshot = GameSnapshot(
      apiVersion: 1,
      tick: BigInt.zero,
      paused: false,
      roomLoaded: true,
      player: const PlayerSnapshot(
        x: -607,
        y: 391,
        velocityX: 0,
        velocityY: 0,
        facing: 1,
        animation: PlayerAnimation.idle,
        animationTime: 0,
        dashing: false,
        dashCharges: 0,
        maxDashes: 0,
        onFloor: true,
        falling: false,
        falls: 0,
      ),
      camera: const CameraSnapshot(
        x: -607,
        y: 391,
        zoom: 0.4,
        shakeX: 0,
        shakeY: 0,
      ),
      pickups: const [],
    );

    await tester.pumpWidget(
      MaterialApp(
        home: GameView(snapshot: snapshot, assets: assets),
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  test('the intro room matches the original scene positions', () async {
    final assets = await GameAssets.load();

    expect(assets.room.name, 'intro_section');
    expect(assets.room.spawnX, -607);
    expect(assets.room.spawnY, 391);
    expect(assets.room.tiles.length, 75);
    expect(assets.room.dashPickups.length, 2);
    expect(assets.animations[PlayerAnimation.idle]!.frames.length, 16);
    expect(assets.animations[PlayerAnimation.walk]!.frames.length, 10);
    expect(assets.animations[PlayerAnimation.dash]!.frames.length, 10);
    expect(assets.background, isNotNull);
    expect(assets.tileTop, isNotNull);
  });
}
