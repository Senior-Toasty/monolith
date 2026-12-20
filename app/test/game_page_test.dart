import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:monolith/src/features/game/game_page.dart';
import 'package:monolith/src/game/game_assets.dart';
import 'package:monolith/src/game/virtual_controls.dart';
import 'package:monolith/src/platform/game_platform.dart';
import 'package:monolith/src/rust/api/core.dart';

import 'support/fake_game_core.dart';

class _FakeGamePlatform implements GamePlatform {
  void Function(AudioFocusEvent event)? onAudioFocus;
  bool entered = false;
  bool keepScreenOn = true;

  @override
  Future<void> enterGameMode({
    required void Function(AudioFocusEvent event) onAudioFocus,
  }) async {
    entered = true;
    this.onAudioFocus = onAudioFocus;
  }

  @override
  Future<void> exitGameMode() async {
    entered = false;
  }

  @override
  Future<void> setKeepScreenOn(bool enabled) async {
    keepScreenOn = enabled;
  }
}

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
    expect(
      tester.getSize(find.byType(DashButton)).width,
      greaterThanOrEqualTo(48),
    );
    expect(
      tester.getSize(find.byType(DashButton)).height,
      greaterThanOrEqualTo(48),
    );

    await tester.tap(find.byTooltip('Pause'));
    await tester.pump();
    expect(find.text('Paused'), findsOneWidget);
    expect(core.paused, isTrue);

    await tester.tap(find.text('Resume'));
    await tester.pump();
    expect(find.text('Paused'), findsNothing);
    expect(core.paused, isFalse);
  });

  testWidgets('audio focus loss pauses the simulation', (tester) async {
    final core = FakeGameCoreService();
    final platform = _FakeGamePlatform();
    const room = RoomDefinition(
      name: 'test',
      spawnX: 10,
      spawnY: 20,
      tiles: [RoomTile(x: 0, y: 0)],
      dashPickups: [],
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
          platform: platform,
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));

    expect(platform.entered, isTrue);
    platform.onAudioFocus?.call(AudioFocusEvent.paused);
    await tester.pump();

    expect(find.text('Paused'), findsOneWidget);
    expect(core.paused, isTrue);
    expect(platform.keepScreenOn, isFalse);
  });

  testWidgets('back gesture pauses and confirms before leaving', (
    tester,
  ) async {
    final core = FakeGameCoreService();
    const room = RoomDefinition(
      name: 'test',
      spawnX: 10,
      spawnY: 20,
      tiles: [RoomTile(x: 0, y: 0)],
      dashPickups: [],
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

    await tester.binding.handlePopRoute();
    await tester.pump();
    expect(find.text('Paused'), findsOneWidget);
    expect(core.paused, isTrue);

    await tester.binding.handlePopRoute();
    await tester.pump();
    expect(find.text('Leave Monolith?'), findsOneWidget);

    await tester.tap(find.text('Stay'));
    await tester.pump();
    expect(find.text('Leave Monolith?'), findsNothing);
    expect(find.text('Paused'), findsOneWidget);
    expect(core.paused, isTrue);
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
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is Semantics &&
            widget.properties.label == 'Dash charges 0 of 0',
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
      damagePower: 1,
      cleansePower: 1.5,
      damagePrice: 1,
      cleansePrice: 1,
      healthPrice: 1,
      dashPrice: 1,
      activeShop: -1,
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

  testWidgets('shop overlay shows real prices and sends purchases', (
    tester,
  ) async {
    final core = FakeGameCoreService();
    core.hudOverride = const HudSnapshot(
      health: 3,
      maxHealth: 3,
      currency: 5,
      dashCharges: 0,
      maxDashes: 0,
      swordOwned: true,
      canCleanse: false,
      cleanseProgress: 0,
      cleanseMax: 2000,
      dead: false,
      hitStop: false,
      damagePower: 1,
      cleansePower: 1.5,
      damagePrice: 1,
      cleansePrice: 1,
      healthPrice: 1,
      dashPrice: 1,
      activeShop: 0,
    );
    core.sectionOverride = const SectionSnapshot(
      index: 2,
      name: 'hall_section',
      cameraZoom: 0.4,
      canvasColor: SectionColor(r: 0.31, g: 0.65, b: 0.58, a: 1),
      backgroundColor: SectionColor(r: 1, g: 1, b: 1, a: 1),
      audioMutes: [false, false, false, false, false, false, false],
      gate: GateSnapshot(
        x: 0,
        y: 0,
        cost: 1,
        nextIndex: 3,
        paid: false,
        near: true,
        canPay: false,
      ),
      shops: [
        ShopSnapshot(
          id: 0,
          x: 0,
          y: 0,
          open: true,
          items: [
            ShopItemSnapshot(
              kind: UpgradeKind.damage,
              price: 1,
              affordable: true,
            ),
            ShopItemSnapshot(
              kind: UpgradeKind.cleanse,
              price: 1,
              affordable: true,
            ),
            ShopItemSnapshot(
              kind: UpgradeKind.health,
              price: 1,
              affordable: true,
            ),
            ShopItemSnapshot(
              kind: UpgradeKind.dash,
              price: 1,
              affordable: true,
            ),
          ],
        ),
      ],
      wave: WaveSnapshot(
        enabled: true,
        activeEnemies: 2,
        maxEnemies: 16,
        iterations: 1,
        secondsUntilSpawn: 12,
      ),
      activeShop: 0,
      transitionSeconds: 0,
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

    expect(find.text('SHOP'), findsOneWidget);
    expect(find.text('NEED 1 COIN FOR THE GATE'), findsOneWidget);
    expect(find.text('WAVE 1  •  ENEMIES 2/16'), findsOneWidget);

    await tester.tap(find.text('DAMAGE'));
    await tester.pump();
    expect(core.buyUpgradeCalls, 1);
  });
}
