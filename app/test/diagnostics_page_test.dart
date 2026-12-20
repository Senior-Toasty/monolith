import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:monolith/src/app/app_theme.dart';
import 'package:monolith/src/features/diagnostics/diagnostics_page.dart';

import 'support/fake_game_core.dart';

Widget _host(FakeGameCoreService core) {
  return MaterialApp(
    theme: AppTheme.dark(),
    home: DiagnosticsPage(core: core),
  );
}

void main() {
  testWidgets('runs the real self-test action and shows its result', (
    tester,
  ) async {
    await tester.pumpWidget(_host(FakeGameCoreService()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Run 600-tick self-test'));
    await tester.pumpAndSettle();

    expect(find.text('Self-test passed'), findsOneWidget);
    expect(find.text('cbf29ce484222325'), findsOneWidget);
    expect(find.text('10.000 s'), findsOneWidget);
  });

  testWidgets('sends a boundary message and shows the reply', (tester) async {
    await tester.pumpWidget(_host(FakeGameCoreService()));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'hello ✓');
    await tester.ensureVisible(find.text('Send to Rust'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Send to Rust'));
    await tester.pumpAndSettle();

    expect(find.text('UTF-8 bytes'), findsOneWidget);
    expect(find.text('9'), findsOneWidget);
    expect(find.text('hello ✓'), findsWidgets);
  });

  testWidgets('drives the fixed-step probe and stops it', (tester) async {
    await tester.pumpWidget(_host(FakeGameCoreService()));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Start probe'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Start probe'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));
    await tester.pump(const Duration(milliseconds: 16));

    expect(find.text('Stop probe'), findsOneWidget);
    expect(find.text('No probe data yet.'), findsNothing);

    await tester.tap(find.text('Stop probe'));
    await tester.pumpAndSettle();

    expect(find.text('Start probe'), findsOneWidget);
  });

  testWidgets('shows a self-test failure from the boundary', (tester) async {
    await tester.pumpWidget(_host(FakeGameCoreService(failSelfTest: true)));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Run 600-tick self-test'));
    await tester.pumpAndSettle();

    expect(
      find.textContaining('self-test failed by test request'),
      findsOneWidget,
    );
  });

  testWidgets('shows an echo failure from the boundary', (tester) async {
    await tester.pumpWidget(_host(FakeGameCoreService(failEcho: true)));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Send to Rust'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Send to Rust'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Send to Rust'));
    await tester.pumpAndSettle();

    expect(find.textContaining('echo failed by test request'), findsOneWidget);
  });
}
