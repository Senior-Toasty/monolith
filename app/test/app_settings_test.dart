import 'package:flutter_test/flutter_test.dart';
import 'package:monolith/src/core/settings/app_settings.dart';
import 'package:monolith/src/core/settings/app_settings_controller.dart';
import 'package:monolith/src/core/settings/settings_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/in_memory_settings_store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('AppSettings', () {
    test('copyWith clamps text scale and preserves other values', () {
      const settings = AppSettings(
        themePreference: AppThemePreference.dark,
        textScale: 1.1,
        reduceMotion: true,
        musicVolume: 0.4,
        sfxVolume: 0.6,
        audioMuted: true,
        hapticsEnabled: false,
      );

      final tooLarge = settings.copyWith(textScale: 9, musicVolume: 2);
      expect(tooLarge.textScale, AppSettings.maximumTextScale);
      expect(tooLarge.themePreference, AppThemePreference.dark);
      expect(tooLarge.reduceMotion, isTrue);
      expect(tooLarge.musicVolume, 1.0);
      expect(tooLarge.sfxVolume, 0.6);
      expect(tooLarge.audioMuted, isTrue);
      expect(tooLarge.hapticsEnabled, isFalse);

      final tooSmall = settings.copyWith(textScale: 0);
      expect(tooSmall.textScale, AppSettings.minimumTextScale);
    });

    test('equality includes every preference', () {
      expect(
        const AppSettings(themePreference: AppThemePreference.light),
        const AppSettings(themePreference: AppThemePreference.light),
      );
      expect(
        const AppSettings(themePreference: AppThemePreference.light),
        isNot(const AppSettings(themePreference: AppThemePreference.dark)),
      );
    });
  });

  group('SharedPreferencesSettingsStore', () {
    test('uses defaults when no values are stored', () async {
      SharedPreferences.setMockInitialValues({});
      final store = await SharedPreferencesSettingsStore.open();

      expect(await store.load(), AppSettings.defaults);
    });

    test('round-trips every preference', () async {
      SharedPreferences.setMockInitialValues({});
      final store = await SharedPreferencesSettingsStore.open();
      const expected = AppSettings(
        themePreference: AppThemePreference.light,
        textScale: 1.25,
        reduceMotion: true,
        musicVolume: 0.35,
        sfxVolume: 0.8,
        audioMuted: true,
        hapticsEnabled: false,
      );

      await store.save(expected);

      expect(await store.load(), expected);
    });

    test('falls back to defaults and clamps corrupt values', () async {
      SharedPreferences.setMockInitialValues({
        'settings.theme': 'sepia',
        'settings.textScale': 9.0,
        'settings.reduceMotion': true,
      });
      final store = await SharedPreferencesSettingsStore.open();

      final loaded = await store.load();
      expect(loaded.themePreference, AppThemePreference.system);
      expect(loaded.textScale, AppSettings.maximumTextScale);
      expect(loaded.reduceMotion, isTrue);
    });
  });

  group('AppSettingsController', () {
    test('applies changes immediately and persists them', () async {
      final store = InMemorySettingsStore();
      final controller = AppSettingsController(
        store,
        initialSettings: AppSettings.defaults,
      );
      addTearDown(controller.dispose);

      await controller.setThemePreference(AppThemePreference.dark);
      await controller.setTextScale(1.2);
      await controller.setReduceMotion(true);
      await controller.setHapticsEnabled(false);

      expect(controller.settings.themePreference, AppThemePreference.dark);
      expect(controller.settings.textScale, 1.2);
      expect(controller.settings.reduceMotion, isTrue);
      expect(controller.settings.hapticsEnabled, isFalse);
      expect(store.settings, controller.settings);
      expect(store.saveCount, 4);
      expect(controller.persistenceError, isNull);
    });

    test(
      'surfaces persistence failures without reverting the session value',
      () async {
        final store = InMemorySettingsStore()..failSave = true;
        final controller = AppSettingsController(
          store,
          initialSettings: AppSettings.defaults,
        );
        addTearDown(controller.dispose);

        await controller.setReduceMotion(true);

        expect(controller.settings.reduceMotion, isTrue);
        expect(controller.persistenceError, contains('could not be saved'));
      },
    );

    test('reset restores defaults and persists them', () async {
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

      await controller.reset();

      expect(controller.settings, AppSettings.defaults);
      expect(store.settings, AppSettings.defaults);
    });
  });

  test('VolatileSettingsStore keeps values for the session', () async {
    final store = VolatileSettingsStore();
    expect(await store.load(), AppSettings.defaults);

    const next = AppSettings(themePreference: AppThemePreference.light);
    await store.save(next);
    expect(await store.load(), next);
  });
}
