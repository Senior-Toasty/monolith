import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:monolith/src/app/app_theme.dart';
import 'package:monolith/src/core/settings/app_settings.dart';
import 'package:monolith/src/core/settings/app_settings_controller.dart';
import 'package:monolith/src/features/settings/settings_page.dart';

import 'support/in_memory_settings_store.dart';

Widget _host(AppSettingsController controller) {
  return MaterialApp(
    theme: AppTheme.dark,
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

    await tester.ensureVisible(find.byType(Slider).at(1));
    await tester.drag(find.byType(Slider).at(1), const Offset(-80, 0));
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
