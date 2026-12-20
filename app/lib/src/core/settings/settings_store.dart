import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'app_settings.dart';

abstract interface class SettingsStore {
  Future<AppSettings> load();

  Future<void> save(AppSettings settings);
}

class SharedPreferencesSettingsStore implements SettingsStore {
  SharedPreferencesSettingsStore(this._preferences);

  static const int currentSchemaVersion = 2;
  static const String _jsonKey = 'settings.json';

  static const String _themeKey = 'settings.theme';
  static const String _textScaleKey = 'settings.textScale';
  static const String _reduceMotionKey = 'settings.reduceMotion';
  static const String _highContrastKey = 'settings.highContrast';
  static const String _masterVolumeKey = 'settings.masterVolume';
  static const String _musicVolumeKey = 'settings.musicVolume';
  static const String _sfxVolumeKey = 'settings.sfxVolume';
  static const String _audioMutedKey = 'settings.audioMuted';
  static const String _hapticsEnabledKey = 'settings.hapticsEnabled';
  static const String _controlOpacityKey = 'settings.controlOpacity';

  final SharedPreferences _preferences;

  static Future<SharedPreferencesSettingsStore> open() async {
    return SharedPreferencesSettingsStore(
      await SharedPreferences.getInstance(),
    );
  }

  @override
  Future<AppSettings> load() async {
    final raw = _preferences.getString(_jsonKey);
    if (raw == null) {
      return _loadLegacy();
    }

    final Object? decoded;
    try {
      decoded = jsonDecode(raw);
    } on FormatException catch (error) {
      throw FormatException('Saved settings are not valid JSON: $error');
    }
    if (decoded is! Map) {
      throw const FormatException('Saved settings are not a JSON object.');
    }

    final json = decoded.map((key, value) => MapEntry(key.toString(), value));
    final schema = json['schema'];
    if (schema is! int || schema < 1) {
      throw const FormatException('Saved settings have no valid schema.');
    }
    if (schema > currentSchemaVersion) {
      throw FormatException(
        'Saved settings use schema $schema; this build supports '
        '$currentSchemaVersion.',
      );
    }

    return AppSettings.fromJson(json);
  }

  AppSettings _loadLegacy() {
    final storedTheme = _preferences.getString(_themeKey);
    final themePreference = AppThemePreference.values.firstWhere(
      (value) => value.name == storedTheme,
      orElse: () => AppSettings.defaults.themePreference,
    );

    return AppSettings(
      themePreference: themePreference,
      textScale:
          _preferences.getDouble(_textScaleKey) ??
          AppSettings.defaults.textScale,
      reduceMotion:
          _preferences.getBool(_reduceMotionKey) ??
          AppSettings.defaults.reduceMotion,
      highContrast:
          _preferences.getBool(_highContrastKey) ??
          AppSettings.defaults.highContrast,
      masterVolume:
          _preferences.getDouble(_masterVolumeKey) ??
          AppSettings.defaults.masterVolume,
      musicVolume:
          _preferences.getDouble(_musicVolumeKey) ??
          AppSettings.defaults.musicVolume,
      sfxVolume:
          _preferences.getDouble(_sfxVolumeKey) ??
          AppSettings.defaults.sfxVolume,
      audioMuted:
          _preferences.getBool(_audioMutedKey) ??
          AppSettings.defaults.audioMuted,
      hapticsEnabled:
          _preferences.getBool(_hapticsEnabledKey) ??
          AppSettings.defaults.hapticsEnabled,
      controlOpacity:
          _preferences.getDouble(_controlOpacityKey) ??
          AppSettings.defaults.controlOpacity,
    ).copyWith();
  }

  @override
  Future<void> save(AppSettings settings) async {
    final payload = jsonEncode({
      'schema': currentSchemaVersion,
      ...settings.toJson(),
    });
    final saved = await _preferences.setString(_jsonKey, payload);
    if (!saved) {
      throw StateError('Settings could not be persisted.');
    }
  }
}

/// In-memory fallback used only when platform settings storage is unavailable.
/// It keeps the app usable and surfaces a warning; it is not a test double.
class VolatileSettingsStore implements SettingsStore {
  AppSettings _settings = AppSettings.defaults;

  @override
  Future<AppSettings> load() async => _settings;

  @override
  Future<void> save(AppSettings settings) async {
    _settings = settings;
  }
}
