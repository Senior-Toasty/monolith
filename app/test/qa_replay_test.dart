import 'dart:io';

import 'package:flutter_rust_bridge/flutter_rust_bridge_for_generated.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monolith/src/rust/api/core.dart';
import 'package:monolith/src/rust/frb_generated.dart';

void main() {
  final libraryPath = Platform.environment['MONOLITH_CORE_LIB'];

  if (libraryPath == null || libraryPath.isEmpty) {
    test(
      'scripted gameplay replay',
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

  RoomDefinition roomWithShrine() {
    return RoomDefinition(
      name: 'qa-intro',
      spawnX: 0,
      spawnY: 0,
      tiles: [for (var i = -2; i <= 8; i++) RoomTile(x: i * 32, y: 0)],
      dashPickups: const [DashPickupDefinition(x: 0, y: 0)],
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

  RoomDefinition combatRoom() {
    return RoomDefinition(
      name: 'qa-combat',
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

  InputFrame input({
    double x = 0,
    double y = 0,
    bool dash = false,
    double aimX = 0,
    bool attack = false,
    bool attackHeld = false,
    bool cleanse = false,
  }) {
    return InputFrame(
      moveX: x,
      moveY: y,
      dashPressed: dash,
      aimX: aimX,
      aimY: 0,
      attackPressed: attack,
      attackHeld: attackHeld,
      cleansePressed: cleanse,
      returnSwordPressed: false,
    );
  }

  test('intro replay: sword, dash, cleanse, coin', () {
    final core = GameCore(seed: BigInt.from(21));
    addTearDown(core.dispose);
    core.loadRoom(room: roomWithShrine());
    final replay = _Replay(core);

    var snapshot = replay.tick(input(), frames: 1);
    expect(snapshot.sword.owned, isTrue);
    expect(snapshot.player.maxDashes, 1);
    expect(replay.kinds, contains(GameEventKind.swordPickup));

    snapshot = replay.tick(input(x: 1, dash: true), frames: 1);
    expect(snapshot.player.dashing, isTrue);
    expect(replay.kinds, contains(GameEventKind.dash));

    snapshot = replay.tick(input(x: 1), frames: 60);
    for (var i = 0; i < 240 && snapshot.player.x > 12; i++) {
      snapshot = replay.tick(input(x: -1), frames: 1);
    }
    expect(snapshot.player.canCleanse, isTrue);

    replay.tick(input(cleanse: true), frames: 1);
    replay.tick(input(), frames: 1800);
    snapshot = replay.last;

    expect(snapshot.shrines.single.state, ShrineState.cleansed);
    expect(snapshot.hud.currency, 1);
    expect(replay.kinds, contains(GameEventKind.cleanseStarted));
    expect(replay.kinds, contains(GameEventKind.cleanseCompleted));
    expect(replay.kinds, contains(GameEventKind.coinCollected));
    expect(snapshot.player.dead, isFalse);
    _expectFinite(snapshot);
  });

  test('combat replay: combo hits, death event, bounded entities', () {
    final core = GameCore(seed: BigInt.from(22));
    addTearDown(core.dispose);
    core.loadRoom(room: combatRoom());
    final replay = _Replay(core);

    replay.tick(input(), frames: 1);
    replay.tick(input(aimX: 1, attack: true, attackHeld: true), frames: 360);

    expect(
      replay.kinds.where((kind) => kind == GameEventKind.swordHit).length,
      greaterThanOrEqualTo(4),
    );
    expect(
      replay.kinds.where((kind) => kind == GameEventKind.enemyDefeated).length,
      1,
    );
    expect(replay.last.enemies, isEmpty);
    expect(replay.last.slashes.length, lessThanOrEqualTo(1));
    _expectFinite(replay.last);
  });

  test('section replay: two-section loop cleans transient entities', () {
    final core = GameCore(seed: BigInt.from(23));
    addTearDown(core.dispose);
    const color = SectionColor(r: 0.31, g: 0.65, b: 0.58, a: 1);
    final data = SectionsDefinition(
      sections: [_section('qa_a', 0, 1, color), _section('qa_b', 40, 0, color)],
      enemyTemplate: const EnemyDefinition(
        kind: 'mumford',
        x: 0,
        y: 0,
        maxHealth: 5,
        bodyOffsetX: 5,
        bodyOffsetY: 10,
        bodyRadius: 3,
        hurtOffsetX: 5,
        hurtOffsetY: 3,
        hurtRadius: 7,
      ),
    );

    core.loadSections(data: data, startIndex: 0);
    final replay = _Replay(core);
    final indices = <int>[];
    for (var i = 0; i < 10; i++) {
      final snapshot = replay.tick(input(), frames: 1);
      indices.add(snapshot.section.index);
      expect(snapshot.enemies, isEmpty);
      expect(snapshot.coins, isEmpty);
      expect(snapshot.spears, isEmpty);
      expect(snapshot.telegraphs, isEmpty);
      expect(snapshot.slashes, isEmpty);
      _expectFinite(snapshot);
    }

    expect(indices, [1, 0, 1, 0, 1, 0, 1, 0, 1, 0]);
    expect(
      replay.kinds.where((kind) => kind == GameEventKind.sectionEntered).length,
      greaterThanOrEqualTo(10),
    );
    expect(replay.last.tick, BigInt.from(10));
  });

  test('section replay: six-section chain traversed twice', () {
    final core = GameCore(seed: BigInt.from(25));
    addTearDown(core.dispose);
    const color = SectionColor(r: 0.31, g: 0.65, b: 0.58, a: 1);
    final data = SectionsDefinition(
      sections: [
        for (var i = 0; i < 6; i++) _section('qa_$i', 0, (i + 1) % 6, color),
      ],
      enemyTemplate: const EnemyDefinition(
        kind: 'mumford',
        x: 0,
        y: 0,
        maxHealth: 5,
        bodyOffsetX: 5,
        bodyOffsetY: 10,
        bodyRadius: 3,
        hurtOffsetX: 5,
        hurtOffsetY: 3,
        hurtRadius: 7,
      ),
    );

    core.loadSections(data: data, startIndex: 0);
    final replay = _Replay(core);
    final indices = <int>[];
    for (var i = 0; i < 12; i++) {
      final snapshot = replay.tick(input(), frames: 1);
      indices.add(snapshot.section.index);
      expect(snapshot.enemies, isEmpty);
      expect(snapshot.coins, isEmpty);
      expect(snapshot.spears, isEmpty);
      expect(snapshot.telegraphs, isEmpty);
      expect(snapshot.slashes, isEmpty);
      _expectFinite(snapshot);
    }

    expect(indices, [1, 2, 3, 4, 5, 0, 1, 2, 3, 4, 5, 0]);
    expect(
      replay.kinds.where((kind) => kind == GameEventKind.sectionEntered).length,
      greaterThanOrEqualTo(12),
    );
  });

  test('death replay: game over is emitted once', () {
    final core = GameCore(seed: BigInt.from(24));
    addTearDown(core.dispose);
    core.loadRoom(room: roomWithShrine());
    final replay = _Replay(core);

    replay.tick(input(), frames: 1);
    expect(core.damagePlayer(amount: 3), isTrue);
    replay.tick(input(), frames: 1);

    expect(replay.last.player.dead, isTrue);
    expect(
      replay.kinds.where((kind) => kind == GameEventKind.gameOver).length,
      1,
    );

    replay.tick(input(), frames: 120);
    expect(
      replay.kinds.where((kind) => kind == GameEventKind.gameOver).length,
      1,
    );
    _expectFinite(replay.last);
  });
}

SectionDefinition _section(
  String name,
  double spawn,
  int nextIndex,
  SectionColor color,
) {
  return SectionDefinition(
    name: name,
    spawnX: spawn,
    spawnY: 0,
    tiles: [RoomTile(x: spawn, y: 0)],
    dashPickups: const [],
    shrines: const [],
    shops: const [],
    gate: GateDefinition(
      x: spawn,
      y: 0,
      cost: 0,
      nextIndex: nextIndex,
      exitX: spawn,
      exitY: 0,
      exitRadius: 32,
    ),
    wave: const WaveDefinition(
      enabled: false,
      maxEnemies: 0,
      baseSpawnAmount: 2,
      maxIterations: 6,
      intervalSeconds: 16,
      spawnPositions: [],
    ),
    gateEnemies: const [],
    cameraZoom: 0.5,
    canvasColor: color,
    backgroundColor: const SectionColor(r: 1, g: 1, b: 1, a: 1),
    audioMutes: const [false, false, false, false, false, false, false],
  );
}

class _Replay {
  _Replay(this.core);

  final GameCore core;
  final List<GameEventKind> kinds = [];
  late GameSnapshot last;

  GameSnapshot tick(InputFrame input, {int frames = 1}) {
    for (var i = 0; i < frames; i++) {
      last = core.tick(input: input, deltaSeconds: 1 / 60);
      kinds.addAll(last.events.map((event) => event.kind));
    }
    return last;
  }
}

void _expectFinite(GameSnapshot snapshot) {
  expect(snapshot.player.x.isFinite, isTrue);
  expect(snapshot.player.y.isFinite, isTrue);
  expect(snapshot.player.velocityX.isFinite, isTrue);
  expect(snapshot.player.velocityY.isFinite, isTrue);
  expect(snapshot.camera.x.isFinite, isTrue);
  expect(snapshot.camera.y.isFinite, isTrue);
  for (final enemy in snapshot.enemies) {
    expect(enemy.x.isFinite, isTrue);
    expect(enemy.y.isFinite, isTrue);
    expect(enemy.health.isFinite, isTrue);
  }
}
