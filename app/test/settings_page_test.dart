import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:monolith/src/app/app_theme.dart';
import 'package:monolith/src/core/settings/app_settings.dart';
import 'package:monolith/src/core/settings/app_settings_controller.dart';
import 'package:monolith/src/features/settings/settings_page.dart';

import 'support/in_memory_settings_store.dart';

Widget _host(AppSettingsController controller) {
  return MaterialApp(
    theme: AppTheme.dark(),
    home: SettingsPage(controller: controller),
  );
}

void main() {
  testWidgets('theme selection persists', (tester) async {
    final store = InMemorySettingsStore();
    final controller = AppSettingsController(
      store,
      initialSettings: AppSettings.defaults,
    );
    addTearDown(controller.dispose);

    await tester.pumpWidget(_host(controller));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Follow system'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dark').last);
    await tester.pumpAndSettle();

    expect(controller.settings.themePreference, AppThemePreference.dark);
    expect(store.settings.themePreference, AppThemePreference.dark);
  });

  testWidgets('reduce-motion switch updates and persists', (tester) async {
    final store = InMemorySettingsStore();
    final controller = AppSettingsController(
      store,
      initialSettings: AppSettings.defaults,
    );
    addTearDown(controller.dispose);

    await tester.pumpWidget(_host(controller));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Reduce motion'));
    await tester.pumpAndSettle();

    expect(controller.settings.reduceMotion, isTrue);
    expect(store.settings.reduceMotion, isTrue);
  });

  testWidgets('text scale slider updates and persists', (tester) async {
    final store = InMemorySettingsStore();
    final controller = AppSettingsController(
      store,
      initialSettings: AppSettings.defaults,
    );
    addTearDown(controller.dispose);

    await tester.pumpWidget(_host(controller));
    await tester.pumpAndSettle();

    await tester.drag(find.byType(Slider).first, const Offset(80, 0));
    await tester.pumpAndSettle();

    expect(controller.settings.textScale, greaterThan(1.0));
    expect(store.settings.textScale, controller.settings.textScale);
  });

  testWidgets('audio controls update and persist', (tester) async {
    final store = InMemorySettingsStore();
    final controller = AppSettingsController(
      store,
      initialSettings: AppSettings.defaults,
    );
    addTearDown(controller.dispose);

    await tester.pumpWidget(_host(controller));
    await tester.pumpAndSettle();

    await tester.ensureVisible(
      find.byKey(const ValueKey('settings.musicVolume')),
    );
    await tester.drag(
      find.byKey(const ValueKey('settings.musicVolume')),
      const Offset(-80, 0),
    );
    await tester.pumpAndSettle();
    expect(controller.settings.musicVolume, lessThan(1.0));
    expect(store.settings.musicVolume, controller.settings.musicVolume);

    await tester.ensureVisible(find.text('Mute all audio'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mute all audio'));
    await tester.pumpAndSettle();
    expect(controller.settings.audioMuted, isTrue);
    expect(store.settings.audioMuted, isTrue);
  });

  testWidgets('master volume updates and persists', (tester) async {
    final store = InMemorySettingsStore();
    final controller = AppSettingsController(
      store,
      initialSettings: AppSettings.defaults,
    );
    addTearDown(controller.dispose);

    await tester.pumpWidget(_host(controller));
    await tester.pumpAndSettle();

    await tester.ensureVisible(
      find.byKey(const ValueKey('settings.masterVolume')),
    );
    await tester.drag(
      find.byKey(const ValueKey('settings.masterVolume')),
      const Offset(-100, 0),
    );
    await tester.pumpAndSettle();

    expect(controller.settings.masterVolume, lessThan(1.0));
    expect(store.settings.masterVolume, controller.settings.masterVolume);
  });

  testWidgets('high contrast and control opacity update and persist', (
    tester,
  ) async {
    final store = InMemorySettingsStore();
    final controller = AppSettingsController(
      store,
      initialSettings: AppSettings.defaults,
    );
    addTearDown(controller.dispose);

    await tester.pumpWidget(_host(controller));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('High contrast'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('High contrast'));
    await tester.pumpAndSettle();
    expect(controller.settings.highContrast, isTrue);
    expect(store.settings.highContrast, isTrue);

    await tester.ensureVisible(
      find.byKey(const ValueKey('settings.controlOpacity')),
    );
    await tester.drag(
      find.byKey(const ValueKey('settings.controlOpacity')),
      const Offset(-100, 0),
    );
    await tester.pumpAndSettle();
    expect(controller.settings.controlOpacity, lessThan(1.0));
    expect(store.settings.controlOpacity, controller.settings.controlOpacity);
  });

  testWidgets('settings controls expose accessible labels', (tester) async {
    final semantics = tester.ensureSemantics();
    final store = InMemorySettingsStore();
    final controller = AppSettingsController(
      store,
      initialSettings: AppSettings.defaults,
    );
    addTearDown(controller.dispose);

    await tester.pumpWidget(_host(controller));
    await tester.pumpAndSettle();

    expect(find.bySemanticsLabel('Master volume'), findsOneWidget);
    expect(find.bySemanticsLabel('Music volume'), findsOneWidget);
    expect(find.bySemanticsLabel('Effects volume'), findsOneWidget);
    expect(find.bySemanticsLabel('Text size'), findsOneWidget);
    expect(find.bySemanticsLabel('Control opacity'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('settings page lays out on narrow and wide displays', (
    tester,
  ) async {
    final store = InMemorySettingsStore();
    final controller = AppSettingsController(
      store,
      initialSettings: AppSettings.defaults,
    );
    addTearDown(controller.dispose);

    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 640);
    await tester.pumpWidget(_host(controller));
    await tester.pumpAndSettle();
    expect(find.text('Settings'), findsOneWidget);
    expect(tester.takeException(), isNull);

    tester.view.physicalSize = const Size(1200, 800);
    await tester.pumpAndSettle();
    expect(find.text('Settings'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('haptics switch updates and persists', (tester) async {
    final store = InMemorySettingsStore();
    final controller = AppSettingsController(
      store,
      initialSettings: AppSettings.defaults,
    );
    addTearDown(controller.dispose);

    await tester.pumpWidget(_host(controller));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Haptics'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Haptics'));
    await tester.pumpAndSettle();

    expect(controller.settings.hapticsEnabled, isFalse);
    expect(store.settings.hapticsEnabled, isFalse);
  });

  testWidgets('reset restores defaults', (tester) async {
    final store = InMemorySettingsStore(
      initial: const AppSettings(
        themePreference: AppThemePreference.light,
        textScale: 1.3,
        reduceMotion: true,
      ),
    );
    final controller = AppSettingsController(
      store,
      initialSettings: store.settings,
    );
    addTearDown(controller.dispose);

    await tester.pumpWidget(_host(controller));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Reset to defaults'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Reset to defaults'));
    await tester.pumpAndSettle();

    expect(controller.settings, AppSettings.defaults);
    expect(store.settings, AppSettings.defaults);
  });

  testWidgets('shows a persistence failure', (tester) async {
    final store = InMemorySettingsStore()..failSave = true;
    final controller = AppSettingsController(
      store,
      initialSettings: AppSettings.defaults,
    );
    addTearDown(controller.dispose);

    await tester.pumpWidget(_host(controller));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Reduce motion'));
    await tester.pumpAndSettle();

    expect(find.textContaining('could not be saved'), findsOneWidget);
  });
}
