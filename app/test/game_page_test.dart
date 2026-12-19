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
}
