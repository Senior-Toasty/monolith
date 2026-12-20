import 'package:shared_preferences/shared_preferences.dart';

import 'app_settings.dart';

abstract interface class SettingsStore {
  Future<AppSettings> load();

  Future<void> save(AppSettings settings);
}

class SharedPreferencesSettingsStore implements SettingsStore {
  SharedPreferencesSettingsStore(this._preferences);

  static const String _themeKey = 'settings.theme';
  static const String _textScaleKey = 'settings.textScale';
  static const String _reduceMotionKey = 'settings.reduceMotion';
  static const String _musicVolumeKey = 'settings.musicVolume';
  static const String _sfxVolumeKey = 'settings.sfxVolume';
  static const String _audioMutedKey = 'settings.audioMuted';
  static const String _hapticsEnabledKey = 'settings.hapticsEnabled';

  final SharedPreferences _preferences;

  static Future<SharedPreferencesSettingsStore> open() async {
    return SharedPreferencesSettingsStore(
      await SharedPreferences.getInstance(),
    );
  }

  @override
  Future<AppSettings> load() async {
    final storedTheme = _preferences.getString(_themeKey);
    final themePreference = AppThemePreference.values.firstWhere(
      (value) => value.name == storedTheme,
      orElse: () => AppSettings.defaults.themePreference,
    );

    final textScale =
        _preferences.getDouble(_textScaleKey) ?? AppSettings.defaults.textScale;
    final reduceMotion =
        _preferences.getBool(_reduceMotionKey) ??
        AppSettings.defaults.reduceMotion;
    final musicVolume =
        _preferences.getDouble(_musicVolumeKey) ??
        AppSettings.defaults.musicVolume;
    final sfxVolume =
        _preferences.getDouble(_sfxVolumeKey) ?? AppSettings.defaults.sfxVolume;
    final audioMuted =
        _preferences.getBool(_audioMutedKey) ?? AppSettings.defaults.audioMuted;
    final hapticsEnabled =
        _preferences.getBool(_hapticsEnabledKey) ??
        AppSettings.defaults.hapticsEnabled;

    return AppSettings(
      themePreference: themePreference,
      textScale: textScale.clamp(
        AppSettings.minimumTextScale,
        AppSettings.maximumTextScale,
      ),
      reduceMotion: reduceMotion,
      musicVolume: musicVolume.clamp(0.0, 1.0),
      sfxVolume: sfxVolume.clamp(0.0, 1.0),
      audioMuted: audioMuted,
      hapticsEnabled: hapticsEnabled,
    );
  }

  @override
  Future<void> save(AppSettings settings) async {
    final results = await Future.wait<bool>([
      _preferences.setString(_themeKey, settings.themePreference.name),
      _preferences.setDouble(_textScaleKey, settings.textScale),
      _preferences.setBool(_reduceMotionKey, settings.reduceMotion),
      _preferences.setDouble(_musicVolumeKey, settings.musicVolume),
      _preferences.setDouble(_sfxVolumeKey, settings.sfxVolume),
      _preferences.setBool(_audioMutedKey, settings.audioMuted),
      _preferences.setBool(_hapticsEnabledKey, settings.hapticsEnabled),
    ]);

    if (results.contains(false)) {
      throw StateError('One or more settings could not be persisted.');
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
