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
    apiVersion: 1,
    fixedStepHz: 60,
    target: 'linux-x86_64',
    buildProfile: 'debug',
  );

  @override
  CoreHealth health() {
    return CoreHealth(
      healthy: true,
      apiVersion: 1,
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
      apiVersion: 1,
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
          ),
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
