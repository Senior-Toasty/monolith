import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:monolith/src/app/app_theme.dart';
import 'package:monolith/src/app/monolith_app.dart';

import 'support/test_bootstrap.dart';

void main() {
  testWidgets('home shows the real core status and navigates', (tester) async {
    await tester.pumpWidget(MonolithApp(bootstrap: createTestBootstrap()));
    await tester.pumpAndSettle();

    expect(find.text('MONOLITH'), findsWidgets);
    expect(find.text('Rust core'), findsWidgets);
    expect(find.text('monolith_core'), findsOneWidget);
    expect(find.text('60 Hz'), findsOneWidget);
    expect(find.text('online'), findsOneWidget);
    expect(find.text('Playable slice'), findsOneWidget);
    expect(find.text('Play'), findsOneWidget);

    await tester.ensureVisible(find.text('System diagnostics'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('System diagnostics'));
    await tester.pumpAndSettle();

    expect(find.text('Diagnostics'), findsOneWidget);
    expect(find.text('Core information'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Settings'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();

    expect(find.text('Settings'), findsOneWidget);
    expect(find.text('Appearance'), findsOneWidget);
  });

  testWidgets('settings apply text scale, motion and contrast app-wide', (
    tester,
  ) async {
    final bootstrap = createTestBootstrap();
    await tester.pumpWidget(MonolithApp(bootstrap: bootstrap));
    await tester.pumpAndSettle();

    await bootstrap.settings.setTextScale(1.2);
    await bootstrap.settings.setReduceMotion(true);
    await bootstrap.settings.setHighContrast(true);
    await tester.pumpAndSettle();

    final context = tester.element(find.text('Play'));
    final media = MediaQuery.of(context);
    expect(media.textScaler.scale(10), closeTo(12, 0.01));
    expect(media.disableAnimations, isTrue);
    final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(
      app.theme!.colorScheme.onSurface,
      AppTheme.light(highContrast: true).colorScheme.onSurface,
    );
  });

  testWidgets('home displays a settings-storage warning', (tester) async {
    await tester.pumpWidget(
      MonolithApp(
        bootstrap: createTestBootstrap(
          settingsWarning: 'Settings storage is unavailable.',
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.textContaining('Settings storage is unavailable'),
      findsOneWidget,
    );
  });

  testWidgets('home lays out on a narrow phone without overflow', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(MonolithApp(bootstrap: createTestBootstrap()));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Rust core'), findsWidgets);
  });

  testWidgets('home lays out on a wide display without overflow', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(MonolithApp(bootstrap: createTestBootstrap()));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Rust core'), findsWidgets);
  });
}
