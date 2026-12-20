import 'dart:convert';

import 'package:monolith/src/game/game_core_service.dart';
import 'package:monolith/src/rust/api/core.dart';
import 'package:monolith/src/rust/sim/clock.dart';

/// Test-only boundary double for widget tests.
///
/// It exists so UI tests do not need a native library or a device. The real
/// boundary is exercised by `test/rust_boundary_test.dart` and by the Android
/// integration test; this class never ships in the application.
class FakeGameCoreService implements GameCoreService {
  FakeGameCoreService({
    this.failSelfTest = false,
    this.failEcho = false,
    this.failAdvance = false,
  });

  final bool failSelfTest;
  final bool failEcho;
  final bool failAdvance;

  int _tick = 0;
  bool disposed = false;
  bool paused = false;
  RoomDefinition? room;
  SwordSnapshot? swordOverride;
  HudSnapshot? hudOverride;
  SectionSnapshot? sectionOverride;
  SectionsDefinition? sections;
  int sectionIndex = 0;
  int currency = 0;
  int damagePrice = 1;
  int cleansePrice = 1;
  int healthPrice = 1;
  int dashPrice = 1;
  int buyUpgradeCalls = 0;
  InputFrame? lastInput;
  PlayerSnapshot player = const PlayerSnapshot(
    x: 0,
    y: 0,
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
  );

  @override
  CoreInfo get info => const CoreInfo(
    name: 'monolith_core',
    version: '0.1.0',
    apiVersion: 2,
    fixedStepHz: 60,
    target: 'linux-x86_64',
    buildProfile: 'debug',
  );

  @override
  CoreHealth health() {
    return CoreHealth(
      healthy: true,
      apiVersion: 2,
      tick: BigInt.from(_tick),
      simulatedSeconds: _tick / 60,
      stepSeconds: 1 / 60,
      droppedSeconds: 0,
    );
  }

  @override
  TickReport advance(double deltaSeconds) {
    if (failAdvance) {
      throw StateError('advance failed by test request');
    }
    if (!deltaSeconds.isFinite || deltaSeconds < 0) {
      throw ArgumentError.value(deltaSeconds, 'deltaSeconds');
    }
    final steps = (deltaSeconds * 60).floor();
    _tick += steps;
    return TickReport(
      steps: steps,
      tick: BigInt.from(_tick),
      simulatedSeconds: _tick / 60,
      clamped: false,
      droppedSeconds: 0,
    );
  }

