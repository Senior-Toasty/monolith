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
  }

  @override
  void dispose() {
    disposed = true;
  }
}
