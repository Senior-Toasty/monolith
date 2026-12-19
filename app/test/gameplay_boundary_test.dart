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
    );
  }

  InputFrame input({double x = 0, bool dash = false}) {
    return InputFrame(moveX: x, moveY: 0, dashPressed: dash, aimX: 0, aimY: 0);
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
}