  @override
  GameSnapshot gameSnapshot() {
    return GameSnapshot(
      apiVersion: 2,
      tick: BigInt.from(_tick),
      paused: paused,
      roomLoaded: room != null,
      player: player,
      camera: CameraSnapshot(
        x: player.x,
        y: player.y,
        zoom: 0.4,
        shakeX: 0,
        shakeY: 0,
        shakeStrength: 0,
      ),
      pickups: const [],
      sword:
          swordOverride ??
          const SwordSnapshot(
            owned: false,
            state: SwordState.unarmed,
            x: 0,
            y: 0,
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
      hud:
          hudOverride ??
          HudSnapshot(
            health: player.health,
            maxHealth: player.maxHealth,
            currency: 0,
            dashCharges: player.dashCharges,
            maxDashes: player.maxDashes,
            swordOwned: false,
            canCleanse: false,
            cleanseProgress: 0,
            cleanseMax: 2000,
            dead: player.dead,
            hitStop: false,
            damagePower: 1,
            cleansePower: 1.5,
            damagePrice: damagePrice,
            cleansePrice: cleansePrice,
            healthPrice: healthPrice,
            dashPrice: dashPrice,
            activeShop: -1,
          ),
      section: _sectionSnapshot(),
      events: const [],
    );
  }

  SectionSnapshot _sectionSnapshot() {
    final override = sectionOverride;
    if (override != null) {
      return override;
    }
    final loaded = sections?.sections;
    final section = loaded != null && sectionIndex < loaded.length
        ? loaded[sectionIndex]
        : null;
    return SectionSnapshot(
      index: sectionIndex,
      name: section?.name ?? room?.name ?? 'empty',
      cameraZoom: section?.cameraZoom ?? 0.4,
      canvasColor:
          section?.canvasColor ??
          const SectionColor(r: 0.31, g: 0.65, b: 0.58, a: 1),
      backgroundColor:
          section?.backgroundColor ??
          const SectionColor(r: 1, g: 1, b: 1, a: 1),
      audioMutes:
          section?.audioMutes ??
          const [false, false, false, false, false, false, false],
      gate: GateSnapshot(
        x: section?.gate.x ?? 0,
        y: section?.gate.y ?? 0,
        cost: section?.gate.cost ?? 0,
        nextIndex: section?.gate.nextIndex ?? 0,
        paid: true,
        near: false,
        canPay: false,
      ),
      shops: const [],
      wave: const WaveSnapshot(
        enabled: false,
        activeEnemies: 0,
        maxEnemies: 0,
        iterations: 0,
        secondsUntilSpawn: 0,
      ),
      activeShop: -1,
      transitionSeconds: 0,
    );
  }

  @override
  GameSnapshot tick({required InputFrame input, required double deltaSeconds}) {
    lastInput = input;
    if (!paused) {
      _tick += (deltaSeconds * 60).floor();
      final moving = input.moveX != 0 || input.moveY != 0;
      player = PlayerSnapshot(
        x: player.x + input.moveX * 85 * deltaSeconds,
        y: player.y + input.moveY * 42.5 * deltaSeconds,
        velocityX: input.moveX * 85,
        velocityY: input.moveY * 42.5,
        facing: input.moveX < 0 ? -1 : 1,
        animation: moving ? PlayerAnimation.walk : PlayerAnimation.idle,
        animationTime: player.animationTime + deltaSeconds,
        dashing: false,
        dashCharges: player.dashCharges,
        maxDashes: player.maxDashes,
        onFloor: true,
        falling: false,
        falls: player.falls,
        health: player.health,
        maxHealth: player.maxHealth,
        invulnerable: player.invulnerable,
        dead: player.dead,
        canCleanse: player.canCleanse,
        swinging: player.swinging,
      );
    }
    return gameSnapshot();
  }

  @override
  bool damagePlayer({required int amount}) {
    if (player.dead || player.invulnerable) {
      return false;
    }
    final health = (player.health - amount).clamp(0, player.maxHealth);
    player = PlayerSnapshot(
      x: player.x,
      y: player.y,
      velocityX: player.velocityX,
      velocityY: player.velocityY,
      facing: player.facing,
      animation: player.animation,
      animationTime: player.animationTime,
      dashing: player.dashing,
      dashCharges: player.dashCharges,
      maxDashes: player.maxDashes,
      onFloor: player.onFloor,
      falling: player.falling,
      falls: player.falls,
      health: health,
      maxHealth: player.maxHealth,
      invulnerable: true,
      dead: health == 0,
      canCleanse: player.canCleanse,
      swinging: player.swinging,
    );
    return true;
  }

  @override
  void loadSections({
    required SectionsDefinition data,
    required int startIndex,
  }) {
    sections = data;
    sectionIndex = startIndex;
    final section = data.sections[startIndex];
    loadRoom(
      room: RoomDefinition(
        name: section.name,
        spawnX: section.spawnX,
        spawnY: section.spawnY,
        tiles: section.tiles,
        dashPickups: section.dashPickups,
        sword:
            section.sword ??
            SwordDefinition(
              x: section.spawnX,
              y: section.spawnY,
              pickupRadius: 5,
            ),
        shrines: section.shrines,
        shrineInteraction: const ShrineInteraction(
          offsetX: 0,
          offsetY: 15,
          radius: 27,
        ),
        enemies: const [],
      ),
    );
  }

  @override
  bool buyUpgrade({required UpgradeKind kind}) {
    buyUpgradeCalls += 1;
    return true;
  }

  @override
  void loadRoom({required RoomDefinition room}) {
    this.room = room;
    _tick = 0;
    paused = false;
    player = PlayerSnapshot(
      x: room.spawnX,
      y: room.spawnY,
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
    );
  }

  @override
  void setPaused({required bool paused}) {
    this.paused = paused;
  }

  @override
  SelfTestReport runSelfTest({required int iterations}) {
    if (failSelfTest) {
      throw StateError('self-test failed by test request');
    }
    return SelfTestReport(
      iterations: iterations,
      ticks: BigInt.from(iterations),
      simulatedSeconds: iterations / 60,
      checksum: BigInt.parse('cbf29ce484222325', radix: 16),
      passed: true,
    );
  }

  @override
  EchoReply echo(String message) {
    if (failEcho) {
      throw StateError('echo failed by test request');
    }
    return EchoReply(message: message, byteLen: utf8.encode(message).length);
  }

  @override
  void reset({required int seed}) {
    _tick = 0;
    final room = this.room;
    if (room != null) {
      loadRoom(room: room);
    }
  }

  @override
  void dispose() {
    disposed = true;
  }
}
