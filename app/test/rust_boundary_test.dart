import 'dart:io';

import 'package:flutter_rust_bridge/flutter_rust_bridge_for_generated.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monolith/src/rust/api/core.dart';
import 'package:monolith/src/rust/frb_generated.dart';

void main() {
  final libraryPath = Platform.environment['MONOLITH_CORE_LIB'];

  if (libraryPath == null || libraryPath.isEmpty) {
    test(
      'Dart-Rust boundary',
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

  test('core info matches the Dart contract', () {
    final info = coreInfo();

    expect(info.name, 'monolith_core');
    expect(info.apiVersion, 2);
    expect(info.fixedStepHz, 60);
    expect(info.version, isNotEmpty);
    expect(info.target, contains('-'));
  });

  test('echo preserves UTF-8 text and reports byte length', () {
    const message = 'Monolith boundary ✓';
    final reply = echo(message: message);

    expect(reply.message, message);
    expect(reply.byteLen, message.codeUnits.length + 2);
  });

  test('600-step self-test passes with a deterministic checksum', () {
    final first = selfTest(iterations: 600);
    final second = selfTest(iterations: 600);

    expect(first.passed, isTrue);
    expect(first.ticks, BigInt.from(600));
    expect(first.simulatedSeconds, closeTo(10.0, 1e-9));
    expect(first.checksum, second.checksum);
  });

  test('opaque GameCore advances the real fixed-step clock', () {
    final core = GameCore(seed: BigInt.from(42));
    addTearDown(core.dispose);

    final report = core.advance(deltaSeconds: 1 / 60);
    expect(report.steps, 1);
    expect(report.tick, BigInt.one);

    final health = core.health();
    expect(health.healthy, isTrue);
    expect(health.tick, BigInt.one);
    expect(health.stepSeconds, closeTo(1 / 60, 1e-12));

    final snapshot = core.snapshot();
    expect(snapshot.seed, BigInt.from(42));
    expect(snapshot.clock.tick, BigInt.one);
  });

  test('invalid frame deltas cross the boundary as exceptions', () {
    final core = GameCore(seed: BigInt.from(7));
    addTearDown(core.dispose);

    expect(() => core.advance(deltaSeconds: -1), throwsA(isA<Exception>()));
  });

  test(
    'invalid self-test iteration counts cross the boundary as exceptions',
    () {
      expect(() => selfTest(iterations: 0), throwsA(isA<Exception>()));
    },
  );
}
