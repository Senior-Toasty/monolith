import 'dart:io';

import 'package:flutter_rust_bridge/flutter_rust_bridge_for_generated.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monolith/src/rust/api/core.dart';
import 'package:monolith/src/rust/frb_generated.dart';

void main() {
  final libraryPath = Platform.environment['MONOLITH_CORE_LIB'];

  if (libraryPath == null || libraryPath.isEmpty) {
    test(
      'gameplay boundary',
      () {},
      skip:
          'Set MONOLITH_CORE_LIB to the host monolith_core library. '
          'CI and tool/test_integration.sh do this after cargo build.',
    );
    return;
  }

  setUpAll(() async {
    await RustLib.init(externalLibrary: ExternalLibrary.open(libraryPath));
  });

  tearDownAll(() {
    RustLib.dispose();
  });

  RoomDefinition testRoom() {
    return RoomDefinition(
      name: 'boundary-room',
      spawnX: 0,
      spawnY: 0,
      tiles: [for (var i = -2; i <= 8; i++) RoomTile(x: i * 32, y: 0)],
      dashPickups: const [DashPickupDefinition(x: 0, y: 0)],
      sword: const SwordDefinition(x: 0, y: 0, pickupRadius: 5),
      shrines: const [],
      shrineInteraction: const ShrineInteraction(
        offsetX: 0,
        offsetY: 15,
        radius: 27,
      ),
      enemies: const [],
    );
  }

  InputFrame input({
    double x = 0,
    bool dash = false,
    double aimX = 0,
    double aimY = 0,
    bool attack = false,
    bool attackHeld = false,
    bool cleanse = false,
    bool returnSword = false,
  }) {
    return InputFrame(
      moveX: x,
      moveY: 0,
      dashPressed: dash,
      aimX: aimX,
      aimY: aimY,
      attackPressed: attack,
      attackHeld: attackHeld,
      cleansePressed: cleanse,
      returnSwordPressed: returnSword,
    );
  }

  RoomDefinition combatRoom() {
    return RoomDefinition(
      name: 'combat-room',
      spawnX: 0,
      spawnY: 0,
      tiles: [for (var i = -2; i <= 8; i++) RoomTile(x: i * 32, y: 0)],
      dashPickups: const [],
      sword: const SwordDefinition(x: 0, y: 0, pickupRadius: 5),
      shrines: const [],
      shrineInteraction: const ShrineInteraction(
        offsetX: 0,
        offsetY: 15,
        radius: 27,
      ),
      enemies: const [
        EnemyDefinition(
          kind: 'mumford',
          x: 45,
          y: 0,
          maxHealth: 5,
          bodyOffsetX: 5,
          bodyOffsetY: 10,
          bodyRadius: 3,
          hurtOffsetX: 5,
          hurtOffsetY: 3,
          hurtRadius: 7,
        ),
      ],
    );
  }

  RoomDefinition cleanseRoom() {
    return RoomDefinition(
      name: 'cleanse-room',
      spawnX: 0,
      spawnY: 0,
      tiles: [for (var i = -2; i <= 8; i++) RoomTile(x: i * 32, y: 0)],
      dashPickups: const [],
      sword: const SwordDefinition(x: 0, y: 0, pickupRadius: 5),
      shrines: const [ShrineDefinition(x: 0, y: 0)],
      shrineInteraction: const ShrineInteraction(
        offsetX: 0,
        offsetY: 15,
        radius: 27,
      ),
      enemies: const [],
    );
  }

  test('the real core ticks movement, pickups, dash and pause', () {
    final core = GameCore(seed: BigInt.from(3));
    addTearDown(core.dispose);
    core.loadRoom(room: testRoom());

    var snapshot = core.gameSnapshot();
    expect(snapshot.roomLoaded, isTrue);
    expect(snapshot.player.x, 0);
    expect(snapshot.pickups, hasLength(1));

    for (var i = 0; i < 60; i++) {
      snapshot = core.tick(input: input(x: 1), deltaSeconds: 1 / 60);
    }
    expect(snapshot.player.x, greaterThan(50));
    expect(snapshot.tick, BigInt.from(60));
    expect(snapshot.pickups.first.collected, isTrue);
    expect(snapshot.player.maxDashes, 1);
    expect(snapshot.player.dashCharges, 1);

    snapshot = core.tick(input: input(x: 1, dash: true), deltaSeconds: 1 / 60);
    expect(snapshot.player.dashing, isTrue);
    expect(snapshot.player.dashCharges, 0);

    core.setPaused(paused: true);
    final paused = core.tick(input: input(x: 1), deltaSeconds: 1 / 60);
    expect(paused.paused, isTrue);
    expect(paused.tick, snapshot.tick);
    expect(paused.player.x, snapshot.player.x);

    core.setPaused(paused: false);
    final resumed = core.tick(input: input(x: 1), deltaSeconds: 1 / 60);
    expect(resumed.paused, isFalse);
    expect(resumed.tick, snapshot.tick + BigInt.one);
  });

  test('reset returns the boundary room to its spawn', () {
    final core = GameCore(seed: BigInt.from(4));
    addTearDown(core.dispose);
    core.loadRoom(room: testRoom());
    core.tick(input: input(x: 1), deltaSeconds: 1 / 60);

    core.reset(seed: BigInt.from(9));
    final snapshot = core.gameSnapshot();
    expect(snapshot.player.x, 0);
    expect(snapshot.tick, BigInt.zero);
    expect(snapshot.pickups.first.collected, isFalse);
  });

  test('the real core picks up the sword and damages the Mumford hurtbox', () {
    final core = GameCore(seed: BigInt.from(5));
    addTearDown(core.dispose);
    core.loadRoom(room: combatRoom());
    core.tick(input: input(), deltaSeconds: 1 / 60);

    final attacked = core.tick(
      input: input(aimX: 1, attack: true, attackHeld: true),
      deltaSeconds: 1 / 60,
    );
    expect(attacked.sword.owned, isTrue);
    expect(attacked.sword.state, SwordState.attacking);
    expect(attacked.sword.comboIndex, 0);
    expect(attacked.slashes, isNotEmpty);
    expect(attacked.enemies.single.health, 4);
    expect(attacked.enemies.single.hitFlash, isTrue);
    expect(attacked.camera.shakeStrength, greaterThan(0));
  });

  test('the real core runs Mumford telegraphs and three vertical spears', () {
    final core = GameCore(seed: BigInt.from(8));
    addTearDown(core.dispose);
    core.loadRoom(room: combatRoom());

    var snapshot = core.gameSnapshot();
    for (var i = 0; i < 30; i++) {
      snapshot = core.tick(input: input(), deltaSeconds: 1 / 60);
    }
    expect(snapshot.enemies.single.state, EnemyState.attacking);
    expect(snapshot.enemies.single.animation, EnemyAnimation.attack);

    for (var i = 0; i < 36; i++) {
      snapshot = core.tick(input: input(), deltaSeconds: 1 / 60);
    }
    expect(snapshot.telegraphs, hasLength(3));
    expect(snapshot.spears, isEmpty);

    for (var i = 0; i < 54; i++) {
      snapshot = core.tick(input: input(), deltaSeconds: 1 / 60);
    }
    expect(snapshot.spears, hasLength(3));
    expect(
      snapshot.spears.every((spear) => spear.state == SpearState.falling),
      isTrue,
    );

    for (var i = 0; i < 60; i++) {
      snapshot = core.tick(input: input(), deltaSeconds: 1 / 60);
    }
    expect(
      snapshot.spears.any(
        (spear) =>
            spear.state == SpearState.landed ||
            spear.state == SpearState.fading,
      ),
      isTrue,
    );
    expect(
      snapshot.enemies.single.state,
      anyOf(EnemyState.walkingToPlayer, EnemyState.wandering),
    );
  });

  test('the real core cleanses a shrine, spawns one coin and collects it', () {
    final core = GameCore(seed: BigInt.from(6));
    addTearDown(core.dispose);
    core.loadRoom(room: cleanseRoom());
    core.tick(input: input(), deltaSeconds: 1 / 60);

    final started = core.tick(
      input: input(cleanse: true),
      deltaSeconds: 1 / 60,
    );
    expect(started.sword.cleansing, isTrue);
    expect(started.player.canCleanse, isTrue);

    var snapshot = started;
    for (var i = 0; i < 1500; i++) {
      snapshot = core.tick(input: input(), deltaSeconds: 1 / 60);
    }
    expect(snapshot.shrines.single.state, ShrineState.cleansed);
    expect(snapshot.hud.cleanseProgress, 2000);
    expect(snapshot.hud.currency, 1);
  });

  test('the real core damages the player on a fall and plays awaken', () {
    final core = GameCore(seed: BigInt.from(11));
    addTearDown(core.dispose);
    core.loadRoom(room: testRoom());

    var snapshot = core.gameSnapshot();
    for (var i = 0; i < 240; i++) {
      snapshot = core.tick(input: input(x: -1), deltaSeconds: 1 / 60);
      if (snapshot.player.falls > 0) {
        break;
      }
    }
    expect(snapshot.player.falls, 1);
    expect(snapshot.player.health, 2);
    expect(snapshot.player.animation, PlayerAnimation.awaken);
    expect(snapshot.hud.hitStop, isTrue);

    for (var i = 0; i < 60; i++) {
      snapshot = core.tick(input: input(), deltaSeconds: 1 / 60);
    }
    expect(snapshot.player.falling, isFalse);
    expect(snapshot.player.animation, PlayerAnimation.idle);
    expect(snapshot.player.health, 2);
  });

  test('the real core applies damage, invulnerability, hit stop and death', () {
    final core = GameCore(seed: BigInt.from(7));
    addTearDown(core.dispose);
    core.loadRoom(room: testRoom());

    expect(core.damagePlayer(amount: 1), isTrue);
    var snapshot = core.gameSnapshot();
    expect(snapshot.player.health, 2);
    expect(snapshot.player.invulnerable, isTrue);
    expect(snapshot.hud.hitStop, isTrue);
    expect(core.damagePlayer(amount: 1), isFalse);

    for (var i = 0; i < 15; i++) {
      snapshot = core.tick(input: input(), deltaSeconds: 1 / 60);
    }
    expect(core.damagePlayer(amount: 1), isFalse);
    for (var i = 0; i < 130; i++) {
      snapshot = core.tick(input: input(), deltaSeconds: 1 / 60);
    }
    expect(core.damagePlayer(amount: 2), isTrue);
    snapshot = core.gameSnapshot();
    expect(snapshot.player.health, 0);
    expect(snapshot.player.dead, isTrue);
    expect(snapshot.hud.dead, isTrue);
  });
}
