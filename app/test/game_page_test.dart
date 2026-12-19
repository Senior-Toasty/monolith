import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:monolith/src/features/game/game_page.dart';
import 'package:monolith/src/game/game_assets.dart';
import 'package:monolith/src/rust/api/core.dart';

import 'support/fake_game_core.dart';

void main() {
  testWidgets('game page loads the room and toggles pause', (tester) async {
    final core = FakeGameCoreService();
    const room = RoomDefinition(
      name: 'test',
      spawnX: 10,
      spawnY: 20,
      tiles: [RoomTile(x: 0, y: 0)],
      dashPickups: [DashPickupDefinition(x: 1, y: 2)],
      sword: SwordDefinition(x: 0, y: 0, pickupRadius: 5),
      shrines: [],
      shrineInteraction: ShrineInteraction(offsetX: 0, offsetY: 15, radius: 27),
      enemies: [],
    );

    await tester.pumpWidget(
      MaterialApp(
        home: GamePage(
          core: core,
          assets: GameAssets.empty(room: room),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));

    expect(find.text('MONOLITH'), findsOneWidget);
    expect(find.text('DASH'), findsOneWidget);
    expect(core.room, same(room));

    await tester.tap(find.byTooltip('Pause'));
    await tester.pump();
    expect(find.text('Paused'), findsOneWidget);
    expect(core.paused, isTrue);

    await tester.tap(find.text('Resume'));
    await tester.pump();
    expect(find.text('Paused'), findsNothing);
    expect(core.paused, isFalse);
  });

  testWidgets('game page reports asset loading failures and retries', (
    tester,
  ) async {
    final core = FakeGameCoreService();
    await tester.pumpWidget(
      MaterialApp(
        home: GamePage(
          core: core,
          loadAssets: () async => throw StateError('asset failure'),
        ),
      ),
    );
    await tester.pump();

    expect(find.textContaining('could not be loaded'), findsOneWidget);
    expect(find.text('Retry'), findsOneWidget);
  });

  testWidgets('game HUD shows real health, dash and currency values', (
    tester,
  ) async {
    final core = FakeGameCoreService();
    const room = RoomDefinition(
      name: 'test',
      spawnX: 10,
      spawnY: 20,
      tiles: [RoomTile(x: 0, y: 0)],
      dashPickups: [],
      sword: SwordDefinition(x: 10, y: 20, pickupRadius: 5),
      shrines: [],
      shrineInteraction: ShrineInteraction(offsetX: 0, offsetY: 15, radius: 27),
      enemies: [],
    );

    await tester.pumpWidget(
      MaterialApp(
        home: GamePage(
          core: core,
          assets: GameAssets.empty(room: room),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));

    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is Semantics && widget.properties.label == 'Health 3 of 3',
      ),
      findsOneWidget,
    );
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is Semantics && widget.properties.label == 'Currency 0',
      ),
      findsOneWidget,
    );
    expect(find.text('0/0'), findsOneWidget);
  });

  testWidgets('game over overlay restarts the real simulation state', (
    tester,
  ) async {
    final core = FakeGameCoreService();
    const room = RoomDefinition(
      name: 'test',
      spawnX: 10,
      spawnY: 20,
      tiles: [RoomTile(x: 0, y: 0)],
      dashPickups: [],
      sword: SwordDefinition(x: 10, y: 20, pickupRadius: 5),
      shrines: [],
      shrineInteraction: ShrineInteraction(offsetX: 0, offsetY: 15, radius: 27),
      enemies: [],
    );

    await tester.pumpWidget(
      MaterialApp(
        home: GamePage(
          core: core,
          assets: GameAssets.empty(room: room),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));

    core.damagePlayer(amount: 3);
    await tester.pump(const Duration(milliseconds: 16));
    expect(find.text('you died'), findsOneWidget);
    expect(find.text('Restart'), findsOneWidget);

    await tester.tap(find.text('Restart'));
    await tester.pump();
    expect(find.text('you died'), findsNothing);
    expect(core.player.dead, isFalse);
    expect(core.player.health, 3);
  });

  testWidgets('sword state shows attack and cleanse controls that reach Rust', (
    tester,
  ) async {
    final core = FakeGameCoreService();
    core.swordOverride = const SwordSnapshot(
      owned: true,
      state: SwordState.idle,
      x: 10,
      y: 20,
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
    );
    core.hudOverride = const HudSnapshot(
      health: 3,
      maxHealth: 3,
      currency: 0,
      dashCharges: 0,
      maxDashes: 0,
      swordOwned: true,
      canCleanse: true,
      cleanseProgress: 0,
      cleanseMax: 2000,
      dead: false,
      hitStop: false,
    );
    const room = RoomDefinition(
      name: 'test',
      spawnX: 10,
      spawnY: 20,
      tiles: [RoomTile(x: 0, y: 0)],
      dashPickups: [],
      sword: SwordDefinition(x: 10, y: 20, pickupRadius: 5),
      shrines: [],
      shrineInteraction: ShrineInteraction(offsetX: 0, offsetY: 15, radius: 27),
      enemies: [],
    );

    await tester.pumpWidget(
      MaterialApp(
        home: GamePage(
          core: core,
          assets: GameAssets.empty(room: room),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));

    expect(find.text('ATTACK'), findsOneWidget);
    expect(find.text('CLEANSE'), findsOneWidget);
    expect(find.text('CLEANSE [F]'), findsOneWidget);

    await tester.tap(find.text('CLEANSE'));
    await tester.pump(const Duration(milliseconds: 16));
    expect(core.lastInput?.cleansePressed, isTrue);
  });
}
