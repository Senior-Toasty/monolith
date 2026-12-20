import 'dart:convert';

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
        highContrast: true,
        masterVolume: 0.9,
        musicVolume: 0.4,
        sfxVolume: 0.6,
        audioMuted: true,
        hapticsEnabled: false,
        controlOpacity: 0.8,
      );

      final tooLarge = settings.copyWith(
        textScale: 9,
        masterVolume: 2,
        musicVolume: 2,
        controlOpacity: 2,
      );
      expect(tooLarge.textScale, AppSettings.maximumTextScale);
      expect(tooLarge.themePreference, AppThemePreference.dark);
      expect(tooLarge.reduceMotion, isTrue);
      expect(tooLarge.highContrast, isTrue);
      expect(tooLarge.masterVolume, 1.0);
      expect(tooLarge.musicVolume, 1.0);
      expect(tooLarge.sfxVolume, 0.6);
      expect(tooLarge.audioMuted, isTrue);
      expect(tooLarge.hapticsEnabled, isFalse);
      expect(tooLarge.controlOpacity, AppSettings.maximumControlOpacity);

      final tooSmall = settings.copyWith(textScale: 0, controlOpacity: 0);
      expect(tooSmall.textScale, AppSettings.minimumTextScale);
      expect(tooSmall.controlOpacity, AppSettings.minimumControlOpacity);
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
      expect(
        const AppSettings(highContrast: true),
        isNot(const AppSettings(highContrast: false)),
      );
      expect(
        const AppSettings(masterVolume: 0.5),
        isNot(const AppSettings(masterVolume: 1)),
      );
      expect(
        const AppSettings(controlOpacity: 0.5),
        isNot(const AppSettings(controlOpacity: 1)),
      );
    });

    test('JSON round-trips every preference and tolerates invalid fields', () {
      const expected = AppSettings(
        themePreference: AppThemePreference.light,
        textScale: 1.2,
        reduceMotion: true,
        highContrast: true,
        masterVolume: 0.7,
        musicVolume: 0.35,
        sfxVolume: 0.8,
        audioMuted: true,
        hapticsEnabled: false,
        controlOpacity: 0.6,
      );

      final decoded = jsonDecode(jsonEncode(expected.toJson())) as Map;
      expect(AppSettings.fromJson(decoded.cast<String, Object?>()), expected);

      final invalid = AppSettings.fromJson({
        'theme': 'sepia',
        'textScale': 'not-a-number',
        'reduceMotion': 'yes',
        'masterVolume': 9,
        'controlOpacity': 0,
      });
      expect(invalid.themePreference, AppThemePreference.system);
      expect(invalid.textScale, AppSettings.defaults.textScale);
      expect(invalid.reduceMotion, AppSettings.defaults.reduceMotion);
      expect(invalid.masterVolume, 1.0);
      expect(invalid.controlOpacity, AppSettings.minimumControlOpacity);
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
        highContrast: true,
        masterVolume: 0.75,
        musicVolume: 0.35,
        sfxVolume: 0.8,
        audioMuted: true,
        hapticsEnabled: false,
        controlOpacity: 0.65,
      );

      await store.save(expected);

      expect(await store.load(), expected);
    });

    test('restores settings from a new store instance', () async {
      SharedPreferences.setMockInitialValues({});
      final first = await SharedPreferencesSettingsStore.open();
      const expected = AppSettings(
        themePreference: AppThemePreference.dark,
        masterVolume: 0.5,
        highContrast: true,
      );
      await first.save(expected);

      final restarted = await SharedPreferencesSettingsStore.open();
      expect(await restarted.load(), expected);
    });

    test('migrates legacy per-key settings', () async {
      SharedPreferences.setMockInitialValues({
        'settings.theme': 'light',
        'settings.textScale': 1.3,
        'settings.reduceMotion': true,
        'settings.musicVolume': 0.2,
        'settings.sfxVolume': 0.4,
        'settings.audioMuted': true,
        'settings.hapticsEnabled': false,
      });
      final store = await SharedPreferencesSettingsStore.open();

      final loaded = await store.load();
      expect(loaded.themePreference, AppThemePreference.light);
      expect(loaded.textScale, 1.3);
      expect(loaded.reduceMotion, isTrue);
      expect(loaded.musicVolume, 0.2);
      expect(loaded.sfxVolume, 0.4);
      expect(loaded.audioMuted, isTrue);
      expect(loaded.hapticsEnabled, isFalse);
      expect(loaded.masterVolume, AppSettings.defaults.masterVolume);
      expect(loaded.controlOpacity, AppSettings.defaults.controlOpacity);
    });

    test('rejects corrupt JSON and unsupported schemas', () async {
      SharedPreferences.setMockInitialValues({
        'settings.json': '{not valid json',
      });
      final corrupt = await SharedPreferencesSettingsStore.open();
      await expectLater(corrupt.load(), throwsA(isA<FormatException>()));

      SharedPreferences.setMockInitialValues({
        'settings.json': '{"schema": 99}',
      });
      final futureSchema = await SharedPreferencesSettingsStore.open();
      await expectLater(futureSchema.load(), throwsA(isA<FormatException>()));
    });

    test('recovers valid fields from an older schema', () async {
      SharedPreferences.setMockInitialValues({
        'settings.json':
            '{"schema": 1, "theme": "light", "textScale": 1.1, '
            '"masterVolume": 0.5}',
      });
      final store = await SharedPreferencesSettingsStore.open();
      final loaded = await store.load();
      expect(loaded.themePreference, AppThemePreference.light);
      expect(loaded.textScale, 1.1);
      expect(loaded.masterVolume, 0.5);
      expect(loaded.controlOpacity, AppSettings.defaults.controlOpacity);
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
      await controller.setHighContrast(true);
      await controller.setMasterVolume(0.5);
      await controller.setControlOpacity(0.7);

      expect(controller.settings.themePreference, AppThemePreference.dark);
      expect(controller.settings.textScale, 1.2);
      expect(controller.settings.reduceMotion, isTrue);
      expect(controller.settings.hapticsEnabled, isFalse);
      expect(controller.settings.highContrast, isTrue);
      expect(controller.settings.masterVolume, 0.5);
      expect(controller.settings.controlOpacity, 0.7);
      expect(store.settings, controller.settings);
      expect(store.saveCount, 7);
      expect(controller.persistenceError, isNull);
    });

    test('serialises rapid changes so the last value wins', () async {
      final store = InMemorySettingsStore()
        ..saveDelay = const Duration(milliseconds: 10);
      final controller = AppSettingsController(
        store,
        initialSettings: AppSettings.defaults,
      );
      addTearDown(controller.dispose);

      await Future.wait([
        controller.setMasterVolume(0.9),
        controller.setMasterVolume(0.8),
        controller.setMasterVolume(0.7),
      ]);

      expect(controller.settings.masterVolume, 0.7);
      expect(store.settings.masterVolume, 0.7);
      expect(store.saveCount, 3);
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
