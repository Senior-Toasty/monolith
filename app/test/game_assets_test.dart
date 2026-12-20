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
        health: 3,
        maxHealth: 3,
        invulnerable: false,
        dead: false,
        canCleanse: false,
        swinging: false,
      ),
      camera: const CameraSnapshot(
        x: -607,
        y: 391,
        zoom: 0.4,
        shakeX: 0,
        shakeY: 0,
        shakeStrength: 0,
      ),
      pickups: const [],
      sword: const SwordSnapshot(
        owned: false,
        state: SwordState.unarmed,
        x: -222,
        y: 44,
        rotation: 0,
        animation: SwordAnimation.idle,
        animationTime: 0,
        comboIndex: -1,
        currentlyAttacking: false,
        queueAttack: false,
        cleansing: false,
        cleanseEffect: false,
        cleanseProgress: 0,
        cleanseMax: 2000,
      ),
      slashes: const [],
      enemies: const [],
      shrines: const [],
      coins: const [],
      telegraphs: const [],
      spears: const [],
      hud: const HudSnapshot(
        health: 3,
        maxHealth: 3,
        currency: 0,
        dashCharges: 0,
        maxDashes: 0,
        swordOwned: false,
        canCleanse: false,
        cleanseProgress: 0,
        cleanseMax: 2000,
        dead: false,
        hitStop: false,
      ),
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
    expect(assets.room.sword.x, -222);
    expect(assets.room.sword.y, 44);
    expect(assets.room.shrines, hasLength(3));
    expect(assets.room.enemies, hasLength(2));
    expect(assets.room.enemies.first.maxHealth, 5);
    expect(assets.room.enemies.first.hurtRadius, 7);
    expect(assets.room.shrineInteraction.radius, 27);
    expect(assets.swordAnimations[SwordAnimation.cleanse]!.frames.length, 6);
    expect(assets.slashAnimations[0]!.frames.length, 6);
    expect(assets.slashAnimations[1]!.frames.length, 7);
    expect(assets.slashAnimations[2]!.frames.length, 7);
    expect(assets.mumfordAnimations[EnemyAnimation.idle]!.frames.length, 16);
    expect(assets.mumfordAnimations[EnemyAnimation.walk]!.frames.length, 12);
    expect(assets.mumfordAnimations[EnemyAnimation.attack]!.frames.length, 7);
    expect(assets.mumfordAnimations[EnemyAnimation.stun]!.frames.length, 16);
    expect(assets.beamStart!.frames.length, 8);
    expect(assets.spearLanding!.frames.length, 6);
    expect(assets.spearLanded.length, 4);
    expect(assets.spearTravel, isNotNull);
    expect(assets.spearShadow, isNotNull);
    expect(assets.cleanseEffect!.frames.length, 9);
    expect(assets.animations[PlayerAnimation.idle]!.frames.length, 16);
    expect(assets.animations[PlayerAnimation.walk]!.frames.length, 10);
    expect(assets.animations[PlayerAnimation.dash]!.frames.length, 10);
    expect(assets.animations[PlayerAnimation.fallen]!.frames.length, 5);
    expect(assets.animations[PlayerAnimation.awaken]!.frames.length, 5);
    expect(assets.background, isNotNull);
    expect(assets.tileTop, isNotNull);
  });

  testWidgets('the renderer paints sword, slash, Mumford, shrine and coin', (
    tester,
  ) async {
    final assets = (await tester.runAsync(GameAssets.load))!;
    final room = assets.room;
    final snapshot = GameSnapshot(
      apiVersion: 1,
      tick: BigInt.from(60),
      paused: false,
      roomLoaded: true,
      player: PlayerSnapshot(
        x: room.sword.x,
        y: room.sword.y,
        velocityX: 0,
        velocityY: 0,
        facing: 1,
        animation: PlayerAnimation.idle,
        animationTime: 0.5,
        dashing: false,
        dashCharges: 1,
        maxDashes: 1,
        onFloor: true,
        falling: false,
        falls: 0,
        health: 2,
        maxHealth: 3,
        invulnerable: true,
        dead: false,
        canCleanse: true,
        swinging: false,
      ),
      camera: CameraSnapshot(
        x: room.sword.x,
        y: room.sword.y,
        zoom: 0.4,
        shakeX: 2,
        shakeY: -2,
        shakeStrength: 4,
      ),
      pickups: const [],
      sword: SwordSnapshot(
        owned: true,
        state: SwordState.attacking,
        x: room.sword.x,
        y: room.sword.y,
        rotation: 0.4,
        animation: SwordAnimation.cleanse,
        animationTime: 0.3,
        comboIndex: 1,
        currentlyAttacking: true,
        queueAttack: false,
        cleansing: false,
        cleanseEffect: true,
        cleanseProgress: 0,
        cleanseMax: 2000,
      ),
      slashes: [
        SlashSnapshot(
          active: true,
          variant: 1,
          x: room.sword.x + 26,
          y: room.sword.y,
          rotation: 0,
          animationTime: 0.1,
        ),
      ],
      enemies: const [
        EnemySnapshot(
          id: 0,
          x: -337,
          y: 198,
          health: 4,
          maxHealth: 5,
          state: EnemyState.attacking,
          animation: EnemyAnimation.attack,
          animationTime: 0.2,
          facing: 1,
          hitFlash: true,
          alpha: 1,
          scale: 1.1,
        ),
      ],
      shrines: const [
        ShrineSnapshot(
          id: 0,
          x: -64,
          y: -6,
          progress: 500,
          maxProgress: 2000,
          state: ShrineState.cleansing,
          canCleanse: true,
        ),
      ],
      coins: const [
        CoinSnapshot(id: 0, x: -64, y: 20, collected: false, alpha: 1),
      ],
      telegraphs: const [
        BeamStartSnapshot(id: 0, x: -337, y: 198, animationTime: 0.2, alpha: 1),
      ],
      spears: const [
        SpearSnapshot(
          id: 1,
          x: -337,
          y: 198,
          state: SpearState.falling,
          travelTime: 0.4,
          travelY: -1600,
          shadowY: 192,
          shadowAlpha: 0.8,
          shadowScale: 1.6,
          animationTime: 0.4,
          landedVariant: 1,
          alpha: 0.5,
        ),
        SpearSnapshot(
          id: 2,
          x: -300,
          y: 200,
          state: SpearState.landed,
          travelTime: 1,
          travelY: 203,
          shadowY: 203,
          shadowAlpha: 0,
          shadowScale: 1,
          animationTime: 0.1,
          landedVariant: 3,
          alpha: 1,
        ),
      ],
      hud: const HudSnapshot(
        health: 2,
        maxHealth: 3,
        currency: 4,
        dashCharges: 1,
        maxDashes: 2,
        swordOwned: true,
        canCleanse: true,
        cleanseProgress: 500,
        cleanseMax: 2000,
        dead: false,
        hitStop: false,
      ),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: GameView(snapshot: snapshot, assets: assets),
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
  });
}
